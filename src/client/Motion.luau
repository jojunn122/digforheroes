-- ОТКЛИК НА ДВИЖЕНИЕ: Rig сообщает «ступня ударила», «удар», «толчок камеры» (Moves.live), а здесь пыль и камера.
-- Пыль видят все, камеру толкает только у себя (rig.mine). Модели в меню и на экране призыва в мире ничего не поднимают.
return function(Fx)
	local Rig = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Rig)
	local kit, Cine = Fx.kit, Fx.Cine
	local V, hex = Vector3.new, Color3.fromHex
	local FAR = kit.QUALITY < 1 and 70 or 160
	local last = setmetatable({}, { __mode = "k" }) -- когда модель пылила в прошлый раз: очередь шагов не заваливает частицами

	local function step(rig, power, side)
		local J = rig.frames
		local foot = J["foot" .. (side or "L")] or J["leg" .. (side or "L")]
		if not foot or not rig.feetAt then
			return
		end
		local at = V(foot.Position.X, rig.feetAt.Y + 0.15, foot.Position.Z)
		local cam = workspace.CurrentCamera
		if cam and (cam.CFrame.Position - at).Magnitude > FAR then
			return
		end
		local s = rig.scale
		local n = math.max(3, math.floor(5 * power + 0.5))
		kit.puff(at, n, { texture = kit.PUFF, color = hex("B79A74"), color2 = hex("6B5A44"), size = 0.55 * s, size2 = (1.1 + 0.5 * power) * s, tr = 0.5, life = 0.45 + 0.15 * power, speed = 5 + 5 * power, up = 1.5 })
		if power >= 1.2 then
			Fx.chunks(at, hex("7A6248"), kit.QUALITY < 1 and 1 or 3, 9 + 5 * power, nil, 0.3 * s)
		end
	end

	Rig.onBeat = function(rig, what, power, side)
		if rig.dead or not rig.model or not rig.model:IsDescendantOf(workspace) then
			return
		end
		-- у Hodrek тряска слабее (DECISIONS): он бьёт часто и с большой силой
		local soft = rig.titanOn and 0.35 or 1
		if what == "step" then
			local now = os.clock()
			if side == "L" or now - (last[rig] or 0) > 0.03 or power >= 1 then
				last[rig] = now
				step(rig, power, side)
			end
		elseif what == "hit" and rig.mine then
			Fx.addShake(0.16 * power * soft)
		elseif what == "cam" and rig.mine then
			Cine.punch(power * soft)
		end
	end
end
