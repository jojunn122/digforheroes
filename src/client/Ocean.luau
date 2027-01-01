-- ЖИВАЯ ВОДА для Twin Leviathans (Hodrek): две волны-цунами, море и взрыв воды. Владелец (2026-12-25): «волны реалистичнее».
-- Это сетки, у которых прямо в игре каждый кадр двигаются все точки. Поэтому вода ведёт себя как вода: пологий вал встаёт стеной, гребень заворачивает,
-- по стене вверх бежит пена, рваная кромка кипит, а взлетевшая вода падает под своей тяжестью, каждая струя по-своему.
-- Формы считает код, загружать ничего не надо. Цвет лежит в вершинах: внизу тёмная толща, вверху вода тоньше и светлее, пена мягкая и не светится.
-- Mesh API выключен или сетка занята: wave() и burst() вернут nil, тогда Leviathan рисует прежние складчатые волны.
local AssetService = game:GetService("AssetService")
local Gate = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").MeshGate)

return function(Fx, kit)
	local Ocean = { ready = false }
	local V, CF = Vector3.new, CFrame.new
	local hex = Color3.fromHex
	local sin, cos, abs, max, min, floor, exp = math.sin, math.cos, math.abs, math.max, math.min, math.floor, math.exp
	local TAU, UP = math.pi * 2, V(0, 1, 0)
	local LOW = kit.QUALITY < 1
	local SMOOTH = Enum.Material.SmoothPlastic
	local HIDE = CF(0, 1e4, 0)
	local rng = Random.new(77)
	local DEEP, BLUE, LIGHT, GLOW = hex("0D2C7C"), hex("2563D6"), hex("5CA2F2"), hex("A6D2FF")
	local FOAM, SHADE = hex("D3E6FF"), hex("86B6F6")

	local function ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
	end
	-- строим по чуть-чуть, чтобы игра не замирала
	local t0 = 0
	local function breathe()
		if os.clock() - t0 > 0.004 then
			task.wait()
			t0 = os.clock()
		end
	end
	-- гладкий шум по кругу: n чисел от -1 до 1
	local function noise(n, soft)
		local out = {}
		for i = 1, n do
			out[i] = rng:NextNumber(-1, 1)
		end
		for _ = 1, soft or 0 do
			local q = table.clone(out)
			for i = 1, n do
				out[i] = (q[(i - 2) % n + 1] + 2 * q[i] + q[i % n + 1]) / 4
			end
		end
		local top = 0
		for i = 1, n do
			top = max(top, abs(out[i]))
		end
		for i = 1, n do
			out[i] /= top
		end
		return out
	end

	---------------------------------------------------------------------------
	-- СБОРКА. pos: места вершин, col: их цвета, tri: номера по три, face: куда смотрит вершина (nil: игра считает сама, вода гладкая).
	-- У пены и струй face задан: иначе свет ломается на каждой грани, и вода похожа на лёд.
	-- lo, hi: коробка, за которую вода не выходит: размер детали считается по ней
	local function weave(pos, col, tri, face, lo, hi)
		local out
		Gate.run("Ocean", function(em)
		local mid, ids, norms, hues, own, ways = (lo + hi) / 2, {}, {}, {}, {}, {}
		for i, p in pos do
			ids[i] = em:AddVertex(p - mid)
			local n = face[i]
			if n then
				ways[n] = ways[n] or em:AddNormal(n)
				norms[i] = ways[n]
			else
				norms[i] = em:AddNormal()
			end
			local key = col[i]:ToHex()
			hues[key] = hues[key] or em:AddColor(col[i], 1)
			own[i] = hues[key]
			if i % 100 == 0 then
				breathe()
			end
		end
		for i = 1, #tri, 3 do
			local a, b, c = tri[i], tri[i + 1], tri[i + 2]
			local f = em:AddTriangle(ids[a], ids[b], ids[c])
			em:SetFaceNormals(f, { norms[a], norms[b], norms[c] })
			em:SetFaceColors(f, { own[a], own[b], own[c] })
			if i % 300 == 1 then
				breathe()
			end
		end
		-- по крошке в двух углах коробки: они держат размер, когда вода ходит
		for _, q in { lo, hi } do
			local s = (mid - q) * 0.0005
			local a, b, c = em:AddVertex(q - mid), em:AddVertex(q - mid + V(s.X, 0, 0)), em:AddVertex(q - mid + V(0, s.Y, s.Z))
			local f, n = em:AddTriangle(a, b, c), em:AddNormal(V(0, 1, 0))
			em:SetFaceNormals(f, { n, n, n })
		end
		-- точки будут ходить: берём копию постоянного размера, она почти не занимает места
		local at = {}
		for i, p in pos do
			at[i] = p - mid
		end
		local copy, mine = Gate.settle("Ocean", em, ids, at)
		local part = AssetService:CreateMeshPartAsync(Content.fromObject(copy or em), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
		part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
		part.Color, part.Material, part.CFrame = Color3.new(1, 1, 1), SMOOTH, HIDE
		out = { em = copy or em, ids = mine or ids, mid = mid, size = hi - lo, lo = lo, hi = hi, part = part, parts = {} }
		return copy == nil
		end)
		return out
	end
	-- где ноль сетки и во сколько раз она больше
	local function place(m, i, cf, s, parent)
		local p = m.parts[i]
		if not p then
			p = m.part:Clone()
			m.parts[i] = p
		end
		if p.Parent == nil then
			p.Parent = parent or Fx.folder
		end
		p.Transparency = 0
		p.Size = m.size * s
		p.CFrame = cf * CF(m.mid * s)
	end
	local function hide(m)
		for _, p in m.parts do
			p.Transparency, p.CFrame = 1, HIDE
		end
	end
	-- полоса между двумя рядами вершин
	local function strip(tri, a, b, c, d)
		for _, q in { a, b, c, b, d, c } do
			table.insert(tri, q)
		end
	end

	---------------------------------------------------------------------------
	-- ВОЛНА. Высота 1, идёт к -Z, в длину по X от -1 до 1. curl: 0 пологий вал, 1 крутая стена, 2 гребень пошёл вперёд, 3 завернулся
	-- Сечения: (z, y) от задней подошвы через гребень, губа девятая, потом вниз по стене до передней подошвы
	local STAGES = {
		{ { 1.5, 0 }, { 1.15, 0.12 }, { 0.8, 0.36 }, { 0.45, 0.7 }, { 0.15, 0.95 }, { 0, 1 }, { -0.1, 0.985 }, { -0.18, 0.96 }, { -0.25, 0.92 }, { -0.33, 0.86 }, { -0.45, 0.74 }, { -0.6, 0.55 }, { -0.78, 0.34 }, { -1, 0.14 }, { -1.3, 0 } },
		{ { 1.3, 0 }, { 1, 0.14 }, { 0.7, 0.4 }, { 0.4, 0.72 }, { 0.14, 0.94 }, { -0.02, 1 }, { -0.12, 1 }, { -0.2, 0.97 }, { -0.25, 0.92 }, { -0.22, 0.86 }, { -0.17, 0.74 }, { -0.14, 0.55 }, { -0.18, 0.34 }, { -0.32, 0.12 }, { -0.68, 0 } },
		{ { 1.15, 0 }, { 0.9, 0.14 }, { 0.64, 0.4 }, { 0.38, 0.72 }, { 0.14, 0.93 }, { -0.08, 1.02 }, { -0.28, 1.03 }, { -0.46, 0.96 }, { -0.58, 0.84 }, { -0.46, 0.88 }, { -0.24, 0.85 }, { -0.05, 0.66 }, { 0, 0.42 }, { -0.12, 0.15 }, { -0.5, 0 } },
		{ { 1.05, 0 }, { 0.84, 0.14 }, { 0.62, 0.4 }, { 0.38, 0.7 }, { 0.14, 0.91 }, { -0.14, 1 }, { -0.42, 0.98 }, { -0.66, 0.82 }, { -0.8, 0.56 }, { -0.67, 0.72 }, { -0.42, 0.83 }, { -0.12, 0.71 }, { 0.04, 0.44 }, { -0.08, 0.15 }, { -0.42, 0 } },
	}
	local HALF, LEVELS, TAPE = 1.7, 30, LOW and 4 or 5 -- TAPE: из скольких кусков полоса пены
	local NX, BACK, FACE = LOW and 44 or 92, LOW and 6 or 9, LOW and 14 or 22 -- колонок, рядов на спине и на стене
	local ROWS = BACK + FACE -- губа в ряду BACK
	local wave
	local function buildWave()
		-- таблица сечений: на каждую ступень завитка свои точки и куда смотрит вода
		local cuts, outs = {}, {}
		local function curve(list, a, b, f)
			f = a + (b - a) * f
			local i = min(b - 1, floor(f))
			local k = f - i
			local p0, p1, p2, p3 = list[max(a, i - 1)], list[i], list[i + 1], list[min(b, i + 2)]
			return (p1 * 2 + (p2 - p0) * k + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * k * k + (p1 * 3 - p0 - p2 * 3 + p3) * k ^ 3) * 0.5
		end
		for l = 0, LEVELS do
			local c = l / LEVELS * 3
			local n = min(2, floor(c))
			local list, cut, out = {}, {}, {}
			for i, a in STAGES[n + 1] do
				local b = STAGES[n + 2][i]
				list[i] = V(0, a[2] + (b[2] - a[2]) * (c - n), a[1] + (b[1] - a[1]) * (c - n))
			end
			for j = 0, ROWS do
				cut[j] = j <= BACK and curve(list, 1, 9, (j / BACK) ^ 0.8) or curve(list, 9, 15, (j - BACK) / FACE)
			end
			for j = 0, ROWS do
				local a, b = cut[max(0, j - 1)], cut[min(ROWS, j + 1)]
				local d = (b - a).Unit
				out[j] = j == BACK and V(0, -0.5, -0.86) or V(0, -d.Z, d.Y) -- наружу из толщи воды
			end
			cuts[l], outs[l] = cut, out
		end
		local cols = {}
		local late, fat, wob = noise(64, 5), noise(64, 2), noise(64, 3)
		for i = 0, NX do
			local x = i / NX * 2 - 1
			local q = (i / NX * 58) // 1 + 1
			cols[i] = {
				x = x, s = max(0, 1 - abs(x) ^ 4) ^ 0.6, late = late[q % 64 + 1] * 0.45, fat = 0.75 + 0.45 * fat[q % 64 + 1], wob = 0.05 * wob[q % 64 + 1],
				rise = noise(64, 4), -- бугры на стене: вытянуты вверх и бегут к гребню
				tongue = noise(64, 1), a = x * 6 + 1, b = x * 13, c = x * 29 + 2, k = rng:NextNumber(),
			}
		end
		local pos, col, tri, face = {}, {}, {}, {}
		local grain = noise(NX + 1, 1)
		-- тело волны
		for i = 0, NX do
			for j = 0, ROWS do
				local p = cuts[LEVELS][j]
				table.insert(pos, V(cols[i].x * HALF, p.Y, p.Z))
				local y = j <= BACK and (j / BACK) ^ 1.1 or 1 - (j - BACK) / FACE
				local g = grain[i + 1] * 0.13 * sin(j * 0.55 + i) + grain[(i * 7) % (NX + 1) + 1] * 0.08
				local c
				if j > BACK then
					-- стена: внизу тёмная толща, вверху свет проходит сквозь тонкую воду, под самой губой светлее всего
					y = math.clamp(y + g, 0, 1)
					c = y < 0.42 and DEEP:Lerp(BLUE, ss(0, 0.42, y)) or y < 0.8 and BLUE:Lerp(LIGHT, ss(0.42, 0.86, y)) or LIGHT:Lerp(GLOW, ss(0.78, 1, y))
				else
					c = DEEP:Lerp(BLUE, ss(0.1, 0.9, y + g)):Lerp(LIGHT, 0.45 * ss(0.8, 1, y))
				end
				table.insert(col, c)
			end
		end
		local function at(i, j)
			return i * (ROWS + 1) + j + 1
		end
		for i = 0, NX - 1 do
			for j = 0, ROWS - 1 do
				strip(tri, at(i, j), at(i + 1, j), at(i, j + 1), at(i + 1, j + 1))
			end
		end
		-- пена на стене: узкие рваные полосы, бегут снизу вверх. В хвосте цвет воды, впереди светлая
		local streaks = {}
		for n = 1, LOW and 130 or 460 do
			local x = rng:NextNumber(0.02, 0.98) * NX
			local e = { v = #pos, x = x, q = rng:NextNumber(), long = rng:NextNumber(0.12, 0.42), w = (0.035 + 0.17 * rng:NextNumber() ^ 2.4) * NX / 92, go = rng:NextNumber(0.16, 0.34), slip = rng:NextNumber(-1.4, 1.4) * NX / 92, back = n % 6 == 0, bend = rng:NextNumber(0, TAU) }
			local pale = 0.15 + 0.85 * rng:NextNumber() ^ 1.7
			for m = 0, TAPE do
				for side = 0, 1 do
					table.insert(pos, V(0, 0.5, 0))
					face[#pos] = e.back and UP or V(0, 0.6, -0.8)
					table.insert(col, BLUE:Lerp(LIGHT, 0.6 + 0.4 * m / TAPE):Lerp(FOAM, pale * ss(0, 0.7, m / TAPE)))
				end
				if m > 0 then
					-- видна только снаружи: с одной стороны, иначе треугольников больше, чем разрешает Roblox (20 000)
					local a = e.v + m * 2 - 1
					if e.back then
						strip(tri, a, a + 1, a + 2, a + 3)
					else
						strip(tri, a + 2, a + 3, a, a + 1)
					end
				end
			end
			streaks[n] = e
		end
		-- пена гребня: рваная бугристая грива поверх губы. И кипящая вода у подошвы
		local MANE, TOE = LOW and 70 or 230, LOW and 60 or 210
		local mane, toe = {}, {}
		for _, e in { { list = mane, n = MANE, rows = 5 }, { list = toe, n = TOE, rows = 5 } } do
			local r1, r2, r3 = noise(e.n + 1, 6), noise(e.n + 1, 6), noise(e.n + 1)
			for i = 0, e.n do
				-- длинные языки плавно переходят один в другой, а мелкая рвань поверх них
				local c = { v = #pos, x = i / e.n * NX, a = math.clamp(0.42 + 0.34 * r1[i + 1] + 0.16 * r3[i + 1], 0.05, 1), b = math.clamp(0.4 + 0.34 * r2[i + 1] + 0.14 * r3[(i * 3) % e.n + 1], 0.05, 1), ph = rng:NextNumber(0, TAU), fat = rng:NextNumber(0.5, 1.2), f = {} }
				for r = 1, e.rows do
					c.f[r] = rng:NextNumber(0, TAU)
					table.insert(pos, V(0, 0.5, 0))
					face[#pos] = V(0, cos(0.35 * r - 0.5), -sin(0.35 * r - 0.5)) -- валик пены: круглый, без граней
					table.insert(col, (r == 1 or r == e.rows) and LIGHT:Lerp(FOAM, rng:NextNumber(0.2, 0.6)) or SHADE:Lerp(FOAM, rng:NextNumber(0.55, 1)))
				end
				if i > 0 then
					for r = 1, e.rows - 1 do
						local a = c.v + r
						strip(tri, a - e.rows, a, a + 1 - e.rows, a + 1)
					end
				end
				e.list[i] = c
			end
		end
		wave = weave(pos, col, tri, face, V(-HALF * 1.05, -0.35, -1.75), V(HALF * 1.05, 1.45, 1.75))
		wave.cuts, wave.outs, wave.cols, wave.streaks, wave.mane, wave.toe, wave.p = cuts, outs, cols, streaks, mane, toe, {}
		for i = 0, NX do
			wave.p[i] = {}
		end
	end

	-- точка на воде между колонками и рядами
	local function on(x, j)
		local p = wave.p
		x, j = math.clamp(x, 0, NX - 0.001), math.clamp(j, 0, ROWS - 0.001)
		local i, r = floor(x), floor(j)
		local a, b, k = p[i], p[i + 1], j - r
		return a[r]:Lerp(a[r + 1], k):Lerp(b[r]:Lerp(b[r + 1], k), x - i)
	end
	-- wave(): живая волна, одна форма на всех. shape(dt, up, curl, fall): up высота 0..1, fall: 0 стоит, 1 рухнула. put(n, cf, s): где стоит n-я
	function Ocean.wave()
		if not Ocean.ready or wave.busy then
			return nil
		end
		wave.busy = true
		local em, ids, mid = wave.em, wave.ids, wave.mid
		local w, flow, beat, lag = { gone = false }, 0, 0, 0
		local lo, hi = wave.lo + V(0.001, 0.001, 0.001), wave.hi - V(0.001, 0.001, 0.001)
		local function set(n, p)
			em:SetPosition(ids[n], p:Max(lo):Min(hi) - mid)
		end
		function w.shape(dt, up, curl, fall)
			fall = fall or 0
			flow += dt
			beat += 1
			w.up, w.curl = up, curl
			-- кадр двигается тело, кадр пена: глаз разницы не видит, а работы вдвое меньше
			local p, n = wave.p, 0
			local swell = 0.55 + 0.45 * up
			for i = 0, (beat % 2 == 1 or beat < 3) and NX or -1 do
				local c = wave.cols[i]
				local f = math.clamp((curl + c.late * min(1, curl)) / 3, 0, 1) * LEVELS
				local l = min(LEVELS - 1, floor(f))
				f -= l
				local c0, c1, out = wave.cuts[l], wave.cuts[l + 1], wave.outs[l]
				-- гребень живой: где-то выше, где-то ниже. Рушится каждая часть в свой миг
				local down = fall > 0 and ss(0, 1, fall * 1.5 - 0.35 - c.late * 0.5) or 0
				local tall = up * c.s * (1 + 0.075 * sin(c.a + flow * 0.8) + 0.045 * sin(c.b - flow * 1.3) + 0.025 * sin(c.c + flow * 2.1)) * (1 - 0.97 * down)
				local deep = swell * (0.4 + 0.6 * c.s) * (1 - 0.25 * down)
				local rise, tongue = c.rise, c.tongue
				local pull = up * min(1, curl) * (0.04 + 0.08 * max(0, tongue[floor(flow * 5 + c.k * 64) % 64 + 1]))
				local x = c.x * HALF
				local row = p[i]
				for j = 0, ROWS do
					local q = c0[j]:Lerp(c1[j], f)
					local e = j > BACK and j * 1.15 + flow * 13 or j * 1.4 - flow * 5
					local r = floor(e)
					e -= r
					r %= 64 -- сначала целое, потом по кругу: дробное -1e-17 % 64 даёт ровно 64, а такой точки нет
					local bump = (rise[r + 1] + (rise[(r + 1) % 64 + 1] - rise[r + 1]) * e) * 0.032 * c.fat
					local far = abs(j - BACK)
					q += out[j] * bump
					if far < 3 then
						q -= V(0, pull, pull * 0.6) * (1 - far / 3)
					end
					q = V(x + c.wob * q.Y, q.Y * tall, q.Z * deep)
					row[j] = q
					n += 1
					set(n, q)
				end
			end
			lag += dt
			if beat % 2 == 1 and beat > 2 then
				return
			end
			dt, lag = lag, 0
			-- пена бежит по стене к гребню. Приподнята к середине завитка, иначе утонет в воде
			local heart = V(0, 0.55 * up, -0.55 - 0.3 * (1 - min(1, curl / 2)))
			local lift = 0.012
			local top, foot = BACK + 0.6, ROWS - 0.6
			for _, e in wave.streaks do
				e.q = (e.q + dt * e.go * (0.6 + 0.25 * curl)) % 1.3
				for m = 0, TAPE do
					local k = m / TAPE
					local q = math.clamp(e.q - e.long * (1 - k), 0, 1)
					local j = e.back and BACK * (0.25 + 0.7 * q) or foot + (top - foot) * q
					local x = e.x + e.slip * q + 0.25 * sin(e.bend + q * 9)
					local wide = e.w * sin((0.06 + 0.88 * k) * math.pi) * min(1, up * 3)
					local a, b = on(x - wide, j), on(x + wide, j)
					local mid2 = (a + b) / 2
					local d = e.back and V(0, lift, lift) or (V(mid2.X, heart.Y, heart.Z) - mid2).Unit * lift
					set(e.v + m * 2 + 1, a + d)
					set(e.v + m * 2 + 2, b + d)
				end
			end
			-- грива: от стены через губу на спину
			local much = ss(0.3, 1.4, curl) * min(1, up * 1.6)
			for i, c in wave.mane do
				local boil = 0.6 + 0.4 * sin(flow * 7 + c.ph)
				local a, b, fat = (0.4 + 2.6 * c.a * boil) * FACE / 22, (0.3 + 3 * c.b * boil) * BACK / 9, 0.017 * c.fat * boil * much
				local wall, lip, back = on(c.x, BACK + a * much), on(c.x, BACK), on(c.x, BACK - b * much)
				set(c.v + 1, wall + V(0, 0, -0.004))
				set(c.v + 2, wall:Lerp(lip, 0.55) + V(0, -fat * 0.5, -fat * (1.1 + 0.6 * sin(c.f[2] + flow * 9))))
				set(c.v + 3, lip + V(0, -fat * (0.6 + 0.9 * c.a), -fat * (1.2 + 0.5 * sin(c.f[3] + flow * 8))))
				set(c.v + 4, lip:Lerp(back, 0.5) + V(0, fat * (1.5 + 0.6 * sin(c.f[4] + flow * 8)), -fat * 0.2))
				set(c.v + 5, back + V(0, 0.004, 0.004))
			end
			-- у подошвы вода кипит: бугры пены, выше всего там, куда волна спешит
			local churn = up * (0.25 + 0.75 * ss(0.5, 2.5, curl)) * (1 - 0.8 * fall)
			for i, c in wave.toe do
				local base = on(c.x, ROWS)
				local s = wave.cols[min(NX, floor(c.x))].s
				for r = 1, 5 do
					local high = (r == 1 or r == 5) and -0.02 or (0.008 + 0.034 * c.fat * (0.55 + 0.45 * sin(c.f[r] + flow * (6 + r)))) * churn
					local far = (r - 4.2) * 0.024 * (0.4 + 1.1 * c.a) * (0.5 + churn)
					set(c.v + r, V(base.X + 0.012 * sin(c.f[r]), high * s, base.Z - far))
				end
			end
		end
		function w.put(i, cf, s)
			place(wave, i, cf, s)
			w.cf, w.s = cf, s
		end
		-- место на губе (x от -1 до 1) в осях волны
		function w.lip(x)
			return on((x + 1) / 2 * NX, BACK)
		end
		function w.give()
			if not w.gone then
				w.gone, wave.busy = true, false
				hide(wave)
			end
		end
		return w
	end

	---------------------------------------------------------------------------
	-- ВЗРЫВ ВОДЫ. Сотни струй: каждая летит сама, рвётся вверх, отрывается от моря, зависает и падает под своей тяжестью. За ними завесы: сама масса воды, как водопад.
	-- Всё в долях высоты. В длину по X от -1 до 1, лицом к +Z. rush: за сколько взлетела, hang: сколько падает
	local burst
	local NU, NV, RINGS, JETS = LOW and 50 or 128, LOW and 5 or 7, LOW and 5 or 7, LOW and 60 or 210
	local SPRAY = LOW and 70 or 460 -- капли: мелкие, летят сами по себе
	local function buildBurst()
		local pos, col, tri, face = {}, {}, {}, {}
		local jets = {}
		-- ЗАВЕСЫ: сама масса воды, как водопад. Каждая колонка взлетает и падает в свой миг, цвет идёт узкими струями сверху вниз
		local veils = {}
		for l, q in LOW and { { -0.04, 1, 0, 1 }, { 0.12, 0.34, 0.02, 0.5 } } or { { -0.08, 1, 0.04, 1 }, { 0.03, 0.62, 0, 0.72 }, { 0.14, 0.15, 0, 0.42 } } do
			local wide, fine, lane, fold = noise(NU + 1, 9), noise(NU + 1, 2), noise(NU + 1, 1), noise(NU + 1, 3)
			local e = { v = #pos, z = q[1], cols = {}, hang = q[4] } -- hang: ближние падают раньше и не закрывают дальнюю стену
			for i = 0, NU do
				local u, tone = i / NU * 2 - 1, 0.5 + 0.5 * lane[i + 1]
				e.cols[i] = {
					u = u, high = q[2] * max(0, 1 - abs(u) ^ 2.6) ^ 0.7 * (0.78 + 0.07 * wide[i + 1] + 0.03 * fine[i + 1]), at = q[3] + 0.13 * abs(u) + 0.012 * fine[(i * 7) % NU + 1],
					fold = 0.022 * fold[i + 1], ph = 2 * wide[(i * 3) % NU + 1] + l,
				}
				for j = 0, NV do
					local v = j / NV
					local white = 0.5 * ss(0.55, 1, tone) * (0.35 + 0.65 * v) + 0.2 * ss(0.7, 1, v) + 0.45 * (1 - ss(0, 0.16, v))
					table.insert(pos, V(u, v, 0))
					table.insert(col, DEEP:Lerp(BLUE, 0.35 + 0.65 * tone):Lerp(LIGHT, 0.75 * tone * v):Lerp(FOAM, min(0.9, white)))
					if i > 0 and j > 0 then
						local a = e.v + (i - 1) * (NV + 1) + j
						strip(tri, a, a + NV + 1, a + 1, a + NV + 2)
						strip(tri, a, a + 1, a + NV + 1, a + NV + 2)
					end
				end
			end
			veils[l] = e
		end
		for n = 1, JETS do
			local a = rng:NextNumber(-1, 1)
			a = a * abs(a) ^ 0.35 -- к середине гуще
			local deep = rng:NextNumber(-1, 1) -- 1: ближе к камере
			local big = rng:NextNumber() ^ 1.8
			local turn = rng:NextNumber(-0.9, 0.9)
			local e = {
				v = #pos, x = a * 0.72, z = 0.05 + 0.13 * deep, r = 0.004 + 0.017 * big, at = 0.14 * abs(a) + rng:NextNumber(0, 0.22), long = rng:NextNumber(0.14, 0.5), ph = rng:NextNumber(0, TAU),
				dir = V(a * 0.34 + rng:NextNumber(-0.1, 0.1), (1 - 0.62 * abs(a) ^ 1.5) * rng:NextNumber(0.42, 1.12) * (1.08 - 0.3 * big), 0.2 * deep + rng:NextNumber(-0.06, 0.12)), c = cos(turn), s = sin(turn),
			}
			local tone = 0.55 + 0.45 * rng:NextNumber()
			for m = 0, RINGS - 1 do
				local k = m / (RINGS - 1)
				for _ = 1, 2 do
					table.insert(pos, V(0, 0.5, 0))
					table.insert(col, BLUE:Lerp(LIGHT, ss(0, 0.45, k + 0.25 * tone)):Lerp(FOAM, tone * ss(0.2, 0.85, k)))
				end
				if m > 0 then
					local o = e.v + m * 2 - 1
					strip(tri, o, o + 1, o + 2, o + 3)
					strip(tri, o, o + 2, o + 1, o + 3)
				end
			end
			jets[n] = e
		end
		local spray = {}
		for n = 1, SPRAY do
			local a, up = rng:NextNumber(-1, 1), rng:NextNumber(0.25, 1.2)
			spray[n] = {
				v = #pos, x = a * 0.6, z = rng:NextNumber(-0.12, 0.16), r = 0.0016 + 0.0034 * rng:NextNumber() ^ 2, at = rng:NextNumber(0, 0.28), up = up * (1 - 0.45 * a * a),
				dx = a * 0.55 + rng:NextNumber(-0.25, 0.25), dz = rng:NextNumber(-0.12, 0.2),
			}
			local c = LIGHT:Lerp(FOAM, rng:NextNumber(0.3, 1))
			for _ = 1, 4 do
				table.insert(pos, V(0, 0.5, 0))
				table.insert(col, c)
			end
			local o = #pos - 3
			strip(tri, o, o + 1, o + 2, o + 3)
			strip(tri, o, o + 2, o + 1, o + 3)
		end
		for i = 1, #pos do
			face[i] = UP
		end
		burst = weave(pos, col, tri, face, V(-1.7, -0.5, -0.9), V(1.7, 1.5, 1.6))
		burst.veils, burst.jets, burst.spray = veils, jets, spray
	end
	-- высота (доля) через t секунд: взлёт с торможением, потом свободное падение
	local function arc(t, rush, hang)
		if t < rush then
			local k = 1 - t / rush
			return 1 - k * k
		end
		local k = (t - rush) / hang
		return 1 - k * k
	end
	-- burst(o): step(dt) двигает воду, put(n, cf, s) ставит n-ю копию, true: вся вода упала
	function Ocean.burst(o)
		if not Ocean.ready or burst.busy then
			return nil
		end
		burst.busy = true
		local rush, hang, away = o.rush or 0.6, o.hang or 1.7, o.away or 0
		local em, ids, mid = burst.em, burst.ids, burst.mid
		local lo, hi = burst.lo + V(0.001, 0.001, 0.001), burst.hi - V(0.001, 0.001, 0.001)
		local w, t, beat = { gone = false, t = 0 }, 0, 0
		function w.step(dt)
			t += dt
			w.t = t
			beat += 1 -- кадр завесы, кадр струи и капли
			local spread = 0.5 + 0.34 * min(1, t * 2.5)
			for _, e in (beat % 2 == 1 or beat < 3) and burst.veils or {} do
				local n = e.v
				for i = 0, NU do
					local c = e.cols[i]
					local u = max(0, t - c.at)
					local h, slow = max(0, arc(u, rush, hang * e.hang)) * c.high, 1 - exp(-u * 1.7)
					for j = 0, NV do
						local v = j / NV
						n += 1
						-- по завесе вниз бегут складки, верх заваливается к камере
						local z = e.z + (c.fold + 0.012 * sin(v * 15 + t * 17 + c.ph)) * (0.3 + v) * min(1, h * 6) + (0.14 * v * v + away * 0.05 * v) * slow
						em:SetPosition(ids[n], V(c.u * spread * (1 + 0.3 * v * slow), h * v - 0.03 * (1 - v), z):Max(lo):Min(hi) - mid)
					end
				end
			end
			if beat % 2 == 1 and beat > 2 then
				return t > rush + hang * 1.45
			end
			-- струя тянется от того места, где голова была long секунд назад, до самой головы. Сначала это корень в море, потом он отрывается
			for _, e in burst.jets do
				local u = max(0, t - e.at)
				local tail, d = max(0, u - e.long), e.dir
				local born, old = min(1, u * 10), 1 - 0.45 * ss(rush, rush + hang, u)
				local last = nil
				-- у вершины струя почти стоит: становится короткой, поэтому и тонкой, иначе это уже не струя, а льдинка
				local a0, a1 = rush * (0.75 + 0.35 * d.Y), hang * (0.8 + 0.25 * d.Y)
				local thin = math.clamp(7 * abs(arc(u, a0, a1) - arc(tail, a0, a1)) * d.Y, 0.12, 1)
				for m = 0, RINGS - 1 do
					local k = m / (RINGS - 1)
					local at = tail + (u - tail) * k
					local slow = 1 - exp(-at * 1.7)
					local p = V(e.x * (0.6 + 0.4 * min(1, at * 4)) + d.X * slow * 1.1, arc(at, a0, a1) * d.Y, e.z + d.Z * slow * 1.4 + away * 0.1 * at * at)
					local way = last and p - last or V(d.X, 1, d.Z)
					way = way.Magnitude > 1e-5 and way.Unit or V(0, 1, 0)
					last = p
					-- поперёк полёта, у каждой струи повёрнуто по-своему
					local side = V(way.Y, -way.X, 0) * e.c + V(0, -way.Z, way.Y) * e.s
					local r = e.r * born * old * thin * (1.2 - 0.75 * k) * (k > 0.99 and 0.04 or 1) * (tail > 0 and min(1, 0.05 + k * 3) or 1) * (1 + 0.25 * sin(k * 9 + e.ph + u * 4))
					em:SetPosition(ids[e.v + m * 2 + 1], (p - side * r):Max(lo):Min(hi) - mid)
					em:SetPosition(ids[e.v + m * 2 + 2], (p + side * r):Max(lo):Min(hi) - mid)
				end
			end
			-- капли: вытянуты по ходу полёта, тем длиннее, чем быстрее летят
			for _, e in burst.spray do
				local u = max(0, t - e.at)
				local slow = 1 - exp(-u * 1.4)
				local y = arc(u, rush * (0.8 + 0.3 * e.up), hang * (0.7 + 0.2 * e.up)) * e.up
				local p = V(e.x + e.dx * slow, y, e.z + e.dz * slow)
				local fast = abs(arc(u + 0.02, rush * (0.8 + 0.3 * e.up), hang * (0.7 + 0.2 * e.up)) * e.up - y)
				local r = (u > 0 and y > -0.02) and e.r * min(1, u * 8) or 0
				local tall = r + min(0.05, fast * 0.8) * min(1, r * 1e3)
				em:SetPosition(ids[e.v + 1], (p + V(0, tall, 0)):Max(lo):Min(hi) - mid)
				em:SetPosition(ids[e.v + 2], (p + V(-r, 0, 0)):Max(lo):Min(hi) - mid)
				em:SetPosition(ids[e.v + 3], (p + V(r, 0, 0)):Max(lo):Min(hi) - mid)
				em:SetPosition(ids[e.v + 4], (p - V(0, tall, 0)):Max(lo):Min(hi) - mid)
			end
			return t > rush + hang * 1.45
		end
		-- верх завесы l над точкой x (от -1 до 1), в долях высоты: по нему идёт водяная пыль
		function w.top(l, x)
			local e = burst.veils[l]
			local c = e.cols[math.clamp(floor((x + 1) / 2 * NU + 0.5), 0, NU)]
			local u = max(0, t - c.at)
			local slow = 1 - exp(-u * 1.7)
			return V(x * (0.5 + 0.34 * min(1, t * 2.5)) * (1 + 0.3 * slow), max(0, arc(u, rush, hang * e.hang)) * c.high, e.z + (0.14 + away * 0.05) * slow)
		end
		function w.put(i, cf, s)
			place(burst, i, cf, s)
		end
		function w.give()
			if not w.gone then
				w.gone, burst.busy = true, false
				hide(burst)
			end
		end
		return w
	end

	---------------------------------------------------------------------------
	-- МОРЕ: одно гладкое полотно вместо плит, у середины точки чаще. level(x, z) даёт высоту. На воде узкие полосы пены
	local sea
	local SPAN = 210
	local function buildSea()
		local n = LOW and 24 or 46
		local pos, col, tri, at = {}, {}, {}, {}
		local function wide(i)
			local q = i / n * 2 - 1
			return (q < 0 and -1 or 1) * (0.35 * abs(q) + 0.65 * abs(q) ^ 2.2) * SPAN
		end
		for i = 0, n do
			for k = 0, n do
				local x, z = wide(i), wide(k)
				at[#at + 1] = V(x, 0, z)
				pos[#at] = V(x / SPAN, 0, z / SPAN)
				local far = min(1, V(x, 0, z).Magnitude / SPAN)
				col[#at] = hex("123E9E"):Lerp(hex("1C58C4"), rng:NextNumber(0, 0.75)):Lerp(hex("2A60C2"), ss(0.45, 1, far))
				if i > 0 and k > 0 then
					local a = #at
					strip(tri, a - n - 2, a - n - 1, a - 1, a)
				end
			end
		end
		local dash = {}
		for i = 1, LOW and 40 or 190 do
			local a, far = i * 2.4, 27 + 120 * math.sqrt(i / (LOW and 40 or 190))
			local long, thin, turn = rng:NextNumber(2, 11), rng:NextNumber(0.12, 0.5), rng:NextNumber(-0.35, 0.35)
			local c, dir, side = V(cos(a) * far, 0, sin(a) * far), V(cos(turn), 0, sin(turn)) * long, V(-sin(turn), 0, cos(turn)) * thin
			local tone = LIGHT:Lerp(FOAM, rng:NextNumber(0, 0.7))
			for _, q in { c - dir, c - side + dir * 0.2, c + side - dir * 0.1, c + dir } do
				at[#at + 1] = q
				pos[#at], col[#at] = q / SPAN, tone
			end
			dash[i] = #at
			strip(tri, #at - 3, #at - 1, #at - 2, #at)
		end
		sea = weave(pos, col, tri, {}, V(-1, -0.3, -1), V(1, 0.3, 1))
		sea.at, sea.grid = at, (n + 1) ^ 2
	end
	-- sea(level): каждый кадр зовём step(cf), level(x, z) -> высота в студах над cf
	function Ocean.sea(parent)
		if not Ocean.ready then
			return nil
		end
		local em, ids, mid, beat = sea.em, sea.ids, sea.mid, 0
		local s = {}
		function s.step(cf, level)
			beat += 1
			place(sea, 1, cf, SPAN, parent)
			if beat % 2 == 1 and beat > 2 then
				return -- море и волна считаются по очереди
			end
			for i, q in sea.at do
				local y = level(q.X, q.Z) + (i > sea.grid and 0.35 or 0)
				em:SetPosition(ids[i], V(q.X, math.clamp(y, -60, 60), q.Z) / SPAN - mid)
			end
		end
		function s.hide()
			hide(sea)
		end
		return s
	end

	---------------------------------------------------------------------------
	local asked
	-- собирает воду один раз: когда игрок взял Hodrek или рядом кто-то начал эту ульту. До конца сборки идёт прежний вид
	function Ocean.load()
		if asked then
			return
		end
		asked, t0 = true, os.clock()
		local ok, err = pcall(function()
			buildWave()
			buildBurst()
			buildSea()
		end)
		if not ok then
			Gate.free("Ocean")
		end
		Ocean.ready = ok
		if not ok then
			warn("Ocean: Twin Leviathans uses simple waves. To see the real water turn on Experience Settings > Security > Allow Mesh / Image APIs. " .. tostring(err))
		end
	end
	-- для теста: сетка и число вершин
	function Ocean.nets()
		return { wave, burst, sea }
	end
	return Ocean
end
