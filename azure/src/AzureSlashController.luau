--!native
-- КЛИЕНТ: прицел, запрос удара, вид всех героев, снарядов и взрывов. Свой разрез вылетает сразу, не дожидаясь сервера: сервер лишь подтверждает.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local here = script.Parent
local Blob, Kit, Ribbons, Paint = require(here.Blob), require(here.Kit), require(here.Ribbons), require(here.AzurePaint)
local Config, Projectile, AirCast = require(here.AzureSlashConfig), require(here.AzureSlashProjectile), require(here.AzureSlashAirCast)
local Pose, VFX, Explosion = require(here.AzureSlashPose), require(here.AzureSlashVFX), require(here.AzureSlashExplosion)
local Server = require(here.AzureSlashServer) -- только общие правила: кто враг и где встаёт взрыв. Сам сервер здесь не запускается
local Destruction, Shake = require(here.AzureSlashDestruction), require(here.AzureSlashCamera)
local Controller = { dense = 1, level = 5, figures = {}, flying = {}, booms = {}, gone = {}, log = {} }
local me, remote, folder, show, tone, bloom
local nonce, ready, kit, lamps, emit = 0, 0, {}, {}, {}
local V3 = Vector3.new

local function smooth(a, c, x)
	local k = math.clamp((x - a) / (c - a), 0, 1)
	return k * k * (3 - 2 * k)
end
local function seq(list)
	local out = {}
	for i, e in list do
		out[i] = NumberSequenceKeypoint.new(e[1], e[2])
	end
	return NumberSequence.new(out)
end
local function particles(name, box, set)
	local part = Kit.calm(Instance.new("Part"))
	part.Name, part.Size, part.Transparency = name, box, 1
	part.Parent = folder
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Enabled, e.Rate = "rbxassetid://80726160372195", false, 0
	for k, v in set do
		e[k] = v
	end
	e.Parent = part
	emit[name] = { e = e, part = part }
end
local function puff(name, count, at)
	local e = emit[name]
	e.part.CFrame = at
	e.e:Emit(math.max(1, math.round(count * Controller.dense)))
end

function Controller.load(data, place, breathe)
	folder = place
	Blob.load(data, breathe)
	show = Blob.json("show")
	Controller.show = show
	Pose.load(show)
	for _, e in show.hero do
		local k = Kit.build(e[1], e[3] and Enum.Material.Neon or Enum.Material.SmoothPlastic, breathe)
		k.part.CastShadow = true
		table.insert(kit, { part = k.part, mid = CFrame.new(k.mid), bone = e[2] })
	end
	Destruction.load(show, folder, breathe)
	Ribbons.load(folder, breathe)
	local NR = NumberRange.new
	local cold = ColorSequence.new(Color3.fromRGB(92, 106, 124), Color3.fromRGB(38, 46, 58))
	local lit = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(130, 205, 255)), ColorSequenceKeypoint.new(0.14, Color3.fromRGB(84, 102, 124)), ColorSequenceKeypoint.new(1, Color3.fromRGB(34, 42, 54)) })
	particles("dust", V3(1.5, 0.3, 1.5), { Color = cold, Transparency = seq({ { 0, 1 }, { 0.1, 0.55 }, { 1, 1 } }), Size = seq({ { 0, 1 }, { 1, 5 } }), Lifetime = NR(0.5, 1), Speed = NR(4, 13), SpreadAngle = Vector2.new(85, 85), Drag = 3.5, Rotation = NR(0, 360), RotSpeed = NR(-30, 30), LightInfluence = 0.8 })
	particles("wall", V3(9, 5, 9), { Color = lit, Transparency = seq({ { 0, 1 }, { 0.06, 0.32 }, { 0.4, 0.55 }, { 1, 1 } }), Size = seq({ { 0, 7 }, { 0.3, 17 }, { 1, 26 } }), Lifetime = NR(1.1, 2.3), Speed = NR(30, 95), SpreadAngle = Vector2.new(100, 100), Drag = 3.6, Acceleration = V3(0, 1.5, 0), Rotation = NR(0, 360), RotSpeed = NR(-20, 20), LightInfluence = 0.85 })
	particles("roll", V3(16, 1, 16), { Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Color = cold, Transparency = seq({ { 0, 1 }, { 0.08, 0.5 }, { 1, 1 } }), Size = seq({ { 0, 4 }, { 1, 13 } }), Lifetime = NR(0.8, 1.7), Speed = NR(40, 85), Drag = 3.2, Rotation = NR(0, 360), RotSpeed = NR(-25, 25), LightInfluence = 0.8 })
	for i = 1, 6 do -- три лампы снарядам, три взрывам
		local part = Kit.calm(Instance.new("Part"))
		part.Name, part.Transparency, part.Size = "Lamp", 1, Vector3.one * 0.2
		part.Parent = folder
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = Color3.fromRGB(110, 215, 255), i <= 3 and 34 or 60, 0
		l.Parent = part
		lamps[i] = { part = part, light = l }
	end
	tone, bloom = Instance.new("ColorCorrectionEffect"), Instance.new("BloomEffect")
	tone.Name, bloom.Name = "AzureTone", "AzureBloom"
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.8, 26, 0.92
	tone.Enabled, bloom.Enabled = false, false
	tone.Parent, bloom.Parent = Lighting, Lighting
end

-- ------------------------------------------------ прицел
local function body(player)
	local c = player.Character
	local root, human = c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
	if root and human and human.Health > 0 then
		return root, human, c
	end
	return nil
end
local function skip() -- чего не видят прицел и снаряд: эффекты и все игроки (мишени ищем отдельно)
	local list = { folder, workspace:FindFirstChild("Dummies") }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	return list
end
local function rule(list)
	local r = RaycastParams.new()
	r.FilterType, r.FilterDescendantsInstances, r.RespectCanCollide = Enum.RaycastFilterType.Exclude, list, true
	return r
end
-- Точка в мире под курсором. Мышь уже в координатах экрана с верхней полосой, поэтому луч берём через ViewportPointToRay.
-- На телефоне целимся серединой экрана: направление даёт поворот камеры
function Controller.aim()
	local camera = workspace.CurrentCamera
	local at = Input:GetMouseLocation()
	if Input.TouchEnabled and not Input.MouseEnabled then
		at = camera.ViewportSize / 2
	end
	local ray = camera:ViewportPointToRay(at.X, at.Y)
	local list = skip()
	table.remove(list, 2) -- по мишеням прицел попадает
	local r = rule(list)
	r.RespectCanCollide = false
	local far = Config.MaxDistance + 160
	local hit = workspace:Raycast(ray.Origin, ray.Direction * far, r)
	return hit and hit.Position or ray.Origin + ray.Direction * far, hit ~= nil
end
function Controller.direction(root)
	local target = Controller.aim()
	local d = target - root.CFrame.Position
	if d.Magnitude < 0.5 then
		d = root.CFrame.LookVector
	end
	if not Config.AllowVerticalAim then
		d = Projectile.facing(d, root.CFrame.LookVector)
	end
	return d.Unit
end

-- ------------------------------------------------ удар
local function figure(player)
	local f = Controller.figures[player]
	if not f then
		f = { pose = Pose.new(), parts = {} }
		for i, k in kit do
			f.parts[i] = { part = k.part:Clone(), mid = k.mid, bone = k.bone }
			f.parts[i].part.Parent = folder
		end
		Controller.figures[player] = f
	end
	return f
end
local function launch(p)
	if Controller.flying[p.id] or Controller.gone[p.id] then
		return
	end
	p.seed = (#p.id * 13 + math.floor(p.t0 * 7)) % 211
	p.marks, p.piece, p.next = {}, 1, Config.StartOffset
	Controller.flying[p.id] = p
end
local function detonate(id, at, normal, kind, now)
	if Controller.gone[id] then
		return -- уже взорвался: второй раз нельзя
	end
	Controller.gone[id] = now
	local p = Controller.flying[id]
	local e = Explosion.new(id, at, normal, kind, p and p.dir or Vector3.yAxis, now)
	if p then
		p.HasExploded, p.over = true, now
	end
	table.insert(Controller.booms, e)
	Destruction.boom(e, skip())
	e.shock = Shake.boom(at, workspace.CurrentCamera.CFrame.Position, now)
	table.insert(Controller.log, { id = id, kind = kind, at = at, t = now })
end
function Controller.cast()
	local now = workspace:GetServerTimeNow()
	local root, human = body(me)
	if not root or now < ready or (not Config.CanCastInAir and AirCast.airborne(human)) then
		return false
	end
	nonce += 1
	ready = now + Config.Cooldown
	local f = figure(me)
	local dir = Controller.direction(root)
	f.cast = { id = me.UserId .. ":" .. nonce, t0 = now, t = 0, air = AirCast.airborne(human), dir = dir, face = Projectile.facing(dir, root.CFrame.LookVector), pitch = math.asin(math.clamp(dir.Y, -1, 1)), mine = true, nonce = nonce }
	if not f.cast.air then
		f.walk = f.walk or human.WalkSpeed
		human.WalkSpeed = f.walk * Config.WindupWalk
	end
	remote:FireServer("start", nonce)
	return true
end
local function release(f, root, now) -- миг 0.55: направление застывает, разрез улетает в этом же кадре
	local c = f.cast
	c.released = true
	local origin = root.CFrame.Position
	local when = c.t0 + Config.Release
	launch(Projectile.new(c.id, me, origin, c.dir, c.face, when))
	remote:FireServer("release", c.nonce, origin, c.dir, math.max(when, now - Config.LagAllowance))
end

function Controller.connect(player, event)
	me, remote = player, event
	nonce = math.floor(workspace:GetServerTimeNow() % 1e6) * 100
	remote.OnClientEvent:Connect(function(op, a, b, c, d, e, g)
		local now = workspace:GetServerTimeNow()
		if op == "start" and a ~= me then
			local root, human = body(a)
			if root then
				local f = figure(a)
				local look = root.CFrame.LookVector
				f.cast = { id = b, t0 = c, t = 0, air = AirCast.airborne(human), dir = look, face = Projectile.facing(look, look), pitch = 0 }
			end
		elseif op == "fire" then
			if a ~= me then
				local f = Controller.figures[a]
				if f and f.cast then
					f.cast.dir, f.cast.face, f.cast.pitch, f.cast.released = d, e, math.asin(math.clamp(d.Y, -1, 1)), true
				end
				launch(Projectile.new(b, a, c, d, e, g))
			elseif Controller.flying[b] then -- сервер подтвердил свой разрез и, если надо, поправил место
				local p = Controller.flying[b]
				p.sure, p.origin = true, c
			else
				launch(Projectile.new(b, a, c, d, e, g))
			end
		elseif op == "boom" then
			detonate(a, b, c, d, now)
		end
	end)
end

-- ------------------------------------------------ кадр
local function marks(p, now, r) -- что под разрезом: дорожка идёт, только когда он летит низко и не круто
	local done = Projectile.travel(p, now)
	while p.next < done do
		local at = p.origin + p.dir * p.next
		p.next += 3.4
		if #p.marks < 80 and math.abs(p.dir.Y) < 0.75 then
			local down = workspace:Raycast(at, V3(0, -Config.ProjectileHeight / 2 - 3, 0), r)
			if down and down.Normal.Y > 0.5 then
				local t = p.t0 + (p.next - 3.4 - Config.StartOffset) / Config.ProjectileSpeed
				local power = math.clamp(1.25 - (at.Y - down.Position.Y) / (Config.ProjectileHeight / 2 + 3), 0.25, 1)
				table.insert(p.marks, { at = down.Position, normal = down.Normal, t = t, dir = p.dir, power = power, piece = p.piece })
				Destruction.crumb(down.Position, down.Normal, p.dir, power, t)
				if #p.marks % 2 == 0 then
					puff("dust", 3, CFrame.new(down.Position + V3(0, 0.4, 0)))
				end
				p.floor = down.Position.Y
			else
				p.piece += 1
			end
		end
	end
end

function Controller.step(dt)
	local camera = workspace.CurrentCamera
	local now = workspace:GetServerTimeNow()
	local eye = camera.CFrame.Position
	local list = skip()
	local r = rule(list)
	local parts, cfs = {}, {}
	Paint.dense, Destruction.dense = Controller.dense, Controller.dense
	Paint.begin(Ribbons.aim(eye), Ribbons.draw, Ribbons.lay)

	-- герои
	local mine, pitch
	for _, player in Players:GetPlayers() do
		local root, human, char = body(player)
		local f = root and figure(player) or Controller.figures[player]
		if f and not root then
			for _, o in f.parts do
				table.insert(parts, o.part)
				table.insert(cfs, CFrame.new(0, 9000, 0))
			end
			f.cast = nil
		elseif f then
			local v = root.AssemblyLinearVelocity
			local pose = f.pose
			pose:move(dt, V3(v.X, 0, v.Z).Magnitude, AirCast.airborne(human), root.CFrame.LookVector)
			local c = f.cast
			if c then
				c.t = now - c.t0
				if player == me and not c.released then -- до выпуска прицел ещё можно поправить
					c.dir = Controller.direction(root)
					c.face, c.pitch = Projectile.facing(c.dir, c.face), math.asin(math.clamp(c.dir.Y, -1, 1))
					if c.t >= Config.Release then
						release(f, root, now)
					end
				end
				if f.walk and c.t >= Config.FreeAt then
					human.WalkSpeed, f.walk = f.walk, nil
				end
				if c.t > Config.Length then
					f.cast, c = nil, nil
				elseif player == me then
					mine, pitch = c.t, c.pitch
				end
			end
			pose:slash(c)
			local legs = human.HipHeight + root.Size.Y / 2
			if legs < 1.9 then
				legs += 2 -- R6: бедро ниже таза
			end
			local feet = root.CFrame.Position - V3(0, legs, 0) + Pose.kick(c)
			local set, turn = pose:solve(c and c.t or 0)
			local base = CFrame.new(feet) * turn
			for _, o in f.parts do
				table.insert(parts, o.part)
				table.insert(cfs, base * set[o.bone] * o.mid)
			end
			if c then
				local function blade(t)
					return pose:blade(t, feet)
				end
				VFX.charge(c.t, blade, (base * set[Pose.index.torso]).Position + V3(0, 0.6, 0), 40)
				VFX.swing(c.t, blade)
			end
		end
	end
	for player, f in Controller.figures do
		if not player.Parent then
			for _, o in f.parts do
				o.part:Destroy()
			end
			Controller.figures[player] = nil
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end

	-- снаряды
	local lit = 0
	for id, p in Controller.flying do
		if not p.HasExploded then
			if p.owner == me then -- свой разрез взрываем сразу сами, сервер проверяет тот же путь
				local at, normal, kind = Projectile.sweep(p, now, r, Server.within)
				if at then
					at, normal = Server.settle(at, normal, kind, r)
					detonate(id, at, normal, kind, now)
				end
			elseif now - p.t0 > (Config.MaxDistance / Config.ProjectileSpeed) + 1 then
				Controller.gone[id], p.HasExploded, p.over = now, true, now -- весть о взрыве не пришла: просто гаснет
			end
		end
		if not p.HasExploded then
			marks(p, now, r)
			local low = p.floor and math.clamp(Config.ProjectileHeight / 2 * p.basis.UpVector.Y - ((p.origin + p.dir * Projectile.travel(p, now)).Y - p.floor), 0, 6) * 0.55 or 0
			p.lift = (p.lift or low) + (low - (p.lift or low)) * (1 - math.exp(-dt * 18))
			VFX.slash(p, now, p.lift)
			lit += 1
			if lit <= 3 then
				lamps[lit].part.CFrame = CFrame.new(Projectile.at(p, now))
				lamps[lit].light.Brightness = 5
			end
		end
		VFX.wake(p.marks, now)
		if p.over and now - p.over > 1.8 then
			Controller.flying[id] = nil
		end
	end
	for i = lit + 1, 3 do
		lamps[i].light.Brightness = 0
	end
	for id, t in Controller.gone do
		if now - t > 20 then
			Controller.gone[id] = nil
		end
	end

	-- взрывы
	local flash, near = 0, 0
	for i = #Controller.booms, 1, -1 do
		local e = Controller.booms[i]
		local u = now - e.t0
		if u > Explosion.Life then
			table.remove(Controller.booms, i)
		else
			Explosion.draw(e, now)
			if u >= 0.08 and not e.smoke then
				e.smoke = true
				puff("wall", 46, e.frame * CFrame.new(0, 3, 0))
				if e.normal then
					puff("roll", 34, e.frame * CFrame.new(0, 1, 0))
				end
			end
			local force = math.clamp((e.shock or 0) * 1.1, 0.12, 1) * (Config.ReduceFlash and 0.25 or 1)
			flash = math.max(flash, (u < 0.035 and 1 or math.exp(-(u - 0.035) * 22)) * force)
			near = math.max(near, Explosion.light(u) * force)
			if i <= 3 then
				lamps[3 + i].part.CFrame = e.frame * CFrame.new(0, 6, 0)
			end
		end
	end
	for i = 1, 3 do
		local e = Controller.booms[i]
		lamps[3 + i].light.Brightness = e and 14 * Explosion.light(now - e.t0) or 0
	end
	Destruction.step(now)
	Ribbons.flush()

	-- экран
	local busy = mine ~= nil or lit > 0 or #Controller.booms > 0
	tone.Enabled, bloom.Enabled = busy, busy
	tone.Brightness, tone.Contrast, tone.Saturation = 0.12 * flash + 0.04 * near, 0.04 + 0.45 * flash, -0.8 * flash
	tone.TintColor = Color3.new(1, 1, 1):Lerp(Color3.new(0.72, 0.9, 1), math.max(flash, near * 0.5))
	bloom.Intensity = 0.8 + 0.5 * near
	return Shake.step(now, mine, pitch or 0)
end
return Controller
