-- ЗАГОТОВКА ЭФФЕКТА. Не игровой код: скопируй в модуль героя и меняй.
-- Проверена съёмкой 2026-12-23: вперёд, вниз под себя, телефон без сеток, ошибок нет. Бот и босс её не гоняли.
-- Это скелет, а не готовый удар: показывает, как связать одну функцию места, куски, падение, второй толчок и рассыпание.
-- Сверху модуля заведи (как в Cube.luau): Forms, Light, Cine = Fx.Forms, Fx.Light, Fx.Cine; V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles;
-- rng = Random.new(); LOW = kit.QUALITY < 1; цвета WHITE VIOLET ORCHID NIGHT. Вызов: pillar(ground(s.a), s.box or s.r, времена, heroId, focus)
-- Чего тут нет, а в образцах есть: замах, поза героя, проседание земли (sag), прятать куски перед героем (open), яма (top). Смотри needle-tide.md и undertow-throw.md

-- ОБРАЗЕЦ: камни вырвало из земли, они сложились в столб, он рухнул, вторым толчком вошёл глубже и рассыпался.
-- g: точка на земле, r: половина зоны, T: { up, hit, push, shut } в секундах из SkillShapes (общие с сервером и с позой)
local function pillar(g, r, T, heroId, focus)
	local color, mat = kit.stuff(g) -- камень всегда этого места
	local base = { p = g }
	Fx.Drop.add({ pos = g, life = T.shut + 1, move = function(dy)
		base.p += V(0, dy, 0) -- блок сломали: всё едет вниз
	end })
	-- события по часам кадров: в стоп-кадре стоит всё вместе
	local function when(t, fn)
		Forms.act(t + 1, {}, function(now)
			if now >= t then
				fn()
				return true
			end
		end)
	end
	local N, L = 5, r * 1.5 -- кусков и высота столба
	local high = math.clamp(kit.room(g + V(0, 1, 0), 30) - L, 1, r * 0.8) -- не упереться в потолок шахты
	-- насколько вошёл в землю (доля длины), t от удара: пробил, задрожал, вторым толчком глубже
	local function depth(t)
		if t < 0 then
			return 0
		end
		local p = t - (T.push - T.hit)
		return 0.2 * math.min(1, t / 0.05) + 0.03 * math.exp(-t * 13) * math.sin(t * 46) + 0.25 * math.clamp(p / 0.07, 0, 1) ^ 1.6
	end
	-- ОДНА функция места на всё: низ столба в момент t. По ней живут камни, свет и вспышки
	local function pose(t)
		local fall = math.clamp((t - (T.hit - 0.18)) / 0.18, 0, 1) ^ 2.8 -- замер и рухнул с разгоном
		local hang = high + 1.5 * Forms.ss(T.hit - 0.45, T.hit - 0.2, t) -- замах: чуть вверх
		return CF(base.p + V(0, hang * (1 - fall) - L * depth(t - T.hit), 0)) * ANG(0, 0.6 * (1 - math.min(1, t / T.hit)), 0)
	end
	-- КАМНИ: летят из своей ямы спиралью, садятся на место, в конце сыплются
	for i = 1, N do
		local h = Forms.take("cobble" .. i % 3 + 1, color, mat)
		local a, born, lock = i * 2.4, 0.05 * i, T.up * (0.6 + 0.4 * i / N)
		local from, slot = g + V(math.cos(a), -0.2, math.sin(a)) * r * 0.8, V(0, L * (i - 0.5) / N, 0)
		local size, lit, v, at = V(r * 0.5, L / N * 1.25, r * 0.5), false, nil, nil
		Forms.act(T.shut + 0.8, { h }, function(t, _, dt)
			local goal = pose(t) * CF(slot)
			if t >= T.shut + 0.04 * (N - i) then
				v, at = (v or V(math.cos(a) * 6, 4, math.sin(a) * 6)) - V(0, 85 * dt, 0), (at or goal.Position)
				at += v * dt
				Forms.put(h, CF(at) * ANG(t * 5, t * 3, 0), size * (1 - Forms.ss(T.shut + 0.3, T.shut + 0.8, t)))
				return
			end
			local q = math.clamp((t - born) / (lock - born), 0, 1)
			local off = (from - goal.Position) * (1 - q ^ 1.6)
			Forms.put(h, goal * ANG(4 * (1 - q), 6 * (1 - q), 0) + ANG(0, 2.5 * q, 0) * off, size * math.min(1, t * 8))
			if q >= 1 and not lit then
				lit = true -- встал: щелчок света по стыку
				Light.flare(goal.Position, r * 0.35, VIOLET, 0.12)
			end
		end)
	end
	-- СВЕТ ВНУТРИ виден в щелях, вырастает первым и ведёт глаз
	local core = Light.line("glow", { bright = 1.6, z = -0.3 })
	Forms.act(T.shut, { core }, function(t)
		local cf, q = pose(t), Forms.ss(0.1, T.up, t)
		Light.put(core, cf.Position, cf * V(0, L * q, 0), r * 0.5, r * 0.5, VIOLET, 0.2)
	end)
	-- УДАР и второй толчок: сила вторая слабее, другая работа (кольцо, потом трещины)
	local function land(k)
		local p = base.p
		Light.ripple(CF(p + V(0, 0.4, 0)), 1, r * 1.5 * k, 0.4 * k, WHITE, 0.4)
		for i = 1, LOW and 5 or 14 do
			local a = i * 2.4
			Forms.fling("cobble" .. i % 3 + 1, p + V(math.cos(a), 0.3, math.sin(a)) * r * 0.4, V(math.cos(a) * 16, rng:NextNumber(18, 34) * k, math.sin(a) * 16), rng:NextNumber(0.5, 1.3), color, { mat = mat, floor = p.Y + 0.2, g = 95 })
		end
		kit.light(p + V(0, 3, 0), ORCHID, 26, 6 * k, 0.4)
		Fx.addShake(0.8 * k, p)
		if focus then -- экран трогаем только у того, кто бил, и на кадр позже вспышки
			task.delay(0.04, function()
				Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.08 * k)
				Cine.punch(5 * k)
			end)
		end
	end
	when(T.hit, function()
		land(1)
	end)
	when(T.push, function()
		land(0.6)
		Forms.cracks(base.p, 7, r * 1.4, 1.2, NIGHT, ORCHID)
	end)
	if focus then
		Cine.night(0.55, T.hit)
	end
end
