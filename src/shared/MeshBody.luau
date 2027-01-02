-- ТЕЛО ИЗ СЕТКИ для любого героя. Подключается из Rig (там же общие помощники).
-- В Heroes у героя пишется look.mesh = "ИмяMesh": так называется модуль с моделью рядом с этим файлом (его делает tools/model/model.py).
-- Собирает модель MeshKit. Пока она не готова или Mesh API выключен, герой складывается из обычных деталей, как раньше.
--
-- Куски стоят на обычных суставах Rig: root, torso, head, armL, armR, legL, legR, cape, hat, pick.
-- У тела из 15 частей (look.crew, Crew.luau) ещё pelvis, foreL/R, fistL/R, shinL/R, footL/R: локти, кисти, колени, ступни.
-- Свои суставы модель описывает сама, списком follow: { name, of = за каким суставом ходит, at = где стоит,
--   gear = true: вещь видна и на скине игрока, own = true: сустав двигает поза, hat = true: шляпа, её прячет треуголка, sway = { назад, вбок, длина }: качается сама,
--   links = { ещё суставы }: полоса ткани из кусков, каждый висит на предыдущем (link = true), по ней бежит волна,
--   arm = у какой руки (эполет, пустой рукав), turn = доля её поворота }.
return function(Rig, tools)
	local chainStep = tools.chainStep
	local CF, ANG = CFrame.new, CFrame.Angles
	local M = Enum.Material
	local Shared = script.Parent
	local MeshKit = require(Shared.MeshKit)
	local Gate = require(Shared.MeshGate)
	local Heroes = require(Shared.Heroes)

	local FINISH = { matte = M.SmoothPlastic, metal = M.Metal, edge = M.Metal, scar = M.SmoothPlastic, eye = M.SmoothPlastic, gem = M.Neon }

	-- надеть сетку. Детали, которые потом красит сама игра, попадают в self.steelEdge и self.lit. skip: сустав, который не нужен
	function Rig:wear(name, skip)
		local s = self.scale
		self.lit = self.lit or { scar = {}, eye = {}, gem = {} }
		self.steelEdge = self.steelEdge or {}
		for _, k in MeshKit.kits[name] do
			if k.joint == skip then
				continue
			end
			local p = k.part:Clone()
			p.Size, p.Material = k.size * s, FINISH[k.finish]
			-- тень только у крупного: она дорогая
			p.CastShadow = k.size.Magnitude > 1.2 and k.finish ~= "scar"
			p.Parent = self.model
			table.insert(self.parts, p)
			table.insert(self.joints, k.joint)
			table.insert(self.offsets, CF(k.at * s))
			if k.finish == "edge" then
				table.insert(self.steelEdge, p)
			elseif self.lit[k.finish] then
				table.insert(self.lit[k.finish], p)
			end
		end
	end

	-- маятник: точка at на суставе of, длина len, пределы наклона назад (p0, p1) и вбок (r0, r1).
	-- wind: порыв от удара, всё поднимается и бьётся
	function Rig:hang(name, of, at, len, p0, p1, r0, r1, step, wind)
		local s, ph = self.scale, self.phase
		local c = self.chains[name]
		if not c then
			c = { n = 2, damp = 0.9, grav = 34, p = {}, o = {} }
			self.chains[name] = c
		end
		if wind > 0.01 and c.p[2] and step > 0 then
			local w = Vector3.yAxis * (1 + 0.6 * math.noise(ph * 4, at.X, 1)) - of.LookVector * (1.2 + 0.5 * math.noise(ph * 3, at.X, 5)) + of.RightVector * math.noise(ph * 3, 9, at.X) * 0.8
			c.o[2] -= w * wind * s * step * 2.4
		end
		local pts = chainStep(c, (of * CF(at * s)).Position, step, len * s)
		local d = of:VectorToObjectSpace(pts[2] - pts[1]).Unit
		local down = math.max(0.05, -d.Y)
		self.frames[name] = of * CF(at * s) * ANG(-math.clamp(math.atan2(d.Z, down), p0, p1), 0, math.clamp(math.atan2(d.X, down), r0, r1))
	end

	-- ТКАНЬ ПОЛОСАМИ: у куска k свой угол, к низу он гибче и позже остальных. Движение идёт сверху вниз с опозданием, поверх бежит волна.
	-- Всё считается от времени, а не от кадров: на слабом телефоне и в замедлении катсцены ткань идёт так же
	local function toward(have, goal, speed, dt)
		return have + (goal - have) * (1 - math.exp(-speed * dt))
	end
	-- зажать между a и b. Если пол поднял ткань выше потолка, прав пол: math.clamp тут роняет скрипт
	local function between(v, a, b)
		return math.max(a, math.min(b, v))
	end
	function Rig:cloth(f, o, of, spot, hi, l, r, dt, wind)
		local s, J, n = self.scale, self.frames, #f.links + 1
		local c = self.chains[f.name]
		local base = of * CF(spot * s)
		local home = base.Position
		if not c or (c.at - home).Magnitude > 25 then
			c = { at = home, v = Vector3.zero, air = 0, wind = 0, ph = 0, seed = spot.X * 1.7, d = {}, a = {}, b = {} }
			for k = 1, n do
				c.d[k], c.a[k], c.b[k] = Vector3.new(0, -1, 0), 0, 0
			end
			self.chains[f.name] = c
		end
		if dt > 0 then
			-- скорость плеч сглажена: рывок позы не дёргает ткань
			c.v = c.v:Lerp((home - c.at) / dt, 1 - math.exp(-14 * dt))
			if c.v.Magnitude > 60 then
				c.v = c.v.Unit * 60
			end
			c.at = home
			c.wind = toward(c.wind, math.min(1.6, wind), 8, dt)
			c.air = toward(c.air, math.min(1.3, c.v.Magnitude / (24 * s) + c.wind * 0.9), 4, dt)
			c.ph += dt * (1.9 + 6.5 * c.air) * (self.heavy or 1)
		end
		local push = of:VectorToObjectSpace(Vector3.new(0, -1, 0) - c.v * (0.046 / s)) + Vector3.new(0, 0.3, 0.95) * c.wind
		-- летит вниз: полы раскрываются назад, а не встают свечкой
		push += Vector3.new(0, 0, math.max(0, push.Y) * 0.6)
		local floor = self.feetAt and self.feetAt.Y + 0.05 * s
		local last, lp, lr, at = base, 0, 0, home
		for k = 1, n do
			local u = k / n
			local low = f.arm and 0 or 0.35
			-- куда тянет: у плеч ткань почти следует за телом, у подола её несёт воздух
			local pull = Vector3.yAxis * -1
			pull = pull:Lerp(push, 0.55 + 0.45 * u)
			local down = math.max(0.12, -pull.Y)
			local top = hi + (k - 1) * 0.15
			local p1 = between(math.atan2(pull.Z, down), -0.08, top)
			local r1 = between(math.atan2(pull.X, down), l - (l < 0 and u * 0.1 or 0), r + (r > 0 and u * 0.1 or 0))
			-- где кусок остался с прошлого кадра: тело повернулось, а ткань ещё там
			local d = of:VectorToObjectSpace(c.d[k])
			local p0, r0 = math.atan2(d.Z, math.max(0.02, -d.Y)), math.asin(math.clamp(d.X, -1, 1))
			if dt > 0 then
				local w = ((f.arm and 12 or 13) - 6 * u) * (self.heavy or 1) -- heavy: великан, ткань у него тяжёлая и качается медленно
				local steps = math.ceil(dt * 90)
				local h = dt / steps
				for _ = 1, steps do
					c.a[k] += ((p1 - p0) * w * w - c.a[k] * 1.25 * w) * h
					c.b[k] += ((r1 - r0) * w * w - c.b[k] * 1.25 * w) * h
					p0 += c.a[k] * h
					r0 += c.b[k] * h
				end
			end
			-- где ткань висит без волны: отсюда пойдёт следующий кадр
			c.d[k] = of:VectorToWorldSpace(Vector3.new(math.sin(r0), -math.cos(r0) * math.cos(p0), math.cos(r0) * math.sin(p0)))
			-- волна бежит от плеч к подолу и там сильнее всего. В тишине едва дышит
			local wave = (0.026 + 0.2 * c.air) * u ^ 1.2
			p0 += wave * (math.sin(c.ph - k * 1.05 + c.seed) + 0.35 * math.sin(c.ph * 1.63 - k * 1.7))
			r0 += wave * 0.45 * math.sin(c.ph * 0.77 - k * 0.8 + c.seed * 2)
			-- изгиб между соседними кусками мягкий, назад в ноги ткань не уходит
			local bend = 0.34 + low * 0.3
			p0 = between(p0, math.max(-0.12, k > 1 and lp - bend or -1), math.min(top + 0.2, k > 1 and lp + bend or 9))
			r0 = between(r0, math.max(l - 0.16, k > 1 and lr - 0.24 or -9), math.min(r + 0.16, k > 1 and lr + 0.24 or 9))
			local len = o.len[k] * s
			if floor and not f.arm then
				-- подол не уходит под землю: ложится на неё
				local up, back = of.UpVector.Y, -of.LookVector.Y
				local m = math.sqrt(up * up + back * back)
				if m > 0.1 then
					local need = math.acos(math.clamp((at.Y - floor) / (len * m), -0.25, 1)) - math.atan2(back, up)
					if need > p0 then
						p0, c.a[k] = need, math.max(0, c.a[k])
					end
				end
			end
			local cf = k == 1 and base or last * CF(o.step[k] * s)
			last = cf * ANG(lp - p0, 0, r0 - lr)
			J[k == 1 and f.name or f.links[k - 1]] = last
			at = last.Position + of:VectorToWorldSpace(Vector3.new(math.sin(r0), -math.cos(r0) * math.cos(p0), math.cos(r0) * math.sin(p0))) * len
			lp, lr = p0, r0
		end
	end

	-- обычный герой целиком из сетки. Зовётся из Rig.new. plain: сетки нет, те же формы брусками собирает эта функция
	function Rig:meshBody(look, plain)
		if plain then
			plain(self, require(Shared[look.mesh]))
		else
			self:wear(look.mesh)
		end
		self.follows, self.gear = require(Shared[look.mesh]).build.follow, {}
		self.chains = self.chains or {}
		for _, f in self.follows do
			self.gear[f.name] = f.gear
		end
	end
	-- где висят куски полосы и какой они длины. На скине игрока шинель чуть шире, полоса растёт вместе с ней
	function Rig:strips(f)
		self.strip = self.strip or {}
		local o = self.strip[f.name]
		if o and o.bare == self.bare then
			return o
		end
		local grow = self.bare and f.fit and Vector3.new(1.1, 1.03, 1.12) or Vector3.one
		o = { bare = self.bare, step = {}, len = {} }
		local n = #f.links + 1
		for _, one in self.follows do
			local k = table.find(f.links, one.name)
			if k then
				o.step[k + 1] = one.at * grow
				o.len[k] = o.step[k + 1].Magnitude
			end
		end
		o.len[n] = f.sway[3] * grow.Y
		for k = 1, n - 1 do
			o.len[n] -= o.len[k]
		end
		self.strip[f.name] = o
		return o
	end
	-- свои суставы модели. Зовётся из Rig:step, когда обычные уже стоят
	function Rig:followStep(dt)
		-- G: у героя на скине игрока вещи сидят на настоящих частях тела (Crew.luau)
		local J, G, wind = self.frames, self.G or self.frames, self.gust or 0
		for _, f in self.follows do
			local of, spot = G[f.of] or J[f.of], f.at
			if self.bare and f.fit then
				J.clothed = true -- Avatar у R6 чуть выдвигает поднятую руку из-под ткани
				spot = spot * Vector3.new(1.1, 1.03, 1.12) + (f.arm and f.turn and Vector3.new(math.sign(f.at.X) * 0.06, 0.12, 0) or Vector3.zero)
			end
			if f.own or f.link then
				continue -- этот сустав двигает сама поза, а кусок полосы ставит cloth
			elseif f.sway then
				-- пустой рукав: рука в сторону отодвигает его наружу
				local l, r = -f.sway[2], f.sway[2]
				if f.arm and G[f.arm] then
					local side = f.at.X < 0 and -1 or 1
					local out = math.asin(math.clamp(side * of:VectorToObjectSpace(-G[f.arm].UpVector).X, -1, 1)) - 0.25
					if side > 0 then
						l, r = math.max(-0.05, out), math.max(r, out + 0.1)
					else
						l, r = math.min(l, -out - 0.1), -math.max(-0.05, out)
					end
				end
				if f.links then
					self:cloth(f, self:strips(f), of, spot, f.sway[1], l, r, math.min(dt, 1 / 15), wind)
				else
					self:hang(f.name, of, spot, f.sway[3], -0.1, f.sway[1], l, r, math.min(dt, 1 / 30), wind)
				end
			elseif f.arm then
				-- эполет: чуть поворачивается за поднятой рукой
				J[f.name] = of * CF(spot * self.scale) * CF():Lerp((of:Inverse() * (G[f.arm] or J[f.arm])).Rotation, f.turn)
			else
				-- у скина игрока таз шире: ножны и сумки чуть дальше от бёдер
				local at = spot
				if self.bare and f.of == "pelvis" then
					at += Vector3.xAxis * math.sign(at.X) * 0.16
				end
				J[f.name] = of * CF(at * self.scale)
				if f.name == "hair" or f.hat and f.of == "head" then
					-- волосы и шляпа чуть отстают от головы и перелетают
					J[f.name] = Rig.Moves.lag(self, f.name, J[f.name], dt, f.hat and 0.35 or 0.6, f.hat and 0.1 or 0.2)
				end
			end
		end
		self.gust = math.max(0, wind - dt * 1.6)
	end

	-- какая модель выйдет сейчас: Main.client пересобирает героя, когда сетка готова
	function Rig.meshReady(look)
		return look.mesh ~= nil and MeshKit.kits[look.mesh] ~= nil
	end
	-- оружие отдельной сеткой: без него модель не считается готовой, поэтому собираем его первым
	local ARMS = { HodrekMesh = "BisentoMesh" }
	function Rig.loadMesh(name)
		local arms = ARMS[name]
		if arms and not MeshKit.failed[arms] then
			MeshKit.load(arms, require(Shared[arms]))
		end
		MeshKit.load(name, require(Shared[name]))
	end
	-- мобы (Beast.luau)
	Rig.Beasts = { gunner = "GunnerMesh", rifle = "RifleMesh", saber = "SaberMesh", bulwark = "BulwarkMesh", surgeon = "SurgeonMesh", morrow = "MorrowMesh", mate = "MateMesh",
		grinner = "GrinnerMesh", jackal = "JackalMesh", maw = "MawMesh", longarm = "LongarmMesh", weeper = "WeeperMesh",
		colossus = "ColossusMesh" }
	-- модели всех героев, мобов и торговцев. Кто раньше, решает очередь (MeshGate): герой игрока, торговцы, остальные герои, потом мобы
	local function fetch(list, rank)
		Gate.hurry(list, rank)
		for _, name in list do
			task.spawn(Rig.loadMesh, name)
		end
	end
	local heroes, npcs, foes = {}, {}, {}
	for _, h in Heroes.List do
		table.insert(heroes, h.look.mesh)
	end
	for _, n in require(Shared.Npcs).All do
		table.insert(npcs, n.look.mesh)
	end
	for _, name in Rig.Beasts do
		table.insert(foes, name)
	end
	fetch(npcs, 3)
	fetch(heroes, 4)
	fetch(foes, 6)
end
