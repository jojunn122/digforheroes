--!native
-- ГДЕ СЕЙЧАС ГЕРОЙ И ГДЕ БЫЛ. Огонь тянется за движением, поэтому нужны места суставов и меча за последнюю секунду.
-- Каждый кадр катсцены record кладёт их в память, bone, point, sword и camera достают любое время между кадрами. Всё в размерах сцены (Kit.K).
local Kit = require(script.Parent.Kit)
local Hero = { index = setmetatable({}, { __index = function(_, name) return name end }) }
local JOINTS = { "head", "torso", "armL", "armR", "foreL", "foreR" }
local face -- силы и лицо по кадрам: злость, оскал, рот, глаза, пробуждение, огонь меча
local log = {}

function Hero.load(show)
	face = show.face
end
function Hero.reset()
	table.clear(log)
end
local function inner(cf)
	return CFrame.new((cf.Position - Kit.floor) / Kit.K) * cf.Rotation
end
function Hero.record(t, frames, camera)
	local e = { t = t, camera = inner(camera) }
	for _, name in JOINTS do
		e[name] = inner(frames[name] or frames.torso)
	end
	-- у Korrag клинок идёт по -Z кисти, у эффектов по +Z
	e.sword = inner(frames.handR) * CFrame.Angles(0, math.pi, 0)
	table.insert(log, e)
	while log[3] and t - log[2].t > 1.2 do
		table.remove(log, 1)
	end
end
local function at(t, name)
	local n = #log
	if t >= log[n].t then
		return log[n][name]
	end
	for i = n - 1, 1, -1 do
		local a, b1 = log[i], log[i + 1]
		if t >= a.t then
			return a[name]:Lerp(b1[name], (t - a.t) / math.max(1e-4, b1.t - a.t))
		end
	end
	return log[1][name]
end
Hero.bone = at
function Hero.point(t, name, place)
	return at(t, name) * place
end
function Hero.sword(t)
	return at(t, "sword")
end
function Hero.camera(t)
	return at(t, "camera")
end
function Hero.face(t, k)
	local f = math.clamp(t * 60, 0, #face - 1.001)
	local i = math.floor(f)
	return face[i + 1][k] * (1 - (f - i)) + face[i + 2][k] * (f - i)
end
return Hero
