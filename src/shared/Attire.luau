-- СОКРОВИЩА НА ГЕРОЕ: корона, шинель, сабля за спиной и остальные вещи мировых боссов (Treasures, модели в Plunder).
-- Подключается из Rig. Кто что надел, приходит в look.loot: { id, id }. Вещи держатся за настоящие голову и корпус,
-- поэтому сидят и на модели героя, и на скине игрока. Плащ отстаёт от бега, вещь за спиной покачивается.
return function(Rig, add)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local Shared = script.Parent
	local touch = game:GetService("UserInputService").TouchEnabled
	local SHAPE = { ball = Enum.PartType.Ball, cyl = Enum.PartType.Cylinder }
	-- посадка на героя: head сдвиг и размер короны, back насколько дальше от спины держать вещь. Скин: своя строка
	local FIT = {
		skin = { head = CF(0, 0.02, 0), k = 1, back = 0 },
		titan = { head = CF(0, 0.05, 0), k = 1.05, back = 0.15 },
		any = { head = CF(0, 0, 0), k = 1, back = 0 },
	}
	Rig.ATTIRE = FIT

	function Rig:dress(list)
		local Trinkets, Treasures = require(Shared.Trinkets), require(Shared.Treasures)
		self.worn, self.wornHead = {}, {}
		for _, id in list do
			local t, model = Treasures.ById[id], Trinkets.worn(id)
			if t and model then
				self.worn[t.slot] = id
				local n = 0
				for _, joint in { "tHead", "tBack", "tBody", "tCape" } do
					for _, q in model[joint] or {} do
						n += 1
						if q.tr >= 1 or touch and n > Trinkets.PhoneWorn * (joint == "tCape" and 1.6 or 1) then
							continue
						end
						local p = add(self, joint, q.size, q.cf, "FFFFFF", { class = q.shape == "wedge" and "WedgePart" or nil, mat = q.mat, tr = q.tr, shape = SHAPE[q.shape] })
						p.Color = q.color
						if joint == "tHead" then
							table.insert(self.wornHead, { #self.parts, q.size, q.cf })
						end
					end
				end
				if t.slot == "head" then
					-- под короной не нужна ни треуголка, ни своя шляпа героя
					self:hide("hat", true)
					for _, f in self.follows or {} do
						if f.hat then
							self:hide(f.name, true)
						end
					end
				end
			end
		end
	end

	-- каждый кадр, когда голова и корпус уже стоят на месте
	function Rig:attireStep(dt, speed)
		local J, G, s = self.frames, self.G or self.frames, self.scale
		local head, torso = G.head or J.head, G.torso or J.torso
		if not head or not torso then
			return
		end
		local fit = self.bare and FIT.skin or FIT[self.crewOn or self.titanOn and "titan"] or FIT.any
		if self.wornFit ~= fit then
			self.wornFit = fit
			for _, o in self.wornHead do
				self.parts[o[1]].Size = o[2] * s * fit.k
				self.offsets[o[1]] = CF(o[3].Position * s * fit.k) * o[3].Rotation
			end
		end
		-- плащ отлетает назад на бегу и догоняет поворот тела с опозданием
		local v = self.wornV or 0
		v += (math.min(speed, 26) / 26 - v) * math.min(1, dt * 6)
		local yaw = select(2, torso:ToOrientation())
		local turn = (yaw - (self.wornYaw or yaw) + math.pi) % (math.pi * 2) - math.pi
		self.wornV, self.wornYaw = v, yaw
		self.wornTurn = math.clamp(((self.wornTurn or 0) + turn) * math.exp(-dt * 7), -0.6, 0.6)
		local ph = self.phase
		J.tHead = head * CF(fit.head.Position * s)
		J.tBody = torso
		J.tCape = torso * CF(0, 0.95 * s, 0.6 * s) * ANG(-0.1 - 0.62 * v - 0.05 * math.sin(ph * 0.8), 0, self.wornTurn * 0.7)
		local over = (self.worn.body and 0.42 or 0) + fit.back + 0.35 * v * (self.worn.body and 1 or 0)
		J.tBack = torso * CF(0, 0, (0.7 + over) * s) * ANG(0.03 * math.sin(ph * 0.9), 0, 0.05 * math.sin(ph) * v)
	end

	local build = Rig.new
	function Rig.new(look, colors, scale)
		local self = build(look, colors, scale)
		if look.loot and next(look.loot) then
			self:dress(look.loot)
		end
		if look.mask then
			self.worn, self.wornHead = self.worn or {}, self.wornHead or {}
			require(Shared.Dread).mask(self, add)
		end
		if look.dread then
			self.worn, self.wornHead = self.worn or {}, self.wornHead or {}
			require(Shared.Dread).wear(self, look.dread, add, touch)
		end
		return self
	end
end
