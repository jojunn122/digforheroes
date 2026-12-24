-- MAELSTROM CROWN (Hodrek), корона разрезов. Главная картинка: он крутится с бисенто, как метатель молота, и лезвие режет сам воздух. За клинком остаются висеть белые трещины,
-- 12 штук смыкаются вокруг него в зубчатую корону. Последний взмах, и вся корона разом лопается осколками наружу, а земля под ней расходится бороздами.
-- Клинок, поза и трещины живут по одной формуле: S.maelK(время) это номер разреза, Rig.crownAt(номер) это место на стене короны. Поэтому трещина рождается ровно за лезвием.
-- ready: всё от нажатия до распада, burst: только метка, что сервер начал бить. Формы из FxCrownMesh: cutA/B (разрез вверх, вниз), cutrim (тёмный контур), буквы a..e: куски, gash и gashlip: борозды.
-- Трещины между героем и камерой ниже, поэтому его видно всё время.
return function(Fx, kit, lib, Swell)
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
	local LOW = kit.QUALITY < 1
	local HIDE, PI, TAU = CF(0, 1e4, 0), math.pi, math.pi * 2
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
	-- КАМЕННЫЙ КЛЫК: пласт вывернуло из земли наружу. Вылетел с перелётом, постоял, ушёл вниз. a: сторона, r: место, z: рост
	local function fang(g, a, r, z, lean, life, wait)
		local d = V(math.sin(a), 0, math.cos(a))
		when(wait, function()
			local p = ground(g + d * r + V(0, 3, 0))
			local color, mat = kit.stuff(p)
			local base = lie(p, life)
			local h = hold("fang" .. rng:NextInteger(1, 4), color, mat)
			local rot = CFrame.lookAt(Vector3.zero, d) * ANG(-lean, rng:NextNumber(-0.5, 0.5), 0)
			local fat = z * rng:NextNumber(0.85, 1.35)
			Forms.act(life, { h }, function(t, k)
				local up = Forms.over(math.min(1, t / 0.2)) * (1 - ss(0.74, 1, k))
				Forms.put(h, CF(base.p + V(0, -z * 1.1 * (1 - up), 0)) * rot, V(fat, z, fat))
			end)
		end)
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
			Cine.night(0.68, wind + fin.t + 0.3, hex("0A1A33"))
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
			when(wind - 0.16, function()
				if alive(rig) then
					Light.flare(function()
						local tip = rig:bisTip(0.6)
						return tip and tip.Position
					end, 4.5 * s, ICE, 0.26)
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
		for i = 1, LOW and 6 or 12 do
			tail[i] = Light.line("solid", { bright = 1.6, z = 0.1 })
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
		local broke = nil -- когда корона лопнула
		local fly = {}
		local loop, beat = nil, 0
		local look, floor, lift = 0, 0, 0
		local room, hang = rest, rest
		local gone = false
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
				local prev = head
				for i, h in tail do
					local p = g + wall(math.max(0.38, q - i * (LOW and 0.15 or 0.075)), r)
					local f = 1 - i / #tail
					Light.put(h, prev, p, 0.42 * s * (f + 1 / #tail) * live, 0.42 * s * f * live, WHITE, 0.15 + 0.6 * (1 - f), 0.15 + 0.6 * (1 - f) + 0.05)
					prev = p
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
					jolt(0.3 + 0.02 * beat, g)
					-- корона освещает героя: с каждым разрезом ярче
					kit.light(g + V(0, 7 * s, 0) + flatDir(eye().Position - g) * 4 * s, WHITE, 26, 1.2 + 0.2 * beat, beat == n and 1.1 or 0.7)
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
					-- в узкой шахте корона теснее: в стенах её не видно
					room = sum > 2 and rest or math.clamp(Swell.free(g, 7, 16) / 1.12 - 0.4, math.min(birth * 0.72, rest), rest)
				end
				lift += (floor - lift) * math.min(1, dt * 5)
				hang += (room - hang) * math.min(1, dt * 4)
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
					local rad = (birth + (hang - birth) * set) * (1 - 0.07 * calm) * (1 + quake * 0.25 * math.sin(t * 71 + e.i * 2))
					rad *= 1 - 0.36 * steep
					local near = e.near * (1 - steep) -- сверху трещины героя не закрывают
					near *= 0.45 + 0.55 * set
					local mid, amp = 6 * s * (1 - 0.6 * near) * (1 - 0.42 * steep), 6.5 * s * (1 - 0.68 * near) * (1 - 0.42 * steep) * (1 + 0.08 * calm)
					mid += lift * set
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
						for j, b in BITS do
							if LOW and j % 2 == 1 then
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
			Swell.run({ at = g, rows = LOW and 3 or 4, from = 7, life = fin.t - 0.02, rig = rig, calm = 2, move = function(col, u)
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
				Fx.heroSound(heroId, "b3", p, 0.8 + 0.05 * i)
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
			if focus then
				Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.09)
				Cine.punch(9)
				Cine.hold(6, 0.7)
				Cine.quake(0.6 * SOFT, 0.5)
			end
			jolt(1.3, at)
			Fx.heroSound(heroId, "h2", at)
			-- световой короны больше нет, на её месте из земли встаёт каменная: зубцы наклонены наружу. Перед камерой ниже
			local many = LOW and 8 or 15
			local spin = rng:NextNumber(0, TAU)
			local lens = flatDir(eye().Position - at)
			for i = 1, many do
				local a = spin + (i + rng:NextNumber(-0.25, 0.25)) / many * TAU
				local near = ss(0.1, 0.9, V(math.sin(a), 0, math.cos(a)):Dot(lens))
				fang(at, a, rng:NextNumber(6.2, 9.5) * s, (i % 2 == 0 and 6.5 or 4) * rng:NextNumber(0.8, 1.2) * (1 - 0.5 * near) * s, rng:NextNumber(0.35, 0.75), 2.6, 0.03 + rng:NextNumber(0, 0.07))
			end
			-- волна по блокам: прошла наружу, у края они остаются вздыбленными и медленно садятся
			Swell.run({ at = at, rows = LOW and 3 or 5, life = 2.7, rig = rig, move = function(col, tt)
				local x = col.far - 6 - 62 * tt
				local bump = math.exp(-(x / 5) ^ 2) * 5.5 * (1 - col.far / 44)
				local rim = math.exp(-((col.far - wide - 3) / 6) ^ 2)
				local up = ss(0, 0.1, tt - (col.far - 6) / 62) * (1 - ss(1.7, 2.6, tt))
				local bowl = 1 - ss(6, wide, col.far)
				return bump + (rim * (0.8 + 2.2 * col.n) - (0.6 + 2.2 * col.n) * bowl) * up, (0.1 * bump * (x > 0 and 0.4 or -0.4) + (rim * (0.12 + 0.3 * col.n) + bowl * (col.n - 0.5) * 0.5) * up) * 0.8
			end })
			Swell.rocks(at + V(0, 0.6, 0), tint, stuff, { n = LOW and 10 or 26, r = wide * 0.55, speed = 34, size = 2.2 * s, slab = 0.4, up = { 0.5, 1.6 }, life = 1.5 })
			Swell.rocks(at + V(0, 0.6, 0), tint, stuff, { n = LOW and 5 or 12, r = wide * 0.9, speed = 24, size = 2.8 * s, slab = 0.6, up = { 1, 2.2 }, life = 1.7, spin = 5 })
			Swell.dust(at, LOW and 7 or 16, wide * 0.7, 20, 4.4, tint)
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
