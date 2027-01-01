-- КАМЕРА. Управление всегда у игрока: только обзор, короткая отдача и тряска. За снарядом камера не летит.
-- Сила взрыва зависит от расстояния: вблизи сильный толчок, издалека слабая дрожь. Всё затухает по времени, а не по кадрам.
local Config = require(script.Parent.AzureSlashConfig)
local Camera = { shocks = {} }
local function smooth(a, c, x)
	local k = math.clamp((x - a) / (c - a), 0, 1)
	return k * k * (3 - 2 * k)
end
function Camera.power(distance)
	return distance > 420 and 0 or 1.35 * math.exp(-distance / 52) + 0.07 * (1 - distance / 420)
end
function Camera.boom(at, eye, now)
	local p = Camera.power((at - eye).Magnitude)
	table.insert(Camera.shocks, { t = now, p = p })
	return p
end
-- cast: секунда своего удара или nil. Возвращает сдвиг камеры и добавку к обзору
function Camera.step(now, t, pitch)
	local x, y, roll, fov = 0, 0, 0, 0
	if t then
		fov = 5 * smooth(0, 0.4, t) * (1 - smooth(0.47, 0.56, t))
		local u = t - Config.Release
		if u > 0 then -- отдача против выстрела
			local e = math.exp(-u * 13) * math.min(1, u * 60)
			fov += 7 * e
			y -= 0.30 * e * (pitch < -0.6 and -1 or 1)
			roll += 0.012 * e
		end
	end
	for i = #Camera.shocks, 1, -1 do
		local s = Camera.shocks[i]
		local u = now - s.t
		if u > 1.6 then
			table.remove(Camera.shocks, i)
		elseif u > 0 then
			local e = s.p * math.exp(-u * 4.6) * math.min(1, u * 70)
			y -= e * math.cos(u * 23) * 0.9
			x += e * math.sin(u * 31) * 0.45
			roll += e * math.sin(u * 19) * 0.03
			fov += 6 * e * math.exp(-u * 6)
		end
	end
	if Config.ReduceShake then
		x, y, roll, fov = x * 0.12, y * 0.12, 0, fov * 0.4
	end
	return CFrame.new(x, y, 0) * CFrame.Angles(0, 0, roll), fov
end
return Camera
