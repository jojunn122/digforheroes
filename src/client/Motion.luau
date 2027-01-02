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

	-- ДУГА ЗА КЛИНКОМ бисенто: широкая у клинка, к хвосту сходит на нет. Пока клинок летит, она едет вместе с ним, потом тает на месте
	local WHITE, BLUE, NEON = hex("FFFFFF"), hex("8CC4FF"), Enum.Material.Neon
	local function slash(rig, power)
		local Forms, cam, s = Fx.Forms, workspace.CurrentCamera, rig.scale
		local bis = rig.frames.bis
		if not bis or cam and (cam.CFrame.Position - bis.Position).Magnitude > FAR then
			return
		end
		local glow, core = Forms.take("sweep1", BLUE, NEON, 0.5), Forms.take("sweep2", WHITE, NEON, 0)
		local cf
		Forms.act(0.2 + 0.05 * power, { glow, core }, function(t, k)
			bis = rig.frames.bis
			if not cf or bis and t < 0.075 and not rig.dead then
				local u, d = bis.UpVector, bis.LookVector -- куда смотрит клинок и куда идёт лезвие
				cf = CFrame.fromMatrix(bis.Position, d, d:Cross(u), -u)
			end
			local out = Forms.ss(0.3, 1, k)
			local r, thick = 6.05 * s * (1 + 0.05 * power * k), 5 * s * power * (1 - 0.8 * out)
			Forms.put(glow, cf, V(r, thick, r))
			Forms.put(core, cf, V(r * 1.004, thick * 1.2, r * 1.004))
			Forms.fade(glow, 0.5 + 0.5 * out)
			Forms.fade(core, 0.05 + 0.95 * Forms.ss(0.2, 0.9, k))
		end)
	end

	-- ДУГА ЗА МЕЧОМ. Центр у плеча, край на острие. Плоскость берётся из настоящего пути острия, поэтому дуга сходится с клинком
	-- у любого удара и на любом скине. s: { когда, сила, рука "R"|"L" или "M" (меч в зубах, острие влево), сколько секунд едет за клинком, цвет }
	local function bladeSlash(rig, s)
		local Forms, cam, size = Fx.Forms, workspace.CurrentCamera, rig.scale
		local mouth = s[3] == "M"
		local power, hand, ride = s[2], mouth and "jaw" or "hand" .. s[3], s[4]
		local J = rig.frames
		if not J[hand] or cam and (cam.CFrame.Position - J[hand].Position).Magnitude > FAR then
			return
		end
		local glow, core = Forms.take("sweep1", hex(s[5]), NEON, 1), Forms.take("sweep2", WHITE, NEON, 1)
		local jab, reach = rig.jab, (rig.edgeLen or 2.5) * size
		local edge = mouth and V(-3.3, 0.07, 0) * size or V(0, 0.1 * size, -reach) -- острие в осях меча. В зубах клинок короткий, ветер от него идёт дальше
		local function look()
			local h = rig.frames[hand]
			local mid = rig.frames.torso.Position:Lerp(rig.frames[mouth and "head" or "arm" .. s[3]].Position, 0.5)
			return mid, h * edge - mid
		end
		local _, was = look()
		local sum, cf, r, stop = Vector3.zero, nil, 1, ride
		Forms.act(ride + 0.6, { glow, core }, function(t, _, dt)
			if t < stop then
				if rig.dead or rig.jab ~= jab then
					stop = t -- начался новый удар: эта дуга остаётся на месте и гаснет
				else
					local mid, now = look()
					-- ось взмаха: чем быстрее шёл клинок, тем больше этот кадр значит. Старое забывается, если меч крутится долго
					sum = sum * math.exp(-dt * 14) + was:Cross(now)
					was = now
					if sum.Magnitude > 0.4 * size * size then
						local n = sum.Unit
						local u = now - n * now:Dot(n)
						if u.Magnitude > 0.3 * reach then
							u, r = u.Unit, now.Magnitude
							cf = CFrame.fromMatrix(mid + n * now:Dot(n), n:Cross(u), -n, -u) -- голова дуги у острия, хвост позади. -n: с n поворот зеркальный, Studio такой рисует криво
						end
					end
				end
			end
			if not cf then
				return
			end
			local out = Forms.ss(stop, stop + 0.15, t)
			if out >= 1 then
				return true
			end
			local big = r * (1 + 0.05 * out)
			Forms.put(glow, cf, V(big, 2.6 * size * power * (1 - 0.8 * out), big))
			Forms.put(core, cf, V(big * 1.004, 3 * size * power * (1 - 0.8 * out), big * 1.004))
			Forms.fade(glow, 0.4 + 0.6 * out)
			Forms.fade(core, 0.05 + 0.95 * Forms.ss(0, 0.8, out))
		end)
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
		elseif what == "slash" and side and side[3] then
			bladeSlash(rig, side)
		elseif what == "slash" then
			slash(rig, power)
		elseif what == "cam" and rig.mine then
			Cine.punch(power * soft)
		end
	end
end
