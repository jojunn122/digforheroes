-- СТРАШНЫЕ ТОРГОВЦЫ мира 2: те же NPC, но в кости. Тело тёмное, глаза горят, из них текут чёрные слёзы. Половина маски, рога, рваный плащ, две лишние костяные руки из-за спины, рёбра поверх
-- одежды, черепа на плечах, вокруг кружат духовные огоньки. Модели рисует tools/model/map_crypt.py (dread*), держатся они за голову (tHead)
-- и грудь (tBody), двигает их Attire. Без Mesh API то же самое проще, из обычных деталей.
local Props = require(script.Parent.Props)
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local M, rad = Enum.Material, math.rad
local BONE, SOUL, DARK = "F6F2E6", "57F2D2", "141B28"

-- other: второй глаз, без маски. eye: где глаз под маской, turn и k: поворот и размер маски, horn: где рога и какие
local HEAD = {
	smith = { eye = V(-0.86, 0.12, -0.8), turn = 30, k = 0.95, other = V(0.86, 0.12, -0.84), horn = V(0, 0.98, 0.25), hk = 1.2 },
	navigator = { eye = V(-0.42, -0.12, -0.72), turn = 14, k = 0.8, other = V(0.42, -0.12, -0.72), horn = V(0, 0.62, 0.1), hk = 1.25 },
	merchant = { eye = V(-0.36, -0.06, -0.78), turn = 14, k = 0.85, other = V(0.36, -0.06, -0.8), horn = V(0, 0.72, 0), hk = 1.05 },
	inker = { eye = V(-0.4, 0.2, -0.86), turn = 14, k = 0.8, other = V(0.4, 0.2, -0.88), horn = V(0, 1.05, 0.1), hk = 1.3 },
}

-- модель name (и светящуюся пару) на сустав. Возвращает светящуюся деталь
local function put(self, add, joint, name, cf, k, glow)
	local lit
	for _, n in { name, name .. "glow" } do
		local m = Props.models[n]
		if m then
			-- деталь заводим обычным путём, потом меняем на модель
			local size = m.size * k
			local p, mesh = add(self, joint, size, CF(), "FFFFFF"), m.part:Clone()
			mesh.Name, mesh.Size, mesh.Parent = n, size * self.scale, p.Parent
			if n ~= name then
				mesh.Material, mesh.Color = M.Neon, Color3.fromHex(glow or "6FF5DA")
				lit = mesh
			end
			p:Destroy()
			self.parts[#self.parts] = mesh
			local at = cf * CF(m.at * k)
			self.offsets[#self.offsets] = CF(at.Position * self.scale) * at.Rotation
		end
	end
	return lit
end

-- готовы ли модели: Main переоденет торговца, когда они приедут
return { ready = function()
	return Props.models.dreadmask1 ~= nil
end, wear = function(self, id, add, few)
	local h = HEAD[id]
	local GLOW = { mat = M.Neon }
	local function wear(joint, name, cf, k)
		return put(self, add, joint, name, cf, k)
	end
	-- тело темнее и холоднее, будто из него ушла жизнь
	for _, p in self.parts do
		if p.ClassName == "MeshPart" and p.Material ~= M.Neon then
			p.Color = p.Color:Lerp(Color3.fromHex("56657F"), 0.62)
		end
	end
	if Props.models.dreadmask1 then
		wear("tHead", "dreadeye1", CF(h.eye) * ANG(0, rad(h.turn), 0) * CF(0, 0, 0.02), h.k * 0.95)
		wear("tHead", "dreadeye1", CF(h.other) * ANG(0, -rad(h.turn), 0), h.k)
		wear("tHead", "dreadmask1", CF(h.eye) * ANG(0, rad(h.turn), 0), h.k)
		wear("tHead", "dreadhorns1", CF(h.horn), h.hk)
		wear("tBody", "dreadbody1", CF(), 1)
	else
		local e = CF(h.eye) * ANG(0, rad(h.turn), 0)
		add(self, "tHead", V(0.8, 0.5, 0.12) * h.k, e * CF(0, 0.42 * h.k, 0), BONE)
		add(self, "tHead", V(0.6, 0.5, 0.12) * h.k, e * CF(-0.05, -0.42 * h.k, 0), BONE)
		add(self, "tHead", V(0.3, 0.08, 0.06) * h.k, e * CF(0, 0.16 * h.k, -0.06), SOUL, GLOW)
		for _, s in { -1, 1 } do
			local at = CF(h.horn) * CF(s * 0.5, 0, 0) * ANG(0, 0, rad(-s * 42))
			for i = 0, 2 do
				add(self, "tHead", V(0.3 - i * 0.08, 0.6, 0.3 - i * 0.08), at * CF(0, 0.3, 0), BONE, { class = i == 2 and "WedgePart" or nil })
				at = at * CF(0, 0.55, 0) * ANG(0, 0, rad(s * 34))
			end
			for i = 0, 2 do
				add(self, "tBody", V(0.78 - i * 0.1, 0.13, 0.16), CF(s * 0.42, 0.42 - i * 0.3, -0.72) * ANG(0, rad(s * 18), rad(s * 14)), BONE)
			end
		end
		add(self, "tHead", V(0.28, 0.28, 0.1) * h.k, CF(h.other), DARK)
		add(self, "tHead", V(0.12, 0.3, 0.1) * h.k, CF(h.other) * CF(0, 0.08, -0.05), SOUL, GLOW)
		for i = -2, 2 do -- плащ
			add(self, "tBody", V(0.46, 2.4 + i % 2 * 0.5, 0.1), CF(i * 0.42, -0.5, 0.85) * ANG(rad(-10), 0, 0), i % 2 == 0 and DARK or "4A1222", { mat = M.Fabric })
		end
		add(self, "tBody", V(0.4, 0.4, 0.1), CF(0, 0.72, -0.8) * ANG(0, 0, rad(45)), DARK)
		add(self, "tBody", V(0.24, 0.24, 0.1), CF(0, 0.72, -0.84) * ANG(0, 0, rad(45)), SOUL, GLOW)
	end
	for i = 0, few and 0 or 2 do -- духи рядом с головой
		local a = i * 2.1 + 0.6
		add(self, "tHead", Vector3.one * (0.2 - i * 0.03), CF(math.sin(a) * 1.9, 0.7 + i * 0.35, math.cos(a) * 1.2), SOUL, { mat = M.Neon, shape = Enum.PartType.Ball })
	end
end,
-- МАСКА TOLM: именная реликвия на лице, на модели героя и на скине игрока. Спит: глаза тлеют. Проснулась (Rig:wakeMask): горят
maskReady = function()
	return Props.models.tolmmask1 ~= nil
end, mask = function(self, add)
	local at = CF(0, 0.02, -0.74)
	if Props.models.tolmmask1 then
		local lit = put(self, add, "tHead", "tolmmask1", at, 1.07, "FF6A8E")
		self.maskLit = lit
	else
		add(self, "tHead", V(1.3, 1.5, 0.14), at, BONE)
		for _, s in { -1, 1 } do
			add(self, "tHead", V(0.4, 0.2, 0.06), at * CF(s * 0.31, 0.08, -0.09) * ANG(0, 0, rad(s * 20)), DARK)
			self.maskLit = add(self, "tHead", V(0.16, 0.1, 0.06), at * CF(s * 0.31, 0.08, -0.12), "FF6A8E", { mat = M.Neon })
		end
		add(self, "tHead", V(0.14, 1.3, 0.06), at * CF(-0.31, 0, -0.07), "FF3F72")
		add(self, "tHead", V(0.8, 0.1, 0.06), at * CF(0, -0.5, -0.09), DARK)
		add(self, "tHead", V(0.24, 0.9, 0.24), at * CF(-0.62, 0.95, 0.1) * ANG(0, 0, rad(18)), BONE, { class = "WedgePart" })
	end
	function self.wakeMask(rig, time)
		local p = rig.maskLit
		if p then
			p.Color = Color3.fromHex("FFE0B0")
			task.delay(time, function()
				p.Color = Color3.fromHex("FF6A8E")
			end)
		end
	end
end }
