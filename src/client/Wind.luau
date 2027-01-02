-- ЖИВОЙ ВЕТЕР: смерч, взрыв земли и потоки воздуха. Владелец (2026-12-27): «взрыв красивее, без земляных пузырей, ветер живой, ураган живее».
-- Приём тот же, что у воды (Ocean): сетка, у которой прямо в игре каждый кадр двигаются все точки. Круглых клубов тут нет, только рваные ленты и завесы.
-- twister: воронка со своим изгибом, по ней вверх бегут десятки лент, снизу ветер стягивается с земли, наверху раскрывается венец.
-- blast: взрыв: струи грунта летят по дуге и рвутся, между ними завеса, по земле расходится низкий вал, сыплется крошка. Дымка мягкая, частицами.
-- stream: поток вдоль любого пути: к герою на замахе, за клинком, по земле. lean: куда смерч гнёт в этот миг, по нему же летит дракон.
-- Цвет в вершинах серый, красит сама деталь, поэтому ветер бывает любого цвета. Mesh API выключен или сетки заняты: функции вернут nil, рисуем по-старому.
local AssetService = game:GetService("AssetService")
local Gate = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").MeshGate)

return function(Fx, part, kit)
	local Wind = { ready = false }
	local Forms = Fx.Forms
	local V, CF = Vector3.new, CFrame.new
	local sin, cos, abs, max, min, exp, pi = math.sin, math.cos, math.abs, math.max, math.min, math.exp, math.pi
	local TAU, UP = math.pi * 2, V(0, 1, 0)
	local LOW = kit.QUALITY < 1
	local SMOOTH = Enum.Material.SmoothPlastic
	local HIDE = CF(0, 1e4, 0)
	local rng = Random.new(31)
	local ss = Forms.ss
	local function R3(a, b)
		return rng:NextNumber(a, b)
	end
	local function grey(q)
		q = math.floor(math.clamp(q, 0, 1) * 24 + 0.5) / 24 -- ступени: цветов в сетке мало
		return Color3.new(q, q, q)
	end
	-- строим по чуть-чуть, чтобы игра не замирала
	local t0 = 0
	local function breathe()
		if os.clock() - t0 > 0.004 then
			task.wait()
			t0 = os.clock()
		end
	end

	---------------------------------------------------------------------------
	-- СБОРКА. Все размеры в долях: коробка от LO до HI, точки за неё не выходят. Свет ровный (нормаль вверх), объём лежит в цвете
	local LO, HI = V(-2.6, -1.2, -2.6), V(2.6, 3.2, 2.6)
	local MID = (LO + HI) / 2
	local A, B = LO + V(0.001, 0.001, 0.001), HI - V(0.001, 0.001, 0.001)
	local function weave(col, tri, start)
		return Gate.run("Wind", function(em)
		local ids, hues, own, at = {}, {}, {}, {}
		local norm = em:AddNormal(UP)
		for i, c in col do
			at[i] = start[i] - MID
			ids[i] = em:AddVertex(at[i])
			local key = c:ToHex()
			hues[key] = hues[key] or em:AddColor(c, 1)
			own[i] = hues[key]
			if i % 150 == 0 then
				breathe()
			end
		end
		for i = 1, #tri, 3 do
			local a, b, c = tri[i], tri[i + 1], tri[i + 2]
			local f = em:AddTriangle(ids[a], ids[b], ids[c])
			em:SetFaceNormals(f, { norm, norm, norm })
			em:SetFaceColors(f, { own[a], own[b], own[c] })
			if i % 300 == 1 then
				breathe()
			end
		end
		-- по крошке в двух углах коробки: они держат размер детали, пока ветер ходит
		for _, q in { LO, HI } do
			local s = (MID - q) * 0.0005
			local a, b, c = em:AddVertex(q - MID), em:AddVertex(q - MID + V(s.X, 0, 0)), em:AddVertex(q - MID + V(0, s.Y, s.Z))
			em:SetFaceNormals(em:AddTriangle(a, b, c), { norm, norm, norm })
		end
		-- точки будут ходить: нужна копия постоянного размера (MeshGate). Ветер общий на всех героев, целых мест он не занимает:
		-- копия не вышла, значит рисуем по-старому
		local copy, mine = Gate.settle("Wind", em, ids, at)
		assert(copy, "no room for a live mesh")
		local p = AssetService:CreateMeshPartAsync(Content.fromObject(copy), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material, p.CFrame, p.Transparency = SMOOTH, HIDE, 1
		p.Parent = Fx.folder
		return false, { em = copy, ids = mine, part = p, busy = false }
		end)
	end
	local function show(m, origin, unit, color, tr, turn)
		local p = m.part
		if p.Parent == nil then
			p.Parent = Fx.folder
		end
		p.Color, p.Transparency = color, tr or 0
		p.Size, p.CFrame = (HI - LO) * unit, turn and CF(origin) * turn * CF(MID * unit) or CF(origin + MID * unit)
	end
	local function free(m)
		m.part.Transparency, m.part.CFrame, m.part.Material = 1, HIDE, SMOOTH
		m.busy = false
	end
	local function set(m, i, p)
		m.em:SetPosition(m.ids[i], p:Max(A):Min(B) - MID)
	end
	-- полоса между двумя рядами вершин, видна с двух сторон
	local function strip(tri, a, b, c, d)
		for _, q in { a, b, c, b, d, c, a, c, b, b, c, d } do
			table.insert(tri, q)
		end
	end

	---------------------------------------------------------------------------
	-- ЛЕНТЫ. N лент по M сечений и крошка. Нижний край ленты темнее верхнего: она выглядит выпуклой, а не плоской полоской
	local N, M, GRIT = LOW and 40 or 112, LOW and 7 or 10, LOW and 36 or 130
	local LAST = M - 1
	-- ширина вдоль ленты: длинный тонкий хвост, широкая ближе к голове, голова острая
	local BLADE = {}
	for j = 0, LAST do
		local k = 0.02 + 0.96 * j / LAST
		BLADE[j] = k ^ 0.9 * (1 - k) ^ 0.45 * 2.05
	end
	local function buildLace()
		local col, tri, start = {}, {}, {}
		for _ = 1, N do
			local tone = R3(0.72, 1)
			local v = #col
			for j = 0, LAST do
				local k = j / LAST
				table.insert(col, grey(tone * (0.3 + 0.52 * k)))
				table.insert(col, grey(tone * (0.62 + 0.38 * k)))
				table.insert(start, V(0, 0, 0))
				table.insert(start, V(0, 0, 0))
				if j > 0 then
					strip(tri, v + j * 2 - 1, v + j * 2, v + j * 2 + 1, v + j * 2 + 2)
				end
			end
		end
		for _ = 1, GRIT do
			local v, c = #col, grey(R3(0.25, 0.8))
			for _ = 1, 4 do
				table.insert(col, c)
				table.insert(start, V(0, 0, 0))
			end
			strip(tri, v + 1, v + 2, v + 3, v + 4)
		end
		local m = weave(col, tri, start)
		m.flat = {}
		return m
	end
	-- сечение ленты: p середина, side до края
	local function rung(m, i, j, p, side)
		local v = (i - 1) * M * 2 + j * 2
		m.flat[i] = nil
		set(m, v + 1, p - side)
		set(m, v + 2, p + side)
	end
	-- лента сейчас не нужна: сжать в точку один раз
	local function hush(m, i)
		if not m.flat[i] then
			m.flat[i] = true
			local v, o = (i - 1) * M * 2, V(0, 0, 0)
			for j = 1, M * 2 do
				set(m, v + j, o)
			end
		end
	end
	-- крошка: ромб, вытянут по ходу полёта. r 0: спрятать
	local function grain(m, i, p, way, r, long)
		local v = N * M * 2 + (i - 1) * 4
		local x = way:Cross(abs(way.Y) > 0.9 and Vector3.xAxis or UP)
		x = x.Magnitude > 1e-4 and x.Unit * r or V(r, 0, 0)
		local y = way * (r * long)
		set(m, v + 1, p + y)
		set(m, v + 2, p - x)
		set(m, v + 3, p + x)
		set(m, v + 4, p - y)
	end
	local laces = {}
	local function grab()
		for _, m in laces do
			if not m.busy then
				m.busy = true
				return m
			end
		end
		return nil
	end

	---------------------------------------------------------------------------
	-- ЗАВЕСА по кругу: тело воронки и стена взрыва. NU колонок, NV рядов. twist: складки идут винтом, иначе прямо вверх
	local NU, NV = LOW and 20 or 32, LOW and 16 or 27
	-- СКЛАДКИ ВОРОНКИ идут винтом, внахлёст, как лепестки: край выше нависает над следующим. 0: под навесом, 1: сам край
	local TWIST, TURNS = 2, LOW and 3.2 or 5
	local function shelf(a, y)
		return (TWIST * a / TAU + TURNS * y ^ 0.85) % 1
	end
	local function buildVeil(twist)
		local col, tri, start, cols = {}, {}, {}, {}
		for i = 0, NU - 1 do
			cols[i] = { a = i / NU * TAU, lane = R3(0, 1), high = R3(0, 1), ph = R3(0, TAU) }
		end
		-- соседние колонки похожи, но через две-три идёт провал: край рвётся на пальцы
		for i = 0, NU - 1 do
			local c = cols[i]
			c.tear = math.clamp(0.42 + 0.5 * sin(c.a * 7 + 1.3) * cos(c.a * 4) + 0.7 * (c.high - 0.5), 0, 1)
		end
		for i = 0, NU - 1 do
			local c = cols[i]
			for j = 0, NV do
				local y = j / NV
				local fold = twist and shelf(c.a, y) or c.tear
				table.insert(col, grey(twist and 0.16 + 0.6 * fold ^ 1.4 + 0.1 * y + 0.14 * c.lane * fold or 0.22 + 0.36 * fold + 0.3 * y + 0.12 * c.lane))
				table.insert(start, V(cos(c.a) * 0.4, y, sin(c.a) * 0.4))
				if j > 0 then
					local a, b = i * (NV + 1) + j, (i + 1) % NU * (NV + 1) + j
					strip(tri, a, b, a + 1, b + 1)
				end
			end
		end
		local m = weave(col, tri, start)
		m.cols = cols
		return m
	end
	local funnel, wall
	-- ВОЛНА ПЫЛИ по земле: сплошное рваное кольцо, гребень заворачивается наружу. WU колонок, WV рядов: снизу темнее, гребень светлый
	local WU, WV = LOW and 36 or 72, LOW and 5 or 8
	local surf
	local function buildSurf()
		local col, tri, start, cols = {}, {}, {}, {}
		for i = 0, WU - 1 do
			local a = i / WU * TAU
			cols[i] = { a = a, ph = R3(0, TAU), tear = math.clamp(0.46 + 0.24 * sin(a * 5 + 0.7) + 0.22 * sin(a * 9 + 2) + 0.14 * sin(a * 17 + 4) + 0.3 * (R3(0, 1) - 0.5), 0.04, 1), tone = R3(0.7, 1.15), lag = 0.5 + 0.3 * sin(a * 7 + 1.3) + 0.2 * sin(a * 13 + 3) + 0.2 * (R3(0, 1) - 0.5) }
		end
		for i = 0, WU - 1 do
			for j = 0, WV do
				local y = j / WV
				table.insert(col, grey(min(1, (0.3 + 0.62 * y ^ 0.8) * cols[i].tone))) -- колонки разного тона: полосы, а не гладкий валик
				table.insert(start, V(cos(cols[i].a) * 0.4, 0, sin(cols[i].a) * 0.4))
				if j > 0 then
					local a, b = i * (WV + 1) + j, (i + 1) % WU * (WV + 1) + j
					strip(tri, a, b, a + 1, b + 1)
				end
			end
		end
		local m = weave(col, tri, start)
		m.cols = cols
		return m
	end

	---------------------------------------------------------------------------
	-- СМЕРЧ. Доля 1 = его высота. dir: куда крутит (-1: угол убывает).
	-- o: wide(y) радиус в студах на высоте y (доля), dir, bend (на сколько студов качает верх), body, band (цвета), tr (прозрачность лент), seed
	-- step(dt, base, high, squeeze, out): out 0..1 его разрывает. lean(y): сдвиг оси на этой высоте, студы
	function Wind.lean(t, y, bend)
		-- волна бежит снизу вверх, раз в пару секунд порыв кладёт весь смерч набок
		local gust = 0.65 + 0.35 * sin(t * 1.7 + 0.8) * sin(t * 0.9)
		return V(sin(t * 2.6 - y * 3.6) * 0.62 + sin(t * 4.9 - y * 6.5) * 0.24, 0, cos(t * 2.1 - y * 3.1) * 0.55 + sin(t * 5.6 - y * 7.4 + 1) * 0.2) * (bend * gust * (0.12 + 0.88 * y))
	end
	local function born(b, i)
		local q = i / N
		b.a = R3(0, TAU)
		b.t, b.ph = 0, R3(0, TAU)
		if q <= 0.24 then -- широкие полотнища: ложатся поверх складок
			b.kind, b.w, b.span, b.spd, b.life, b.rad, b.y, b.climb, b.peel = 1, R3(0.014, 0.034), R3(2, 3.6), R3(6, 9), R3(0.7, 1.1), R3(1, 1.08), R3(0, 0.82) ^ 0.8, R3(0.1, 0.24), R3(-0.1, 0.35)
		elseif q <= 0.6 then -- быстрые узкие, отходят от стены
			b.kind, b.w, b.span, b.spd, b.life, b.rad, b.y, b.climb, b.peel = 1, R3(0.004, 0.012), R3(1.6, 4), R3(9, 15), R3(0.45, 0.8), R3(1.06, 1.34), R3(0, 0.9), R3(0.1, 0.36), R3(-0.3, 0.6)
		elseif q <= 0.86 then -- стягиваются с земли к подножию и уходят вверх
			b.kind, b.w, b.span, b.spd, b.life, b.rad, b.y, b.climb, b.peel = 2, R3(0.006, 0.024), R3(1.2, 2.6), R3(5, 8), R3(0.6, 1), R3(1.6, 3), R3(0.006, 0.05), R3(0.05, 0.3), R3(0.2, 0.9)
		else -- венец: наверху ветер раскрывается наружу
			b.kind, b.w, b.span, b.spd, b.life, b.rad, b.y, b.climb, b.peel = 3, R3(0.012, 0.034), R3(1.6, 3), R3(4, 7), R3(0.6, 1), R3(0.4, 0.9), R3(0.84, 0.97), R3(0.04, 0.14), R3(0.5, 1)
		end
	end
	-- bare: одни ленты, без тела (когда у смерча уже есть своё). axis(y): своя ось, сдвиг в студах. clear(x, z, y): 0..1, где ленте быть тоньше (перед героем)
	function Wind.twister(o)
		if not Wind.ready then
			return nil
		end
		local m = grab()
		if not m then
			return nil
		end
		local f = not o.bare and not funnel.busy and funnel or nil
		if f then
			f.busy = true
		end
		local dir, bend, wide = o.dir or 1, o.bend or 3, o.wide
		local list, bits = {}, {}
		for i = 1, N do
			local b = {}
			born(b, i)
			b.t = R3(0, 1) * b.life * 0.9
			list[i] = b
		end
		for i = 1, GRIT do
			bits[i] = { a = R3(0, TAU), y = R3(0, 1), rad = R3(1.02, 1.5), spd = R3(5, 11), up = R3(0.15, 0.7), r = R3(0.0016, 0.0052) }
		end
		local w = { t = o.seed or 0 }
		local beat = 0
		function w.lean(y)
			return Wind.lean(w.t, y, bend)
		end
		function w.step(dt, base, high, squeeze, out)
			squeeze, out = squeeze or 1, out or 0
			w.t += dt
			beat += 1
			local t, unit = w.t, high
			local function axis(y)
				return (o.axis and o.axis(y) or Wind.lean(t, y, bend)) / unit
			end
			local gone = 1 - out
			show(m, base, unit, o.band, o.tr or 0)
			if f then
				show(f, base, unit, o.body, 0)
				-- тело: крутится целиком, стенки дышат, верх рваный. Кадр через кадр: оно крупное, глаз не заметит
				if beat % 2 == 1 or beat < 3 then
					local n = 0
					local at = {}
					for j = 0, NV do
						local y = j / NV
						at[j] = { y = y, r = wide(y) / unit * squeeze * (1 + 0.9 * max(0, 1 - y / 0.1) ^ 2) * gone ^ 0.7, c = axis(y) }
					end
					for i = 0, NU - 1 do
						local c = f.cols[i]
						local a = c.a + dir * t * 5.5
						local ca, sa = cos(a), sin(a)
						for j = 0, NV do
							local q = at[j]
							n += 1
							local r = q.r * (0.78 + 0.24 * shelf(c.a, q.y) ^ 1.3 + 0.05 * sin(3 * c.a - t * 10 + q.y * 8))
							local y = q.y
							if j == NV then
								y += 0.1 * (c.high - 0.35) + 0.03 * sin(t * 9 + c.ph)
							end
							set(f, n, V(q.c.X + ca * r, y * (1 - 0.75 * out), q.c.Z + sa * r))
						end
					end
				end
			end
			for i, b in list do
				b.t += dt
				if b.t >= b.life then
					if out > 0 then
						hush(m, i)
						continue
					end
					born(b, i)
				end
				if LOW and (i + beat) % 2 == 0 then
					continue
				end
				local env = ss(0, 0.22, b.t / b.life) * (1 - ss(0.68, 1, b.t / b.life)) * (1 - out) ^ 0.5
				for j = 0, LAST do
					local k = j / LAST
					local age = max(0, b.t - b.span / b.spd * (1 - k)) -- где голова была раньше: лента скользит по своему же следу
					local u = age / b.life
					local y, r
					if b.kind == 1 then
						y = b.y + b.climb * u
						r = wide(min(1, y)) * b.rad
					elseif b.kind == 2 then
						y = b.y + b.climb * u ^ 2.6
						r = wide(y) * (1.04 + (b.rad - 1) * 1.5 * (1 - u) ^ 1.5)
					else
						y = b.y + b.climb * u
						r = wide(1) * (0.98 + b.rad * u ^ 1.3)
					end
					r = r / unit * squeeze * (1 + 1.1 * out * (0.4 + b.rad * 0.6))
					local a = b.a + dir * b.spd * age
					local ca, sa = cos(a), sin(a)
					local c = axis(y)
					r *= 1 + 0.03 * sin(t * 12 + b.ph + k * 5)
					local fat = b.w * env * BLADE[j] * (o.clear and o.clear(ca, sa, y) or 1)
					local peel = b.peel + 0.35 * sin(t * 8 + b.ph + k * 3)
					rung(m, i, j, V(c.X + ca * r, y * (1 - 0.5 * out), c.Z + sa * r), V(ca * peel, 1, sa * peel) * fat)
				end
			end
			for i, b in bits do
				if (i + beat) % 2 == 0 then
					b.y += b.up * dt * 2
					if b.y > 1.05 then
						b.y, b.a, b.rad = 0, R3(0, TAU), R3(1.02, 1.6)
					end
					b.a += dir * b.spd * dt * 2
					local r = wide(min(1, b.y)) / unit * b.rad * squeeze * (1 + 1.4 * out)
					local ca, sa, c = cos(b.a), sin(b.a), axis(b.y)
					grain(m, i, V(c.X + ca * r, b.y, c.Z + sa * r), V(-sa * dir, 0.2, ca * dir), b.r * gone, 2.6)
				end
			end
		end
		function w.give()
			if not w.gone then
				w.gone = true
				free(m)
				if f then
					free(f)
				end
			end
		end
		return w
	end

	---------------------------------------------------------------------------
	-- ВЗРЫВ. Доля 1 = радиус r. Живёт сам. o: at, r, high (высота в долях r, 1.5), soil (земля), pale (светлая кромка), swirl (закручен, оборотов),
	-- push (куда сносит, доли r), away (со стороны, куда смотрит этот вектор, взрыв низкий: там герой; не задан: со стороны камеры), life, haze (мягкая дымка, 1), wait,
	-- flat (низкая волна наружу, середина пустая: удар вокруг героя), turn (поворот: струи бьют вдоль его +Y, например из стены). Вернула false: сетка занята или выключена, рисуй сам
	-- высота струи (доля) через u секунд: рванула, зависла, упала
	local function arc(u, rush, hang)
		if u < rush then
			local k = 1 - u / rush
			return 1 - k * k
		end
		local k = (u - rush) / hang
		return 1 - k * k
	end
	function Wind.blast(o)
		local r, soil = o.r, o.soil
		local high, life, swirl, push = o.high or 1.5, o.life or 1.25, (o.swirl or 0) * TAU, o.push or V(0, 0, 0)
		local pale = o.pale or soil:Lerp(Color3.new(1, 1, 1), 0.35)
		-- ДЫМКА: мягкая, стелется по земле и всплывает. Это частицы, круглых комьев нет
		local haze = o.haze or 1
		if haze > 0 then
			Forms.act((o.wait or 0) + 0.4, {}, function(t)
				if t < 0.03 then
					return
				end
				for i = 1, LOW and 1 or 3 do
					local a = i * 2.1 + R3(0, 1)
					-- почти прозрачная и цвета земли: светлая и плотная читается белыми шарами
					kit.puff(o.at + V(cos(a), 0.3, sin(a)) * r * (o.flat and 0.9 or 0.45), 7 * haze, { texture = kit.PUFF, color = soil:Lerp(pale, 0.35), color2 = soil, size = r * 0.3, size2 = r * 1.1, tr = 0.82, life = life * 1.35, speed = r * 1.6, up = r * 0.12 })
				end
				return true
			end, o.wait)
		end
		local m = Wind.ready and grab() or nil
		if not m then
			return false
		end
		local f = not wall.busy and not o.bare and not o.flat and wall or nil
		local g = not surf.busy and not o.turn and surf or nil
		for _, q in { f, g } do
			q.busy = true
		end
		local jets, bits = {}, {}
		local away, turn = o.away, o.turn
		local cam = workspace.CurrentCamera
		if not away and not turn and cam then
			local q = cam.CFrame.Position - o.at
			away = V(q.X, 0, q.Z).Magnitude > 0.1 and V(q.X, 0, q.Z).Unit or nil
		end
		local function low(a) -- со стороны героя ниже
			return away and 1 - 0.72 * max(0, cos(a) * away.X + sin(a) * away.Z) or 1
		end
		for i = 1, N do
			local q = i / N
			local a = i * 2.39996 + R3(-0.2, 0.2)
			local b = { a = a, ph = R3(0, TAU), turn = R3(-0.7, 0.7) }
			local small = low(a)
			-- go: как далеко улетит, top: как высоко, w: ширина у земли, r0: откуда бьёт, hold: сколько держится за землю (доля жизни)
			if q <= 0.46 then -- корона: копья растут из земли вверх и наружу
				b.go, b.top, b.w, b.at, b.r0, b.hold = R3(0.3, 1.1), high * R3(0.45, 1.05) * small, 0.035 + 0.12 * R3(0, 1) ^ 1.8, R3(0, 0.06), R3(0.12, 0.42), R3(0.1, 0.3)
			elseif q <= 0.8 then -- низкие: звездой по земле, дугой вниз
				b.go, b.top, b.w, b.at, b.r0, b.hold = R3(0.8, 1.6), high * R3(0.12, 0.36) * small, 0.025 + 0.09 * R3(0, 1) ^ 2, R3(0, 0.07), R3(0.3, 0.55), R3(0.1, 0.3)
			else -- пики из середины
				b.go, b.top, b.w, b.at, b.r0, b.hold = R3(0.02, 0.26), high * R3(0.95, 1.5) * (small * 0.5 + 0.5), 0.045 + 0.11 * R3(0, 1) ^ 1.6, R3(0, 0.04), R3(0, 0.2), R3(0.12, 0.3)
			end
			if o.flat then -- удар вокруг героя: середина пустая, земля летит только наружу и низко
				b.go, b.top, b.w, b.at, b.r0, b.hold = R3(0.45, 1.25), high * R3(0.12, 0.6) * small, 0.012 + 0.06 * R3(0, 1) ^ 2.4, R3(0, 0.08), R3(0.6, 0.95), R3(0.2, 0.4)
			end
			b.rush, b.hang = R3(0.16, 0.27) * life, R3(0.34, 0.56) * life
			b.rag = {} -- рваные края: у каждого сечения своя ширина и сдвиг, иначе струя гладкая, как лист растения
			for j = 0, LAST do
				b.rag[j] = { R3(0.45, 1.5), R3(-0.6, 0.6) }
			end
			jets[i] = b
		end
		for i = 1, GRIT do
			local a = R3(0, TAU)
			bits[i] = { a = a, go = R3(0.2, 1.9), top = high * R3(0.2, 1.35) * low(a), r = R3(0.004, 0.016), at = R3(0, 0.08), rush = R3(0.2, 0.34) * life, hang = R3(0.4, 0.62) * life }
		end
		local tidy = { give = function()
			free(m)
			for _, q in { f, g } do
				free(q)
			end
		end }
		local beat = 0
		local low1, floorY, look = o.at.Y, o.at.Y, 0
		Forms.act(life, { tidy }, function(t, _, dt)
			beat += 1
			-- блоки под взрывом сломали: земля взлетела с прежней высоты, а падает уже на дно ямы
			if not turn and t >= look then
				look = t + 0.1
				local g = kit.ground(V(o.at.X, floorY + 2, o.at.Z), 20)
				floorY = g and min(floorY, g.Y) or floorY
			end
			low1 += (floorY - low1) * (t > 0.22 * life and min(1, dt * 7) or 0)
			local base = V(o.at.X, low1, o.at.Z)
			-- тает прозрачностью, а не только шириной: иначе в воздухе остаются веточки
			local melt = ss(0.34, 0.76, t / life)
			show(m, base, r, pale, melt, turn)
			if f then
				show(f, base, r, soil, melt, turn)
			end
			if g then
				local out = 1 - exp(-t * 3.4 / life)
				show(g, turn and base or V(base.X, o.at.Y + 0.05, base.Z), r, pale:Lerp(soil, 0.2), 0.22 + 0.78 * ss(0.12, 0.62, t / life), turn)
				-- ВОЛНА: бежит наружу по целой земле вокруг ямы, гребень рваный и заворачивается, сзади оседает
				if beat % 2 == 0 or beat < 3 then
					local n = 0
					for i = 0, WU - 1 do
						local c = g.cols[i]
						local far = (o.flat and 0.7 or 0.4) + (1.35 + 0.22 * c.tear) * out * (0.55 + 0.45 * low(c.a))
						local tall = high * (0.06 + 0.58 * c.tear ^ 1.5) * low(c.a) ^ 1.6 * ss(0, 0.07, t) * (1 - 0.5 * out) * (1 + 0.16 * sin(t * 9 + c.ph))
						local a = c.a + swirl * out * 0.6
						for j = 0, WV do
							local y = j / WV
							n += 1
							-- сечение: пологий бок сзади, гребень нависает вперёд
							local rad = far - 0.3 * (1 - y) ^ 1.5 + (0.12 + 0.34 * c.lag) * y ^ 2.4 * (0.4 + out) + 0.025 * sin(y * 9 - t * 13 + c.ph)
							local h = tall * (y - 0.3 * y ^ 5)
							set(g, n, V(cos(a) * rad, h - 0.02, sin(a) * rad))
						end
					end
				end
			end
			-- СТЕНА: поднялась разом, разошлась, порвалась на пальцы и опала
			if f and (beat % 2 == 1 or beat < 3) then
				local n = 0
				local out = 1 - exp(-t * 5.5)
				for i = 0, NU - 1 do
					local c = f.cols[i]
					local u = max(0, t - 0.02 * c.lane)
					local h = max(0, arc(u, 0.16 * life, (0.2 + 0.2 * c.tear) * life)) * high * (0.16 + 0.5 * c.tear ^ 1.4) * low(c.a)
					for j = 0, NV do
						local y = j / NV
						n += 1
						local a = c.a + swirl * (1 - exp(-t * 2.4)) * (0.3 + 0.7 * y)
						-- внизу стена уже, верх отгибается наружу и заворачивается
						local rad = (0.18 + 0.36 * out) * (0.82 + 0.62 * y ^ 1.6 * out) + 0.03 * sin(y * 11 - t * 15 + c.ph)
						local tall = h * (y - 0.22 * y ^ 3 * out)
						-- колонка опала: убрать совсем, иначе на земле остаётся плоское кольцо
						set(f, n, h > 0 and V(cos(a) * rad + push.X * y * out, tall - 0.02, sin(a) * rad + push.Z * y * out) or V(0, -0.1, 0))
					end
				end
			end
			for i, b in jets do
				if LOW and (i + beat) % 2 == 0 then
					continue
				end
				local u = max(0, t - b.at)
				local full = b.rush + b.hang
				local old = u / full
				if old > 1 then
					hush(m, i)
					continue
				end
				-- хвост стоит в земле, пока струя растёт, потом отрывается и догоняет голову
				local tail = u * ss(b.hold, 0.95, old) ^ 0.8
				local thin = min(1, u * 16) * (1 - ss(0.25, 0.85, old))
				local last
				for j = 0, LAST do
					local k = j / LAST
					local at = tail + (u - tail) * k
					local slow = 1 - exp(-at * 4.2)
					local rad = b.r0 + b.go * slow
					local a = b.a + swirl * slow * (0.35 + 0.65 * k) + 0.05 * sin(at * 13 + b.ph)
					local p = V(cos(a) * rad, max(-0.05, arc(at, b.rush, b.hang) * b.top), sin(a) * rad) + push * slow
					local way = last and p - last or V(cos(a) * b.go, b.top, sin(a) * b.go)
					way = way.Magnitude > 1e-5 and way.Unit or UP
					last = p
					-- поперёк полёта и по кругу: лента видна широкой стороной и от героя, и сбоку
					local round = V(-sin(a), 0, cos(a))
					local side = round * cos(b.turn) + way:Cross(round) * sin(b.turn)
					-- копьё: широкое у земли, сходит в остриё
					local fat = b.w * thin * (1 - k) ^ 0.75
					rung(m, i, j, p + side * (fat * b.rag[j][2]), side * (fat * b.rag[j][1] * min(1, 0.35 + (j / 3) * (tail > 0 and 1 or 9)) + 0.0004))
				end
			end
			for i, b in bits do
				if (i + beat) % 2 == 0 then
					local u = max(0, t - b.at)
					local slow = 1 - exp(-u * 3.4)
					local y = arc(u, b.rush, b.hang) * b.top
					local a = b.a + swirl * slow * 0.7
					local dy = (arc(u + 0.02, b.rush, b.hang) * b.top - y) * 50
					local way = V(cos(a) * b.go * 3.4 * (1 - slow), dy, sin(a) * b.go * 3.4 * (1 - slow))
					grain(m, i, V(cos(a) * (0.2 + b.go * slow), y, sin(a) * (0.2 + b.go * slow)) + push * slow, way.Magnitude > 1e-3 and way.Unit or UP, y > -0.02 and u > 0 and b.r or 0, 1.7)
				end
			end
		end, o.wait)
		return true
	end

	---------------------------------------------------------------------------
	-- ПОТОК вдоль пути. o: at (середина), unit (от неё до самого дальнего места, студы), path(u, b) -> место в мире (u от 0 до 1, у ленты b свои b.a, b.q, b.z от -1 до 1),
	-- n (сколько лент), life, fly (за сколько лента пробегает путь), long (длина в долях пути), wide (половина ширины, студы), color, tr, loop (пускать снова), live() -> false: пора гаснуть
	function Wind.stream(o)
		local m = Wind.ready and grab() or nil
		if not m then
			return false
		end
		local unit, fly, life = o.unit, o.fly, o.life
		local n = min(N, LOW and math.ceil(o.n * 0.4) or o.n)
		local list = {}
		for i = 1, n do
			list[i] = { i = i, a = R3(0, TAU), q = R3(0, 1), z = R3(-1, 1), ph = R3(0, TAU), at = max(0, life - fly) * (i - 1) / n * (o.loop and 0.5 or 1) + R3(0, 0.03), fly = fly * R3(0.75, 1.15), w = R3(0.45, 1.1), long = (o.long or 0.4) * R3(0.7, 1.3) }
		end
		for i = n + 1, N do
			hush(m, i)
		end
		for i = 1, GRIT do
			grain(m, i, V(0, 0, 0), UP, 0, 1)
		end
		local tidy = { give = function()
			free(m)
		end }
		if o.lit then -- ночью: лента светится своим тусклым цветом, иначе её не видно
			m.part.Material = Enum.Material.Neon
		end
		local dim = 0
		Forms.act(life, { tidy }, function(t, k, dt)
			if o.live and not o.live() then
				dim += dt * 6
				if dim >= 1 then
					return true
				end
			end
			local base = typeof(o.at) == "function" and o.at() or o.at
			local cam = workspace.CurrentCamera
			local eye = cam and cam.CFrame.Position or base + V(0, 8, 10)
			show(m, base, unit, o.color, (o.tr or 0) + (1 - (o.tr or 0)) * dim)
			for i, b in list do
				local head = (t - b.at) / b.fly
				if o.loop and head > 1 + b.long and life - t > b.fly then
					b.at, b.a, b.q, b.z = t, R3(0, TAU), R3(0, 1), R3(-1, 1)
					head = 0
				end
				if head <= 0 or head > 1 + b.long then
					hush(m, i)
					continue
				end
				local last
				for j = 0, LAST do
					local u = head - b.long * (1 - j / LAST)
					local p = o.path(math.clamp(u, 0, 1), b)
					local way = last and p - last
					last = p
					if j == 0 then
						way = o.path(math.clamp(u, 0, 1) + 0.02, b) - p
					end
					local side = way:Cross(eye - p)
					side = side.Magnitude > 1e-4 and side.Unit or UP
					local fat = o.wide * b.w * sin(pi * (0.03 + 0.94 * j / LAST)) ^ 0.9 * ss(0, 0.12, head) * (1 - ss(0.9, 1 + b.long, head)) * (1 + 0.25 * sin(t * 14 + b.ph + j))
					rung(m, i, j, (p - base) / unit, side * (fat / unit))
				end
			end
		end, o.wait)
		return true
	end

	---------------------------------------------------------------------------
	local asked
	-- собирает сетки один раз, понемногу
	function Wind.load()
		if asked then
			return
		end
		asked, t0 = true, os.clock()
		local ok, err = pcall(function()
			for i = 1, LOW and 2 or 3 do
				laces[i] = buildLace()
			end
			funnel, wall, surf = buildVeil(true), buildVeil(false), buildSurf()
		end)
		Wind.ready = ok
		if not ok then
			Gate.free("Wind")
			warn("Wind: storms and blasts use simple shapes. To see the real wind turn on Experience Settings > Security > Allow Mesh / Image APIs. " .. tostring(err))
		end
	end
	-- для теста
	function Wind.nets()
		local all = { funnel, wall, surf }
		for _, m in laces do
			table.insert(all, m)
		end
		return all
	end
	return Wind
end
