-- ДВИЖЕНИЕ: общие приёмы анимации для всех героев. Подключается из Rig. Как этим пользоваться: .claude/skills/hero-animation/SKILL.md
--
-- Танец (скилл, победа, выход) это список кадров K(t, поза, ease) и пометки рядом:
--   anime = true         считать по-новому: ease у кадров и волна силы по телу. Без пометки кадры соединяет одна гладкая кривая
--   ease у кадра         как ПРИЙТИ в него: "slow" плавно, "snap" разгон до удара, "out" резко и затормозил, "over" с перелётом,
--                        "hold" стоим почти на месте, "lin" ровно. Пусто: гладкая кривая через соседей
--   chain = "arm"|"leg"  сила идёт ступни, таз, корпус, плечо, локоть, кисть (или таз, бедро, колено, ступня): ближние части начинают раньше.
--                        Последняя часть приходит ровно в свой кадр, поэтому удар совпадает с эффектом
--   hits = {{ t, стоп, сила }}   удар: тело дрожит на месте, ткани бьёт порывом. Сам стоп-кадр делает кадр с ease "hold"
--   steps = {{ t, "L"|"R", сила }}   ступня ударила в землю: пыль (рисует client/Motion)
--   smear = {{ с, до, сустав, цвет1, цвет2, ширина }}   смазанный след за кулаком, ступнёй или клинком
--   cam = {{ t, градусы }}  толчок камеры, только у своего игрока
--   slash = {{ t, сила }}  гладкая дуга за клинком бисенто. У меча ещё {{ t, сила, рука "R"|"L", сколько секунд едет за клинком, цвет }}
--   silk = true          ультраплавно: кадры ещё и сглажены между собой, у движения нет ни углов, ни остановок. Кадров можно ставить много.
--                        Чем ближе удар (hits), тем меньше сглаживание: сам удар остаётся резким. Части тела расходятся по времени шире
--   alive = 0..1         стойка не застывает: дышит, качается, перед ударом дрожит от усилия (только с silk, пусто: 1)
--   flow(P, t)           правка позы после выборки: для движения, которое идёт одной формулой без кадров (вращение Hodrek)
--   tool, hit            чем и когда бьёт: по ним проверяет tests/motion.luau. quiet = true: герой нарочно почти не шевелится
return function(Rig)
	local Moves = {}
	local sin, clamp, max, min = math.sin, math.clamp, math.max, math.min
	local CF, V = CFrame.new, Vector3.new

	---------------------------------------------------------------------------
	-- ПРИХОД В КАДР
	local EASE = {
		slow = function(u) return u * u * (3 - 2 * u) end,
		snap = function(u) return u * u * (0.55 + 0.45 * u) end,
		out = function(u) return 1 - (1 - u) ^ 3 end,
		over = function(u) local k = u - 1; return 1 + 2.6 * k ^ 3 + 1.6 * k * k end,
		hold = function(u) return u end,
		lin = function(u) return u end,
		-- хлыст: мягко сорвался, почти весь путь за первую четверть, потом долго и плавно тормозит. Удар и выход одним движением, без остановки
		whip = function(u) local g = math.min(1, u / 0.12); return (1 - (1 - u) ^ 5) * g * g * (3 - 2 * g) end,
		-- очень мягко: ни рывка в начале, ни в конце
		glide = function(u) return u * u * u * (u * (6 * u - 15) + 10) end,
	}
	Moves.EASE = EASE

	-- насколько раньше своего кадра начинает каждая часть, секунды
	local GROUP = {
		sx = "hip", bow = "body", hy = "gaze", ht = "head", uL = "arm", uR = "arm",
		y = "hip", z = "hip", flip = "hip", yaw = "hip", roll = "hip", lean = "body", tw = "body", head = "head",
		lL = "thigh", lR = "thigh", sL = "thigh", sR = "thigh", kL = "knee", kR = "knee", fL = "foot", fR = "foot",
		aL = "arm", aR = "arm", oL = "arm", oR = "arm", iL = "arm", iR = "arm", eL = "elbow", eR = "elbow",
	}
	local LEAD = {
		arm = { hip = 0.045, thigh = 0.05, knee = 0.05, foot = 0.045, body = 0.03, arm = 0.014, elbow = 0.006, head = -0.012 },
		-- тяжёлое оружие: взгляд, таз, рёбра, плечо, локоть, и только потом кисть с мечом
		heavy = { gaze = 0.11, hip = 0.075, thigh = 0.06, knee = 0.05, foot = 0.04, body = 0.05, arm = 0.022, elbow = 0.008, head = 0.02 },
		leg = { hip = 0.035, body = 0.03, thigh = 0.014, knee = 0.005, foot = 0, arm = -0.012, elbow = -0.02, head = -0.012 },
	}
	Moves.LEAD = LEAD

	-- поле f в момент t
	local function at(keys, n, f, t)
		if t <= keys[1][1] then
			return keys[1][2][f] or 0
		elseif t >= keys[n][1] then
			return keys[n][2][f] or 0
		end
		local i = 1
		while keys[i + 1][1] < t do
			i += 1
		end
		local k1, k2 = keys[i], keys[i + 1]
		local v1, v2 = k1[2][f] or 0, k2[2][f] or 0
		local h = k2[1] - k1[1]
		local u = (t - k1[1]) / h
		local ease = EASE[k2[3]]
		if ease then
			return v1 + (v2 - v1) * ease(u)
		end
		-- гладкая кривая. У края, за которым резкий кадр, скорость ноль: иначе рывок смазался бы
		local k0, k3 = keys[i - 1], keys[i + 2]
		local m1 = k0 and not k1[3] and (v2 - (k0[2][f] or 0)) / (k2[1] - k0[1]) or 0
		local m2 = k3 and not k3[3] and ((k3[2][f] or 0) - v1) / (k3[1] - k1[1]) or 0
		local u2, u3 = u * u, u * u * u
		return (2 * u3 - 3 * u2 + 1) * v1 + (u3 - 2 * u2 + u) * h * m1 + (3 * u2 - 2 * u3) * v2 + (u3 - u2) * h * m2
	end
	-- СГЛАЖИВАНИЕ: среднее по соседним мгновениям, веса колоколом
	local TAPS = { { -1, 0.05 }, { -0.66, 0.12 }, { -0.33, 0.2 }, { 0, 0.26 }, { 0.33, 0.2 }, { 0.66, 0.12 }, { 1, 0.05 } }
	local function silk(keys, n, f, t, wide)
		local sum = 0
		for _, q in TAPS do
			sum += q[2] * at(keys, n, f, t + q[1] * wide)
		end
		return sum
	end
	local SLOW = { two = true, nL = true, nR = true, nxL = true, nyL = true, nzL = true, nxR = true, nyR = true, nzR = true, kL = true, kR = true, lL = true, lR = true, sL = true, sR = true, fL = true, fR = true }
	function Moves.sample(keys, t, fields)
		local n, out = #keys, {}
		local lead = LEAD[keys.chain]
		if keys.silk then
			-- поля, которых нет ни в одном кадре, не считаем
			if not keys.used then
				keys.used = {}
				for _, k in ipairs(keys) do
					for f in k[2] do
						keys.used[f] = true
					end
				end
			end
			local near = 1
			for _, h in keys.hits or {} do
				near = min(near, math.abs(t - h[1]))
			end
			-- у самого удара почти не сглаживаем, дальше всё шире. Начало и конец не трогаем: там стойка
			local free = min(max(0, t), max(0, keys[n][1] - t)) + 0.004
			local wide = min(0.02 + 0.105 * clamp(near / 0.24, 0, 1), free)
			-- доли «ступня стоит» и «вторая рука на рукояти» и сам шаг меняются только плавно: скачок доли перебрасывал ногу или руку за один кадр
			local slow = min(max(wide, 0.085), free)
			for _, f in fields do
				out[f] = keys.used[f] and silk(keys, n, f, t + (lead and lead[GROUP[f]] or 0) * min(1, t / 0.12), SLOW[f] and slow or wide) or 0
			end
			local a = (keys.alive or 1) * min(1, t / 0.2, max(0, keys[n][1] - t) / 0.3)
			local strain = 0
			for _, h in keys.hits or {} do
				local u = h[1] - t
				if u > 0 and u < 0.3 then
					strain = max(strain, (1 - u / 0.3) * (h[3] or 1))
				end
			end
			out.y += 0.014 * a * sin(t * 4.1)
			out.lean += 0.012 * a * sin(t * 4.1 + 0.8)
			out.bow += 0.014 * a * sin(t * 2.7 + 0.4)
			out.head += 0.016 * a * sin(t * 4.1 + 1.9)
			out.uL += 0.012 * a * sin(t * 4.1 + 0.3)
			out.uR += 0.012 * a * sin(t * 4.1 + 0.3)
			out.tw += 0.003 * strain * sin(t * 83)
			out.aR += 0.004 * strain * sin(t * 97 + 1)
		else
			for _, f in fields do
				out[f] = at(keys, n, f, lead and t + (lead[GROUP[f]] or 0) or t)
			end
		end
		for _, h in keys.hits or {} do
			local u = t - h[1]
			if u >= 0 and u < h[2] + 0.12 then
				-- удар отдаётся в теле: мелкая быстрая дрожь, гаснет
				local k = (h[3] or 1) * (1 - u / (h[2] + 0.12)) ^ 2 * (keys.silk and 0.3 or 1) -- у плавных танцев дрожь едва заметна
				out.z += 0.05 * k * sin(u * 170)
				out.roll += 0.02 * k * sin(u * 150 + 1)
				out.lean += 0.025 * k * sin(u * 190)
			end
		end
		if keys.flow then
			keys.flow(out, t)
		end
		return out
	end

	-- поза кадра целиком (для тестов): без волны и дрожи
	function Moves.pose(keys, t)
		local best = keys[1]
		for _, k in ipairs(keys) do
			if math.abs(k[1] - t) < math.abs(best[1] - t) then
				best = k
			end
		end
		return best[2]
	end

	---------------------------------------------------------------------------
	-- ЧЕТЫРЕ ДОЛИ УДАРА. o: { hit (когда удар), start, wind (замах), coil (последний миг замаха, пусто: ещё чуть дальше от удара),
	-- strike, hold (сколько стоит), after (поза в конце стоп-кадра), follow (по инерции), rest, at (когда замах готов), fast (сколько длится сам удар) }
	function Moves.beats(K, o)
		local hit, hold, fast = o.hit, o.hold or 0.1, o.fast or 0.07
		local coil = o.coil
		if not coil then
			coil = table.clone(o.wind)
			for f, v in o.wind do
				coil[f] = v + (v - (o.strike[f] or 0)) * 0.07
			end
		end
		local after = o.after
		if not after then
			after = table.clone(o.strike)
			for _, f in { "aL", "aR", "tw", "lean" } do
				after[f] = (after[f] or 0) * 1.05
			end
		end
		local keys = {
			anime = true, chain = o.chain or "arm", hit = hit, hits = { { hit, hold, o.power or 1 } },
			K(0, o.start or {}), K(o.at or hit * 0.55, o.wind, "slow"), K(hit - fast, coil, "slow"), K(hit, o.strike, "snap"), K(hit + hold, after, "hold"),
		}
		if o.follow then
			table.insert(keys, K(hit + hold + (o.followIn or 0.2), o.follow, "over"))
		end
		if o.rest then
			table.insert(keys, K(hit + hold + (o.restIn or 0.6), o.rest, "slow"))
		end
		for k, v in o do
			if type(k) == "string" and keys[k] == nil and (k == "tool" or k == "free" or k == "hold2" or k == "smear" or k == "steps" or k == "cam" or k == "quiet") then
				keys[k] = v
			end
		end
		return keys
	end

	---------------------------------------------------------------------------
	-- ПРУЖИНА: x догоняет goal, перелетает и успокаивается. o: { x, v }. f: жёсткость, c: как быстро гаснет
	function Moves.spring(o, goal, dt, f, c)
		local n = max(1, math.ceil(dt * 120))
		local h = dt / n
		for _ = 1, n do
			o.v += ((goal - o.x) * f - o.v * c) * h
			o.x += o.v * h
		end
		return o.x
	end

	-- ОТСТАВАНИЕ: волосы, шляпа. Возвращает сустав, чуть наклонённый назад по ходу движения, с перелётом. key: имя, k: сила, most: предел в радианах
	function Moves.lag(rig, key, of, dt, k, most)
		rig.lags = rig.lags or {}
		local o = rig.lags[key]
		local top = (of * CF(0, 0.6 * rig.scale, 0)).Position
		if not o or (o.p - top).Magnitude > 4 * rig.scale or dt <= 0 then
			o = { p = top, v = Vector3.zero }
			rig.lags[key] = o
			return of
		end
		local n = max(1, math.ceil(dt * 120))
		local h = dt / n
		for _ = 1, n do
			o.v += ((top - o.p) * 420 - o.v * 24) * h
			o.p += o.v * h
		end
		local d = of:VectorToObjectSpace(o.p - top) / rig.scale * (k or 1)
		return of * CFrame.Angles(clamp(d.Z, -most, most), 0, clamp(-d.X, -most, most))
	end

	---------------------------------------------------------------------------
	-- СОБЫТИЯ. Зовётся каждый кадр танца и удара: было время a, стало b. Пыль и камеру рисует client/Motion через Rig.onBeat
	function Moves.live(rig, keys, a, b)
		for _, h in keys.hits or {} do
			if a < h[1] and b >= h[1] then
				rig.gust = max(rig.gust or 0, 0.55 * (h[3] or 1))
				if Rig.onBeat then
					Rig.onBeat(rig, "hit", h[3] or 1)
				end
			end
		end
		if Rig.onBeat then
			for _, s in keys.steps or {} do
				if a < s[1] and b >= s[1] then
					Rig.onBeat(rig, "step", s[3] or 1, s[2])
				end
			end
			for _, s in keys.cam or {} do
				if a < s[1] and b >= s[1] then
					Rig.onBeat(rig, "cam", s[2])
				end
			end
			for _, s in keys.slash or {} do
				if a < s[1] and b >= s[1] then
					Rig.onBeat(rig, "slash", s[2], s)
				end
			end
		end
		for _, s in keys.smear or {} do
			local on = b >= s[1] and b < s[2]
			local t = rig:smear(s[3], s[4], s[5], s[6])
			if t and on and rig.angry ~= t:GetAttribute("angry") then -- в ярости след клинка красный
				t:SetAttribute("angry", rig.angry)
				local c = Color3.fromHex(rig.angry and "FF2436" or s[5] or s[4] or "FFFFFF")
				t.Color = ColorSequence.new(Color3.fromHex(s[4] or "FFFFFF"):Lerp(c, 0.6), c)
			end
			if t and t.Enabled ~= on then
				t.Enabled = on
			end
		end
	end
	-- танец кончился или прерван: следы гаснут
	function Moves.quiet(rig)
		for _, t in rig.smears or {} do
			if t then
				t.Enabled = false
			end
		end
	end

	-- смазанный след: широкая лента за первой крупной деталью сустава. joint "blade": клинок в правой руке, "bladeL" в левой
	function Rig:smear(joint, c1, c2, wide)
		self.smears = self.smears or {}
		local t = self.smears[joint]
		if t == nil then
			local part, a, b
			local s = self.scale
			local hand = joint == "blade" and "R" or joint == "bladeL" and "L" or joint == "bladeM" and "M"
			if hand then
				part = self.blades and self.blades[hand] and self.blades[hand][1] or self.staffParts and self.staffParts[1]
				if part then
					local z = max(part.Size.Z, part.Size.Y) / 2
					a, b = V(0, 0, z * 0.3), V(0, 0, -z)
				end
			else
				for i, j in self.joints do
					if j == joint and (not part or self.parts[i].Size.Magnitude > part.Size.Magnitude) then
						part = self.parts[i]
					end
				end
				a, b = V(0, 0.34 * s, 0), V(0, -0.34 * s, 0)
				if joint:sub(1, 4) == "foot" then
					a, b = V(0, 0, 0.55 * s), V(0, 0, -0.62 * s)
				end
			end
			if not part then
				self.smears[joint] = false
				return nil
			end
			t = Instance.new("Trail")
			local p, q = Instance.new("Attachment"), Instance.new("Attachment")
			p.CFrame, q.CFrame = CF(a * (wide or 1)), CF(b * (wide or 1))
			p.Parent, q.Parent = part, part
			t.Attachment0, t.Attachment1 = p, q
			t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
			-- быстрый взмах это один-два кадра, и белая ровная лента выглядела квадратом. Поэтому хвост сходится в точку, а цвет ближе к цвету героя
			t.WidthScale = NumberSequence.new(1, 0)
			t.Lifetime, t.LightEmission, t.FaceCamera, t.Enabled = 0.13, 0.6, false, false
			local tone = Color3.fromHex(c2 or c1 or "FFFFFF")
			t.Color = ColorSequence.new(Color3.fromHex(c1 or "FFFFFF"):Lerp(tone, 0.6), tone)
			t.Parent = part
			self.smears[joint] = t
		end
		return t or nil
	end

	Rig.Moves = Moves
	return Moves
end
