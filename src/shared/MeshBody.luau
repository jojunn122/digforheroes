-- ТЕЛО ИЗ СЕТКИ для любого героя. Подключается из Rig (там же общие помощники).
-- В Heroes у героя пишется look.mesh = "ИмяMesh": так называется модуль с моделью рядом с этим файлом (его делает tools/model/model.py).
-- Собирает модель MeshKit. Пока она не готова или Mesh API выключен, герой складывается из обычных деталей, как раньше.
--
-- Куски стоят на обычных суставах Rig: root, torso, head, armL, armR, legL, legR, cape, hat, pick.
-- У тела из 15 частей (look.crew, Crew.luau) ещё pelvis, foreL/R, fistL/R, shinL/R, footL/R: локти, кисти, колени, ступни.
-- Свои суставы модель описывает сама, списком follow: { name, of = за каким суставом ходит, at = где стоит,
--   gear = true: вещь видна и на скине игрока, own = true: сустав двигает поза, hat = true: шляпа, её прячет треуголка, sway = { назад, вбок, длина }: качается сама }.
return function(Rig, tools)
	local chainStep = tools.chainStep
	local CF, ANG = CFrame.new, CFrame.Angles
	local M = Enum.Material
	local Shared = script.Parent
	local MeshKit = require(Shared.MeshKit)
	local Heroes = require(Shared.Heroes)

	local FINISH = { matte = M.SmoothPlastic, metal = M.Metal, edge = M.Metal, scar = M.SmoothPlastic, eye = M.SmoothPlastic, gem = M.Neon }

	-- надеть сетку. Детали, которые потом красит сама игра, попадают в self.steelEdge и self.lit
	function Rig:wear(name)
		local s = self.scale
		self.lit = self.lit or { scar = {}, eye = {}, gem = {} }
		self.steelEdge = self.steelEdge or {}
		for _, k in MeshKit.kits[name] do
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

	-- обычный герой целиком из сетки. Зовётся из Rig.new
	function Rig:meshBody(look)
		self:wear(look.mesh)
		self.follows, self.gear = require(Shared[look.mesh]).build.follow, {}
		self.chains = self.chains or {}
		for _, f in self.follows do
			self.gear[f.name] = f.gear
		end
	end
	-- свои суставы модели. Зовётся из Rig:step, когда обычные уже стоят
	function Rig:followStep(dt)
		-- G: у героя на скине игрока вещи сидят на настоящих частях тела (Crew.luau)
		local J, G, wind = self.frames, self.G or self.frames, self.gust or 0
		for _, f in self.follows do
			local of = G[f.of] or J[f.of]
			if f.own then
				continue -- этот сустав двигает сама поза
			elseif f.sway then
				self:hang(f.name, of, f.at, f.sway[3], -0.1, f.sway[1], -f.sway[2], f.sway[2], math.min(dt, 1 / 30), wind)
			else
				-- у скина игрока таз шире: ножны и сумки чуть дальше от бёдер
				local at = f.at
				if self.bare and f.of == "pelvis" then
					at += Vector3.xAxis * math.sign(at.X) * 0.16
				end
				J[f.name] = of * CF(at * self.scale)
			end
		end
		self.gust = math.max(0, wind - dt * 1.6)
	end

	-- какая модель выйдет сейчас: Main.client пересобирает героя, когда сетка готова
	function Rig.meshReady(look)
		return look.mesh ~= nil and MeshKit.kits[look.mesh] ~= nil
	end
	function Rig.loadMesh(name)
		MeshKit.load(name, require(Shared[name]))
	end
	-- модели всех героев собираем по одной, чтобы игра не замирала
	task.spawn(function()
		for _, h in Heroes.List do
			if h.look.mesh then
				Rig.loadMesh(h.look.mesh)
			end
		end
	end)
end
