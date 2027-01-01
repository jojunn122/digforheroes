--!native
-- СНАРЯД. Чистая математика полёта, общая для сервера и клиента: место считается от мига выпуска, а не от кадров.
local Config = require(script.Parent.AzureSlashConfig)
local Projectile = {}

-- Куда герой стоит лицом для направления dir. Строго вверх и вниз своего «вперёд» нет, берём прежнее лицо
function Projectile.facing(dir, last)
	local flat = Vector3.new(dir.X, 0, dir.Z)
	if flat.Magnitude > 0.02 then
		return flat.Unit
	end
	flat = Vector3.new(last.X, 0, last.Z)
	return flat.Magnitude > 1e-3 and flat.Unit or Vector3.new(0, 0, -1)
end
-- Устойчивые оси разреза. «Вправо» всегда лежит в горизонтали и берётся от лица героя, поэтому при взгляде вдоль Y ничего не переворачивается
function Projectile.basis(at, dir, face)
	local right = face:Cross(Vector3.yAxis).Unit
	local up = right:Cross(dir).Unit
	return CFrame.fromMatrix(at, right, up, -dir)
end
function Projectile.new(id, owner, origin, dir, face, t0)
	return { id = id, owner = owner, origin = origin, dir = dir, face = face, t0 = t0, basis = Projectile.basis(Vector3.zero, dir, face), done = 0, HasExploded = false }
end
-- сколько стадов от груди пройдено к моменту now
function Projectile.travel(p, now)
	return math.clamp(Config.StartOffset + (now - p.t0) * Config.ProjectileSpeed, 0, Config.StartOffset + Config.MaxDistance)
end
function Projectile.at(p, now)
	return p.origin + p.dir * Projectile.travel(p, now)
end
-- Проверяет весь участок от прошлого раза до now: при любом FPS сквозь тонкую стену не проскочит.
-- Возвращает место, нормаль, вид ("surface" "enemy" "range") или nil. enemies: функция, которая ищет врагов в коробке
function Projectile.sweep(p, now, rule, enemies)
	local last = Config.StartOffset + Config.MaxDistance
	local goal = Projectile.travel(p, now)
	if goal <= p.done then
		return nil
	end
	local from, long = p.origin + p.dir * p.done, goal - p.done
	local best, normal, kind = nil, nil, nil
	local function wall(hit, back)
		if hit then
			local d = (hit.Position - from):Dot(p.dir) + (back or 0)
			if not best or d < best then
				best, normal, kind = math.clamp(d, 0, long), hit.Normal, "surface"
			end
		end
	end
	wall(workspace:Raycast(from, p.dir * long, rule))
	if p.done >= Config.StartOffset then -- толстая середина: края проёмов и тонкие столбы
		wall(workspace:Spherecast(from, Config.CoreRadius, p.dir * long, rule))
	end
	for _, side in { -0.62, 0.62 } do -- верх и низ лезвия: бьются о стены, но не цепляют пол и потолок, вдоль которых летят
		local hit = workspace:Raycast(from + p.basis.UpVector * (side * Config.ProjectileHeight / 2), p.dir * long, rule)
		if hit and p.done >= Config.StartOffset and hit.Normal:Dot(p.dir) < -0.6 then
			wall(hit)
		end
	end
	if enemies then
		local reach = best or long
		local box = CFrame.fromMatrix(from + p.dir * (reach / 2), p.basis.RightVector, p.basis.UpVector, -p.dir)
		local near = enemies(box, Vector3.new(Config.ProjectileThickness + 1.5, Config.ProjectileHeight, reach + Config.ProjectileWidth), p)
		if near then
			local d = math.clamp((near - from):Dot(p.dir), 0, reach)
			if not best or d < best then
				best, normal, kind = d, nil, "enemy"
			end
		end
	end
	if best then
		return from + p.dir * best, normal, kind
	end
	p.done = goal
	if goal >= last - 1e-3 then
		return p.origin + p.dir * last, nil, "range"
	end
	return nil
end
return Projectile
