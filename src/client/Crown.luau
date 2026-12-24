-- MAELSTROM CROWN (Hodrek), корона разрезов. Главная картинка: он крутится с бисенто, как метатель молота, и лезвие режет сам воздух. За клинком остаются висеть белые трещины,
-- 12 штук смыкаются вокруг него в зубчатую корону. Последний взмах, и вся корона разом лопается осколками наружу, а из земли на её месте встаёт каменная корона из настоящих блоков.
-- Клинок, поза и трещины живут по одной формуле: S.maelK(время) это номер разреза, Rig.crownAt(номер) это место на стене короны. Поэтому трещина рождается ровно за лезвием.
-- ready: всё от нажатия до распада, burst: только метка, что сервер начал бить. Формы из FxCrownMesh: cutA/B (разрез вверх, вниз), cutrim (тёмный контур), буквы a..e: куски, spear: острые осколки.
-- Трещины между героем и камерой ниже, поэтому его видно всё время.
return function(Fx, kit, lib, Swell, Rift)
	local Crown = {}
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Forms, Light, Cine = Fx.Forms, Fx.Light, Fx.Cine
	local S, Rig = require(Shared.SkillShapes), require(Shared.Rig)
	local ground, flatDir, alive, ss, out3, lie = lib.ground, lib.flatDir, lib.alive, lib.ss, lib.out3, lib.lie
	local hold, when = Swell.hold, Swell.when
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local hex = Color3.fromHex
	local WHITE, ICE, NIGHT = hex("FFFFFF"), hex("D6FFFA"), hex("06111C")
	local COLD = hex("A9D2E2") -- остывшая трещина: в ней видно холодное небо
	local LOW = kit.QUALITY < 1
	local PI, TAU = math.pi, math.pi * 2
	local SOFT = 0.5 -- какая доля тряски осталась
	local STEP = math.rad(S.MaelTurn)
	local SPAN = math.rad(40) -- половина длины разреза, в радианах вокруг героя (как в fx_forms)
	local BITS = { "a", "b", "c", "d", "e" }
	local rng = Random.new()

	local function jolt(k, pos)
		Fx.addShake(k * math.sqrt(SOFT), pos)
	end
	local function eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame or CF(0, 20, 20)
	end

	---------------------------------------------------------------------------
	function Crown.ready(c, shapes, wind, heroId, focus)
		local rig, s = c.rig, math.clamp(c.rig.scale, 1, 2.2)
		local n, fin = #shapes - 1, shapes[#shapes]
		local R, wide = shapes[1].r, fin.r
		local last = S.maelAt(n)
		local birth = 8.6 * s -- радиус, на котором режет клинок
		local rest = math.max(R, birth + 1) -- куда трещина отходит и где висит
		local yaw0 = math.atan2(-c.dir.X, -c.dir.Z)
		local g = c.feet
		local color, mat = kit.stuff(g)

		-- место на стене короны для номера разреза q (дробного)
		local steep = 0 -- 1: камера смотрит сверху, из шахты. Тогда корона ниже и теснее, иначе её верх окажется за спиной у камеры
		local function wall(q, r)
			local a, h, flare = Rig.crownAt(q)
			a += yaw0
			r *= flare * (1 - 0.3 * steep)
			h *= 1 - 0.42 * steep
			return V(-math.sin(a) * r, h * s, -math.cos(a) * r)
		end

		-------------------------------------------------------------------------
		-- ЗАМАХ: темнеет, клинок уходит за спину и тянет за собой воздух, мелкие камни отрываются от земли
		if focus then
			Cine.night(0.68, wind + fin.t + 1.2, hex("0A1A33")) -- с запасом: стоп-кадр держит рассвет, а ночь считает по обычным часам
			-- светает не рывком, а почти секунду
			when(wind + fin.t + 0.3, function()
				Forms.act(0.9, nil, function(_, k)
					Cine.night(0.68 * (1 - ss(0, 1, k)), 0.1, hex("0A1A33"))
				end)
			end)
			Cine.hold(-4, wind)
		end
		do
			local pebbles, list = {}, {}
			for i = 1, LOW and 8 or 22 do
				local a, r = i * 2.4, 2.6 + 6.4 * math.sqrt(i / (LOW and 8 or 22))
				local h = hold("cobble" .. i % 3 + 1, Swell.shade(color), mat)
				list[i] = h
				pebbles[i] = { h = h, a = a, r = r * s, z = rng:NextNumber(0.5, 1.7) * s, up = rng:NextNumber(0.8, 3.6) * s, w = rng:NextUnitVector() * 3, late = rng:NextNumber(0, 0.3) }
			end
			-- камни поднимаются, их закручивает вслед за клинком, и первый разрез выметает их наружу
			local T = wind + S.MaelUp + 0.45
			Forms.act(T, list, function(t)
				if not alive(rig) then
					return true
				end
				local u = t - wind
				local turn = math.max(0, S.maelK(u, n) - 0.38) * STEP * 0.7 * ss(-0.1, 0.2, u)
				for _, e in pebbles do
					local up = ss(0.12 + e.late, wind + 0.05, t)
					local go = math.max(0, u - S.MaelUp * 0.6)
					local a = e.a + turn
					local r = e.r * (1 - 0.12 * up) + 30 * go * go
					local z = e.z * ss(0.1, 0.25 + e.late, t) * (1 - ss(T - 0.2, T, t))
					Forms.put(e.h, CF(g + V(math.cos(a) * r, e.up * up + 5 * go, -math.sin(a) * r)) * ANG(e.w.X * t, e.w.Y * t, e.w.Z * t), V(z, z, z) + Vector3.one * 0.01)
				end
			end)
		end
		-- воздух тянет к клинку: длинные нити по кругу сжимаются в кончик лезвия
		do
			local m = LOW and 5 or 11
			local threads = {}
			for i = 1, m do
				threads[i] = Light.line("solid", { bright = 1.4, n = LOW and 6 or 12 })
			end
			Forms.act(wind + 0.12, threads, function(t)
				local tip = alive(rig) and rig:bisTip(0.7)
				if not tip then
					return true
				end
				for i, h in threads do
					local q = math.clamp((t - 0.1 - 0.03 * (i % 4)) / (wind - 0.1), 0, 1)
					local on = ss(0, 0.25, q) * (1 - ss(0.85, 1, q))
					local a = i / m * TAU + 2.6 * q
					local r = (12.5 - 11 * q ^ 1.6) * s
					local mid = V(tip.X, 0, tip.Z):Lerp(V(g.X, 0, g.Z), 1 - q)
					local function at(e)
						return mid + V(math.cos(a - e) * (r + e * 1.5), 0, -math.sin(a - e) * (r + e * 1.5)) + V(0, g.Y + (1 + i % 5) * s + (tip.Y - g.Y - (1 + i % 5) * s) * q * q, 0)
					end
					Light.put(h, at(0), at(1.1), 0.15 * s * on, 0.02, WHITE, 0.25, 0.9, at(0.33), at(0.75))
				end
			end)
			-- белый свет от клинка: герой не тонет в темноте
			for i = 0, 2 do
				when(0.12 + i * (wind - 0.2) / 2, function()
					if alive(rig) then
						kit.light(g + V(0, 6 * s, 0) + flatDir(eye().Position - g) * 5 * s, WHITE, 24, 0.9 + 0.5 * i, 0.55)
					end
				end)
			end
			when(wind - 0.16, function()
				if alive(rig) then
					Light.flare(Swell.track(function()
						local tip = alive(rig) and rig:bisTip(0.6)
						return tip and tip.Position
					end), 4.5 * s, ICE, 0.26)
				end
			end)
		end
		when(wind - 0.08, function()
			if not alive(rig) then
				return
			end
			-- оттолкнулся: земля под ним треснула
			Swell.dust(g, LOW and 5 or 9, 1.6 * s, 16, 2.2 * s, color)
			Swell.rocks(g + V(0, 0.4, 0), color, mat, { n = LOW and 6 or 12, r = 2 * s, speed = 20, size = 0.9 * s, slab = 0.3 })
			jolt(0.5, g)
			Fx.heroSound(heroId, "pl", g)
			if focus then
				Cine.hold(2, S.MaelUp + last + 0.25)
			end
		end)

		-------------------------------------------------------------------------
		-- КОРОНА
		local list = {}
		local cuts = {}
		for i = 1, n do
			cuts[i] = { i = i, tag = (i % 2 == 1 and "B" or "A") .. (i % 4 // 2 + 1), a = yaw0 + STEP * (i - 1), bits = {} }
		end
		local function take(name, rim)
			return hold(name, rim and NIGHT or WHITE, rim and SMOOTH or NEON)
		end
		-- лезвие света: продолжает бисенто до стены короны, за ним тает лента
		local ray, glow = Light.line("solid", { bright = 2, z = 0.2 }), Light.line("glow", { bright = 1.4 })
		local tail = {}
		-- лента: несколько гладких кривых подряд, каждая проходит ровно через четыре точки дуги. Из прямых кусков вблизи видны щели на сгибах
		for i = 1, LOW and 2 or 4 do
			tail[i] = Light.line("solid", { bright = 1.6, z = 0.1, n = LOW and 8 or 14 })
		end
		local function clear(e)
			for _, h in e.bits do
				Forms.give(h)
			end
			e.bits = {}
			if e.core then
				Forms.give(e.core)
				Forms.give(e.rim)
				e.core, e.rim = nil, nil
			end
		end
		-- вихрь по стене будущей короны: пока разрезов мало, круг держат длинные нити воздуха, они бегут следом за клинком и тают, когда корона встала сама
		do
			local m = LOW and 4 or 10
			local air = {}
			for i = 1, m do
				air[i] = Light.line("solid", { bright = 1.4, n = LOW and 6 or 12 })
			end
			Forms.act(S.maelAt(9), air, function(t)
				if not alive(rig) then
					return true
				end
				local q = S.maelK(t, n)
				local lens = flatDir(eye().Position - g)
				local on = ss(0.05, 0.4, t) * (1 - ss(5, 8.6, q))
				for i, h in air do
					local lag = 0.16 + 0.27 * i
					local r = birth * (0.86 + 0.07 * (i * 7 % 5))
					local function at(e)
						local p = wall(q - lag - e, r)
						-- перед героем ниже и шире: он остаётся на виду
						local near = ss(0.1, 0.8, flatDir(p):Dot(lens))
						return g + V(p.X * (1 + 0.15 * near), p.Y * (1 - 0.72 * near) + (i * 3 % 4 - 1.5) * 0.7 * s * (1 - near), p.Z * (1 + 0.15 * near))
					end
					local w = 0.17 * s * on * (1 - 0.06 * i)
					-- кривая ровно через четыре точки дуги, иначе нить срежет угол
					local a, b, c1, d = at(0), at(0.12), at(0.24), at(0.36)
					Light.put(h, a, d, w, 0.02, WHITE, 0.15 + 0.05 * i, 0.9, (a * -5 + b * 18 - c1 * 9 + d * 2) / 6, (a * 2 - b * 9 + c1 * 18 - d * 5) / 6)
				end
			end, wind)
		end
		local broke = nil -- когда корона лопнула
		local fly = {}
		local loop, beat = nil, 0
		local look, floor, lift = 0, 0, 0
		local gone = false
		-- глыбы из-под клинка: он выдирает их из земли, они носятся внутри короны следом за ним, их всё больше. Корона лопнула: летят наружу
		do
			local m = LOW and 5 or 11
			local stones, list = {}, {}
			for i = 1, m do
				local slab = i % 3 == 0
				local h = hold((slab and "flag" or "cobble") .. i % 3 + 1, color:Lerp(WHITE, 0.12 + 0.1 * (i % 3)), mat)
				list[i] = h
				local z = rng:NextNumber(1.7, 3.2) * math.sqrt(s) * (slab and 1.15 or 1)
				-- первая половина вырвана ещё до второго разреза: в начале вокруг него тоже не пусто
				stones[i] = { h = h, a = yaw0 - 0.5 - i * 2.4, r = birth * rng:NextNumber(0.78, 1.08), y = (1 + 5.5 * (i * 7 % m) / m) * s, z = slab and V(z * 1.3, z * 0.42, z * 1.1) or V(z, z, z), w = rng:NextUnitVector() * rng:NextNumber(2, 4), at = i <= m / 2 and 0.05 + 0.06 * i or S.maelAt(1 + 7 * i / m), pace = rng:NextNumber(0.3, 0.42) }
			end
			local T = fin.t + 0.6
			Forms.act(T, list, function(t, _, dt)
				if not alive(rig) or c.over then
					return true
				end
				local lens = flatDir(eye().Position - g)
				local k = S.maelK(t, n)
				for _, e in stones do
					local up = ss(e.at, e.at + 0.55, t)
					if up <= 0 then
						continue
					end
					if t >= fin.t then
						if not e.v then
							e.v = flatDir(e.p - g) * rng:NextNumber(34, 58) + V(0, rng:NextNumber(6, 24), 0)
						end
						e.v -= V(0, 85 * dt, 0)
						e.p += e.v * dt
					else
						local a = e.a + k * STEP * e.pace
						local d = V(-math.sin(a), 0, -math.cos(a))
						-- перед героем низко и шире: он остаётся на виду
						local near = ss(0.05, 0.75, d:Dot(lens))
						local y = (e.y * (1 - 0.42 * steep) + 0.5 * s * math.sin(t * 5 + e.a)) * (1 - 0.86 * near)
						e.p = g + d * e.r * (1 + 0.3 * near) * (1 - 0.25 * steep) + V(0, 0.4 + (y + lift * (1 - near)) * up, 0)
					end
					local z = ss(0, 0.35, up) * (1 - ss(T - 0.22, T, t)) * ((eye().Position - e.p).Magnitude < 7 and 0 or 1) + 0.01
					Forms.put(e.h, CF(e.p) * ANG(e.w.X * t, e.w.Y * t, e.w.Z * t), e.z * z)
				end
			end, wind)
		end
		local total = wind + fin.t + 1.15
		Forms.act(total, { ray, glow, table.unpack(tail) }, function(t, _, dt)
			local u = t - wind
			if not alive(rig) or c.over then
				gone = true
			end
			if gone then
				for _, e in cuts do
					clear(e)
				end
				for _, f in fly do
					Forms.give(f.h)
					if f.trail then
						Forms.give(f.trail)
					end
				end
				Fx.fadeLoop(loop or {}, 0.3)
				return true
			end
			if not broke then
				local want = ground((rig.feetAt or rig.frames.root * Vector3.zero) + V(0, 1, 0))
				g = g:Lerp(want, math.min(1, dt * 12))
			end
			if not loop and u > 0 then
				loop = Fx.heroLoop(heroId, "l2", g)
			end
			local q = S.maelK(u, n)
			steep += (ss(0.6, 0.82, -eye().LookVector.Y) - steep) * math.min(1, dt * 6)
			-- лента за клинком
			local live = ss(0.02, 0.26, u) * (1 - ss(last - 0.02, last + 0.12, u))
			local r = birth * (0.86 + 0.14 * live)
			local head = g + wall(q, r)
			local tip = rig:bisTip(0.35)
			tip = tip and tip.Position
			if tip and u > last then
				head = tip:Lerp(head, live) -- клинок уходит вверх: свет втягивается в него
			end
			if live > 0.01 and tip then
				Light.put(ray, tip, head, 0.55 * s * live, 0.12 * s, WHITE, 0.1, 0)
				Light.put(glow, tip, head, 2.6 * s * live, 1.2 * s, ICE, 0.55, 0.7)
				local long = 0.9 / #tail
				local cam = eye().Position
				local function at(e)
					return e <= 0 and head or g + wall(math.max(0.38, q - e), r)
				end
				local function thick(p, f)
					return 0.44 * s * f * live * math.clamp((cam - p).Magnitude / 30, 0.15, 1) -- у самой камеры тоньше: не закрывает героя
				end
				for i, h in tail do
					local e = (i - 1) * long
					local a, b, c1, d = at(e), at(e + long / 3), at(e + long * 2 / 3), at(e + long)
					local f0, f1 = 1 - (i - 1) / #tail, 1 - i / #tail
					Light.put(h, a, d, thick(a, f0), thick(d, f1), WHITE, 0.1 + 0.65 * (1 - f0), 0.1 + 0.65 * (1 - f1), (a * -5 + b * 18 - c1 * 9 + d * 2) / 6, (a * 2 - b * 9 + c1 * 18 - d * 5) / 6)
				end
			else
				Light.off(ray)
				Light.off(glow)
				for _, h in tail do
					Light.off(h)
				end
			end

			if u < fin.t then
				-- висят. Каждый новый разрез отдаётся дрожью во всех. После последнего корона сжимается и дрожит всё сильнее
				local lens = flatDir(eye().Position - g)
				if u > 0 and q >= beat + 1 and beat < n then
					beat += 1
					Fx.heroSound(heroId, "x2", g, 0.8 + 0.045 * beat)
					jolt(0.3 + 0.02 * beat, g)
					-- корона освещает героя: с каждым разрезом ярче
					kit.light(g + V(0, 7 * s, 0) + flatDir(eye().Position - g) * 4 * s, WHITE, 30, beat == n and 3.4 or 1.4 + 0.22 * beat, beat == n and 1.2 or 0.7)
					if focus then
						-- камера качается вслед за клинком: вправо, влево, с каждым разом сильнее
						Cine.roll((beat % 2 == 0 and 1 or -1) * (0.3 + 0.035 * beat))
						Cine.punch(1.4 + 0.12 * beat)
					end
					-- разрез выбивает из воздуха осколки, их несёт дальше по ходу клинка
					local chips = {}
					for i = 1, LOW and 1 or 3 do
						local e = beat - 0.5 * i / 3
						local p, ahead = wall(e, rest), wall(e + 0.1, rest)
						if flatDir(p):Dot(lens) < 0.55 then
							table.insert(chips, { p = g + p, n = flatDir(p), v = flatDir(ahead - p) * rng:NextNumber(18, 32) + flatDir(p) * rng:NextNumber(6, 18) + V(0, rng:NextNumber(4, 16), 0), size = rng:NextNumber(1.1, 2.4) * math.sqrt(s) })
						end
					end
					Rift.panes(chips, { hang = 0.05, life = 0.6 })
					-- за спиной героя от лезвия трескается сам воздух: стекло постояло и осыпалось
					local hit = wall(beat, rest)
					if flatDir(hit):Dot(lens) < (LOW and -0.5 or 0) and Forms.solid("webA1") then
						Rift.star(CFrame.lookAt(g + hit * 1.02, g + V(0, hit.Y, 0)) * ANG(-PI / 2, 0, 0), 9 * s, { life = 0.5, snap = 0.4, quick = true, panes = 3, push = flatDir(hit) * 14, soft = 0.15, floor = g.Y + 0.4 })
					end
				end
				-- герой уже в яме, а края целы: корона встаёт на её край
				if u > 0 and t > look then
					look = t + 0.2
					local sum = 0
					for i = 1, 6 do
						local a = i / 6 * TAU
						local p = Swell.top(g + V(math.cos(a), 0, math.sin(a)) * rest)
						sum += p and math.clamp(p.Y - g.Y, 0, S.Cell * 1.1) / 6 or 0
					end
					floor = sum
					-- в узкой шахте каждая трещина жмётся к герою со своей стороны: в стене её не видно
					for _, e in cuts do
						local free = rest
						if sum <= 2 then
							for x = -1, 1 do
								local a = e.a + x * SPAN * 0.8
								free = math.min(free, Swell.free(g, V(-math.sin(a), 0, -math.cos(a)), 16) / 1.1 - 0.6)
							end
						end
						e.room = math.clamp(free, math.min(birth * 0.55, rest), rest)
					end
				end
				lift += (floor - lift) * math.min(1, dt * 5)
				local since = u - (beat > 0 and S.maelAt(beat) or -9)
				local calm = ss(last + 0.05, last + 0.34, u)
				local quake = 0.1 * math.exp(-since * 13) + 0.05 * calm
				for _, e in cuts do
					local p = (q - e.i) * STEP / SPAN
					if p < -0.9 or u < 0 then
						continue
					end
					local age = u - S.maelAt(e.i)
					local set = ss(0, 0.4, age)
					local off = math.acos(math.clamp(V(-math.sin(e.a), 0, -math.cos(e.a)):Dot(lens), -1, 1))
					local face = ss(0.1, 0.92, math.cos(math.max(0, off - 0.3)))
					e.near = e.near and e.near + (face - e.near) * math.min(1, dt * 8) or face
					e.hang = e.hang and e.hang + ((e.room or rest) - e.hang) * math.min(1, dt * 4) or e.room or rest
					local rad = (math.min(birth, e.hang) + (e.hang - math.min(birth, e.hang)) * set) * (1 - 0.07 * calm) * (1 + quake * 0.25 * math.sin(t * 71 + e.i * 2))
					rad *= 1 - 0.36 * steep
					local near = e.near * (1 - 0.15 * steep) -- со стороны камеры ниже: и героя видно, и сама камера не внутри трещины
					near *= 0.45 + 0.55 * set
					local mid, amp = 6 * s * (1 - 0.6 * near) * (1 - 0.42 * steep), 6.5 * s * (1 - 0.68 * near) * (1 - 0.42 * steep) * (1 + 0.08 * calm)
					mid += lift * set + 0.9 * steep * s
					local cf = CF(g + V(0, mid + quake * math.sin(t * 83 + e.i), 0)) * ANG(0, e.a + quake * 0.1 * math.sin(t * 64 + e.i * 1.7), 0)
					local size = V(rad, amp, rad)
					if p < 1.05 then
						for j, b in BITS do
							if p > -1 + 0.4 * (j - 0.6) and not e.bits[j * 2] then
								e.bits[j * 2 - 1], e.bits[j * 2] = take("cut" .. e.tag .. b), take("cutrim" .. e.tag .. b, true)
							end
						end
						for _, h in e.bits do
							Forms.put(h, cf, size)
						end
					else
						if not e.core then
							clear(e)
							e.core, e.rim = take("cut" .. e.tag), take("cutrim" .. e.tag, true)
						end
						Forms.put(e.core, cf, size)
						Forms.put(e.rim, cf, size)
					end
					e.cf, e.size = cf, size
					-- только что прорезанная белая, старые остывают. Перед концом все раскаляются снова
					local cold = math.floor(5 * ss(0.12, 0.9, age) * (1 - calm) * (1 - 0.5 * math.exp(-since * 9)) + 0.5)
					local parts = e.core and 1 or #e.bits
					if cold ~= e.cold or parts ~= e.parts then
						e.cold, e.parts = cold, parts
						local tint = WHITE:Lerp(COLD, cold / 5)
						if e.core then
							Forms.paint(e.core, tint)
						else
							for j = 1, 9, 2 do
								if e.bits[j] then
									Forms.paint(e.bits[j], tint)
								end
							end
						end
					end
				end
				Fx.keepGlow(0.16 * math.min(1, beat / n) + 0.1 * calm, g)
				if focus then
					Cine.squeeze(0.4 * calm)
				end
				return
			end

			-----------------------------------------------------------------------
			-- ЛОПНУЛА: те же куски, из которых каждая трещина родилась, разлетаются наружу
			if not broke then
				broke = t
				Fx.fadeLoop(loop or {}, 0.25)
				for _, e in cuts do
					clear(e)
					if e.cf then
						if LOW then
							-- на телефоне вместо пяти кусков расходится и тает весь разрез, из него летит один осколок
							table.insert(fly, { h = take("cut" .. e.tag), whole = true, p = e.cf.Position, rot = e.cf.Rotation, size = e.size, life = 0.3, t = 0 })
						end
						for j, b in BITS do
							if LOW and j ~= 2 and j ~= 4 then
								continue
							end
							local at = e.cf * (Forms.mid("cut" .. e.tag .. b) * e.size)
							local out = flatDir(at - g)
							local h = take("cut" .. e.tag .. b)
							h.free = true
							table.insert(fly, { h = h, p = at, v = out * rng:NextNumber(22, 40) + V(0, rng:NextNumber(2, 12), 0), w = rng:NextUnitVector() * rng:NextNumber(2, 6), life = rng:NextNumber(0.3, 0.5), rot = e.cf.Rotation, size = e.size, t = 0 })
							-- из каждого куска вылетает острый осколок, за ним тянется след
							if j % 2 == 1 or LOW and j == 2 then
								local v = (out + V(rng:NextNumber(-0.25, 0.25), rng:NextNumber(0.02, 0.5), rng:NextNumber(-0.25, 0.25))).Unit * rng:NextNumber(70, 105)
								local trail = Light.line("solid", { bright = 1.6 })
								table.insert(fly, { h = hold("spear" .. e.i % 3 + 1, WHITE, NEON), trail = trail, p = at, v = v, w = Vector3.zero, long = rng:NextNumber(4.5, 8.5) * math.sqrt(s), fat = rng:NextNumber(0.9, 1.7) * math.sqrt(s), roll = rng:NextNumber(0, TAU), life = rng:NextNumber(0.55, 0.85), t = 0, from = at })
							end
						end
					end
				end
			end
			for i = #fly, 1, -1 do
				local f = fly[i]
				f.t += dt
				local k = f.t / f.life
				if k >= 1 then
					Forms.give(f.h)
					if f.trail then
						Forms.give(f.trail)
					end
					table.remove(fly, i)
					continue
				end
				if f.whole then
					Forms.fade(f.h, ss(0.2, 1, k))
					Forms.put(f.h, CF(f.p) * f.rot, f.size * V(1 + 0.7 * k, 1 + 0.15 * k, 1 + 0.7 * k))
					continue
				end
				f.v = f.v * (1 - math.min(0.9, 1.6 * dt)) - V(0, (f.long and 70 or 26) * dt, 0)
				f.p += f.v * dt
				local near = (eye().Position - f.p).Magnitude < 7
				if f.long then
					local z = Forms.over(math.min(1, f.t / 0.1)) * (1 - ss(0.55, 1, k)) * (near and 0 or 1) + 0.01
					local d = f.v.Unit
					Forms.put(f.h, CFrame.lookAt(f.p, f.p + d) * ANG(0, 0, f.roll + 5 * f.t), V(f.fat * z, f.fat * 0.35 * z, f.long * z))
					local back = f.p - d * math.min((f.p - f.from).Magnitude, f.long * 1.6)
					Light.put(f.trail, f.p, back, near and 0 or 0.5 * f.fat * z, 0.02, ICE, 0.35 + 0.5 * k, 1)
				else
					local z = (1 + 0.25 * out3(f.t / 0.08)) * (1 - ss(0.1, 1, k)) * (near and 0 or 1) + 0.01
					Forms.put(f.h, CF(f.p) * ANG(f.w.X * f.t, f.w.Y * f.t, f.w.Z * f.t) * f.rot, f.size * z)
				end
			end
		end)

		-- каждый разрез бьёт воздухом в землю: блоки с той стороны подпрыгивают волной от короны наружу, с каждым разом выше
		when(wind, function()
			if not alive(rig) or c.over then
				return
			end
			Swell.run({ at = g, rows = LOW and 3 or 4, from = 7, life = fin.t - 0.02, rig = rig, calm = 2, seams = { n = LOW and 6 or 26, keep = 0, charge = function(e, u)
				-- удар клинка отдаётся светом в щелях с той же стороны: вспыхнул и убежал наружу
				local on = 0
				local q = math.floor(S.maelK(u, n))
				local out = flatDir(e.at - V(g.X, 0, g.Z))
				for i = math.max(1, q - 1), math.min(n, q) do
					local a = yaw0 + STEP * (i - 1)
					local side = -out.X * math.sin(a) - out.Z * math.cos(a)
					local tt = u - S.maelAt(i)
					if side > 0.35 and tt > 0 then
						on = math.max(on, 0.8 * ss(0.35, 0.8, side) * math.exp(-tt * 5) * math.exp(-((e.far - 9 - 34 * tt) / 5) ^ 2))
					end
				end
				return on
			end }, move = function(col, u)
				local y = 0
				local q = math.floor(S.maelK(u, n))
				for i = math.max(1, q - 2), math.min(n, q) do
					local a = yaw0 + STEP * (i - 1)
					local side = -col.out.X * math.sin(a) - col.out.Z * math.cos(a)
					local tt = (u - S.maelAt(i) - math.max(0, col.far - 8) / 75) / 0.34
					if side > 0 and tt > 0 and tt < 1 then
						y += (0.7 + 0.13 * i) * side * side * math.sin(tt * PI) ^ 1.5 * (0.7 + 0.6 * col.n)
					end
				end
				return y, y * 0.07
			end })
		end)

		-- внизу своего круга клинок задевает землю: чиркнул, камни полетели по ходу
		for i = 1, n - 1, 2 do
			when(wind + S.maelAt(i + 0.5), function()
				if not alive(rig) or c.over then
					return
				end
				local q = i + 0.5
				local at, next = g + wall(q, birth * 0.9), g + wall(q + 0.08, birth * 0.9)
				local p = ground(V(at.X, g.Y + 1, at.Z))
				local d = flatDir(next - at)
				local tint, stuff = kit.stuff(p)
				for j = 1, LOW and 3 or 7 do
					Forms.fling("cobble" .. j % 3 + 1, p + d * (j - 3) * 0.6 + V(0, 0.3, 0), (d + flatDir(p - g) * rng:NextNumber(0, 0.7) + V(0, rng:NextNumber(0.4, 1.1), 0)) * rng:NextNumber(18, 34), rng:NextNumber(0.5, 1.5) * s, Swell.shade(tint), { mat = stuff, floor = p.Y, life = rng:NextNumber(0.7, 1.1) })
				end
				Swell.dust(p, 2, 0.8, 9, 1.7 * s, tint)
				Fx.heroSound(heroId, "q2", p, 0.85 + 0.03 * i)
			end)
		end

		-------------------------------------------------------------------------
		-- ПОСЛЕДНИЙ УДАР
		when(wind + fin.t, function()
			if not alive(rig) or c.over then
				return
			end
			local at = g
			local tint, stuff = kit.stuff(at)
			local tip = rig:bisTip(1)
			local hit = ground((tip and tip.Position or at + c.dir * 6) + V(0, 2, 0))
			Light.flare(hit + V(0, 0.8, 0), 9 * s, ICE, 0.2)
			kit.light(at + V(0, 5, 0), WHITE, 46, 5, 0.35)
			when(0.12, function()
				kit.light(at + V(0, 9, 0), hex("F4F1FF"), 44, 2.6, 1.1) -- разрезы на камне ещё светят
			end)
			if focus then
				Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.09)
				Cine.punch(12)
				Cine.roll(1.5)
				Cine.hold(7, 0.7)
				Cine.quake(0.6 * SOFT, 0.5)
			end
			jolt(1.3, at)
			Fx.heroSound(heroId, "h2", at)
			when(0.2, function()
				Fx.heroSound(heroId, "r2", at)
			end)
			-- световой короны больше нет, на её месте встаёт каменная: блоки вокруг ямы поднимаются зубцами и валятся наружу. Со стороны камеры она низкая.
			-- Волна прошла наружу, зубцы выросли с перелётом, постояли и медленно сели
			local lens = flatDir(eye().Position - at)
			local rim = wide + 3
			local function toothOf(col)
				return math.max(0, math.cos(math.atan2(col.out.X, col.out.Z) * 7 + 0.6)) ^ 0.8, math.exp(-((col.far - rim) / 5.5) ^ 2)
			end
			local cols = Swell.run({ at = at, rows = LOW and 4 or 5, life = 3, rig = rig, tall = S.Cell * 3, calm = 1.25, move = function(col, tt)
				local x = col.far - 6 - 62 * tt
				local bump = math.exp(-(x / 5) ^ 2) * 5.5 * (1 - col.far / 44)
				local late = tt - (col.far - 6) / 62
				local sit = 1 - ss(1.5 + 0.5 * col.n, 2.5 + 0.4 * col.n, tt)
				local up = (late > 0 and Forms.over(math.min(1, late / 0.24)) or 0) * sit
				local tooth, edge = toothOf(col)
				local low = 1 - 0.8 * ss(0.15, 0.85, col.out:Dot(lens))
				local bowl = 1 - ss(6, wide, col.far)
				local y = bump + (edge * (1 + 8 * tooth + 1.5 * col.n) * low - (0.6 + 2.2 * col.n) * bowl) * up
				return y, (0.02 * bump * (x > 0 and 1 or -1) + edge * (0.16 + 0.4 * tooth) * low + bowl * (col.n - 0.5) * 0.7) * up
			end })
			-- свет перетёк в камень: по каждому зубцу снизу вверх бежит рваная трещина, горит и остывает
			Rift.scars(cols, at, { n = 12, life = 2.1, wait = 0.06, hold = 0.4, late = function(col)
				return (col.far - 6) / 62 + 0.05
			end, pick = function(col)
				local tooth, edge = toothOf(col)
				return tooth * edge > 0.42 and col.out:Dot(lens) < 0.35 and 0.75 + 0.5 * tooth or nil
			end })
			-- земля лопнула от середины ямы наружу, а воздух за спиной героя раскололся, как стекло
			Rift.floor(at, wide * 1.35, { n = 10, life = 1.2, wide = 0.75, hole = 0.3 })
			do
				local back = at - lens * 5 * s + V(0, 8.5 * s + lift * (1 - steep), 0) -- из ямы трещина поднимается на её край. Смотрят сверху: остаётся ниже, иначе уйдёт за экран
				Rift.star(Rift.behind(back), wide * 1.45, { life = 0.95, snap = 0.3, panes = 11, push = lens * 12, floor = at.Y + 0.4 })
			end
			-- стенка короны вылетает осколками стекла во все стороны
			local shards = {}
			for i = 1, LOW and 5 or 13 do
				local a = i * 2.4
				local d = V(math.cos(a), 0, math.sin(a))
				table.insert(shards, { p = at + d * rest * 0.95 + V(0, (2 + 9 * (i * 7 % 13) / 13) * s * (1 - 0.7 * ss(0.2, 0.9, d:Dot(lens))), 0), n = d, v = d * rng:NextNumber(26, 48) + V(0, rng:NextNumber(4, 20), 0), size = rng:NextNumber(1.6, 3.6) * math.sqrt(s) })
			end
			Rift.panes(shards, { life = 0.9 })
			Swell.rocks(at + V(0, 0.6, 0), tint, stuff, { n = LOW and 10 or 26, r = wide * 0.55, speed = 34, size = 2.2 * s, slab = 0.4, up = { 0.5, 1.6 }, life = 1.5, open = true })
			Swell.rocks(at + V(0, 0.6, 0), tint, stuff, { n = LOW and 5 or 12, r = wide * 0.9, speed = 24, size = 2.8 * s, slab = 0.6, up = { 1, 2.2 }, life = 1.7, spin = 5, open = true })
			Swell.dust(at, LOW and 7 or 16, wide * 0.7, 20, 4.4, tint)
			-- глыбы лежат вокруг, пока земля не сядет
			Swell.rocks(at + V(0, 1, 0), tint, stuff, { n = LOW and 5 or 11, r = 5 * s, speed = 9, size = 2.4 * s, slab = 0.35, up = { 0.8, 1.6 }, life = 2.9, spin = 4 })
			-- крошка разбитого воздуха ещё долго сыплется сверху
			when(0.25, function()
				for i = 1, LOW and 3 or 7 do
					local a = i * 2.4
					kit.puff(at + V(math.cos(a) * wide * 0.7, 9, math.sin(a) * wide * 0.7), LOW and 2 or 5, { color = WHITE, color2 = ICE, size = 0.34, life = 1.5, speed = 9, up = -9 })
				end
			end)
			Swell.dust(at, LOW and 4 or 9, wide * 1.25, 12, 3.6, tint)
		end)
	end
	function Crown.burst() end

	return Crown
end
