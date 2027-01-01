-- СЕРВЕР. Клиент просит, решает сервер: перезарядка, миг и место выпуска, направление, столкновение, один взрыв, один урон на цель.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Config = require(script.Parent.AzureSlashConfig)
local Projectile = require(script.Parent.AzureSlashProjectile)
local Server = { flying = {}, casts = {} }
local ready, last = {}, {}
local remote

-- Кто такие враги. При переносе в игру подставь сюда своих мобов и боссов
function Server.targets()
	local out = {}
	local dummies = workspace:FindFirstChild("Dummies")
	for _, d in dummies and dummies:GetChildren() or {} do
		if (d:GetAttribute("Health") or 0) > 0 then
			table.insert(out, { thing = d, part = d })
		end
	end
	if Config.HitPlayers then
		for _, p in Players:GetPlayers() do
			local human = p.Character and p.Character:FindFirstChildOfClass("Humanoid")
			local root = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
			if human and root and human.Health > 0 then
				table.insert(out, { thing = p.Character, part = root, player = p, human = human })
			end
		end
	end
	return out
end
function Server.hurt(target, amount, owner)
	if target.human then
		target.human:TakeDamage(amount)
	else
		target.thing:SetAttribute("Health", math.max(0, (target.thing:GetAttribute("Health") or 0) - amount))
		target.thing:SetAttribute("Hits", (target.thing:GetAttribute("Hits") or 0) + 1)
	end
end
function Server.within(box, size, p) -- ближайший враг в коробке вдоль полёта
	local best, far = nil, math.huge
	for _, e in Server.targets() do
		if e.player ~= p.owner or not e.player then
			local q = box:PointToObjectSpace(e.part.CFrame.Position)
			local r = e.part.Size.Magnitude * 0.35
			if math.abs(q.X) <= size.X / 2 + r and math.abs(q.Y) <= size.Y / 2 + r and math.abs(q.Z) <= size.Z / 2 + r and -q.Z < far then
				best, far = e.part.CFrame.Position, -q.Z
			end
		end
	end
	return best
end
-- что снаряд не замечает: владельца с мечом и вещами, всех игроков, эффекты и мишени (их ищет Server.within)
local function rule()
	local out = { workspace:FindFirstChild("AzureFx"), workspace:FindFirstChild("Dummies") }
	local list = {}
	for _, o in out do
		table.insert(list, o)
	end
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	local r = RaycastParams.new()
	r.FilterType, r.FilterDescendantsInstances, r.RespectCanCollide = Enum.RaycastFilterType.Exclude, list, true
	return r
end
Server.rule = rule

-- враг стоит на земле: взрыв ломает землю под ним. В воздухе ломать нечего
function Server.settle(at, normal, kind, r)
	local floor = kind == "enemy" and workspace:Raycast(at, Vector3.new(0, -7, 0), r)
	if floor and floor.Normal.Y > 0.6 then
		return floor.Position, floor.Normal
	end
	return at, normal
end
function Server.explode(p, at, normal, kind)
	if p.HasExploded then
		return
	end
	p.HasExploded = true
	Server.flying[p.id] = nil
	at, normal = Server.settle(at, normal, kind, rule())
	for _, e in Server.targets() do -- один проход: каждая цель получает урон ровно один раз
		if not e.player or e.player ~= p.owner then
			local d = (e.part.CFrame.Position - at).Magnitude
			if d <= Config.ExplosionRadius then
				Server.hurt(e, math.round(Config.Damage * (1 - (1 - Config.EdgeDamage) * d / Config.ExplosionRadius)), p.owner)
			end
		end
	end
	remote:FireAllClients("boom", p.id, at, normal, kind)
end

local function sane(v)
	return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z and v.Magnitude < 1e5
end
local function body(player)
	local c = player.Character
	local root, human = c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
	if root and human and human.Health > 0 then
		return root, human
	end
	return nil
end
function Server.start(player, nonce)
	local now = workspace:GetServerTimeNow()
	if type(nonce) ~= "number" or nonce ~= nonce or nonce % 1 ~= 0 or nonce <= (last[player] or 0) or nonce > 1e9 then
		return
	end
	local root, human = body(player)
	if not root or (ready[player] or 0) > now + 0.05 then
		return
	end
	if not Config.CanCastInAir and human.FloorMaterial == Enum.Material.Air then
		return
	end
	last[player], ready[player] = nonce, now + Config.Cooldown
	local id = player.UserId .. ":" .. nonce
	Server.casts[player] = { id = id, t0 = now }
	remote:FireAllClients("start", player, id, now)
end
function Server.release(player, nonce, origin, dir, when)
	local now = workspace:GetServerTimeNow()
	local cast = Server.casts[player]
	if not cast or type(nonce) ~= "number" or cast.id ~= player.UserId .. ":" .. nonce then
		return
	end
	local since = now - cast.t0
	if since < Config.Release - 0.15 then
		return -- раньше, чем меч дошёл: не верим
	end
	Server.casts[player] = nil
	local root = body(player)
	if not root or since > Config.Release + 0.8 or not sane(dir) or dir.Magnitude < 1e-3 or type(when) ~= "number" or when ~= when then
		return
	end
	dir = dir.Unit
	if not Config.AllowVerticalAim then
		dir = Projectile.facing(dir, root.CFrame.LookVector)
	end
	local home = root.CFrame.Position
	if not sane(origin) or (origin - home).Magnitude > Config.Reach or workspace:Raycast(home, origin - home, rule()) then
		origin = home
	end
	local p = Projectile.new(cast.id, player, origin, dir, Projectile.facing(dir, root.CFrame.LookVector), math.clamp(when, now - Config.LagAllowance, now))
	Server.flying[p.id] = p
	remote:FireAllClients("fire", player, p.id, origin, dir, p.face, p.t0)
	return p
end
function Server.step(now)
	for player, c in Server.casts do
		if now - c.t0 > Config.Release + 1 then
			Server.casts[player] = nil
		end
	end
	if not next(Server.flying) then
		return
	end
	local r = rule()
	for _, p in table.clone(Server.flying) do
		local at, normal, kind = Projectile.sweep(p, now, r, Server.within)
		if at then
			Server.explode(p, at, normal, kind)
		end
	end
end
function Server.run(event)
	remote = event
	remote.OnServerEvent:Connect(function(player, op, ...)
		if op == "start" then
			Server.start(player, ...)
		elseif op == "release" then
			Server.release(player, ...)
		end
	end)
	Run.Heartbeat:Connect(function()
		Server.step(workspace:GetServerTimeNow())
	end)
	Players.PlayerRemoving:Connect(function(player) -- разрез игрока долетит и без него
		ready[player], last[player], Server.casts[player] = nil, nil, nil
	end)
end
return Server
