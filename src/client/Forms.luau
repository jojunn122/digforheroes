-- ФОРМЫ ЭФФЕКТОВ: гладкие сетки из Shared/FxFormsMesh (полумесяц, рваная волна, корона, кристалл, осколок, иней, крик, клуб пыли).
-- puff: клок пыли, снега или дыма. Рисует их tools/model/fx_forms.py. Если Mesh API выключен, та же форма складывается из нескольких брусков.
-- take/put/paint/fade/give: одна форма. blow: большой удар из слоёв, живёт сам: родился, перелетел, порвался, истончился.
-- fling: осколок летит, отскакивает и тает. act: своё действие каждый кадр. Всё берётся из пула и возвращается в него.
local Gate = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").MeshGate)
local MeshKit = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").MeshKit)
local Shared = game:GetService("ReplicatedStorage").Shared
-- наборы форм: один файл больше 195 000 знаков Studio не откроет
local KITS = { FxForms = require(Shared.FxFormsMesh), FxWater = require(Shared.FxWaterMesh), FxGarden = require(Shared.FxGardenMesh), FxRubber = require(Shared.FxRubberMesh), FxInk = require(Shared.FxInkMesh), FxFire = require(Shared.FxFireMesh), FxBall = require(Shared.FxBallMesh), FxMagma = require(Shared.FxMagmaMesh), FxVoid = require(Shared.FxVoidMesh), FxGravity = require(Shared.FxGravityMesh), FxSky = require(Shared.FxSkyMesh), FxTwister = require(Shared.FxTwisterMesh), FxRoller = require(Shared.FxRollerMesh), FxGush = require(Shared.FxGushMesh), FxSurf = require(Shared.FxSurfMesh), FxRift = require(Shared.FxRiftMesh), FxWebA = require(Shared.FxWebAMesh), FxWebB = require(Shared.FxWebBMesh) }
KITS.FxSlag = require(Shared.FxSlagMesh)
KITS.FxShark = require(Shared.FxSharkMesh)
KITS.FxVolcano = require(Shared.FxVolcanoMesh)
KITS.FxKing = require(Shared.FxKingMesh)
KITS.FxWill = require(Shared.FxWillMesh)
KITS.FxFang = require(Shared.FxFangMesh)
KITS.FxSpire = require(Shared.FxSpireMesh)
KITS.FxWisp = require(Shared.FxWispMesh) -- клочья пыли
KITS.FxHavoc = require(Shared.FxHavocMesh)
KITS.FxComet = require(Shared.FxCometMesh)
KITS.FxToll = require(Shared.FxTollMesh)
KITS.FxRiftDusk = require(Shared.FxRiftDuskMesh)
KITS.FxDusk = require(Shared.FxDuskMesh)
KITS.FxDuskDust = require(Shared.FxDuskDustMesh)
KITS.FxDuskCut = require(Shared.FxDuskCutMesh)
KITS.FxDuskCoil = require(Shared.FxDuskCoilMesh)
KITS.FxDuskMight = require(Shared.FxDuskMightMesh)
KITS.FxDuskRend = require(Shared.FxDuskRendMesh)
KITS.FxRimeIce = require(Shared.FxRimeIceMesh)
KITS.FxRimeDome = require(Shared.FxRimeDomeMesh)
KITS.FxRuin = require(Shared.FxRuinMesh)
KITS.FxRuinRock = require(Shared.FxRuinRockMesh)
KITS.FxRage = require(Shared.FxRageMesh)
KITS.FxRageRing = require(Shared.FxRageRingMesh)
KITS.FxRageStone = require(Shared.FxRageStoneMesh)
KITS.FxRageLand = require(Shared.FxRageLandMesh)
KITS.FxRimeCold = require(Shared.FxRimeColdMesh)
KITS.FxRay = require(Shared.FxRayMesh)
for _, name in { "FxQuakeAir", "FxQuakeShell", "FxQuakeLand", "FxQuakeFar", "FxSplitNear", "FxSplitFar", "FxSplitWall" } do -- Seismic Devastation и World Splitter (Hodrek)
	KITS[name] = require(Shared[name .. "Mesh"])
end
local BONES = {}
for _, data in KITS do
	for name, list in data.bones do
		BONES[name] = list
	end
end

return function(Fx, part, kit)
	local Forms = {}
	local rng = Random.new()
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local HIDE = CF(0, 1e4, 0)
	local LOW = kit.QUALITY < 1
	Forms.mirror = KITS.FxForms.mirror -- сколько кусков в ледяном зеркале
	Forms.names = BONES
	MeshKit.cuts = LOW and 2 or 3
	-- чьи формы строить первыми: того героя, которым играют (MeshGate). Остальные соберутся следом
	local OWN = {
		Bozzo = { "FxRubber" }, Tazo = { "FxInk", "FxFang", "FxComet", "FxSpire", "FxHavoc", "FxWisp", "WyrmMesh", "OniMesh" }, Skarn = { "FxForms", "WraithMesh" }, Tilda = { "FxWater", "ThunderMesh" }, Bramble = { "FxGarden", "SnapperMesh" }, Rukko = { "FxFire" },
		Brannok = { "FxMagma", "FxSlag", "FxShark", "FxVolcano", "FxFire" }, Selka = { "FxGravity", "FxVoid", "FxSky" }, Hodrek = { "FxQuakeAir", "FxQuakeShell", "FxQuakeLand", "FxQuakeFar", "FxSplitNear", "FxSplitFar", "FxSplitWall", "FxRift", "FxTwister", "FxWebA", "FxWebB", "FxRoller", "FxGush", "FxSurf", "FxBall" },
		Tolm = { "FxDuskRend", "FxDuskCut", "FxDuskCoil", "FxDuskMight", "FxDusk", "FxToll", "FxRiftDusk", "FxDuskDust", "Azure" }, Neva = { "FxRimeIce", "FxRimeDome", "FxRimeCold" },
		Korrag = { "FxRuin", "FxRuinRock", "FxRiftDusk", "FxDuskDust", "FxRage", "FxRageRing" },
	}
	function Forms.first(hero)
		Gate.calm(1)
		Gate.hurry({ hero.look.mesh, hero.look.titan and "BisentoMesh" or nil }, 1)
		Gate.hurry(OWN[hero.id] or {}, 1)
		Gate.hurry({ "FxForms", "FxBall", "FxGravity" }, 2) -- общие: камни, пыль, осколки
	end
	for kit_, data in KITS do
		task.spawn(MeshKit.load, kit_, data)
	end

	local byName, seen = {}, {}
	local function piece(name)
		if not byName[name] then
			for kit_ in KITS do
				if not seen[kit_] and MeshKit.kits[kit_] then
					seen[kit_] = true
					for _, k in MeshKit.kits[kit_] do
						byName[k.joint] = k
					end
				end
			end
		end
		return byName[name]
	end

	---------------------------------------------------------------------------
	-- ОДНА ФОРМА
	local pools = {}
	local function times(a, b)
		return Color3.new(a.R * b.R, a.G * b.G, a.B * b.B)
	end
	function Forms.take(name, color, mat, tr)
		local k = piece(name)
		if not k and color == Color3.new(1, 1, 1) then
			-- у сетки льда свой цвет внутри, брускам его даём сами
			if name:sub(1, 6) == "mirror" then
				color = Color3.fromHex("1E62C8"):Lerp(Color3.fromHex("D6F1FF"), (tonumber(name:sub(7)) * 0.37) % 1)
			elseif name:sub(1, 7) == "crystal" then
				color = Color3.fromHex("5FB2FF")
			end
		end
		-- пёстрая форма на Neon идёт частями, у каждой свой цвет (MeshKit, ЦВЕТ НА NEON)
		local cuts = k and k.cuts and (mat or NEON) == NEON and k.cuts or nil
		local key = k and (cuts and name .. "#" or name) or "bone"
		pools[key] = pools[key] or {}
		local h = { name = name, k = k, key = key, cuts = cuts, parts = {}, tr = tr or 0, color = color }
		for i = 1, cuts and #cuts or k and 1 or #BONES[name] do
			local own = cuts and key .. i or key
			pools[own] = pools[own] or {}
			local p = table.remove(pools[own])
			if not p then
				if k then
					p = (cuts and cuts[i] or k).part:Clone()
					p.Parent = Fx.folder
				else
					p = part(Vector3.one, HIDE, color, 1)
				end
			end
			p.Color, p.Material, p.Transparency = cuts and times(color, cuts[i].color) or color, mat or NEON, h.tr
			if not k then
				Fx.soft(p) -- без Mesh API форма из капель, а не из светящихся коробок
			end
			h.parts[i] = p
		end
		return h
	end
	-- есть ли настоящая сетка: без Mesh API форма собирается из брусков, и на каждую нужно по нескольку деталей
	function Forms.solid(name)
		return piece(name) ~= nil
	end
	-- где у формы середина (у куска зеркала это его место в полотне)
	local mids = {}
	function Forms.mid(name)
		local k = piece(name)
		if k then
			return k.at
		end
		if not mids[name] then
			local sum = Vector3.zero
			for _, b in BONES[name] do
				sum += V(b[1] + b[4], b[2] + b[5], b[3] + b[6]) / 2
			end
			mids[name] = sum / #BONES[name]
		end
		return mids[name]
	end
	-- cf: где ноль формы, s: размеры по осям (сама форма размером около 1). h.free: в cf стоит её середина
	function Forms.put(h, cf, s)
		if h.free then
			cf = cf * CF(-Forms.mid(h.name) * s)
		end
		if h.k then
			for i, p in h.parts do
				local q = h.cuts and h.cuts[i] or h.k
				p.Size = V(math.max(0.05, q.size.X * s.X), math.max(0.05, q.size.Y * s.Y), math.max(0.05, q.size.Z * s.Z))
				p.CFrame = cf * CF(q.at * s)
			end
			return
		end
		local mid = (s.X + s.Y + s.Z - math.max(s.X, s.Y, s.Z)) / 2
		for i, b in BONES[h.name] do
			local a, c = V(b[1], b[2], b[3]) * s, V(b[4], b[5], b[6]) * s
			local d = c - a
			local len = d.Magnitude
			local up = len > 0 and math.abs(d.Y / len) > 0.95 and Vector3.xAxis or Vector3.yAxis
			local wide = math.max(0.06, b[7] * (up.Y > 0 and math.max(s.X, mid) or mid))
			h.parts[i].Size = V(wide, math.max(0.06, b[8] * (up.Y > 0 and s.Y or mid)), math.max(0.06, len))
			h.parts[i].CFrame = cf * (len > 1e-3 and CFrame.lookAt((a + c) / 2, c, up) or CF(a))
		end
	end
	function Forms.paint(h, color, mat)
		h.color = color
		for i, p in h.parts do
			p.Color = h.cuts and times(color, h.cuts[i].color) or color
			if mat then
				p.Material = mat
				if not h.k then
					Fx.soft(p)
				end
			end
		end
	end
	function Forms.fade(h, tr)
		if tr ~= h.tr then
			h.tr = tr
			for _, p in h.parts do
				p.Transparency = tr
			end
		end
	end
	function Forms.give(h)
		-- линия или картинка из Light возвращается сама
		if h.give then
			h:give()
			return
		end
		if h.gone then
			return
		end
		h.gone = true
		for i, p in h.parts do
			local q = pools[h.cuts and h.key .. i or h.key]
			p.Transparency, p.CFrame = 1, HIDE
			if #q < (h.k and 40 or 400) then
				table.insert(q, p)
			else
				p:Destroy()
			end
		end
	end

	---------------------------------------------------------------------------
	-- ДЕЙСТВИЕ: fn(t, k, dt) каждый кадр. list: формы, которые потом вернутся в пул. Вернула true: закончить раньше
	local acts = {}
	function Forms.act(life, list, fn, wait)
		table.insert(acts, { t = -(wait or 0), life = life, list = list or {}, fn = fn })
	end
	local function stepActs(dt)
		for i = #acts, 1, -1 do
			local a = acts[i]
			a.t += dt
			if a.t < 0 then
				continue
			end
			if a.t >= a.life or a.fn(a.t, a.t / a.life, dt) then
				table.remove(acts, i)
				for _, h in ipairs(a.list) do
					Forms.give(h)
				end
			end
		end
	end

	-- ход размера: вылетел дальше, чем надо, вернулся
	function Forms.over(k)
		k = math.clamp(k, 0, 1) - 1
		return 1 + 2.7 * k ^ 3 + 1.7 * k * k
	end
	function Forms.ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
	end

	---------------------------------------------------------------------------
	-- БОЛЬШОЙ УДАР ИЗ СЛОЁВ: тёмный край шире и ниже, яркий цвет, белое ядро уже и выше. Форма рвётся: целая, рваная, клочья.
	-- kind: crescent | surge | crown | cry. o: core, color, edge (цвета), life, wait, at(k, t) -> cf, размеры; tall: насколько ядро выше
	local STAGES = {
		crescent = { "crescent1", "crescent2", "crescent3" }, surge = { "surge1", "surge2", "surge3" }, crown = { "crown1", "crown2", "crown3" }, cry = { "cry1", "cry2", "cry2" },
		splash = { "splash1", "splash2", "splash3" },
	}
	-- слой: на сколько форма рваная, размер в плоскости, высота
	local LAYERS = {
		crescent = { { "edge", 0, 1.07, 0.55 }, { "color", 0, 1, 1 }, { "core", 1, 0.985, 1.7 } },
		surge = { { "edge", 0, 0.95, 1.35 }, { "color", 0, 1, 1 }, { "core", 1, 1.03, 0.6 } },
		crown = { { "edge", 0, 0.9, 1.12 }, { "color", 0, 1, 1 }, { "core", 1, 0.86, 1.02 } },
		splash = { { "edge", 0, 1.1, 0.8 }, { "color", 0, 1, 1 }, { "core", 1, 0.88, 1.12 } },
		cry = { { "edge", 0, 1.1, 0.94 }, { "color", 0, 1, 1 }, { "core", 1, 0.72, 0.9 } },
	}
	function Forms.blow(kind, o)
		local names, layers = STAGES[kind], {}
		local cut = o.cut or { 0.3, 0.62 }
		for _, l in LAYERS[kind] do
			if o[l[1]] then
				table.insert(layers, { color = o[l[1]], l = l, stage = 0, mat = l[1] == "edge" and SMOOTH or NEON, tr = l[1] == "edge" and (o.edgeTr or 0.15) or o.tr or 0 })
			end
		end
		local a = { t = -(o.wait or 0), life = o.life, list = {}, fn = nil }
		a.fn = function(t, k)
			local cf, s = o.at(k, t)
			local stage = k < cut[1] and 1 or k < cut[2] and 2 or 3
			-- под конец истончается, а не бледнеет
			local thin = 1 - Forms.ss(0.55, 1, k) * 0.9
			for i, y in layers do
				local want = math.min(3, stage + y.l[2])
				if y.stage ~= want then
					y.stage = want
					if a.list[i] then
						Forms.give(a.list[i])
					end
					a.list[i] = Forms.take(names[want], y.color, y.mat, y.tr)
				end
				Forms.put(a.list[i], cf, V(s.X * y.l[3], s.Y * y.l[4] * thin, s.Z * y.l[3]))
			end
		end
		table.insert(acts, a)
		return a
	end

	---------------------------------------------------------------------------
	-- ОСКОЛКИ: летят, один раз отскакивают, тают. o: g (тяжесть), life, mat, tr, spin, cf (начальный поворот), hang (висят столько секунд), color2
	local flings = {}
	local MAX = LOW and 60 or 170
	function Forms.fling(name, pos, v, size, color, o)
		if #flings >= MAX then
			return
		end
		o = o or {}
		local h = Forms.take(name, color, o.mat or SMOOTH, o.tr or 0)
		h.free = true
		local f = {
			h = h, p = pos, v = v, s = typeof(size) == "number" and V(size, size, size) or size, t = 0, life = o.life or rng:NextNumber(0.6, 1), g = o.g or 80, hang = o.hang or 0,
			r = o.cf and o.cf.Rotation or ANG(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), 0), axis = rng:NextUnitVector(), w = rng:NextNumber(0.5, 1) * (o.spin or 12), drag = o.drag or 0, floor = o.floor,
		}
		Forms.put(h, CF(pos) * f.r, f.s)
		table.insert(flings, f)
		return f
	end
	local function stepFlings(dt)
		for i = #flings, 1, -1 do
			local f = flings[i]
			f.t += dt
			if f.t >= f.life then
				Forms.give(f.h)
				flings[i] = flings[#flings]
				flings[#flings] = nil
				continue
			end
			local go = f.t < f.hang and dt * 0.06 or dt
			f.v = f.v * (1 - math.min(0.9, f.drag * go)) - V(0, f.g * go, 0)
			f.p += f.v * go
			f.r = ANG(f.axis.X * f.w * go, f.axis.Y * f.w * go, f.axis.Z * f.w * go) * f.r
			if f.floor and f.p.Y < f.floor and f.v.Y < 0 and f.t >= (f.look or 0) then
				-- блок под осколком могли уже сломать: тогда он летит дальше вниз
				f.look = f.t + 0.12
				local g = kit.ground(V(f.p.X, f.floor, f.p.Z))
				f.floor = g and math.min(f.floor, g.Y + 0.2) or f.floor - 12
			end
			if f.floor and f.p.Y < f.floor and f.v.Y < 0 then
				f.p = V(f.p.X, f.floor, f.p.Z)
				f.v = V(f.v.X * 0.5, -f.v.Y * 0.32, f.v.Z * 0.5)
				f.w *= 0.5
			end
			Forms.put(f.h, CF(f.p) * f.r, f.s * (1 - (f.t / f.life) ^ 4))
		end
	end

	-- КЛОК ПЫЛИ (снега, дыма, огня): рваные пряди тянутся туда, куда летят, загибаются и истончаются до волосков. Это пыль Tazo и взрывов.
	-- владелец их забраковал (2026-12-27): «без земляных пузырей». Широкой стороной всегда к камере. На компьютере за каждым третьим мягкая дымка.
	-- size: какой был бы клуб в поперечнике. o: up, life, color, mat, tr, drag, haze (false: без дымки)
	local puffs = 0
	function Forms.wisp(pos, v, size, color, o)
		o = o or {}
		local thin = o.tr or o.mat ~= NEON and 0.12 or 0
		local h = Forms.take("wisp" .. rng:NextInteger(1, 4), color, o.mat or SMOOTH, thin)
		Forms.put(h, HIDE, Vector3.one)
		local p, spin, turn, life, up = pos, rng:NextNumber(-1.4, 1.4), rng:NextNumber(-0.5, 0.5), o.life or 0.8, V(0, o.up or 1.5, 0)
		local way = v + up * 0.6
		way = way.Magnitude > 0.3 and way.Unit or Vector3.yAxis
		puffs += 1
		if not LOW and puffs % 3 == 0 and o.haze ~= false and o.mat ~= NEON and not o.wait then
			kit.puff(pos, 1, { texture = kit.PUFF, color = color, size = size * 0.7, size2 = size * 1.9, tr = 0.55, life = life * 1.3, speed = math.min(6, v.Magnitude * 0.4), up = 1 })
		end
		Forms.act(life, { h }, function(t, k, dt)
			v *= 1 - math.min(0.9, (o.drag or 4) * dt)
			p += (v + up) * dt
			local go = v + up
			if go.Magnitude > 0.4 then
				local w = way:Lerp(go.Unit, math.min(1, dt * 7))
				way = w.Magnitude > 0.05 and w.Unit or way
			end
			local cam = workspace.CurrentCamera
			local x = way:Cross((cam and cam.CFrame.Position or p + V(0, 3, 9)) - p)
			x = x.Magnitude > 1e-3 and x.Unit or way:Cross(math.abs(way.X) > 0.9 and Vector3.zAxis or Vector3.xAxis).Unit
			-- тает и по размеру, и по прозрачности: одна ширина оставляла бы в воздухе палочки
			local grow, melt = 0.35 + 0.65 * Forms.over(math.min(1, k * 3.2)), Forms.ss(0.45, 1, k)
			-- у самой камеры мельче: иначе одна прядь закрывает пол-экрана
			if cam then
				grow *= math.clamp((cam.CFrame.Position - p).Magnitude / 20, 0.2, 1)
			end
			local wide = size * 1.35 * grow * (1 - 0.75 * Forms.ss(0.25, 1, k)) * (o.mat == NEON and 1 - melt or 1) + 0.02
			Forms.put(h, CFrame.fromMatrix(p, x, way) * ANG(0, turn, spin * t), V(wide, size * 1.5 * grow * (1 - 0.6 * melt), wide))
			if o.mat ~= NEON then
				Forms.fade(h, thin + (1 - thin) * melt)
			end
		end, o.wait)
	end

	-- КЛУБ ПЫЛИ: мягкий дым частицами, поплыл и растаял (раньше это были круглые сетки cloud1 и cloud2, владелец назвал их пузырьками).
	-- o: up, drag, life, color, tr, wait, mat: NEON значит светится, как огонь. Детали с частицами берутся из запаса: пока клуб живёт, его настройки не трогаем
	local smoke = {}
	local function curve(list)
		local q = {}
		for i, k in list do
			q[i] = NumberSequenceKeypoint.new(k[1], math.clamp(k[2], 0, 10))
		end
		return NumberSequence.new(q)
	end
	function Forms.puff(pos, v, size, color, o)
		o = o or {}
		local h = table.remove(smoke)
		if not h then
			h = { p = part(Vector3.one * 0.2, HIDE, Color3.new(1, 1, 1), 1) }
			h.e = kit.emitter(h.p, { texture = kit.PUFF, color = color, size = 1, life = 1, speed = 1 })
			h.give = function()
				h.p.CFrame = HIDE
				if #smoke < 48 then
					table.insert(smoke, h)
				else
					h.p:Destroy()
				end
			end
		end
		local p, e, life, hot, out = h.p, h.e, o.life or 0.8, o.mat == NEON, false
		local speed = v.Magnitude
		Forms.act(life * 1.2, { h }, function()
			if out then
				return
			end
			out = true
			-- частица у Roblox не больше 10 стадов: большой клуб собран из нескольких
			local wide = size * 1.5
			p.Size = Vector3.one * math.max(0.2, wide - 9)
			p.CFrame = (speed > 0.1 and CFrame.lookAt(pos, pos + v, math.abs(v.Y / speed) > 0.95 and Vector3.xAxis or Vector3.yAxis) or CF(pos)) * ANG(-math.pi / 2, 0, 0)
			local s, tr = math.min(10, wide), math.min(0.85, (o.tr or 0) + (hot and 0.1 or 0.22))
			e.Color = ColorSequence.new(hot and color:Lerp(Color3.new(1, 1, 1), 0.25) or color:Lerp(Color3.new(), 0.28), color)
			e.Size = curve({ { 0, s * 0.3 }, { 0.12, s * 0.62 }, { 0.5, s * 0.88 }, { 1, s * 1.08 } })
			e.Transparency = curve({ { 0, 1 }, { 0.07, tr }, { 0.45, tr + (1 - tr) * 0.25 }, { 1, 1 } })
			e.Lifetime = NumberRange.new(life * 0.8, life * 1.15)
			e.Speed = NumberRange.new(speed * 0.75, speed * 1.1)
			e.SpreadAngle = Vector2.new(16, 16)
			e.RotSpeed = NumberRange.new(-40, 40)
			e.Drag, e.Acceleration = o.drag or 4, V(0, (o.up or 1.5) * 1.6, 0)
			e.LightEmission, e.LightInfluence = hot and 0.75 or 0, hot and 0 or 0.6
			e:Emit((LOW and 1 or 2) + (wide > 12 and 1 or 0))
		end, o.wait)
	end

	-- МОЛНИЯ из a в b: белая жила, цветной ореол. Дважды за жизнь меняет путь. o: w (размах), core, color, life, flick
	function Forms.bolt(a, b, o)
		local d = b - a
		local len = d.Magnitude
		if len < 0.1 then
			return
		end
		local cf = CFrame.lookAt(a, b, math.abs(d.Y / len) > 0.95 and Vector3.xAxis or Vector3.yAxis)
		local w, list, last, turn = o.w or len * 0.14, {}, 0, cf
		local function roll()
			for _, h in ipairs(list) do
				Forms.give(h)
			end
			local n = rng:NextInteger(1, 3)
			list[1] = Forms.take("bolt" .. n, o.core or Color3.new(1, 1, 1), NEON, 0)
			list[2] = Forms.take("halo" .. n, o.color, NEON, o.tr or 0.35)
			turn = cf * ANG(0, 0, rng:NextNumber(0, 6.28))
		end
		roll()
		Forms.act(o.life or 0.16, list, function(t, k)
			if k > (last + 1) / (o.flick or 2) then
				last += 1
				roll()
			end
			local fat = w * (1.15 - 0.75 * k)
			for _, h in ipairs(list) do
				Forms.put(h, turn, V(fat, fat, len))
			end
		end, o.wait)
	end

	-- БЛИК: звезда к камере, вспыхнула и схлопнулась. at: место или функция
	function Forms.glint(at, size, color, life, wait)
		local h, g = Forms.take("star", color, NEON, 0), nil
		local turn = rng:NextNumber(-0.3, 0.3)
		if not LOW then
			g = Forms.take("star", Color3.new(1, 1, 1), NEON, 0)
		end
		Forms.put(h, HIDE, Vector3.one)
		Forms.act(life, { h, g }, function(_, k)
			local pos = typeof(at) == "function" and at() or at
			local cam = workspace.CurrentCamera
			local eye = cam and cam.CFrame.Position or pos + V(0, 0, 10)
			local cf = CFrame.lookAt(pos, (eye - pos).Magnitude > 0.1 and eye or pos + V(0, 0, 1)) * ANG(0, 0, turn + k * 0.5)
			local s = size * math.sin(math.min(1, k * 1.25 + 0.2) * math.pi) ^ 0.7
			Forms.put(h, cf, V(s, s, size))
			if g then
				Forms.put(g, cf * CF(0, 0, -0.3) * ANG(0, 0, math.pi / 4), V(s, s, size) * 0.5)
			end
		end, wait)
	end

	-- СЛЕД НА ЗЕМЛЕ: форма лежит в точке pos, падает вместе с блоком, в конце сжимается по толщине. o: mat, tr, grow (за сколько секунд вырос), wait,
	-- long: форма длинная (вдоль взгляда, pos её середина). Земля под концом провалилась: укорачивается до края, а не висит над ямой
	function Forms.stay(name, pos, rot, size, color, life, o)
		o = o or {}
		local h = Forms.take(name, color, o.mat or SMOOTH, o.tr or 0)
		Forms.put(h, HIDE, Vector3.one)
		local d = Fx.Drop.add({ pos = pos, move = function(dy)
			pos += V(0, dy, 0)
		end })
		-- концы длинной формы: сами ищут землю под собой. lo и hi: докуда форма лежит (доли длины от середины)
		local ends, lo, hi, lo1, hi1 = nil, -0.5, 0.5, -0.5, 0.5
		local along = rot.LookVector * size.Z
		if o.long then
			ends = {}
			for i, f in { -0.45, 0.45 } do
				ends[i] = Fx.Drop.add({ pos = pos + along * f, move = function() end })
			end
		end
		local function edge(way)
			for f = 0.42, 0.05, -0.09 do
				local g = Fx.kit.ground(pos + along * f * way, 3)
				if g and g.Y > pos.Y - 0.6 then
					return f * way
				end
			end
			return 0
		end
		Forms.act(life, { h }, function(t, k, dt)
			d.dead = t > life - 0.1
			if ends then
				local a, b = ends[1], ends[2]
				if not a.dead and a.pos.Y < pos.Y - 0.6 then
					a.dead, lo1 = true, edge(-1)
				end
				if not b.dead and b.pos.Y < pos.Y - 0.6 then
					b.dead, hi1 = true, edge(1)
				end
				a.dead, b.dead = a.dead or d.dead, b.dead or d.dead
				local q = math.min(1, (dt or 0) * 18)
				lo += (lo1 - lo) * q
				hi += (hi1 - hi) * q
			end
			local g = o.grow and Forms.ss(0, o.grow, t) or 1
			local thin = 1 - Forms.ss(0.6, 1, k)
			Forms.put(h, CF(pos + along * (lo + hi) * 0.5) * rot, V(size.X * (0.2 + 0.8 * g), size.Y * thin, size.Z * (0.2 + 0.8 * g) * (hi - lo) + 0.004))
			if k > 0.6 and not o.mat then
				Forms.fade(h, (o.tr or 0) + (1 - (o.tr or 0)) * Forms.ss(0.6, 1, k))
			end
		end, o.wait)
		return h
	end
	-- ТРЕЩИНЫ от точки: клинья с изломом. glow: внутри светится этим цветом
	function Forms.cracks(pos, n, len, life, color, glow)
		for i = 1, LOW and math.ceil(n * 0.5) or n do
			local a, at = i / (LOW and math.ceil(n * 0.5) or n) * 6.283 + rng:NextNumber(-0.25, 0.25), pos + V(0, 0.08, 0)
			for q = 1, 2 do
				a += rng:NextNumber(-0.45, 0.45)
				local l = len * rng:NextNumber(0.4, 0.6) * (q == 1 and 1 or 0.8)
				local rot = ANG(0, a, 0)
				local w = len * (q == 1 and 0.09 or 0.05)
				Forms.stay("needle", at, rot, V(w, 0.12, l), color, life * rng:NextNumber(0.85, 1), { grow = 0.1, wait = (q - 1) * 0.05, long = true })
				if glow and not LOW then
					Forms.stay("needle", at + V(0, 0.05, 0), rot, V(w * 0.45, 0.12, l * 0.9), glow, life * 0.55, { grow = 0.1, wait = (q - 1) * 0.05, mat = NEON, long = true })
				end
				at += rot.LookVector * l * 0.9
			end
		end
	end

	function Forms.step(dt)
		stepActs(dt)
		stepFlings(dt)
	end
	function Forms.busy()
		return #acts + #flings
	end

	return Forms
end
