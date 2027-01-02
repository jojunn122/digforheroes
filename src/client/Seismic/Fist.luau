-- СФЕРА СЖАТОГО ВОЗДУХА: одна и та же вокруг кулака и в полёте. Ровный круг, край белый и к середине тает, внутри рваные линии напряжения, сквозь неё виден кулак.
-- Слои: край (пять колец лицом к камере, как френель), тонкая плёнка, разломы внутри, разломы по стенке, наружная оболочка давления. Центр не дрожит никогда: дрожат только линии внутри.
return function(Fx, Config, env)
	local Fist = {}
	local Forms = Fx.Forms
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, FIELD = Enum.Material.Neon, Enum.Material.ForceField
	local HIDE = CF(0, 1e4, 0)
	local LOW = Fx.kit.QUALITY < 1
	local rng = Random.new()
	local RIM = { 0, 0.42, 0.66, 0.82, 0.92 } -- прозрачность колец от края к середине
	local TONE = { Config.WHITE, Config.ICE, Config.CYAN, Config.BLUE, Config.BLUE }

	-- плоскость формы (её +Z) к камере. Вернёт и то, каким край шара виден из этой точки
	local function face(p, R)
		local eye = env.eye()
		local d = (eye - p).Magnitude
		local up = math.abs((eye - p).Unit.Y) > 0.98 and Vector3.xAxis or Vector3.yAxis
		return CFrame.lookAt(p, eye, up) * ANG(0, math.pi, 0), d > R * 1.04 and R * d / math.sqrt(d * d - R * R) or nil
	end
	Fist.face = face

	-- bag: куда записать взятое. Вернёт draw(место, радиус, сила 0..1, насколько растаяла 0..1, время)
	function Fist.ball(bag, o)
		o = o or {}
		local rims, solid = {}, Forms.solid("qrim1")
		for i = 1, LOW and 3 or 5 do
			rims[i] = bag:keep(solid and Forms.take("qrim" .. i, TONE[i], NEON, 1) or Fx.Light.hoop("solid", { bright = 1.6 }))
			if not solid and i == 2 then
				break
			end
		end
		local function film(color)
			local q = env.take("ball", color, 1, FIELD)
			bag:keep({ give = function()
				env.give("ball", q)
			end })
			return q
		end
		local skin, outer = film(Config.CYAN), film(Config.SILVER)
		local cores, veins = {}, {}
		for i = 1, 3 do
			cores[i] = bag:keep(Forms.take("qcore" .. i, Config.WHITE, NEON, 1))
			veins[i] = bag:keep(Forms.take("qskin" .. i, Config.ICE, NEON, 1))
		end
		local core, vein = { at = -1, n = 1, turn = CF() }, { at = -1, n = 1, turn = CF() }
		local function swap(e, t, gap, n)
			if t > e.at then
				e.at = t + gap * rng:NextNumber(0.7, 1.3)
				e.n = e.n % n + 1
				e.turn = ANG(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28))
			end
		end
		return function(p, R, power, gone, t)
			local plane, edge = face(p, R)
			local seen = (edge and 1 or 0) * (1 - gone)
			for i, h in rims do
				if solid then
					Forms.put(h, seen > 0.01 and plane or HIDE, Vector3.one * (edge or 1) / 10)
					-- край ярче всего в миг удара, но сквозь середину видно всегда
					Forms.fade(h, 1 - (1 - RIM[i]) * seen * (i == 1 and 1 or 0.55 + 0.45 * power))
				elseif seen > 0.01 then
					Fx.Light.putHoop(h, plane * ANG(math.pi / 2, 0, 0), (edge or 1) * (i == 1 and 1 or 0.93), math.clamp(R * 0.05, 0.06, 0.5) / i, TONE[i], 1 - seen * (i == 1 and 0.95 or 0.45))
				else
					Fx.Light.putHoop(h, HIDE, 1, 0.01, TONE[i], 1)
				end
			end
			skin.Size, skin.CFrame, skin.Transparency = Vector3.one * R * 1.99, CF(p), 1 - 0.5 * (1 - gone)
			outer.Size, outer.CFrame, outer.Transparency = Vector3.one * R * (2.3 + 0.05 * math.sin(t * 31)), CF(p), 1 - 0.16 * (1 - gone) * power
			-- линии напряжения: вспыхнули, живут долю секунды, встали по-другому
			swap(core, t, 0.085, 3)
			swap(vein, t, 0.11, 3)
			for i = 1, 3 do
				local on = i == core.n and power > 0.05 and gone < 0.95
				Forms.put(cores[i], on and CF(p) * core.turn or HIDE, Vector3.one * R * 0.985 / 10)
				Forms.fade(cores[i], on and 0.1 + 0.9 * math.max(gone, 1 - math.min(1, power * 1.6)) or 1)
				local lit = (i == vein.n or not LOW and i == vein.n % 3 + 1) and power > 0.15 and gone < 0.95
				Forms.put(veins[i], lit and CF(p) * vein.turn * ANG(0, i, 0) or HIDE, Vector3.one * R / 10)
				Forms.fade(veins[i], lit and 0.25 + 0.75 * gone or 1)
			end
		end
	end

	-- ПЕРВЫЕ ТРЕЩИНЫ у пальцев: одна, потом несколько, потом их много, и они смыкаются в сферу. Каждая тонкая, из трёх изломов, живёт долю секунды
	function Fist.threads(bag, n)
		local lines = {}
		for i = 1, n do
			lines[i] = { till = -1 }
			for j = 1, 3 do
				lines[i][j] = bag:keep(Fx.Light.line("solid", { bright = 1.5, z = 0.1 }))
			end
		end
		return function(p, R, k, t)
			for i, e in lines do
				local on = k > (i - 1) / n * 0.8 and k < 0.97
				if t > e.till then
					e.till = t + rng:NextNumber(0.05, 0.12)
					local a = rng:NextUnitVector()
					local s = a:Cross(rng:NextUnitVector())
					s = s.Magnitude > 0.05 and s.Unit or Vector3.yAxis
					local u = a:Cross(s)
					e.p = {}
					for j = 0, 3 do -- от кулака наружу: ломаная, а не прямая палочка
						e.p[j] = (a + s * (0.28 * j * rng:NextNumber(0.5, 1.2)) + u * rng:NextNumber(-0.2, 0.2)).Unit * (0.42 + 0.19 * j)
					end
				end
				for j = 1, 3 do
					if on then
						local w = (0.012 + 0.012 * R) * (1.25 - 0.3 * j)
						Fx.Light.put(e[j], p + e.p[j - 1] * R, p + e.p[j] * R, j == 1 and 0.01 or w * 1.3, j == 3 and 0.005 or w, j == 1 and Config.WHITE or Config.ICE, 0.05)
					else
						Fx.Light.off(e[j])
					end
				end
			end
		end
	end
	return Fist
end
