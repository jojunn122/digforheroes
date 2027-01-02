-- РАСКОЛ ПРОСТРАНСТВА. Перед кулаком лопается невидимое стекло: двенадцать больших лучей, ветки, перемычки, между ними куски воздуха, которые съехали друг относительно друга.
-- Всё стоит в мире, а не на экране. Формы из Blender (seismic/blender/forms.py): qAa1..3 лучи по кольцам, qAb1..2 ветки, qpane стёкла на своих местах.
return function(Fx, Config, env)
	local Forms = Fx.Forms
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local LOW = Fx.kit.QUALITY < 1
	local ss = Forms.ss
	local rng = Random.new()
	local PANES = 34
	local RINGS = { { "qAa1", 0, 0 }, { "qAb1", 0.012, 0 }, { "qAa2", 0.02, 1 }, { "qAb2", 0.034, 1 }, { "qAa3", 0.045, 2 } } -- форма, когда вылетает, насколько тонкая

	-- cf: середина, LookVector куда бьёт кулак. R: радиус. o: life, hold (сколько стоит, потом осыпается), push (куда несёт осколки), floor, quiet (без осколков), k: прозрачность
	return function(cf, R, o)
		local bag = env.bag()
		local spin = ANG(0, 0, rng:NextNumber(0, 6.28))
		local at = cf * spin
		local lines, panes = {}, {}
		for i, r in RINGS do
			if not (LOW and i == 4) then
				lines[i] = bag:keep(Forms.take(r[1], i < 3 and Config.WHITE or Config.ICE, NEON, 1))
			end
		end
		local solid = Forms.solid("qpane1")
		for i = 1, solid and PANES or 0 do
			if not LOW or i % 2 == 1 or i < 8 then
				-- светлые, яркие и тёмные куски вперемешку: так видно, что это излом, а не сетка
				local kind = i % 4
				local h = bag:keep(Forms.take("qpane" .. i, kind == 0 and Config.DEEP or kind == 1 and Config.WHITE or Config.BLUE, kind == 1 and NEON or SMOOTH, 1))
				local mid = Forms.mid("qpane" .. i) * R / 10
				table.insert(panes, {
					h = h, mid = mid, tr = kind == 0 and 0.5 or kind == 1 and 0.72 or 0.46, slip = V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1.6, 0.8)) * R * 0.022,
					lean = ANG(rng:NextNumber(-0.16, 0.16), rng:NextNumber(-0.16, 0.16), 0), v = (mid.Magnitude > 0.1 and mid.Unit or V(0, 1, 0)) * rng:NextNumber(5, 16), w = rng:NextUnitVector() * rng:NextNumber(2, 7), far = mid.Magnitude / R, go = rng:NextNumber(0.25, 1),
				})
			end
		end
		local glint = solid and bag:keep(Forms.take("qglint", Config.WHITE, NEON, 1)) -- косые блики на стекле
		local hold, life = o.hold or 0.3, o.life or 0.9
		local push = at:VectorToObjectSpace(o.push or cf.LookVector * 40)
		Forms.act(life, { { give = function()
			bag:clean()
		end } }, function(t)
			local flash = math.exp(-t * 14)
			for i, h in lines do
				local on = math.clamp((t - RINGS[i][2] * (o.slow or 1)) / (0.05 * (o.slow or 1)), 0, 1)
				local s = R / 10 * (on <= 0 and 0.01 or 0.35 + 0.65 * Forms.over(on)) * (1 + 0.05 * math.min(1, t))
				local die = hold + (life - hold) * (0.75 - 0.22 * RINGS[i][3])
				local jit = flash * 0.1
				Forms.put(h, at * CF(rng:NextNumber(-jit, jit), rng:NextNumber(-jit, jit), 0), V(s, s, s))
				Forms.fade(h, on <= 0 and 1 or ss(die - 0.16, die, t))
			end
			if glint then -- блик пробегает по стеклу и гаснет, когда оно посыпалось
				local s = R / 10 * (1 + 0.02 * math.sin(t * 40))
				Forms.put(glint, at * CF(math.sin(t * 31) * 0.06, 0, 0), V(s, s, s))
				Forms.fade(glint, t < 0.07 and 1 or 1 - (0.42 + 0.3 * math.exp(-(t - 0.07) * 9)) * (1 - ss(hold - 0.03, hold + 0.1, t)))
			end
			for _, e in panes do
				local on = math.clamp((t - 0.02 - 0.06 * e.far) / 0.06, 0, 1)
				local u = t - hold - 0.14 * e.far
				-- пока стоит, стекло дрожит: каждый кусок сам по себе
				local p, r = e.mid + e.slip * (on + 0.6 * math.min(1, t / hold) + 0.16 * math.sin(t * 47 + e.far * 60)), e.lean
				if u > 0 then -- куски дрогнули и посыпались: часть несёт вперёд, часть остаётся у места удара
					p += (e.v + push * e.go) * u + at:VectorToObjectSpace(V(0, -26 * u * u, 0))
					r = ANG(e.w.X * u, e.w.Y * u, e.w.Z * u) * e.lean
				end
				local fade = ss(0, life - hold - 0.1, u)
				local cf2 = at * CF(p) * r * CF(-e.mid)
				local low = o.floor and (at * p).Y < o.floor
				Forms.put(e.h, cf2, Vector3.one * R / 10 * (1 - 0.45 * fade))
				Forms.fade(e.h, (on <= 0 or low) and 1 or math.clamp(e.tr - 0.45 * flash + (1 - e.tr) * fade, 0.05, 1))
			end
		end)
		return bag
	end
end
