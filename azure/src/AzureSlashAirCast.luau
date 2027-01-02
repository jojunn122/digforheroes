-- В ВОЗДУХЕ. Когда удар воздушный и как тело поворачивается к цели. Физику прыжка не трогает: герой падает сам, вниз летит только разрез.
local AirCast = {}
local function smooth(a, c, x)
	local k = math.clamp((x - a) / (c - a), 0, 1)
	return k * k * (3 - 2 * k)
end
function AirCast.airborne(human)
	return human.FloorMaterial == Enum.Material.Air
end
function AirCast.clip(air)
	return air and "Air" or "Ground"
end
-- Сколько наклона к цели берут всё тело, корпус и рука с мечом. На земле ноги стоят, в воздухе разворачивается весь герой
function AirCast.split(air)
	if air then
		return 0.38, 0.30, 0.32
	end
	return 0, 0.52, 0.48
end
-- когда тело смотрит в цель: к выпуску полностью, потом отпускает
function AirCast.lean(t)
	return smooth(0.05, 0.42, t) * (1 - smooth(0.7, 1.05, t))
end
-- отдача после выпуска, только вид: стадов назад вдоль выстрела
function AirCast.recoil(t, release, air)
	local u = t - release
	return u > 0 and (air and 0.75 or 0.22) * math.exp(-u * 7) * math.min(1, u * 40) or 0
end
return AirCast
