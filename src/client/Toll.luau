-- МЕЧ TOLM. Общая мысль всех четырёх ударов: клинок уже прошёл, а мир понимает это на миг позже, и след вспыхивает
-- toll: Azure Slash, лазурный летящий разрез (папка Azure). breath: проскочил, за ним висит тонкая черта, потом она раскрывается и всё вдоль неё рассечено.
-- answer: вокруг втыкаются клинки, он ждёт и рубит кругом мечом во весь радиус. celest: Celestial Annihilation, шар золотой энергии (папка Celestial).
-- ВСЁ ОТ МЕЧА (владелец, 2026-12-31: «нормальная скилл-атака, а не воздухан»): разрезы, гигантский клинок и раскол земли. Вихрей нет.
-- ОДНО ДВИЖЕНИЕ (он же: «одним цельным кадром»): клинок из света (wield) горит на мече от замаха до конца удара, следующая часть начинается раньше, чем погасла прошлая.
-- Стоп-кадров и рисованных кадров тушью у Tolm нет: они рвали движение.
-- Только красный, голубой редкой искрой, огня нет (владелец, 2026-12-31). Шипов, чёрных разрезов в небе и пыли комками тоже нет: забраковал 2026-12-30.
-- Время берём из SkillShapes (Toll*, HushT, Answer*), позы в Dances. Формы: FxTollMesh (saber, sabercore, tollcut), взмахи, купол, вихрь и песок в Scarlet.luau.
-- Молнии, сеть трещин, плиты пола и искра общие для всех четырёх: Dusk.luau.
return function(Fx, part, lib)
	local Toll = {}
	local kit, Forms, Light, Cine, Drop = Fx.kit, Fx.Forms, Fx.Light, Fx.Cine, Fx.Drop
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local Swell = Fx.Swell
	local Dusk = require(script.Parent.Dusk)(Fx, lib, Swell) -- молнии, сеть трещин, плиты, искра
	local Scar = require(script.Parent.Scarlet)(Fx, lib, Swell, Dusk) -- взмахи, купол, вихрь, ударная волна, пыль
	local ground, flatDir, alive, lie = lib.ground, lib.flatDir, lib.alive, lib.lie
	local hold, when, ss, over = Swell.hold, Swell.when, Forms.ss, Forms.over
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local CREAM, RED, DEEP, ICE = Scar.CREAM, Scar.RED, Scar.DEEP, Scar.ICE -- ICE: голубой, только редкой искрой
	local SAND, NIGHT = hex("E3C48C"), hex("1E070C")
	local PI, TAU, UP, HIDE = math.pi, math.pi * 2, Vector3.yAxis, CF(0, 1e4, 0)
	local LOW = kit.QUALITY < 1
	local rng = Random.new()
	local casts = {}

	local function few(n)
		return LOW and math.ceil(n * 0.4) or n
	end
	local function round(a)
		return V(math.cos(a), 0, math.sin(a))
	end
	local function look(p, d)
		return CFrame.lookAt(p, p + d, math.abs(d.Y) > 0.95 and Vector3.xAxis or UP)
	end
	-- плоскость кольца поперёк d
	local function across(p, d)
		return look(p, d) * ANG(PI / 2, 0, 0)
	end
	local function eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame.Position or V(0, 1e4, 0)
	end
	-- точка на клинке в руке, far: сколько от кисти
	local function mouth(rig, far)
		local h = rig.frames.handR
		return h and (h * CF(0, 0, -(far or 3) * rig.scale)).Position or rig.frames.root.Position + V(0, 3, 0)
	end
	-- ПРИЗРАЧНЫЙ КЛИНОК: p рукоять, d куда смотрит остриё, y куда смотрит лезвие, l длина. seen 0..1
	local function saber(slim) -- slim: клинок до неба, уже и без гарды: у такого большого она закрыла бы героя
		local a, b = hold("duskblade1", Forms.solid("duskblade1") and CREAM or RED, NEON, 1), hold(slim and "tollcut1" or "sabercore1", CREAM, NEON, 1)
		return { a, b }, function(p, d, y, l, seen, hot)
			local z = -d
			local cf = CFrame.fromMatrix(p, y:Cross(z), y, z)
			local size = V(l * 0.8, l * 0.42 * (slim or 1), l)
			Forms.put(a, cf, V(l * 0.9, l * (slim and 0.36 or 0.52), l))
			Forms.put(b, cf, slim and V(l * 0.35, l * 0.045, l) or size)
			Forms.fade(a, 1 - seen)
			-- раскалился: по клинку разливается белый свет
			Forms.fade(b, 1 - (slim and 0.8 + 0.2 * (hot or 0) or 0.95 * math.clamp(hot or 0, 0, 1) ^ 2) * seen)
		end
	end
	-- искра: алая, каждая четвёртая белая, изредка голубая
	local function tint()
		local q = rng:NextNumber()
		return q < 0.07 and ICE or q < 0.3 and CREAM or RED
	end
	-- крупинки: светятся или из земли
	local function grit(p, v, size, life, lit)
		Forms.fling(lit and "needle" or "cobble" .. rng:NextInteger(1, 3), p, v, lit and V(size * 0.35, size * 0.35, size * 3) or size, lit and tint() or SAND,
			{ mat = lit and NEON or SMOOTH, g = lit and 10 or 60, life = life, cf = lit and v.Magnitude > 0.1 and look(p, v.Unit) or nil, spin = lit and 0.001 or 10, drag = lit and 2 or 0.6 })
	end
	local function boom(p, k, focus)
		Fx.addShake(0.42 * k, p)
		Fx.addGlow(0.26 * k, p)
		kit.light(p + V(0, 2, 0), RED, 30, 6 * k, 0.6)
		if focus then
			Cine.punch(3.4 * k)
		end
	end
	-- по лезвию от рукояти к острию пробегает свет: удар вот-вот сорвётся. at: когда, life: сколько бежит
	local function gleam(rig, at, life)
		local line = Light.line("solid", { bright = 1.8, z = 0.3 })
		Forms.act(life + 0.1, { line }, function(t)
			local h = rig.frames.handR
			if not alive(rig) or not h then
				return true
			end
			local a, b = math.clamp(t / life - 0.3, 0, 1), math.clamp(t / life, 0, 1)
			local k = rig.scale
			if b - a < 0.02 then
				Light.off(line)
			else
				Light.put(line, h * V(0, -0.55 * k, -(0.6 + 3 * a) * k), h * V(0, -0.55 * k, -(0.6 + 3 * b) * k), 0.05 * k, 0.24 * k, CREAM, 0.5, 0)
			end
		end, at)
	end
	-- ЗЕМЛЯ ОТРЫВАЕТСЯ, пока он заносит меч: куски пола всплывают вокруг и дрожат, а вместе с ударом их сдувает. r: как далеко, high: как высоко
	local function heave(c, life, n, r, high, size)
		local color, mat = kit.stuff(c.feet)
		local lens = flatDir(eye() - c.feet)
		local list, info = {}, {}
		for i = 1, few(n) do
			local o = round(i * 2.4 + 0.4)
			local near = ss(0.35, 0.85, o:Dot(lens)) -- между камерой и героем только мелочь у самой земли
			list[i] = hold((i % 3 == 0 and "cobble" or "flag") .. i % 3 + 1, Swell.shade(color), mat)
			info[i] = { o = o, r = r * (0.45 + 0.55 * (i * 0.618 % 1)), y = high * (0.35 + 0.65 * (i * 0.37 % 1)) * (1 - 0.8 * near), z = (size or 1.6) * rng:NextNumber(0.6, 1.25) * (1 - 0.5 * near), at = life * 0.5 * (i / n), w = rng:NextUnitVector() }
		end
		Forms.act(life + 0.55, list, function(t)
			local u = math.max(0, t - life)
			for i, h in ipairs(list) do
				local e = info[i]
				local up = ss(e.at, life * 0.95, t)
				local p = c.feet + e.o * (e.r + 40 * u) + V(0, 0.2 + e.y * up + 0.12 * math.sin(t * 40 + i) * up + 10 * u - 40 * u * u, 0)
				local z = e.z * ss(e.at, e.at + 0.12, t) * (1 - ss(0.3, 0.55, u)) + 0.001
				Forms.put(h, CF(p) * ANG(e.w.X * (0.6 * t + 7 * u), e.w.Y * 6, e.w.Z * (0.8 * t + 6 * u)), V(1.15, 0.55, 1) * z)
			end
		end)
	end
	-- ТОПНУЛ посреди замаха: пол просел, песок сдуло кольцом
	local function stomp(c, at, focus)
		when(at, function()
			if alive(c.rig) then
				Scar.dust(c.feet, 2, 11, 2.4, { life = 0.6 })
				boom(c.feet, 0.5, focus)
			end
		end)
	end
	-- КЛИНОК ИЗ СВЕТА поверх меча: разгорается в замахе, растёт и бьёт вместе с рукой. from: когда, till: когда погас, long(t): длина в ростах
	local function wield(c, from, till, long, wide)
		local rig = c.rig
		local list, set = saber(wide or 0.8)
		Forms.act(till - from, list, function(t)
			local h = rig.frames.handR
			if not alive(rig) or not h then
				return true
			end
			local seen = ss(0, 0.16, t) * (1 - ss(till - from - 0.22, till - from, t))
			local l = long(t + from) * rig.scale * (0.35 + 0.65 * ss(0, 0.3, t))
			set((h * CF(0, 0, 0.12 * l)).Position, h.LookVector, h.UpVector, l, seen * 0.92, 0.6 + 0.4 * math.sin(t * 38))
		end, from)
		Dusk.arcs(math.min(till, from + 0.6) - from, 2, function(i)
			if not alive(rig) then
				return nil
			end
			return mouth(rig, rng:NextNumber(0.6, 1.8)), mouth(rig, rng:NextNumber(2.8, 5)) + rng:NextUnitVector() * (1 + 0.4 * i)
		end, { gap = 0.055, w = 1.2, wait = from })
	end
	-- где герой стоит сейчас: пол под ним мог провалиться, водоворот опускается вместе с ним
	local function under(rig, p)
		return function()
			return rig and alive(rig) and rig.feetAt or p
		end
	end
	-- мир на миг вспыхнул красным и плавно ушёл обратно в ночь. k: насколько темна ночь
	local function flash(k)
		Forms.act(0.34, {}, function(t)
			Cine.night(k, 1, NIGHT:Lerp(hex("E8707C"), ss(0, 0.04, t) * (1 - ss(0.05, 0.32, t)) * 0.8))
		end)
	end
	-- МОЛНИИ в землю вокруг p. n: сколько, r: до какого радиуса. Между камерой и героем их нет. Каждая пятая голубая и тоньше
	local function strike(p, g, n, r, o)
		o = o or {}
		local lens, a0 = flatDir(eye() - g), rng:NextNumber(0, TAU)
		for i = 1, few(n) do
			local d = round(a0 + (i + rng:NextNumber(-0.3, 0.3)) / few(n) * TAU)
			if not o.clear or d:Dot(lens) < 0.35 then
				local cold = i % 5 == 3
				Dusk.bolt(p, ground(g + d * r * rng:NextNumber(0.7, 1) + V(0, 3, 0)), { w = (o.w or 1) * (cold and 0.6 or 1), life = o.life or 0.34, wait = (o.wait or 0) + 0.025 * i, color = cold and ICE or RED })
			end
		end
	end
	-- ГЛЫБА лопнувшей земли: вылезла из пола, накренилась наружу, дрожит и оседает. Толстая и тупая, а не острая плита
	local function boulder(top, out, z, held, color, mat, wait)
		local h = hold("flag" .. rng:NextInteger(1, 3), Swell.shade(color), mat)
		local side, a0, wob = V(-out.Z, 0, out.X), rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6)
		local size, tilt = V(rng:NextNumber(0.85, 1.15), rng:NextNumber(0.75, 1.1), rng:NextNumber(0.9, 1.2)) * z, rng:NextNumber(0.35, 0.7)
		Forms.act(held + 0.7, { h }, function(t)
			local up, fall = over(ss(0, 0.18, t)), ss(held, held + 0.65, t) ^ 2
			local p = top + out * (1.6 * up + 3 * fall) + V(0, z * (0.42 * up - 0.45) - z * 1.1 * fall, 0)
			local a = tilt * up + 0.03 * math.sin(t * 60 + wob) * math.exp(-t * 6) + 0.5 * fall
			Forms.put(h, (eye() - p).Magnitude < z + 7 and HIDE or CF(p) * CFrame.fromAxisAngle(side, -a) * ANG(0, a0, 0), size * (1 - 0.25 * fall))
		end, wait)
	end
	local READY, FIRE = {}, {}

	---------------------------------------------------------------------------
	-- AZURE SLASH: лазурный полумесяц летит в прицел и взрывается. Весь рисунок в папке Azure
	local Azure = require(script.Parent.Azure)(Fx, { S = S, Swell = Swell, Scar = Scar, tide = lib, ground = ground, flatDir = flatDir, alive = alive, lie = lie, heave = heave })
	function READY.toll(c, shapes, wind, _, focus)
		Azure.ready(c, shapes, wind, focus)
	end
	function FIRE.toll(shapes, c, heroId, focus)
		Azure.fire(shapes, c, heroId, focus)
	end
	Toll.warm = Azure.warm -- герой надет: сетки разреза собираются заранее

	---------------------------------------------------------------------------
	-- AFTERGLOW, по ролику владельца (2026-12-31). На мече вспыхнула энергия, герой сжался и копит её у бока. Рванул вперёд с заряженным мечом. Встал, всё погасло на миг,
	-- и один широкий взмах вокруг себя: чёрная окантовка, мир вспыхнул красным, перед ним рвётся белый полумесяц. На земле остаётся чёрный след
	function READY.breath(c, shapes, wind, heroId, focus)
		local rig = c.rig
		-- воздух замирает: кольцо у ног сжимается, песок полосами ползёт к нему
		local base = lie(c.feet, wind + 0.1)
		local ring = Light.hoop("solid", { bright = 1.4 })
		Forms.act(wind, { ring }, function(_, k)
			Light.putHoop(ring, CF(base.p + V(0, 0.3, 0)), 9.5 * (1 - k * k) + 0.6, 0.12 + 0.26 * k, RED, 0.8 - 0.6 * k)
		end)
		for i = 1, few(8) do
			local o = round(i / few(8) * TAU)
			Scar.wisp(c.feet + o * 10 + V(0, 0.5, 0), ANG(0, 0.7, 0) * o * -17, 1.5, wind * 0.75, 0.03 * i)
		end
		heave(c, wind, 11, 10, 4.5, 1.9)
		stomp(c, wind * S.TollStomp.breath, focus)
		local HIT = wind + S.HushT
		wield(c, HIT - 0.05, HIT + 0.4, function(t)
			return 5 + 5 * ss(HIT - 0.05, HIT + 0.03, t)
		end)
		-- сначала энергия горит на вытянутом мече, потом он прячет её у бока и проносит через весь рывок
		local coil = wind * S.TollStomp.breath
		Scar.blaze(function(i)
			if not alive(rig) then
				return nil
			end
			return mouth(rig, 1.4 + 0.8 * i), mouth(rig, 4) - mouth(rig, 1)
		end, 2.2, wind * 0.08, coil + 0.06)
		Scar.blaze(function(i, t)
			if not alive(rig) then
				return nil
			end
			return mouth(rig, 0.2 + 0.55 * i) + round(t * 9 + i * 1.6) * 0.5, mouth(rig, 4) - mouth(rig, 1)
		end, 3.4, coil, HIT - 0.07)
		-- пока копит, от ног по земле бегут кольца
		for i = 0, 2 do
			Scar.shock(c.feet, 1.5, 7 + 2 * i, { life = 0.34, wait = coil + (wind - coil) * 0.3 * i, high = 0.6 })
		end
		Scar.shock(c.feet, 13, 3, { life = wind * 0.6, wait = wind * 0.3, high = 0.8, dir = -1 })
		if focus then
			Cine.night(0.66, wind + S.HushT + 1.5, NIGHT)
			Cine.hold(-9, wind)
		end
	end
	function FIRE.breath(shapes, c, heroId, focus)
		local s = shapes[1]
		local rig, d, R = c and c.rig, s.d, s.r
		local from = s.a
		local run = math.max(0.08, (s.b - s.a).Magnitude / 140)
		local q = S.HushT
		local steep = d.Y < -0.6
		-- рванулся: песок сдуло волной и полосами назад, в воздухе остались его красные силуэты
		local foot = c and c.feet or ground(from)
		Scar.dust(foot, 2.5, 17, 4, { life = 0.8 })
		Scar.shock(foot, 2, 13, { life = 0.5, high = 1 })
		for i = 1, LOW and 1 or 2 do
			when(0.012 + run * 0.4 * i, function()
				if rig and alive(rig) then
					Scar.ghost(rig, q + 0.1 - run * 0.4 * i, d, i / 2)
				end
			end)
		end
		for i = -2, 2 do
			Scar.wisp(foot + V(0, 0.8, 0), ANG(0, i * 0.34, 0) * flatDir(d) * -rng:NextNumber(20, 32) + V(0, 3, 0), 2.4, 0.6)
		end
		-- за рывком тянется алый след заряженного меча и тает раньше удара. Песчинки застыли в воздухе
		local function path()
			if not rig or not alive(rig) then
				return s.b
			end
			local far = (rig.frames.root * V(0, 3 * rig.scale, 0) - from):Dot(d)
			return far > 4 and from + d * far or s.b
		end
		local fr = look(Vector3.zero, d)
		local a0, b0 = from, nil
		local all, grains, info = { Light.line("solid", { bright = 1.6 }), Light.line("glow", { bright = 1.4 }) }, {}, {}
		for i = 1, few(14) do
			grains[i] = hold("cobble" .. i % 3 + 1, i % 4 == 0 and RED or SAND, i % 4 == 0 and NEON or SMOOTH)
			info[i] = { u = (i + rng:NextNumber(-0.4, 0.4)) / few(14), o = fr * V(rng:NextNumber(-1, 1) * R * 0.75, rng:NextNumber(-0.7, 0.9) * R * 0.7, 0), z = rng:NextNumber(0.2, 0.5), w = rng:NextUnitVector() }
			table.insert(all, grains[i])
		end
		Forms.act(q + 0.55, all, function(t)
			b0 = t < q and path() or b0 or path()
			local len = (b0 - a0).Magnitude
			local gone = ss(run, q * 0.95, t)
			local near = a0:Lerp(b0, math.max(gone * 0.9, math.clamp(1 - ((eye() - b0).Magnitude - 9) / math.max(1, len), 0, 0.7)))
			Light.put(all[1], near, b0, 0.05, 0.8 * (1 - gone), CREAM, 0.6, 0.05 + 0.95 * gone)
			Light.put(all[2], near, b0, 1, 5 * (1 - 0.6 * gone), RED, 0.9, 0.3 + 0.7 * gone)
			for i, h in ipairs(grains) do
				local e = info[i]
				local seen = ss(e.u * run, e.u * run + 0.05, t)
				local u = math.max(0, t - q - (1 - e.u) * 0.08)
				local out = e.o.Magnitude > 0.05 and e.o.Unit or UP
				local p = a0 + d * len * e.u + e.o + out * 30 * u * math.exp(-u * 2) + V(0, u > 0 and 6 * u - 34 * u * u or 0, 0)
				local z = e.z * seen * (1 - ss(0.3, 0.52, u)) + 0.001
				Forms.put(h, CF(p) * ANG(e.w.X * 6 + u * 9, e.w.Y * 6, u * 7), Vector3.one * z)
			end
		end)
		boom(from, 0.5, focus)
		-- ВЗМАХ
		when(q, function()
			local b = path()
			local len = (b - a0).Magnitude
			local B = shapes[#shapes].r
			local g = ground(b + V(0, 1, 0))
			local f = steep and c and c.dir or flatDir(d)
			local side = V(-f.Z, 0, f.X)
			local foot = under(rig, g)
			local k = rig and rig.scale or 1
			-- мир на миг красный, потом цвет плавно уходит в ночь
			if focus then
				Cine.hold(10, 0.8)
				flash(0.66)
			end
			Scar.sweep(function()
				return foot() + V(0, 2.7 * k, 0)
			end, f, B * 0.98, 0.62, { tilt = 0.12 })
			-- перед ним рвётся полумесяц. Бьёт под себя: кольцом вокруг
			Scar.rend(foot, f, B * (steep and 0.6 or 0.86), steep and TAU * 0.94 or 2.5, steep and 4 or 11, 0.82, { wait = 0.07, band = not steep })
			Scar.soot(foot, f, B * 0.8, 1.9)
			-- тот же взмах догоняет дорогу рывка: земля вдоль неё раскрывается и выворачивает глыбы
			if not steep then
				Scar.wall(g - f * 4, ground(a0 + V(0, 1, 0)), R * 0.9, 0.7, { wide = 2, run = 0.12, wait = 0.05 })
				for i = 1, LOW and 3 or 6 do
					local spot = ground(a0 + d * len * (i - 0.3) / (LOW and 3 or 6))
					local color, mat = kit.stuff(spot)
					for _, sgn in { -1, 1 } do
						boulder(spot + side * sgn * R * rng:NextNumber(0.8, 1), side * sgn, rng:NextNumber(3.4, 5.4), 0.5, color, mat, 0.1 - 0.012 * i)
					end
				end
			end
			when(0.07, function()
				local turn = rng:NextNumber(0, 6)
				Scar.ember(foot, B * 1.05, 1.5, turn)
				Scar.dust(g, 5, B * 1.7, 5.5, { life = 1, tilt = 0.18 })
				Scar.shock(g, 5, B * 1.35, { life = 0.6 })
				strike(g + f * B * 0.7 + V(0, 3, 0), g + f * B * 0.4, 5, B * 0.9, { w = 1, life = 0.36, clear = true })
				Dusk.tiles(g, B * 1.1, { turn = turn, lift = steep and 4 or 9, hang = 0.28, out = 5, hero = rig and alive(rig) and g or nil })
				local color, mat = kit.stuff(g)
				Swell.rocks(g + V(0, 0.4, 0) + f * 5, color, mat, { n = few(20), r = 5, speed = 52, size = 2.9, slab = 0.35, open = true })
				-- белые искры разлетаются далеко вперёд и ещё светятся, когда всё погасло
				for i = 1, few(18) do
					local o = (f * rng:NextNumber(0.5, 1.2) + side * rng:NextNumber(-1, 1) + UP * rng:NextNumber(0.1, 0.6)).Unit
					grit(foot() + f * B * 0.7 + V(0, 2.5, 0), o * rng:NextNumber(18, 58), rng:NextNumber(0.35, 0.7), rng:NextNumber(0.5, 1), true)
				end
				boom(g + f * B * 0.6, 1.9, focus)
			end)
			Fx.heroSound(heroId, "h2", b)
			boom(b, 0.9, focus)
		end)
	end

	---------------------------------------------------------------------------
	-- STILL BLADE
	function READY.answer(c, shapes, wind, heroId, focus)
		local rig, k = c.rig, math.clamp(c.rig.scale, 1, 2.2)
		local base = lie(c.feet, wind + 3)
		c.base = base
		local r0, l0 = 6.6 * k, 13 * k
		local over_ = wind + S.AnswerAt
		local R = shapes[1].r
		heave(c, over_, 12, 12, 5, 1.8)
		stomp(c, wind * S.TollStomp.answer, focus)
		-- клинки падают с неба и втыкаются вокруг него. В ответе ложатся плашмя и уходят наружу одним оборотом
		local M = LOW and 5 or 8
		local all, sets = {}, {}
		for i = 1, M do
			local list, set = saber()
			sets[i] = set
			table.insert(all, list[1])
			table.insert(all, list[2])
		end
		c.ring = 0 -- дрожь клинков от удара по ним
		local tops = {} -- верх каждого клинка: между ними скачут разряды
		-- из-под ног к клинкам ползёт горящая сеть: чем ближе ответ, тем она горячее. Пол потом разлетится ровно по ней
		c.turn = rng:NextNumber(0, 6)
		-- меч горит всю стойку, а в ответе вырастает во весь радиус: этим клинком он и рубит кругом
		wield(c, wind * 0.4, over_ + 0.5, function(t)
			return 5.5 + (R * 1.02 / rig.scale - 5.5) * ss(over_ - 0.14, over_ + 0.03, t)
		end, 0.55)
		Dusk.web(c.feet, R * 0.95, { red = true, life = over_ - wind * 0.5, run = S.AnswerAt * 0.8, turn = c.turn, wait = wind * 0.5, base = base, hot = function(t)
			return math.max(c.ring, 0.25 + 0.75 * ss(0.1, over_ - wind * 0.5, t))
		end })
		Dusk.arcs(over_, 4, function(_, t)
			if not alive(rig) or t < wind then
				return nil
			end
			local i = rng:NextInteger(1, M)
			return tops[i], tops[i % M + 1]
		end, { gap = 0.1, w = 1.2 })
		Forms.act(over_ + 0.42, all, function(t, _, dt)
			if t < over_ and not alive(rig) then
				return true
			end
			c.ring = math.max(0, c.ring - dt * 3)
			local out = math.max(0, t - over_)
			local q = 1 - (1 - math.min(1, out / 0.42)) ^ 3
			local flat = ss(0, 0.07, out)
			local tense = ss(over_ - 0.3, over_, t)
			local l = l0 * (1 + 0.55 * q)
			for i = 1, M do
				local from = wind * 0.1 + wind * 0.45 * (i - 1) / M
				local fall = 1 - ss(from, from + wind * 0.45, t)
				local a = i / M * TAU + 0.35 * t + 2.6 * q
				local o = round(a)
				local side = V(-o.Z, 0, o.X)
				local lean = o * (0.16 - 0.1 * tense) + side * (0.05 * tense + 0.12 * c.ring) * math.sin(t * 90 + i)
				local down = (-UP + lean):Lerp(o * 0.8 + side * 0.6, flat).Unit
				local y = (side - down * side:Dot(down)).Unit
				local grip = base.p + o * (r0 + (R * 1.05 - r0) * q) + V(0, (l * 0.86 + fall * fall * 16 * k) * (1 - flat) + 3 * flat, 0)
				local face = o:Dot(flatDir(eye() - base.p))
				local near = (eye() - grip).Magnitude < 7 and 0 or 1 - (1 - flat) * ss(0.72, 0.93, face) - flat * ss(0.15, 0.6, face) -- у самой камеры и прямо перед героем клинок гаснет: его видно
				tops[i] = grip - down * 0.6
				sets[i](grip, down, y, l, (1 - fall) * (1 - q ^ 2) * near, math.max(tense * 0.6, c.ring) * (1 - flat))
			end
		end)
		when(wind, function()
			if not alive(rig) then
				return
			end
			Fx.heroSound(heroId, "g3", base.p)
			Scar.shock(base.p, r0 * 0.4, r0 * 1.7, { life = 0.5, high = 0.8 })
			-- вбил меч: пол просел, песок сдуло волной
			Scar.dust(base.p, 2.5, r0 * 2.3, 3.6, { life = 0.85, tilt = 0.12 })
			boom(base.p, 0.8, focus)
			-- одна золотая точка перед ним и дрожащий круг вокруг неё: он ждёт удара
			local dot, halo = Light.board("star", { bright = 1.6 }), Light.hoop("solid", { bright = 1.5 })
			Forms.act(S.AnswerAt, { dot, halo }, function(t, q)
				if not alive(rig) then
					return true
				end
				local seen = ss(0, 0.08, t) * (1 - ss(0.9, 1, q))
				local p = base.p + c.dir * r0 * 0.86 + V(0, 3.5 * k, 0)
				local beat = math.abs(math.sin(t * 9))
				Light.show(dot, p, (1.3 + 0.5 * beat) * k * seen + 0.01, RED, 1 - seen)
				Light.putHoop(halo, across(p, c.dir), (0.8 + 1.1 * ((t * 2.4) % 1)) * k + 0.05 * math.sin(t * 85), 0.1 * seen + 0.01, RED, 1 - seen * (1 - (t * 2.4) % 1))
			end)
		end)
		-- тишина: пыль вокруг повисла, тонкое кольцо дрожит на полу
		local n = few(12)
		local dust, info = {}, {}
		for i = 1, n do
			dust[i] = hold("cobble" .. i % 3 + 1, i % 5 == 0 and RED or SAND, i % 5 == 0 and NEON or SMOOTH)
			info[i] = { d = round(i * 2.4), r = r0 * rng:NextNumber(1.15, 2.1), y = rng:NextNumber(0.6, 6.5), z = rng:NextNumber(0.14, 0.4), a = i }
		end
		local ring = Light.hoop("solid", { bright = 1.4 })
		table.insert(dust, ring)
		Forms.act(over_ + 0.5 - wind * 0.6, dust, function(t)
			t += wind * 0.6
			if not alive(rig) then
				return true
			end
			local out = math.max(0, t - over_)
			local rise = ss(wind * 0.6, wind + 0.15, t)
			for i = 1, n do
				local e = info[i]
				local p = base.p + e.d * (e.r + 46 * out) + V(0, e.y * rise + 5 * out, 0)
				local z = e.z * rise * (1 - ss(0.2, 0.45, out)) + 0.001
				if (eye() - p).Magnitude < 5 then
					z = 0.001
				end
				Forms.put(dust[i], CF(p) * ANG(e.a, e.a * 2 + out * 9, out * 6), Vector3.one * z)
			end
			local tense = ss(wind, over_, t)
			if out > 0 then
				Light.off(ring)
			else
				Light.putHoop(ring, CF(base.p + V(0, 0.3, 0)), r0 * (1.75 - 0.6 * tense) + 0.1 * math.sin(t * 80) * tense, 0.06 + 0.12 * tense, RED, 0.7 - 0.55 * tense)
			end
		end, wind * 0.6)
		if focus then
			Cine.night(0.66, over_ + 1.6, NIGHT)
			Cine.hold(-9, over_ - 0.02)
		end
	end
	function FIRE.answer(shapes, c, heroId, focus)
		local s, wave = shapes[1], shapes[2]
		local q = S.AnswerAt
		when(q, function()
			local g = c and c.base and c.base.p or ground(s.a)
			local color, mat = kit.stuff(g)
			local loud = c and c.answered -- его ударили: ответ громче, вторая стена огня и столбы за спиной
			local base = lie(g, 1.4)
			local lens = flatDir(eye() - g)
			-- КРУГОВОЙ УДАР: волна мазками по земле, следом вторая навстречу. Выше пояса взмахов между камерой и героем нет, поэтому он виден
			Scar.shock(g, 4, s.r * 1.08, { life = 0.62, high = 1.6 })
			Scar.shock(g, 2, wave.r, { life = 0.7, wait = S.AnswerLag, high = 2, dir = -1 })
			Scar.dust(g, s.r * 0.5, wave.r * 1.15, 6, { life = 1.05, tilt = 0.2 })
			local root = under(c and c.rig, g)
			-- за клинком по кругу идёт его след: два полумесяца почти плашмя, второй ниже и чуть позже
			for i = 1, 2 do
				local tip = CFrame.fromAxisAngle(V(lens.Z, 0, -lens.X), 0.16) -- край у камеры ниже: лицо открыто
				Scar.slash(function()
					return CF(root() + V(0, 3.4 - 1.5 * i, 0)) * tip * ANG(-PI / 2, 0, 0) * ANG(0, 0, i * PI + math.atan2(lens.X, lens.Z))
				end, s.r * (1.1 - 0.16 * i), 0.62, { sweep = 6.4, wait = 0.05 * (i - 1), flat = 1, thick = 0.7 })
			end
			-- клинки кольца прорезали землю от него наружу: из каждого раскола бьёт свет, по кругу, вслед за мечом. Ближе к камере ниже
			local M = LOW and 6 or 10
			local a0 = math.atan2(-lens.X, -lens.Z)
			for i = 1, M do
				local a = a0 + (i - 0.5) / M * TAU
				local o = V(math.sin(a), 0, math.cos(a))
				local low = ss(0, 0.8, o:Dot(lens))
				Scar.wall(function()
					local p = root()
					return p + o * s.r * 0.38, p + o * s.r * (1.1 + 0.25 * (i % 2))
				end, nil, (loud and 13 or 9.5) * (1 - 0.8 * low), 0.85, { wide = 2, wait = 0.022 * i, run = 0.12, rays = 2 })
			end
			-- за спиной полукругом выворачивает глыбы. Перед ним пусто: ноги видно
			local petals = LOW and 7 or 13
			for i = 1, petals do
				local o = round((i + 0.3 * (i % 2)) / petals * TAU)
				if o:Dot(lens) < -0.05 then
					local pg = ground(g + o * s.r * 0.8 + V(0, 2, 0))
					if math.abs(pg.Y - g.Y) > 9 then
						pg = V(pg.X, g.Y, pg.Z)
					end
					boulder(pg, o, rng:NextNumber(4, 6.4) * (loud and 1.2 or 1), 0.55, color, mat, 0.04 + 0.02 * (i % 3))
				end
			end
			-- из-под ног по всему кругу бьют молнии, над героем встаёт искра
			strike(g + V(0, 3, 0), g, 9, s.r * 1.05, { w = 0.9, life = 0.38, clear = true })
			Scar.ember(under(c and c.rig, g), s.r * 1.05, 1.7, c and c.turn)
			if focus then
				Cine.hold(9, 0.9)
			end
			-- пол разлетается плитами по горящей сети, плиты висят и только потом падают
			Dusk.tiles(g, s.r * 1.05, { turn = c and c.turn, lift = loud and 14 or 11, hang = loud and 0.45 or 0.28, run = 0.16, out = 4, hero = g })
			for i = 1, few(5) do
				local o = round(i / few(5) * TAU + 0.4)
				if o:Dot(lens) < 0.3 then
					Scar.wisp(g + o * 6 + V(0, 1, 0), o * rng:NextNumber(26, 38) + V(0, 12, 0), 3.4, 0.8)
				end
			end
			Swell.rocks(g + V(0, 0.4, 0), color, mat, { n = few(32), r = 6, speed = 50, size = 3, slab = 0.3, open = true })
			for i = 1, few(20) do
				local o = round(i * 2.4)
				grit(g + o * 4 + V(0, rng:NextNumber(1, 6), 0), o * rng:NextNumber(40, 75), rng:NextNumber(0.35, 0.6), rng:NextNumber(0.25, 0.5), true)
			end
			Light.flare(g + V(0, 3.4, 0) - lens * 3, loud and 12 or 7, loud and CREAM or RED, 0.26)
			if loud then
				-- по нему успели ударить: с неба полукругом бьют молнии, столбы выше
				local m2 = LOW and 3 or 6
				local from = math.atan2(-lens.X, -lens.Z)
				local high = math.min(34, kit.room(g + V(0, 5, 0), 34) + 5)
				for i = 1, m2 do
					local a = from + ((i - 0.5) / m2 - 0.5) * 3.4
					local o = V(math.sin(a), 0, math.cos(a)) * s.r * 0.98
					Dusk.bolt(g + o * 1.25 + V(0, high, 0), g + o, { w = 0.6, life = 0.42, wait = 0.12 + 0.045 * (i * 2 % m2), color = i == 3 and ICE or RED })
				end
			end
			Fx.heroSound(heroId, "h3", g)
			boom(g, loud and 2.2 or 1.8, focus)
		end)
	end
	-- по нему ударили, пока он в стойке: клинки вспыхнули и задрожали. from: откуда били
	function Toll.guarded(rig, from)
		for _, c in casts do
			if c.rig == rig and c.kind == "answer" and c.base then
				c.ring, c.answered = 1, true
				local d = from and flatDir(from - c.base.p) or V(0, 0, -1)
				local p = c.base.p + d * 4.2 + V(0, 3.4, 0)
				Light.flare(p, 5, CREAM, 0.22)
				Light.ripple(across(p, d), 0.4, 3.2, 0.3, RED, 0.35)
				Light.ripple(across(p, d), 0.2, 2.1, 0.16, CREAM, 0.5, { wait = 0.05 })
				-- четыре длинные иглы поперёк удара и пять медленных искр, которые падают
				local wall = look(p, d)
				for i = 1, 4 do
					local a = i * PI / 2 + 0.5
					local x = wall:VectorToWorldSpace(V(math.cos(a), math.sin(a), 0)) * (i % 2 == 0 and 4.6 or 3)
					local pin = Light.line("solid", { bright = 1.8 })
					Forms.act(0.24, { pin }, function(_, q)
						local go = 1 - (1 - q) ^ 3
						Light.put(pin, p + x * go * 0.55, p + x * (0.25 + go), 0.3 * (1 - q), 0.02, i % 2 == 0 and CREAM or RED, q * q)
					end)
				end
				for i = 1, few(5) do
					grit(p, d * rng:NextNumber(4, 9) + V(rng:NextNumber(-6, 6), rng:NextNumber(5, 10), rng:NextNumber(-6, 6)), 0.34, 0.9 + 0.08 * i, true)
				end
				Fx.addShake(0.35, p)
				Fx.heroSound(c.heroId, "k3", p)
			end
		end
	end

	---------------------------------------------------------------------------
	-- CELESTIAL ANNIHILATION: шар энергии над мечом, разворот на 180 градусов, выброс и один взрыв. Весь рисунок в папке Celestial
	local Sun = require(script.Parent.Celestial)(Fx, Azure, { S = S, Swell = Swell, Scar = Scar, tide = lib, ground = ground, flatDir = flatDir, alive = alive, lie = lie, heave = heave, boulder = boulder })
	Toll.Sun = Sun
	function READY.celest(c, shapes, wind, _, focus)
		Sun.ready(c, shapes, wind, focus)
	end
	function FIRE.celest(shapes, c, heroId, focus)
		Sun.fire(shapes, c, heroId, focus)
	end

	---------------------------------------------------------------------------
	function Toll.swing(rig, kind, shapes, wind, heroId, focus)
		local stand = rig.frames.root
		if not stand then
			return
		end
		local s = shapes[1]
		local dir = flatDir(s.d or stand.LookVector)
		if s.d and V(s.d.X, 0, s.d.Z).Magnitude < 0.12 then
			dir = flatDir(stand.LookVector) -- бьёт под себя: смотрит, куда смотрел
		end
		local c = { rig = rig, kind = kind, heroId = heroId, t0 = os.clock(), dir = dir, feet = ground(stand.Position + V(0, 1, 0)) }
		casts[shapes] = c
		local e = s.d and s.d.Y or 0
		if kind == "toll" or kind == "celest" then -- бьёт из прыжка: в арене линия удара ровная, а смотреть он должен вниз, в цель
			local to = shapes[#shapes].a - (stand.Position + V(0, 3, 0))
			e = to.Magnitude > 1 and to.Unit.Y or e
		end
		rig:dance(kind, wind, dir, e)
		READY[kind](c, shapes, wind, heroId, focus)
	end
	function Toll.burst(shapes, kind, heroId, focus)
		FIRE[kind](shapes, casts[shapes], heroId, focus)
	end
	function Toll.step(dt)
		Azure.step(dt)
		for shapes, c in casts do
			if os.clock() - c.t0 > 6 then
				casts[shapes] = nil
			end
		end
	end
	Fx.Toll = Toll
	return Toll
end
