-- ОДИН ВЗРЫВ ДАВЛЕНИЯ, не огонь. Вспышка и трещины из центра -> оболочка рванула до полного размера, по ней сеть разломов -> камень в воздухе, внутри тёплые проблески -> оболочка лопается на куски.
return function(Fx, Config, env, Fist)
	local Forms, Light, kit, Swell = Fx.Forms, Fx.Light, Fx.kit, env.Swell
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local HIDE = CF(0, 1e4, 0)
	local TAU = math.pi * 2
	local LOW = kit.QUALITY < 1
	local ss = Forms.ss
	local rng = Random.new()

	-- at: центр, R: радиус взрыва, o: ground (точка на земле или nil), dir, q (качество), flash (0..1), crater
	return function(at, R, o)
		local bag = env.bag()
		local flash = o.flash
		-- ВСПЫШКА: белая, короткая, без засветки всего экрана
		Light.flare(at, R * 1.5 * (0.5 + 0.5 * flash), Config.WHITE, 0.16)
		local glow = bag:keep(Light.board("glow", { bright = 2, z = 2 }))
		local warm = bag:keep(Light.board("glow", { bright = 1.6, z = 3 }))
		-- ТРЕЩИНЫ ПРОСТРАНСТВА из центра во все стороны: три объёмные звезды, у каждой свой поворот
		local stars = {}
		for i = 1, LOW and 1 or 3 do
			stars[i] = { h = bag:keep(Forms.take("qcore" .. i, i == 1 and Config.WHITE or Config.ICE, NEON, 1)), r = ANG(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), k = ({ 1.0, 1.35, 0.72 })[i] }
		end
		-- ОБОЛОЧКА: край, плёнка, две сети разломов
		local rims, solid = {}, Forms.solid("qrim1")
		for i = 1, solid and (LOW and 3 or 5) or 0 do
			rims[i] = bag:keep(Forms.take("qrim" .. i, i < 3 and Config.WHITE or Config.CYAN, NEON, 1))
		end
		local far = solid and bag:keep(Forms.take("qrim1", Config.ICE, NEON, 1)) or bag:keep(Light.hoop("solid", { bright = 1.3 }))
		local far2 = solid and bag:keep(Forms.take("qrim3", Config.SILVER, NEON, 1)) or nil
		local net, thin = bag:keep(Forms.take("qnet1", Config.WHITE, NEON, 1)), bag:keep(Forms.take("qnet2", Config.CYAN, NEON, 1))
		local film = env.take("ball", Config.CYAN, 1, Enum.Material.ForceField)
		bag:keep({ give = function()
			env.give("ball", film)
		end })
		local spin = ANG(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), 0)
		-- КУСКИ ОБОЛОЧКИ: девять форм, по три раза вокруг
		local shells = {}
		for t = 0, solid and (LOW and 0 or 2) or -1 do
			for i = 1, 9 do
				local h = bag:keep(Forms.take("qshell" .. i, i % 3 == 0 and Config.WHITE or i % 3 == 1 and Config.BLUE or Config.ICE, i % 3 == 0 and NEON or SMOOTH, 1))
				local mid = Forms.mid("qshell" .. i) * R / 10
				table.insert(shells, { h = h, r = spin * ANG(0, t * TAU / 3, 0), mid = mid, late = rng:NextNumber(0, 0.28), w = rng:NextUnitVector() * rng:NextNumber(1, 3.4), tr = i % 3 == 0 and 0.72 or 0.66 })
			end
		end
		local low = o.ground and o.ground.Y + 0.4 or -1e9
		Forms.act(2.3, { { give = function()
			bag:clean()
		end } }, function(t)
			-- радиус: рванул за 0.16, дальше едва ползёт
			local grow = 1 - math.exp(-t * 17)
			local r = R * (0.06 + 0.94 * grow) * (1 + 0.1 * math.max(0, t - 0.15))
			local plane, edge = Fist.face(at, r)
			local eye = env.eye()
			local inside = edge == nil -- волна прошла сквозь камеру: края не видно
			local burst = ss(0.44, 0.9, t) -- оболочка рвётся
			local close = 1 - ss(8, 50, (eye - at).Magnitude - r) -- стенка купола у самой камеры: её линии толстые и закрыли бы героя
			for i, h in rims do
				local on = (inside and 0 or 1) * (1 - ss(0.4, 0.78, t))
				Forms.put(h, on > 0.01 and plane or HIDE, Vector3.one * (edge or 1) / 10)
				Forms.fade(h, 1 - (1 - ({ 0, 0.5, 0.74, 0.88, 0.95 })[i]) * on)
			end
			film.Size, film.CFrame, film.Transparency = Vector3.one * r * 1.99, CF(at), 1 - 0.55 * (1 - ss(0.35, 0.8, t))
			-- наружная оболочка давления уходит дальше
			local r2 = R * Config.Shell * (1 - math.exp(-t * 7.5)) + 0.5
			local p2, e2 = Fist.face(at, r2)
			local k2 = (e2 and 1 or 0) * (1 - ss(0.28, 0.75, t))
			if solid then
				Forms.put(far, k2 > 0.01 and p2 or HIDE, Vector3.one * (e2 or 1) / 10)
				Forms.fade(far, 1 - 0.75 * k2)
				Forms.put(far2, k2 > 0.01 and p2 or HIDE, Vector3.one * (e2 or 1) / 10)
				Forms.fade(far2, 1 - 0.16 * k2)
			else
				Light.putHoop(far, k2 > 0.01 and p2 * ANG(math.pi / 2, 0, 0) or HIDE, e2 or 1, 0.7, Config.ICE, 1 - 0.8 * k2)
			end
			Forms.put(net, CF(at) * spin, Vector3.one * r / 10)
			Forms.fade(net, t < 0.03 and 1 or math.max(inside and 0.82 or 0.62 * close * ss(0.05, 0.16, t), ss(0.42, 0.66, t))) -- камера внутри: толстые линии у самых глаз не нужны
			Forms.put(thin, CF(at) * spin * ANG(0, 0.5, 0.3), Vector3.one * r * 1.006 / 10)
			Forms.fade(thin, t < 0.05 and 1 or math.max(inside and 0.7 or 0.5 * close * ss(0.05, 0.16, t), 0.15 + 0.85 * ss(0.55, 0.95, t)))
			for _, e in stars do
				local z = R * e.k * (0.1 + 0.9 * (1 - math.exp(-t * 30))) * (1 + 0.22 * t)
				local die = ss(0.2, 0.62, t)
				Forms.put(e.h, CF(at) * e.r, V(z, z, z) / 10)
				Forms.fade(e.h, math.max(inside and 0.6 or 0, die))
			end
			-- середина: белое, потом короткие тёплые проблески
			Light.show(glow, at, R * (0.9 + 0.5 * grow), Config.ICE, 1 - 0.8 * flash * (1 - ss(0.02, 0.42, t)))
			local w = ss(0.14, 0.2, t) * (1 - ss(0.3, 0.62, t)) * (0.55 + 0.45 * math.sin(t * 74))
			Light.show(warm, at, R * 0.62, Config.WARM, 1 - 0.75 * math.max(0, w) * flash)
			for _, e in shells do
				local u = t - 0.46 - e.late
				local on = ss(0.03, 0.1, t)
				local p, turn = e.mid * (r / R), CF()
				if u > 0 then
					local out = e.r:VectorToWorldSpace(e.mid.Unit)
					p = e.mid * (r / R) + e.r:VectorToObjectSpace(out * 26 * u + V(0, -24 * u * u, 0))
					turn = ANG(e.w.X * u, e.w.Y * u, e.w.Z * u)
				end
				local wp = (CF(at) * e.r * CF(p)).Position
				local hide = wp.Y < low or (eye - wp).Magnitude < R * 0.4
				local fade = ss(0.1, 1.0, u)
				Forms.put(e.h, CF(at) * e.r * CF(p) * turn * CF(-e.mid * (1 - 0.35 * fade)), Vector3.one * R / 10 * (1 - 0.35 * fade))
				Forms.fade(e.h, hide and 1 or 1 - (1 - e.tr) * on * (1 - fade) * (0.45 + 0.55 * burst))
			end
		end)
		-- КАМЕНЬ: крупные глыбы, плиты, крошка. В камеру не летят
		if o.ground then
			local g = o.ground
			local color, mat = kit.stuff(g)
			local lens = env.flatDir(env.eye() - g)
			local function throw(n, size, speed, up, hang)
				for i = 1, math.ceil(n * o.q.rocks) do
					local a = (i + rng:NextNumber(-0.4, 0.4)) / math.ceil(n * o.q.rocks) * TAU
					local d = V(math.cos(a), 0, math.sin(a))
					if d:Dot(lens) < 0.72 then
						local z = size * rng:NextNumber(0.5, 1.35)
						Forms.fling("qrock" .. rng:NextInteger(1, 6), g + d * o.crater * rng:NextNumber(0.25, 0.9) + V(0, 1, 0), d * speed * rng:NextNumber(0.4, 1.1) + V(0, up * rng:NextNumber(0.6, 1.2), 0), z, Swell.shade(color), { mat = mat, g = 78, floor = g.Y + z * 0.25, life = rng:NextNumber(1.6, 2.6), spin = 5, hang = hang })
					end
				end
			end
			throw(9, 9, 34, 62)
			throw(18, 5, 52, 72)
			throw(30, 2.2, 70, 80)
			Fx.Dust.ring(g, o.crater * 1.05, 1.4 * o.q.dust, { color = color:Lerp(Config.ICE, 0.25) })
			Swell.rays(g + V(0, 0.4, 0), LOW and 8 or 22, o.crater * 0.8, R * 0.7, 0.5, Config.ICE)
			Light.ripple(CF(g + V(0, 0.8, 0)), 3, R * 1.5, 1.1, Config.WHITE, 0.5)
			Light.ripple(CF(g + V(0, 1.2, 0)), 2, R * 1.1, 0.5, Config.CYAN, 0.62, { wait = 0.06 })
		end
		kit.light(at + V(0, 4, 0), Config.ICE, 60, 7 * flash, 0.5)
		return bag
	end
end
