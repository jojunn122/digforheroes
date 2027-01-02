--!native
-- ЗАПИСАННЫЕ УДАРЫ TOLM из Blender, 120 кадров в секунду. Azure Slash: данные AzureClipData, ключи azure/blender/moves.py.
-- Celestial Annihilation: данные CelestialClipData (SunGround, SunAir), ключи celestial/blender/moves.py. Новый набор добавь через Clip.add.
-- Танец с пометкой clip = { name, pitch } играет запись поверх обычной позы (Crew.crewStep зовёт apply). Суставы те же, что у Rig, поэтому годится любому герою с мечом.
-- Корпус и рука с мечом доворачивают к цели: pitch это наклон вверх (+) или вниз (-).
local Data = require(script.Parent.AzureClipData)
local Clip = { Release = 0.8 }
local CF, ANG = CFrame.new, CFrame.Angles
local r16 = buffer.readi16
local nb, index = #Data.joints, {}
local raws, sets = {}, {} -- имя записи -> буфер, имя записи -> { frames, rate, release, length, text }
for _, name in { "Ground", "Air" } do
	sets[name] = { frames = Data[name].frames, rate = 120, release = 0.8, length = 1.72, text = Data[name].text, lean = { 0.08, 0.62, 1.05, 1.6 } }
end
-- чужой набор записей. lean: когда тело доворачивает к цели и когда отпускает
function Clip.add(list, lean)
	for name, one in list do
		one.lean = lean
		sets[name] = one
	end
end
Clip.add(require(script.Parent.SeismicClipData), { 0.46, 0.58, 0.72, 1.05 }) -- QuakeGround, QuakeAir: Seismic Devastation, ключи seismic/blender/moves.py
Clip.add(require(script.Parent.SplitterClipData), { 3, 4, 5, 6 }) -- SplitGround, SplitAir: World Splitter, ключи splitter/blender/moves.py. handR здесь само бисенто, к цели тело не доворачивает
Clip.add(require(script.Parent.CelestialClipData), { 1.08, 1.24, 1.5, 1.9 })
function Clip.air(name) -- запись для удара в прыжке
	return name:sub(-3) == "Air"
end
function Clip.info(name)
	return sets[name]
end
for j, name in Data.joints do
	index[name] = j
end
local LOWER = { pelvis = true, legL = true, shinL = true, footL = true, legR = true, shinR = true, footR = true }
local ARM = { armR = true, foreR = true, fistR = true, handR = true }
local function smooth(a, c, x)
	local k = math.clamp((x - a) / (c - a), 0, 1)
	return k * k * (3 - 2 * k)
end
Clip.smooth = smooth

-- base64 -> буфер: один раз, при первом ударе или когда герой надет (ready)
function Clip.ready(only)
	local CODE = nil
	for name, set in sets do
	if raws[name] or only and name ~= only then
		continue
	end
	if not CODE then
	CODE = {}
	for i = 1, 64 do
		CODE[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i)] = i - 1
	end
	end
		local src = buffer.fromstring(set.text)
		local n = buffer.len(src)
		local out, at = buffer.create(n // 4 * 3 + 4), 0
		for i = 0, n - 4, 4 do
			local w = CODE[buffer.readu8(src, i)] * 262144 + CODE[buffer.readu8(src, i + 1)] * 4096 + (CODE[buffer.readu8(src, i + 2)] or 0) * 64 + (CODE[buffer.readu8(src, i + 3)] or 0)
			buffer.writeu8(out, at, w // 65536)
			buffer.writeu8(out, at + 1, w // 256 % 256)
			buffer.writeu8(out, at + 2, w % 256)
			at += 3
		end
		raws[name] = out
	end
end

-- сустав в секунду t: место от точки между ступнями и поворот, в размере обычного героя
local function bone(name, t, joint)
	local raw, set = raws[name], sets[name]
	local f = math.clamp(t * set.rate, 0, set.frames - 1.001)
	local i = math.floor(f)
	local u = f - i
	local v = 1 - u
	local a = (i * nb + index[joint] - 1) * 14
	local c = a + nb * 14
	local w0, x0, y0, z0 = r16(raw, a), r16(raw, a + 2), r16(raw, a + 4), r16(raw, a + 6)
	local w1, x1, y1, z1 = r16(raw, c), r16(raw, c + 2), r16(raw, c + 4), r16(raw, c + 6)
	if w0 * w1 + x0 * x1 + y0 * y1 + z0 * z1 < 0 then
		w1, x1, y1, z1 = -w1, -x1, -y1, -z1
	end
	local w, x, y, z = w0 * v + w1 * u, x0 * v + x1 * u, y0 * v + y1 * u, z0 * v + z1 * u
	local k, s = 1 / math.sqrt(w * w + x * x + y * y + z * z), 16 / 32767
	return CF((r16(raw, a + 8) * v + r16(raw, c + 8) * u) * s, (r16(raw, a + 10) * v + r16(raw, c + 10) * u) * s, (r16(raw, a + 12) * v + r16(raw, c + 12) * u) * s, x * k, y * k, z * k, w * k)
end
local function around(pivot, turn, cf)
	return CF(pivot) * turn * CF(-pivot) * cf
end
-- сколько наклона к цели берут всё тело, корпус и рука. На земле ноги стоят, в воздухе разворачивается весь герой
local function lean(c, t)
	local l = sets[c.name].lean
	local k = smooth(l[1], l[2], t) * (1 - smooth(l[3], l[4], t)) * c.pitch
	if Clip.air(c.name) then
		return 0.38 * k, 0.30 * k, 0.32 * k
	end
	return 0, 0.52 * k, 0.48 * k
end
-- сустав с наклоном к цели. hip: где сейчас таз (ноги могут бежать), hipS: где он в записи
local function posed(c, t, joint, hip, hipS, legs)
	local whole, chest, arm = lean(c, t)
	local hit = bone(c.name, t, joint)
	if not LOWER[joint] then
		local follow = hip * hipS:Inverse()
		hit = follow * hit
		if ARM[joint] and arm ~= 0 then
			hit = around((follow * bone(c.name, t, "armR")).Position, ANG(arm, 0, 0), hit)
		end
		hit = around(hip.Position, ANG(chest, 0, 0), hit)
	end
	return around(hip.Position, ANG(whole * (1 - (legs or 0)), 0, 0), hit)
end
-- кисть с мечом в секунду t, от ступней: по ней рисуют след взмаха и заряд
function Clip.hand(c, t)
	if not raws[c.name] then
		Clip.ready(c.name)
	end
	local hip = bone(c.name, t, "pelvis")
	return posed(c, t, "handR", hip, hip)
end

local LIST = { "torso", "head", "armL", "foreL", "fistL", "armR", "foreR", "fistR", "legL", "shinL", "footL", "legR", "shinR", "footR" }
-- поверх готовой позы: J суставы в мире, feet где ступни и куда лицо, s размер. w: доля записи, legs: сколько ног отдано бегу
function Clip.apply(c, J, feet, s, w, legs)
	if not raws[c.name] then
		Clip.ready(c.name)
	end
	local t = c.t
	local function out(cf) -- из записи в мир
		return feet * (CF(cf.Position * s) * cf.Rotation)
	end
	local back = feet:Inverse()
	local now = back * J.pelvis
	now = CF(now.Position / s) * now.Rotation
	local hipS = bone(c.name, t, "pelvis")
	local hip = hipS:Lerp(now, legs)
	local whole = lean(c, t)
	local pelvis = around(hip.Position, ANG(whole * (1 - legs), 0, 0), hip)
	for _, joint in LIST do
		local k = LOWER[joint] and w * (1 - legs) or w
		if k > 0.001 then
			local want = out(posed(c, t, joint, hip, hipS, legs))
			J[joint] = k > 0.999 and want or J[joint]:Lerp(want, k)
		end
	end
	J.pelvis = J.pelvis:Lerp(out(pelvis), w)
	J.root = J.root:Lerp(J.pelvis * CF(0, -2.95 * s, 0), w * (1 - legs))
	c.palm = out(posed(c, t, "handR", hip, hipS, legs)) -- кисть с мечом: поворот отсюда, а место берёт Crew (у скина своя ладонь)
	c.w = w
end
return Clip
