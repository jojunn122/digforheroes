-- ЗЕМЛЕТРЯСЕНИЯ HODREK. Здесь раздача скиллов по своим файлам и ульта tsunami (две волны с двух сторон).
-- airbreak: Sky.luau (удар кулаком и огромный шар), maelstrom: Twister.luau (торнадо от бисенто), tremor: Deep.luau (три удара ногой). Землю всем троим двигает Swell.luau.
-- Для ульты и её катсцены: shatter, starburst, seismo, wave, splash.
-- Общие помощники берём из Tide (lib): пул деталей, список действий, обломки. На телефоне частей вдвое меньше.
return function(Fx, part, lib)
	local Quake = {}
	local kit, Drop, Cine, Forms = Fx.kit, Fx.Drop, Fx.Cine, Fx.Forms
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH, FIELD, GLASS = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.ForceField, Enum.Material.Glass
	local WHITE, ICE, SEA, TEAL, ABYSS, NIGHT = hex("FFFFFF"), hex("D6FFFA"), hex("2FE3D6"), hex("128B91"), hex("06333F"), hex("031318")
	local FOAM, DUST, EARTH = hex("E9FBFA"), hex("A89B84"), hex("5B4C3B")
	local LOW = kit.QUALITY < 1
	local HIDE, PI, TAU = CF(0, 1e4, 0), math.pi, math.pi * 2
	local UP = V(0, 1, 0)
	local take, give, act, acting, fling, burstRocks, ring, dome = lib.take, lib.give, lib.act, lib.acting, lib.fling, lib.burstRocks, lib.ring, lib.dome
	local hover, cracks, crown = lib.hover, lib.cracks, lib.crown
	local n1, ss, out3, back, ground, flatDir, along, alive, close, many = lib.n1, lib.ss, lib.out3, lib.back, lib.ground, lib.flatDir, lib.along, lib.alive, lib.close, lib.many
	-- линии силы стягиваются в точку: у Hodrek они бело-бирюзовые
	local implode = function(at, r, life, n, color)
		return lib.implode(at, r, life, n, color, color == SEA and WHITE or SEA)
	end
	local casts = {}
	local Swell = require(script.Parent.Swell)(Fx, kit, lib, part) -- земля ходит волнами
	local Rift = require(script.Parent.Rift)(Fx, kit, lib, Swell) -- трещины в воздухе и в камне, общие
	local Sky = require(script.Parent.Sky)(Fx, kit, lib, Swell, Rift) -- Skybreaker: удар кулаком, из него огромный шар
	local Twister = require(script.Parent.Twister)(Fx, kit, lib, Swell, Rift) -- Maelstrom Crown: торнадо от бисенто
	local Deep = require(script.Parent.Deep)(Fx, kit, lib, Swell, Rift) -- Deepquake: земля как море

	local function eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame or CF()
	end

	---------------------------------------------------------------------------
	-- ТРЕУГОЛЬНИК из двух клиньев: из них собраны осколки воздуха
	local wedges = {}
	local function takeWedge(color, tr, mat)
		local q = table.remove(wedges) or part(V(1, 1, 1), HIDE, color, 1, nil, NEON, "WedgePart")
		q.Color, q.Transparency, q.Material = color, tr, mat or NEON
		return q
	end
	local function giveWedge(q)
		q.Transparency, q.CFrame = 1, HIDE
		if #wedges < 260 then
			table.insert(wedges, q)
		else
			q:Destroy()
		end
	end
	-- a, b, c: вершины вокруг своей середины. Возвращает осколок: put(cf, масштаб), tint, drop
	local function newShard(a, b, c, thick, color, tr, mat)
		local ab, ac, bc = b - a, c - a, c - b
		local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
		if abd > acd and abd > bcd then
			c, a = a, c
		elseif acd > bcd and acd > abd then
			a, b = b, a
		end
		ab, ac, bc = b - a, c - a, c - b
		local right = ac:Cross(ab)
		if right.Magnitude < 1e-3 or bc.Magnitude < 1e-3 then
			return nil
		end
		right = right.Unit
		local up, bk = bc:Cross(right).Unit, bc.Unit
		local h = math.max(0.02, math.abs(ab:Dot(up)))
		local q1, q2 = takeWedge(color, tr, mat), takeWedge(color, tr, mat)
		local s1, s2 = V(thick, h, math.max(0.02, math.abs(ab:Dot(bk)))), V(thick, h, math.max(0.02, math.abs(ac:Dot(bk))))
		local c1, c2 = CFrame.fromMatrix((a + b) / 2, right, up, bk), CFrame.fromMatrix((a + c) / 2, -right, up, -bk)
		local r1, r2 = c1.Rotation, c2.Rotation
		return {
			put = function(cf, k)
				k = math.max(0.02, k or 1)
				q1.Size, q2.Size = V(thick, s1.Y * k, s1.Z * k), V(thick, s2.Y * k, s2.Z * k)
				q1.CFrame, q2.CFrame = cf * CF(c1.Position * k) * r1, cf * CF(c2.Position * k) * r2
			end,
			fade = function(t)
				q1.Transparency, q2.Transparency = t, t
			end,
			tint = function(c)
				q1.Color, q2.Color = c, c
			end,
			drop = function()
				giveWedge(q1)
				giveWedge(q2)
			end,
		}
	end

	---------------------------------------------------------------------------
	-- МЕЛОЧИ
	local function dust(pos, n, size, life, color)
		kit.puff(pos, n, { texture = kit.PUFF, color = color or DUST, color2 = EARTH, size = size, size2 = size * 2.8, tr = 0.5, life = life or 1.6, speed = size * 5, up = 3 })
	end
	local function spray(pos, n, size, speed)
		kit.puff(pos, n, { texture = kit.PUFF, color = WHITE, color2 = hex("9FE9E6"), size = size, size2 = size * 2.4, tr = 0.35, life = 1.5, speed = speed or size * 6, up = -8 })
	end
	-- белое ядро, бирюзовый и прозрачный слой
	local function flash(pos, r, life, tall)
		for i, l in { { WHITE, 0.5, 0 }, { ICE, 0.78, 0.35 }, { SEA, 1.05, 0.62 } } do
			local q = take("egg", l[1], 1)
			acting(life * (0.75 + i * 0.12), "egg", { q }, function(_, k)
				local s = r * l[2] * (0.4 + 1.5 * out3(k))
				q.Size, q.CFrame, q.Transparency = V(s, s * (tall or 0.85), s), CF(pos), l[3] + (1 - l[3]) * k
			end)
		end
	end
	local function column(g, r, h, life, color)
		for i, l in { { WHITE, 0.32, 0.05 }, { color or ICE, 0.66, 0.4 }, { SEA, 1, 0.7 } } do
			local q = take("egg", l[1], 1)
			acting(life, "egg", { q }, function(t, k)
				local w = r * l[2] * (1 + 0.1 * math.sin(t * 31 + i)) * math.sin(math.min(1, k * 1.2 + 0.12) * PI) ^ 0.7
				q.Size, q.CFrame = V(math.max(0.05, w), h * 2 * out3(k * 3), math.max(0.05, w)), CF(g)
				q.Transparency = l[3] + (1 - l[3]) * ss(0.45, 1, k)
			end)
		end
	end
	-- кольцо, стоящее поперёк удара: воздух расходится от кулака
	local function hoop(cf, r0, r1, life, color, w, delay)
		local n = LOW and 7 or 20
		local list = {}
		for i = 1, n do
			list[i] = take("box", color, 1)
		end
		delay = delay or 0
		acting(life + delay, "box", list, function(t)
			if t < delay then
				return
			end
			local k = (t - delay) / life
			local r = r0 + (r1 - r0) * out3(k)
			for i, q in list do
				local a = i / n * TAU
				local wob = 1 + 0.06 * n1(i * 1.7, t * 9)
				q.Size = V(r * TAU / n * 1.08, math.max(0.03, w * (1 - k)), math.max(0.03, w * 0.5 * (1 - k)))
				q.CFrame = cf * ANG(0, 0, a) * CF(0, r * wob, 0)
				q.Transparency = close(q.CFrame.Position, 5 + w) and 1 or k * k
			end
		end)
	end
	-- СКОЛЬКО ТРЯСКИ ОСТАВИТЬ. Владельцу её было слишком много: на ульте вдвое слабее. У остальных скиллов своя доля в их файлах (SOFT).
	-- Катсцену это не меняет: там всегда 1
	local SOFT = { tsunami = 0.5 }
	-- сдвиг камеры растёт как квадрат силы, поэтому корень: доля относится к самому сдвигу
	local function jolt(k, pos, soft)
		Fx.addShake(k * math.sqrt(soft), pos)
	end
	-- экран: тряска всем рядом, остальное только своему
	-- soft: какую долю тряски оставить (SOFT ниже). Свет и стоп-кадр от неё не зависят
	local function feel(pos, shake, stop, focus, soft)
		jolt(shake, pos, soft)
		Fx.addGlow(shake * 0.55, pos)
		if focus then
			if stop > 0 then
				Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + stop)
			end
			Cine.impact(math.min(1, shake * 0.8))
			Cine.punch(5 * shake * math.sqrt(soft))
		end
	end
	-- кого обводит кадр тушью: модель с оружием и живой скин
	local function bodies(rig)
		local out = { rig.model }
		local skin = rig.bare and rig.realBody and rig.realBody()[1]
		if skin and skin.Parent then
			table.insert(out, skin.Parent)
		end
		return out
	end
	local function feetOf(rig)
		local stand = rig.frames.root
		return stand.Position
	end
	local function fist(rig, side)
		local p, arm = rig.frames[side == "L" and "gripL" or "gripR"], rig.frames["fore" .. side] or rig.frames["arm" .. side]
		-- модель ещё не посчитала кулаки: берём конец руки
		return (p or (arm * CF(0, -1.5 * rig.scale, 0)).Position) - arm.UpVector * 0.25 * rig.scale
	end

	---------------------------------------------------------------------------
	-- ТРЕСНУВШИЙ ВОЗДУХ. Паутина трещин висит перед кулаком, вогнутая от удара, дрожит, потом куски воздуха вылетают вперёд.
	-- cf: середина, -Z: куда били. R: радиус. o: hold (сколько держится), delay, thin (без осколков)
	local function shatter(cf, R, o)
		o = o or {}
		local hold, delay = o.hold or 0.62, o.delay or 0
		-- телефон: вторую, тонкую паутину позади первой не рисуем
		if LOW and o.thin and delay > 0 then
			return
		end
		local n = LOW and 7 or o.n or 13
		local RAD = LOW and { 0.32, 1 } or { 0.13, 0.34, 0.63, 1 }
		local m = #RAD
		local pts = {}
		for i = 1, n do
			local a = i / n * TAU + rng:NextNumber(-0.17, 0.17)
			pts[i] = {}
			for j = 1, m + 2 do
				a += rng:NextNumber(-0.11, 0.11)
				local f = (RAD[j] or RAD[m] * (1 + (j - m) * 0.34)) * rng:NextNumber(0.86, 1.14)
				pts[i][j] = V(math.cos(a) * f * R, math.sin(a) * f * R, -0.4 * R * math.max(0, 1 - f) ^ 2)
			end
		end
		-- линии: белая сердцевина, вокруг бирюзовый свет, позади тёмная подложка: видно и на светлом небе
		local lines = {}
		local function line(a, b, w, from, ink)
			local d = b - a
			local L = { a = a, d = d, w = w, from = from, len = d.Magnitude, core = take("box", WHITE, 1), glow = ink and take("box", SEA, 1) or nil }
			L.cf = CFrame.lookAt(Vector3.zero, d, math.abs(d.Unit.Z) > 0.9 and UP or V(0, 0, 1))
			if ink and not o.thin and not LOW then
				L.ink = take("box", NIGHT, 1, SMOOTH)
			end
			table.insert(lines, L)
		end
		for i = 1, n do
			local prev = V(0, 0, -0.4 * R)
			for j = 1, m + 2 do
				local p = pts[i][j]
				if j <= m or i % 2 == 0 or rng:NextNumber() < 0.4 then
					line(prev, p, R * 0.023 * (o.thin and 0.5 or 1) * (1.3 - 0.17 * j), (j - 1) / (m + 2), j <= (LOW and 1 or 3))
				end
				-- веточка вбок
				if j >= 2 and j <= m and rng:NextNumber() < (LOW and 0.2 or 0.55) then
					local side = (p - prev):Cross(V(0, 0, 1)).Unit * (rng:NextNumber() < 0.5 and 1 or -1)
					line(p, p + (p - prev) * 0.35 + side * R * 0.13, R * 0.012, j / (m + 2))
				end
				prev = p
			end
			for j = 1, m do
				if j < m or i % 4 ~= 0 then
					line(pts[i][j], pts[i % n + 1][j], R * 0.015 * (o.thin and 0.6 or 1) * (1.3 - 0.15 * j), (j + 0.5) / (m + 2), j == 1)
				end
			end
		end
		-- куски воздуха между трещинами
		local shards = {}
		if not o.thin then
			for i = 1, n do
				local i2 = i % n + 1
				for j = 2, m do
					local inA, inB = j == 1 and V(0, 0, -0.4 * R) or pts[i][j - 1], j == 1 and V(0, 0, -0.4 * R) or pts[i2][j - 1]
					local tris = j == 1 and { { inA, pts[i][1], pts[i2][1] } } or { { inA, pts[i][j], pts[i2][j] }, { inA, inB, pts[i2][j] } }
					for _, t in tris do
						local mid = (t[1] + t[2] + t[3]) / 3
						local sh = newShard(t[1] - mid, t[2] - mid, t[3] - mid, 0.06, rng:NextNumber() < 0.4 and WHITE or ICE, 1, SMOOTH)
						if sh then
							table.insert(shards, { s = sh, at = mid, tr = rng:NextNumber(0.45, 0.88), v = V(mid.X * 1.1, mid.Y * 1.1 + 3, -rng:NextNumber(12, 34)) , w = rng:NextUnitVector() * rng:NextNumber(2, 9), late = 0.1 * j * rng:NextNumber(0.4, 1.4) })
						end
					end
				end
			end
		end
		local life = delay + hold + (o.thin and 0.3 or 1.15)
		act(life, function(t0)
			local t = t0 - delay
			if t < 0 then
				return
			end
			local front = out3(t / 0.11) * 1.05
			local buzz = 0.07 * (1 - ss(0.1, hold, t)) + 0.018
			local at = cf * CF(n1(t * 31, 1) * buzz * R * 0.35, n1(t * 33, 2) * buzz * R * 0.35, 0)
			local gone = ss(hold, hold + 0.26, t)
			local beat = 1 + 0.5 * math.max(0, math.sin(t * 38)) * (1 - gone)
			for _, L in lines do
				local f = math.clamp((front - L.from) * 6, 0, 1)
				local show = f > 0 and gone < 1
				local c = at * CF(L.a + L.d * f * 0.5) * L.cf
				local w = L.w * beat * (1 - 0.6 * gone)
				L.core.Size, L.core.CFrame, L.core.Transparency = V(w, w, L.len * f * 1.03), c, show and gone or 1
				L.core.Color = Quake.inked and NIGHT or WHITE
				if L.glow then
					L.glow.Size, L.glow.CFrame, L.glow.Transparency = V(w * 2.4, w * 0.7, L.len * f * 1.05), c, show and 0.7 + 0.3 * gone or 1
				end
				if L.ink then
					L.ink.Size, L.ink.CFrame, L.ink.Transparency = V(w * 4.2, 0.02, L.len * f * 1.02), c, show and 0.35 + 0.65 * gone or 1
				end
			end
			for _, e in shards do
				local u = t - hold - e.late
				if u <= 0 then
					local on = ss(0.05, 0.16, t)
					e.s.put(at * CF(e.at), 0.97)
					e.s.fade(1 - (1 - e.tr) * on)
				else
					local p = e.at + e.v * u * (1 - 0.25 * u)
					e.s.put(CF(0, -16 * u * u, 0) * cf * CF(p) * ANG(e.w.X * u, e.w.Y * u, e.w.Z * u), 1 - 0.55 * u)
					e.s.fade(math.min(1, (u < 0.12 and 0.1 or 0.35) + 0.65 * ss(0.25, 0.95, u)))
				end
			end
		end, function()
			for _, L in lines do
				give("box", L.core)
				if L.glow then
					give("box", L.glow)
				end
				if L.ink then
					give("box", L.ink)
				end
			end
			for _, e in shards do
				e.s.drop()
			end
		end)
	end

	-- ШАР ТРЕЩИН: воздух лопается во все стороны. up: только верхняя половина
	local function starburst(pos, R, life, o)
		o = o or {}
		local n = LOW and 10 or o.n or 20
		local rays = {}
		for i = 1, n do
			-- равномерно по сфере
			local y = 1 - (i - 0.5) / n * (o.up and 1 or 2)
			local a, r = i * 2.39996, math.sqrt(math.max(0, 1 - y * y))
			local d = (V(math.cos(a) * r, y, math.sin(a) * r) + rng:NextUnitVector() * 0.16).Unit
			local prev = d * R * 0.12
			local segs = {}
			for j = 1, 3 do
				local p = (d + rng:NextUnitVector() * 0.13 * j).Unit * R * ({ 0.42, 0.72, 1.05 })[j] * rng:NextNumber(0.85, 1.15)
				local v = p - prev
				table.insert(segs, { a = prev, d = v, len = v.Magnitude, cf = along(Vector3.zero, v.Unit), j = j, core = take("box", WHITE, 1), glow = take("box", SEA, 1) })
				prev = p
			end
			rays[i] = segs
		end
		local shards = {}
		for i = 1, many(o.shards or 26) do
			local s = R * rng:NextNumber(0.1, 0.26)
			local u = rng:NextUnitVector()
			if o.up then
				u = V(u.X, math.abs(u.Y), u.Z)
			end
			local sh = newShard(V(-s, -s * 0.5, 0), V(s * rng:NextNumber(0.6, 1), -s * 0.4, 0), V(s * rng:NextNumber(-0.4, 0.4), s, 0), 0.06, i % 3 == 0 and WHITE or ICE, 1, SMOOTH)
			if sh then
				table.insert(shards, { s = sh, d = u, v = R * rng:NextNumber(1.2, 2.6), w = rng:NextUnitVector() * 8 })
			end
		end
		act(life, function(t, k)
			local front, gone = out3(t / 0.12) * 3.2, ss(0.4, 0.8, k)
			for _, segs in rays do
				for _, L in segs do
					local f = math.clamp(front - L.j + 1, 0, 1)
					local w = R * 0.03 * (1.3 - 0.3 * L.j) * (1 - 0.7 * gone) * (1 + 0.35 * math.sin(t * 47 + L.j))
					local c = CF(pos + L.a + L.d * f * 0.5) * L.cf
					L.core.Size, L.core.CFrame, L.core.Transparency = V(w, L.len * f * 1.03, w), c, f > 0 and gone or 1
					L.glow.Size, L.glow.CFrame, L.glow.Transparency = V(w * 2.6, L.len * f, w * 2.6), c, f > 0 and 0.68 + 0.32 * gone or 1
				end
			end
			for _, e in shards do
				local p = pos + e.d * (R * 0.3 + e.v * t * (1 - 0.35 * math.min(1, t))) - UP * 14 * t * t
				e.s.put(CF(p) * ANG(e.w.X * t, e.w.Y * t, e.w.Z * t), 1 - 0.5 * k)
				e.s.fade(0.25 + 0.75 * ss(0.3, 1, k))
			end
		end, function()
			for _, segs in rays do
				for _, L in segs do
					give("box", L.core)
					give("box", L.glow)
				end
			end
			for _, e in shards do
				e.s.drop()
			end
		end)
	end

	---------------------------------------------------------------------------
	-- СЕЙСМОГРАФ: по земле расходится кольцо столбиков, их высота дрожит, как запись землетрясения
	local function seismo(g, r0, r1, life, amp, o)
		o = o or {}
		local n = LOW and 18 or o.n or 52
		local list = {}
		for i = 1, n do
			list[i] = take("box", i % 4 == 0 and WHITE or i % 2 == 0 and ICE or SEA, 1)
		end
		local seed, delay = rng:NextNumber(0, 50), o.delay or 0
		acting(life + delay, "box", list, function(t)
			if t < delay then
				return
			end
			local k = (t - delay) / life
			local r = r0 + (r1 - r0) * out3(k)
			local amp2 = amp * (1 - k) ^ 0.8 * math.min(1, k * 12)
			for i, q in list do
				local a = i / n * TAU
				local v = math.abs(n1(i * 2.7 + seed, t * 13)) ^ 1.4 + 0.25 * math.max(0, math.sin(i * 0.9 + t * 26))
				local h = 0.12 + amp2 * v * 1.5
				q.Size = V(0.24 * (1 - 0.4 * k), h, math.min(0.6, r * TAU / n * 0.45))
				q.CFrame = CF(g) * ANG(0, -a, 0) * CF(r + 0.4 * n1(i, seed), h * 0.42, 0) * ANG(0, 0, -0.18)
				q.Transparency = close(q.CFrame.Position, 4 + h * 0.5) and 1 or ss(0.35, 1, k)
			end
		end)
	end

	---------------------------------------------------------------------------
	-- ПУЗЫРЬ ЗЕМЛЕТРЯСЕНИЯ: стекло гнёт всё, что за ним, край светится, внутри белое ядро, по поверхности ходят трещины. at(t): место, радиус, nil = конец
	-- big: летящий шар, плотный и яркий
	local function bubble(at, life, done, big)
		local lens, rim, rim2 = take("ball", big and SEA or ICE, big and 0.45 or 0.72, big and SMOOTH or GLASS), take("ball", SEA, 0, FIELD), take("ball", WHITE, 0.35, FIELD)
		local core, halo = take("egg", WHITE), take("egg", SEA, big and 0.5 or 0.72)
		local arcs = {}
		for i = 1, LOW and 2 or 7 do
			local segs = {}
			local base = ANG(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
			for j = 1, 6 do
				segs[j] = { q = take("box", j % 3 == 0 and SEA or WHITE, 1), a = j * 0.34, k = rng:NextNumber(-0.22, 0.22) }
			end
			arcs[i] = { segs = segs, base = base, w = rng:NextUnitVector() * 3 }
		end
		act(life, function(t)
			local pos, r = at(t)
			if not pos then
				return true
			end
			r = math.max(0.05, r)
			local beat = 0.5 + 0.5 * math.sin(t * 34)
			local jit = rng:NextUnitVector() * r * 0.025
			lens.Size, lens.CFrame = Vector3.one * r * 1.94, CF(pos + jit)
			rim.Size, rim.CFrame = Vector3.one * r * (2.06 + 0.06 * beat), CF(pos + jit)
			rim2.Size, rim2.CFrame = Vector3.one * r * (2.3 + 0.18 * (1 - beat)), CF(pos)
			core.Size, core.CFrame = Vector3.one * r * (0.62 + 0.12 * beat), CF(pos)
			halo.Size, halo.CFrame = Vector3.one * r * (1.15 + 0.16 * beat), CF(pos)
			for i, e in arcs do
				local on = math.sin(t * 13 + i * 2.1) > -0.35
				local c = CF(pos + jit) * ANG(e.w.X * t, e.w.Y * t, e.w.Z * t) * e.base
				for j, sg in e.segs do
					local a = sg.a
					local p, p2 = V(math.cos(a), sg.k, math.sin(a)).Unit * r * 1.01, V(math.cos(a + 0.34), (e.segs[j + 1] or e.segs[1]).k, math.sin(a + 0.34)).Unit * r * 1.01
					sg.q.Size = V(r * 0.05, r * 0.05, (p2 - p).Magnitude * 1.05)
					sg.q.CFrame = c * CFrame.lookAt((p + p2) / 2, p2)
					sg.q.Transparency = on and 0 or 1
				end
			end
			Fx.keepGlow(0.35, pos)
		end, function()
			for _, q in { lens, rim, rim2 } do
				give("ball", q)
			end
			give("egg", core)
			give("egg", halo)
			for _, e in arcs do
				for _, sg in e.segs do
					give("box", sg.q)
				end
			end
			if done then
				done()
			end
		end)
	end

	-- ВОТКНУЛ БИСЕНТО: звон, кольцо, трещины, земля подпрыгнула
	local function plant(rig, g, k, heroId, focus, soft)
		local at = rig.bisCf and ground(V(rig.bisCf.Position.X, g.Y + 1, rig.bisCf.Position.Z)) or g
		flash(at + V(0, 0.4, 0), 1.7 * k, 0.24)
		ring(at, 0.4, 6 * k, 0.45, WHITE, { h = 0.7, w = 0.7, n = 12 })
		seismo(at, 0.6, 7.5 * k, 0.6, 1.5, { n = 40 })
		cracks(at, 7, 3.2 * k, 2.2, SEA)
		crown(at, 1.4 * k, 6, 1.1 * k, 1.5)
		burstRocks(at, 9, 20, 0.7 * k)
		dust(at + V(0, 0.6, 0), 6, 1.5 * k)
		Fx.heroSound(heroId, "pl", at)
		jolt(0.62, at, soft)
		if focus then
			Cine.punch(3 * math.sqrt(soft))
		end
	end
	local function plantAt(c, t, k, heroId, focus, soft)
		task.delay(t, function()
			if alive(c.rig) then
				plant(c.rig, ground(feetOf(c.rig)), k, heroId, focus, soft)
			end
		end)
	end

	---------------------------------------------------------------------------

	---------------------------------------------------------------------------
	-- ВОЛНА ЦУНАМИ: поверхность из полос по изгибу гребня. Внизу тёмная толща, выше просвечивает бирюза, на губе пена.
	-- W: ширина, M, COLS: сколько полос. Возвращает put(cf, h, curl, t, show): cf (низ волны, -Z: куда идёт), curl 0 (вал) .. 1 (закрутилась)
	local function wave(W, COLS, o)
		o = o or {}
		local M, BACK = LOW and 5 or o.rows or 11, LOW and 1 or 3
		local dx = W / COLS
		local cells, lips, streaks, toe = {}, {}, {}, {}
		for i = 1, COLS do
			cells[i] = {}
			for j = 1, M + BACK do
				cells[i][j] = take("box", TEAL, 1, SMOOTH)
			end
		end
		for i = 1, COLS * (LOW and 1 or 2) do
			lips[i] = { q = take("egg", i % 3 == 0 and hex("C9F4F1") or FOAM, 1, i % 2 == 0 and NEON or SMOOTH), x = (rng:NextNumber() + i - 1) / (COLS * (LOW and 1 or 2)) - 0.5, s = rng:NextNumber(0.6, 1.25), seed = i * 1.9 }
			toe[i] = { q = take("egg", i % 2 == 0 and FOAM or hex("B7EDEA"), 1, SMOOTH), x = (rng:NextNumber() + i - 1) / (COLS * (LOW and 1 or 2)) - 0.5, s = rng:NextNumber(0.6, 1.3), seed = i * 2.7 }
		end
		for i = 1, LOW and 14 or o.streaks or 46 do
			streaks[i] = { q = take("box", i % 4 == 0 and SEA or FOAM, 1), x = rng:NextNumber(-0.49, 0.49), u = rng:NextNumber(), v = rng:NextNumber(0.35, 0.8), len = rng:NextNumber(0.05, 0.13), w = rng:NextNumber(0.03, 0.1) }
		end
		-- точка лица волны: u 0 (низ) .. 1 (край губы). Возвращает вперёд, вверх в долях высоты
		local function face(u, curl)
			local a = u * (PI * (0.86 + 0.66 * curl))
			local push = 0.3 + 0.7 * curl
			local x = 0.34 - 0.52 * math.sin(a) * (a < PI and push or 1.25)
			local y = 0.52 - 0.52 * math.cos(a)
			-- подошва тянется вперёд
			return x + 0.62 * (1 - u) ^ 5, y * (a > PI and 1 or 1)
		end
		local function height(x, h, t)
			return h * (1 + 0.13 * n1(x * 3.4 + 4, t * 0.7) + 0.05 * n1(x * 11, t * 2.1)) * (1 - 0.45 * math.abs(x * 2) ^ 5)
		end
		local w = {}
		function w.put(cf, h, curl, t, show)
			local hide = 1 - show
			for i, col in cells do
				local x = (i - 0.5) / COLS - 0.5
				local hi = height(x, h, t)
				local cu = math.clamp(curl + 0.16 * n1(x * 4.2, t * 0.9), 0, 1)
				local lag = h * 0.12 * n1(x * 2.6 + 7, t * 0.5)
				local function at(u)
					local f, y = face(u, cu)
					return V(x * W, y * hi, -(f * hi + lag))
				end
				local p = at(0)
				for j = 1, M do
					local u = j / M
					local p2 = at(u)
					local q = col[j]
					local d = p2 - p
					q.Size = V(dx * 1.06, d.Magnitude * 1.14, h * 0.035)
					q.CFrame = cf * CFrame.fromMatrix((p + p2) / 2, V(1, 0, 0), d.Unit)
					-- цвет: глубина, просвет у гребня, полосы пены бегут вверх
					local um = u - 0.5 / M
					local c = um < 0.45 and ABYSS:Lerp(TEAL, um / 0.45) or TEAL:Lerp(hex("4FE9DE"), math.min(1, (um - 0.45) / 0.33))
					c = c:Lerp(NIGHT, 0.2 * math.max(0, n1(i * 0.8, t * 1.1 + j * 0.4)))
					local foam = math.max(ss(0.8, 1, um), 0.75 * ss(0.3, 0.75, n1(i * 1.37, um * 5 - t * 2.6)), 0.8 * (1 - ss(0, 0.13, um)))
					q.Color = c:Lerp(FOAM, foam * 0.92)
					q.Transparency = hide
					p = p2
				end
				-- спина волны
				local top = at(math.min(1, 1 / (0.86 + 0.66 * cu)))
				p = top
				for j = 1, BACK do
					local s = j / BACK
					local p2 = V(x * W, top.Y * (1 - s) ^ 1.35, top.Z + h * 1.7 * s)
					local d = p2 - p
					local q = col[M + j]
					q.Size = V(dx * 1.06, d.Magnitude * 1.1, h * 0.05)
					q.CFrame = cf * CFrame.fromMatrix((p + p2) / 2, V(1, 0, 0), d.Unit)
					q.Color = (j == 1 and hex("7FE3DD") or j == 2 and TEAL or ABYSS)
					q.Transparency = hide
					p = p2
				end
			end
			for _, e in lips do
				local hi = height(e.x, h, t)
				local cu = math.clamp(curl + 0.16 * n1(e.x * 4.2, t * 0.9), 0, 1)
				local f, y = face(1.0 + 0.02 * n1(e.seed, t * 3), cu)
				local s = h * 0.13 * e.s * (0.8 + 0.4 * n1(e.seed, t * 4))
				e.q.Size, e.q.CFrame = V(s * 1.5, s, s * 1.2), cf * CF(e.x * W, y * hi, -(f * hi + h * 0.12 * n1(e.x * 2.6 + 7, t * 0.5)))
				e.q.Transparency = close(e.q.CFrame.Position, s + 7) and 1 or hide
			end
			for _, e in toe do
				local s = h * 0.17 * e.s * (0.8 + 0.35 * n1(e.seed, t * 3.4))
				e.q.Size, e.q.CFrame = V(s * 1.8, s, s * 1.4), cf * CF(e.x * W, s * 0.25 + h * 0.03 * math.abs(math.sin(t * 7 + e.seed)), -(h * (1.0 + 0.09 * n1(e.seed, t * 2))))
				e.q.Transparency = close(e.q.CFrame.Position, s + 7) and 1 or hide
			end
			for _, e in streaks do
				local u = (e.u + t * e.v) % 1
				local hi = height(e.x, h, t)
				local f, y = face(u, curl)
				local f2, y2 = face(math.min(1, u + e.len), curl)
				local a, b = V(e.x * W, y * hi, -(f * hi + h * 0.05)), V(e.x * W, y2 * hi, -(f2 * hi + h * 0.05))
				local d = b - a
				if d.Magnitude > 0.01 then
					e.q.Size = V(h * e.w * 0.35, d.Magnitude, h * 0.02)
					e.q.CFrame = cf * CFrame.fromMatrix((a + b) / 2, V(1, 0, 0), d.Unit)
				end
				e.q.Transparency = 1 - 0.8 * math.sin(u * PI) ^ 0.5 * show
			end
		end
		function w.drop()
			for _, col in cells do
				for _, q in col do
					give("box", q)
				end
			end
			for _, set in { lips, toe } do
				for _, e in set do
					give("egg", e.q)
				end
			end
			for _, e in streaks do
				give("box", e.q)
			end
		end
		return w
	end

	-- ВСПЛЕСК: корона струй, столб воды, пена катится кругом, брызги, потом дождь
	local function splash(g, R, k)
		flash(g + V(0, R * 0.25, 0), R * 0.9, 0.5)
		local jets = {}
		local n = LOW and 9 or 46
		for i = 1, n do
			local inner = i % 3 == 0
			local a = i / n * TAU + rng:NextNumber(-0.1, 0.1)
			jets[i] = { q = take("egg", i % 4 == 0 and SEA or i % 2 == 0 and FOAM or hex("A9F0EB"), 1, i % 4 == 0 and SMOOTH or NEON), d = V(math.cos(a), 0, math.sin(a)), h = R * (inner and rng:NextNumber(1.9, 2.9) or rng:NextNumber(0.9, 1.7)), r = R * (inner and 0.12 or rng:NextNumber(0.3, 0.5)), out = inner and 0.12 or rng:NextNumber(0.35, 0.7), late = inner and 0 or rng:NextNumber(0, 0.12) }
		end
		act(1.9, function(t)
			for _, e in jets do
				local u = (t - e.late) / 1.6
				if u <= 0 or u >= 1 then
					e.q.Transparency = 1
					continue
				end
				-- струя взлетает, тянется, падает
				local top = e.h * math.sin(math.min(1, u * 1.08) ^ 0.62 * PI)
				local tail = e.h * math.max(0, math.sin(math.clamp(u - 0.2, 0, 1) ^ 0.7 * PI)) * 0.75 * ss(0.3, 0.8, u)
				local base = g + e.d * (e.r + R * e.out * u)
				local a, b = base + V(0, tail, 0), base + e.d * R * e.out * 0.5 * math.sin(u * PI) + V(0, top, 0)
				local v = b - a
				if v.Magnitude > 0.1 then
					local wide = R * 0.13 * (1 - 0.5 * u)
					e.q.Size, e.q.CFrame = V(wide, v.Magnitude * 1.15, wide), along((a + b) / 2, v.Unit)
				end
				e.q.Transparency = 0.05 + 0.95 * ss(0.55, 1, u)
			end
		end, function()
			for _, e in jets do
				give("egg", e.q)
			end
		end)
		column(g, R * 0.7, R * 3.1, 1.2, FOAM)
		-- пена и вода катятся во все стороны
		local list = {}
		local m = LOW and 11 or 64
		for i = 1, m do
			list[i] = { q = take("egg", i % 3 == 0 and hex("8FE6E1") or FOAM, 1, SMOOTH), a = i / m * TAU + rng:NextNumber(-0.08, 0.08), s = rng:NextNumber(0.7, 1.3), d = rng:NextNumber(0.6, 1.2) }
		end
		act(1.9, function(t, f)
			for i, e in list do
				local far, s = R * (0.35 + 2.1 * out3(f)) * e.d, R * 0.15 * e.s * (0.5 + 0.8 * math.sin(math.min(1, f * 1.1) * PI))
				e.q.Size, e.q.CFrame = V(s * 1.2, math.max(0.05, s * (0.8 + 0.3 * n1(i, t * 3))), s * 1.7), CF(g + V(math.cos(e.a) * far, s * 0.2, math.sin(e.a) * far)) * ANG(0, -e.a, 0)
				e.q.Transparency = close(e.q.CFrame.Position, s + 9) and 1 or 0.08 + 0.92 * ss(0.4, 1, f)
			end
		end, function()
			for _, e in list do
				give("egg", e.q)
			end
		end)
		ring(g, R * 0.2, R * 2.4, 0.8, WHITE, { h = 2.2 * k, w = 2 * k, n = 20 })
		ring(g, R * 0.2, R * 2, 1, SEA, { h = 1.4 * k, w = 3 * k, delay = 0.12, tr = 0.3, n = 20 })
		dome(g, R * 0.3, R * 2.1, 0.7, ICE)
		for i = 1, LOW and 10 or 46 do
			local a, v = rng:NextNumber(0, TAU), rng:NextNumber(12, 40) * math.sqrt(k)
			fling(g + V(0, R * rng:NextNumber(0.2, 0.8), 0), V(math.cos(a) * v, rng:NextNumber(26, 62) * math.sqrt(k), math.sin(a) * v), V(0.3, rng:NextNumber(0.6, 1.6), 0.3) * k, i % 3 == 0 and SEA or FOAM, NEON, { floor = g.Y, life = rng:NextNumber(1.2, 2) })
		end
		spray(g + V(0, R * 0.3, 0), 30, R * 0.28, R * 1.6)
		spray(g + V(0, R * 0.9, 0), 20, R * 0.24, R * 1.2)
		kit.light(g + V(0, R * 0.5, 0), ICE, 60, 9, 0.9)
		-- дождь из брызг
		for j = 1, LOW and 3 or 12 do
			task.delay(0.55 + 0.1 * j, function()
				for _ = 1, LOW and 2 or 4 do
					local a, d = rng:NextNumber(0, TAU), R * 1.7 * math.sqrt(rng:NextNumber())
					local q = take("box", ICE, 0.35)
					local at = ground(g + V(math.cos(a) * d, 0, math.sin(a) * d))
					acting(0.3, "box", { q }, function(_, f)
						q.Size, q.CFrame = V(0.08, 2.4, 0.08), CF(at + V(0, R * 1.3 * (1 - f) + 1.2, 0))
					end)
				end
			end)
		end
	end

	-- ШУБА РВЁТСЯ: куски ткани, меха и пуговицы летят в стороны и, кружась, падают
	local function rags(rig, k)
		local J, s = rig.frames, rig.scale
		local cloth = { hex("F1F1EC"), hex("84243C"), hex("D9DBE0"), hex("EDB544"), hex("FFFFFF") } -- белый плащ, винная подкладка, золото
		for i = 1, LOW and 9 or 34 do
			local x = i % 2 == 0 and 1 or -1
			local from = (J.torso * CF(x * rng:NextNumber(0.5, 1.5) * s, rng:NextNumber(-0.8, 1.2) * s, rng:NextNumber(-0.8, 1) * s)).Position
			local out = (J.torso.RightVector * x * rng:NextNumber(0.6, 1.5) + UP * rng:NextNumber(0.1, 1) - J.torso.LookVector * rng:NextNumber(-0.5, 0.9)) * rng:NextNumber(9, 24) * k
			local fur = i % 5 == 0
			local q = take(fur and "egg" or "box", cloth[fur and 5 or i % 9 == 1 and 4 or i % 3 + 1], 0, Enum.Material.Fabric)
			local size = fur and Vector3.one * rng:NextNumber(0.25, 0.5) * s or V(rng:NextNumber(0.35, 1), 0.07, rng:NextNumber(0.3, 0.8)) * s
			local w, seed, pos = rng:NextUnitVector() * rng:NextNumber(4, 11), i * 1.7, from
			acting(2.4, fur and "egg" or "box", { q }, function(t, f, dt)
				-- быстро вылетает, потом парит, как ткань
				out *= math.exp(-dt * 2.3)
				pos += (out + V(n1(seed, t * 1.4) * 5, -5.5 * math.min(1, t * 1.5) + 2.5 * n1(seed + 5, t * 1.8), 0)) * dt
				q.Size = size * (1 - ss(0.8, 1, f))
				q.CFrame = CF(pos) * ANG(w.X * t * 0.7, w.Y * t * 0.5, w.Z * t * 0.7)
				-- лоскут у самой камеры закрыл бы весь кадр
				q.Transparency = (eye().Position - pos).Magnitude < 2.2 + 1.2 * s and 1 or 0
			end)
		end
	end
	Quake.shatter, Quake.starburst, Quake.wave, Quake.splash, Quake.rags, Quake.seismo, Quake.flash, Quake.column, Quake.spray, Quake.bodies = shatter, starburst, wave, splash, rags, seismo, flash, column, spray, bodies

	---------------------------------------------------------------------------
	-- ФОРМЫ
	local function hold(name, color, mat, tr)
		local h = Forms.take(name, color, mat or NEON, tr or 0)
		Forms.put(h, HIDE, Vector3.one)
		return h
	end
	local function surge(base, r0, r1, h, life, wait)
		Forms.blow("surge", { core = WHITE, color = SEA, edge = ABYSS, edgeTr = 0, life = life, wait = wait, at = function(q)
			local r = r0 + (r1 - r0) * (1 - (1 - q) ^ 2.4)
			return CF(base.p), V(r, h, r)
		end })
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ
	function Quake.swing(rig, kind, shapes, wind, heroId, focus, lite)
		local stand = rig.frames.root
		if not stand then
			return
		end
		local s = shapes[1]
		local k = math.clamp(rig.scale, 1, 2.2)
		local feet = ground(stand.Position + V(0, 1, 0))
		local dir = flatDir(s.d or stand.LookVector)
		local c = { rig = rig, t0 = os.clock(), dir = dir, feet = feet, k = k }
		casts[shapes] = c
		rig.aim, rig.aimT = nil, 0
		rig.strikeY = s.d and s.d.Y or 0 -- Skybreaker бьёт и вниз
		rig:dance(kind, wind, dir, kind == "airbreak" and shapes[#shapes].t - 0.03 or nil)
		if kind == "airbreak" then
			return Sky.ready(c, shapes, wind, heroId, focus)
		elseif kind == "maelstrom" then
			return Twister.ready(c, shapes, wind, heroId, focus)
		elseif kind == "tremor" then
			return Deep.ready(c, shapes, wind, heroId, focus)
		end
		if not lite then
			if focus then
				Cine.dim(1, math.max(0.55, wind))
			end
			plantAt(c, wind - 0.02, k, heroId, focus, s.stage and 1 or SOFT[kind])
			hover(feet, 9 * k, wind + 2.4, 26, 2.2)
		end
	end

	---------------------------------------------------------------------------


	-- shapes[1].off: катсцену пропустили. shapes[1].stage: идёт на сцене, волны и столкновение там рисует TsunamiScene
	-- lite: удар идёт в катсцене. Как только она закрылась (SKIP), в мире снова видно всё
	local function tsunami(shapes, c, heroId, focus, lite)
		local rig = c and c.rig
		local k = c and c.k or 1
		local stage = shapes[1].stage
		local soft = stage and 1 or SOFT.tsunami
		local function quiet()
			return shapes[1].off or lite and Fx.Scene.active
		end
		local function at(t, fn)
			task.delay(t, function()
				if not shapes[1].off then
					fn()
				end
			end)
		end
		local crash, W = nil, 27
		for _, s in shapes do
			if s.crash then
				crash, W = s, s.W
			end
		end
		at(S.TsuTear, function()
			if not alive(rig) then
				return
			end
			if not rig.bare or stage then
				rig:showCoat(false)
				if not quiet() then
					rags(rig, 1)
				end
				task.delay(S.TsuHit - S.TsuTear + 1.6, function()
					if alive(rig) and not rig.bare and not stage then
						rig:showCoat(true)
					end
				end)
			end
			if quiet() then
				return
			end
			rig.gust = 1.3
			local p = rig.frames.torso.Position
			local g = ground(p)
			dome(p, 0.6, 9 * k, 0.45, ICE)
			ring(g, 0.6, 12 * k, 0.55, WHITE, { h = 0.9, w = 1 })
			seismo(g, 1, 11 * k, 0.8, 2)
			dust(g + V(0, 0.6, 0), 8, 1.8)
			feel(p, 0.75, stage and 0 or 0.05, focus, soft)
			Fx.heroSound(heroId, "t4", p)
		end)
		-- сжимает кулаки
		at(S.TsuTear + 1, function()
			if quiet() or not alive(rig) then
				return
			end
			local span = S.TsuPunch - S.TsuTear - 1
			local g = ground(feetOf(rig))
			hover(g, 8 * k, span + 0.2, 26, 3.2 * k)
			cracks(g, 9, 6 * k, 3.4, SEA)
			for _, side in { "L", "R" } do
				bubble(function(t)
					return alive(rig) and fist(rig, side), k * (0.25 + 0.75 * ss(0, span, t)) * (1 + 0.1 * math.sin(t * 46))
				end, span)
				implode(function()
					return alive(rig) and fist(rig, side) or nil
				end, 9 * k, span, 22, side == "L" and SEA or ICE)
			end
			Fx.heroSound(heroId, "g3", g, 0.8)
			act(span, function(t, f)
				jolt(0.15 + 0.35 * f, g, soft)
				if focus and not stage then
					Cine.squeeze(0.7 * f * (1 - ss(0.92, 1, f)))
				end
			end)
		end)
		-- УДАР В ОБЕ СТОРОНЫ: воздух трескается слева и справа
		at(S.TsuPunch, function()
			if quiet() or not alive(rig) then
				return
			end
			local g = ground(feetOf(rig))
			for _, x in { -1, 1 } do
				local p = fist(rig, x < 0 and "L" or "R")
				local d = rig.frames.root.RightVector * x
				local from = p + d * 1.2 * k
				local face = CFrame.lookAt(from, from + d)
				shatter(face, 6.4 * k, { hold = stage and 1.1 or 0.6, n = stage and 12 or 10 })
				shatter(face * CF(0, 0, -4 * k) * ANG(0, 0, 0.4), 11 * k, { thin = true, hold = stage and 0.9 or 0.5, delay = 0.05, n = 8 })
				flash(from, 4 * k, 0.35)
				for i = 0, LOW and 1 or 3 do
					hoop(face * CF(0, 0, -2.5 * i * k), 1.5 * k, (7 + 3 * i) * k, 0.5 + 0.07 * i, i % 2 == 0 and WHITE or SEA, 1 * k, 0.04 * i)
				end
			end
			seismo(g, 1, 20 * k, 1.1, 3.4)
			ring(g, 1, 18 * k, 0.7, WHITE, { h = 1.4, w = 1.4, n = 18 })
			cracks(g, 11, 9 * k, 3.4, WHITE)
			crown(g, 5 * k, 11, 2 * k, 2.6)
			burstRocks(g, 24, 34, 1.4 * k, { r = 3 })
			dust(g + V(0, 1, 0), 14, 2.4)
			feel(g, 1.2, stage and 0.06 or 0.1, focus, soft)
			if focus then
				Cine.quake(1.3 * soft, 1.6)
				if not stage then
					Cine.ink(bodies(rig), 0.09, feetOf(rig))
				end
			end
			Fx.heroSound(heroId, "c4", g)
		end)
		if stage then
			return
		end
		-- ВОЛНЫ В МИРЕ: встают по бокам, идут навстречу друг другу и сходятся
		at(S.TsuRise, function()
			local g0 = ground(crash.a)
			local fwd = flatDir(crash.d)
			local side = V(-fwd.Z, 0, fwd.X)
			local span = S.TsuHit - S.TsuRise
			local list
			if not quiet() then
				list = { wave(crash.r * 1.9, LOW and 3 or 11, { rows = 9, streaks = 26 }), wave(crash.r * 1.9, LOW and 3 or 11, { rows = 9, streaks = 26 }) }
			end
			local loop = Fx.heroLoop(heroId, "r4", g0)
			act(span, function(t)
				if not list then
					if quiet() then
						return
					end
					list = { wave(crash.r * 1.9, LOW and 3 or 11, { rows = 9, streaks = 26 }), wave(crash.r * 1.9, LOW and 3 or 11, { rows = 9, streaks = 26 }) }
				end
				local up = ss(0, 1.1, t)
				local go = math.clamp((t - (S.TsuSweep - S.TsuRise)) / (S.TsuHit - S.TsuSweep), 0, 1)
				local h = 15 * (0.12 + 0.88 * up) * (1 + 0.12 * go)
				-- подходит к краю удара к TsuSweep, дальше с той же скоростью, что и ряды ударов
				local far = go > 0 and W * (1 - go) + 2 or W + 2 + 16 * (1 - ss(0, S.TsuSweep - S.TsuRise, t))
				for i, w in list do
					local x = i == 1 and -1 or 1
					local p = g0 + side * x * (far + h * 0.5)
					local gp = kit.ground(p + V(0, 6, 0), 30) or p
					w.y = w.y and w.y + (gp.Y - w.y) * 0.12 or gp.Y
					w.put(CFrame.lookAt(V(p.X, w.y, p.Z), V(p.X, w.y, p.Z) - side * x), h, 0.15 + 0.85 * math.max(go, 0.6 * up), t, math.min(1, t * 4))
					if rng:NextNumber() < 0.5 then
						spray(V(p.X, w.y, p.Z) - side * x * h * 0.9 + fwd * crash.r * rng:NextNumber(-0.9, 0.9) + V(0, 1, 0), 2, 2.2, 14)
					end
				end
				jolt(0.25 + 0.4 * up, g0, soft)
				Fx.keepGlow(0.15, g0)
			end, function()
				for _, w in list or {} do
					w.drop()
				end
				Fx.fadeLoop(loop, 0.5)
			end)
		end)
		for _, s in shapes do
			if s.sweep then
				at(s.t, function()
					if quiet() then
						return
					end
					local p = ground((s.a + s.b) / 2)
					burstRocks(p, 6, 26, 1.4, { r = 8 })
					jolt(0.6, p, soft)
				end)
			end
		end
		at(crash.t, function()
			local g = ground(crash.a)
			if quiet() then
				-- под катсценой в мире остаются только следы
				cracks(g, 14, crash.r * 1.3, 5, SEA)
				crown(g, crash.r * 0.8, 16, crash.r * 0.3, 4.4)
				return
			end
			splash(g, crash.r * 0.62, 1.2)
			shatter(CFrame.lookAt(g + V(0, 9, 0), g + V(0, 9, 0) - crash.d), 9, { hold = 0.5 })
			seismo(g, crash.r * 0.3, crash.r * 2, 1.1, 4)
			crown(g, crash.r * 0.75, 18, crash.r * 0.3, 3.4)
			cracks(g, 14, crash.r * 1.3, 4, SEA)
			burstRocks(g, 40, 48, 2, { r = crash.r * 0.5, life = 2.6 })
			feel(g, 1.2, 0.1, focus, soft)
			if focus then
				Cine.quake(1.6 * soft, 1.8)
				Cine.crack(0.9, 1, 0.5, 0.5)
			end
			Fx.heroSound(heroId, "h4", g)
		end)
	end

	function Quake.burst(shapes, kind, heroId, focus, lite)
		local c = casts[shapes]
		casts[shapes] = nil
		if kind == "airbreak" then
			Sky.burst(shapes, c, heroId, focus)
		elseif kind == "maelstrom" then
			Twister.burst(shapes, c, heroId, focus)
		elseif kind == "tremor" then
			Deep.burst(shapes, c, heroId, focus)
		else
			tsunami(shapes, c, heroId, focus, lite)
		end
	end
	function Quake.step()
		for shapes, c in casts do
			if os.clock() - c.t0 > 8 then
				casts[shapes] = nil
			end
		end
	end
	return Quake
end
