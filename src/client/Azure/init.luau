-- AZURE SLASH (Tolm, Q), по слову владельца 2027-01-01: огромный лазурный полумесяц летит точно в прицел, в конце один ослепительный взрыв.
-- Был отдельным местом (папка azure), сюда перенесён в размер игры. Движения героя: shared/AzureClip. Когда и куда бьёт: SkillShapes (toll).
-- Рисует сам: Slash (заряд на мече, след взмаха, полумесяц, дорожка по земле), Blast (взрыв), Paint (кисть), Ribbons (живые сетки, а без Mesh API тонкие детали).
-- Землю, камни и пыль берёт общие (Dusk, Swell, Scarlet): они знают про сломанные блоки. lib: помощники из Toll.
return function(Fx, lib)
	local Azure = {}
	local kit, Light, Cine, Forms = Fx.kit, Fx.Light, Fx.Cine, Fx.Forms
	local Paint, Ribbons, Slash, Blast = require(script.Paint), require(script.Ribbons), require(script.Slash), require(script.Blast)
	local Clip = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").AzureClip)
	local S, Swell, Scar = lib.S, lib.Swell, lib.Scar
	local Dusk = require(script.Parent.Dusk)(Fx, lib.tide, Swell, { "E6FFFF", "1E9BFF", "082A66" }) -- те же плиты и трещины, только лазурные
	local ground, flatDir, alive, lie = lib.ground, lib.flatDir, lib.alive, lib.lie
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local UP = Vector3.yAxis
	local BLUE, PALE, NIGHT = Color3.fromHex("2FA8FF"), Color3.fromHex("DDF8FF"), Color3.fromHex("050B1C")
	local LOW = kit.QUALITY < 1
	local BLAST = 1.6 -- во сколько раз сфера взрыва шире зоны удара: край у неё рваный
	local state, folder -- nil: сеток ещё нет, "wait": собираются, "on": можно рисовать
	-- чужой рисунок теми же кистями (Celestial Annihilation): pen.step(dt) -> рисует ли сейчас, pen.draw()
	function Azure.join(pen)
		Azure.pen = pen
	end
	local casts, flights, blasts, marks = {}, {}, {}, {}
	local clock, busy = 0, false
	local rng = Random.new()

	-- СЕТКИ заранее: страниц два десятка, собираем по одной за кадр, как только герой надет. now: удар уже идёт, ждать нельзя
	function Azure.warm()
		if state then
			return
		end
		state = "wait"
		folder = Instance.new("Folder")
		folder.Name, folder.Parent = "Azure", Fx.folder
		Clip.ready()
		task.spawn(function()
			local ok = pcall(Ribbons.load, folder, LOW and 0.5 or 1, task.wait)
			if not ok then -- Mesh API выключен или кончилась память: та же картинка из тонких деталей, лент меньше
				Ribbons.drop() -- что успели собрать, отпускаем: иначе место занято, и не соберётся ничего другого
				folder:ClearAllChildren()
				Ribbons.plain(folder, LOW and 0.35 or 1)
				Paint.dense = LOW and 0 or 0.15
			else
				Paint.dense = LOW and 0.4 or 1
			end
			state = "on"
		end)
	end

	-- место понадобилось другому герою: отпускаем, если удар сейчас не летит. Снова наденут Tolm, соберём заново
	require(game:GetService("ReplicatedStorage").Shared.MeshGate).onDrop("Azure", function()
		if state ~= "on" or next(casts) or next(flights) or next(blasts) or next(marks) then
			return false
		end
		state = nil
		Ribbons.drop()
		folder:Destroy()
		return true
	end)

	local function light(p, k, focus)
		Fx.addShake(0.42 * k, p)
		Fx.addGlow(0.26 * k, p)
		kit.light(p + V(0, 2, 0), BLUE, 34, 6 * k, 0.6)
		if focus then
			Cine.punch(3.4 * k)
		end
	end
	-- вал пыли от точки: цвет земли, высветленный ударом. Густая Fx.Dust закрыла бы героя
	local function dust(p, r, k)
		Scar.dust(p, r * 0.2, r, 2.2 * k, { life = 0.55 + 0.3 * k, color = kit.stuff(p):Lerp(PALE, 0.3) })
	end
	-- где лезвие было в секунду q замаха. Дугу берём из записи, а место от настоящей кисти: у скина она своя
	local function blade(c)
		local rig, clip = c.rig, c.rig.clip
		local hand = rig.frames.handR
		local s = rig.scale
		local function place(q)
			if not clip then
				return hand
			end
			local cf = Clip.hand(clip, q)
			return clip.feet * (CF(cf.Position * s) * cf.Rotation)
		end
		local slip = hand.Position - place(clip and clip.t or 0).Position
		local part = rig.blades and rig.blades.R and rig.blades.R[1]
		local tip = part and not c.tip and math.clamp(-(hand:PointToObjectSpace((part.CFrame * CF(0, 0, -part.Size.Z / 2)).Position)).Z, 2.5 * s, 6 * s)
		c.tip = c.tip or tip or 3.9 * s
		return function(q)
			local h = (not clip or math.abs(q - clip.t) < 1e-3) and hand or place(q) + slip
			return h.Position, h * V(0, 0, -0.9 * s), h * V(0, 0, -(0.45 * s + c.tip * 0.5)), h * V(0, 0, -c.tip)
		end
	end

	Azure.blade = blade
	function Azure.ready(c, shapes, wind, focus)
		Azure.warm()
		local rig = c.rig
		local air = (rig.airW or 0) > 0.4 or rig.inAir == true
		c.at, c.wind, c.seed, c.air = clock, wind, rng:NextInteger(1, 900), air
		table.insert(casts, c)
		for i, at in { 0.3, 0.52, 0.7, 0.84 } do -- разряды на мече всё чаще и выше, перед самым ударом тихо
			Swell.when(wind * at, function()
				if alive(rig) then
					Fx.heroSound(c.heroId, "k1", c.feet, 0.8 + 0.2 * i)
				end
			end)
		end
		if not air then
			lib.heave(c, wind, 9, 10, 5, 1.7)
			for i, at in { 0.24, 0.68 } do -- отшагнул и осел под мечом, потом шаг в удар
				Swell.when(wind * at, function()
					if alive(rig) then
						dust(c.feet, 6 + 4 * i, 0.5 + 0.25 * i)
						light(c.feet, 0.3 + 0.2 * i, focus)
					end
				end)
			end
		end
		if focus then
			Cine.night(0.6, wind + 1.5, NIGHT)
			Cine.hold(-7, wind)
		end
	end

	function Azure.fire(shapes, c, heroId, focus)
		Azure.warm()
		local s, last = shapes[1], shapes[#shapes]
		local fly, W = S.tollFly(s.far), last.r
		local live = c and alive(c.rig)
		local from = s.a + s.d * 3
		if live and c.at then
			local _, _, m = blade(c)(Clip.Release)
			from = m
		end
		local goal = last.a
		local d = (goal - from).Magnitude > 2 and (goal - from).Unit or s.d
		-- точка удара внутри камня (бьёт под себя): взрыв рисуем там, где разрез вошёл, иначе его не видно под блоками
		local hit = kit.cast(from, goal - from)
		local depth = hit and (goal - hit.Position).Magnitude or 0
		if depth > 2.5 and depth < W * 1.6 then
			goal = hit.Position
		end
		local face = live and c.dir or flatDir(s.d)
		local right = math.abs(d.Y) > 0.96 and face:Cross(UP).Unit or d:Cross(UP).Unit
		local lift = 3.4 * (1 - math.min(1, math.abs(d.Y) * 1.6)) -- вдоль пола летит выше, чтобы не тонуть в нём
		local p = { from = from, to = goal, dir = d, right = right, fly = fly, t0 = clock, seed = rng:NextInteger(1, 900), lift = lift, next = 4, piece = rng:NextInteger(1, 1e6) }
		table.insert(flights, p)
		light(from, 1, focus)
		Light.flare(from, 9, PALE, 0.16)
		if live and not c.air then
			dust(c.feet, 13, 1)
		end
		if focus then
			Cine.hold(8, fly + 0.7)
		end
		local lamp = Swell.lamp
		if lamp and not LOW then
			lamp(fly, 30, BLUE, function(t)
				return from:Lerp(goal, math.min(1, t / fly)), 5
			end)
		end
		local hiss = Fx.heroLoop(heroId, "f1", from) -- полёт трещит, пока не долетел
		Swell.when(fly + 0.02, function()
			Fx.fadeLoop(hiss, 0.12)
			local top = c and c.feet and c.feet.Y or s.a.Y - 3
			local g = ground(goal)
			local near = math.abs(g.Y - goal.Y) < W * 0.8
			-- удар ушёл в камень: рисуем там, где он вошёл
			local heart = near and V(goal.X, math.max(g.Y, goal.Y), goal.Z) or goal
			table.insert(blasts, Blast.new(heart, near and UP or nil, d, clock, W * BLAST))
			Light.flare(heart, W * 3.6, PALE, 0.34) -- слепит нарочно: «оставить слепящим» (владелец, 2027-01-01)
			if near then
				local color, mat = kit.stuff(g)
				local steep = s.d.Y < -0.75
				local own = c and c.feet and flatDir(g - c.feet) and (V(g.X, 0, g.Z) - V(c.feet.X, 0, c.feet.Z)).Magnitude < W and c.feet or nil
				Dusk.tiles(g, W * 1.15, { turn = rng:NextNumber(0, 6), lift = steep and 5 or 12, hang = 0.22, wait = 0.06, out = steep and 5 or 4, hero = own })
				Swell.rocks(g + V(0, 0.4, 0), color, mat, { n = LOW and 14 or 34, r = W * 0.45, speed = 62, size = 3.6, slab = 0.2, open = true })
				dust(g, W * 1.5, 1.7)
			end
			Dusk.arcs(0.8, 3, function(_, t) -- разряды ещё бегают по воронке
				if t < 0.35 or not near then
					return nil
				end
				local a = rng:NextNumber(0, 6.28)
				local b = a + rng:NextNumber(0.6, 1.5)
				local r1, r2 = W * rng:NextNumber(0.4, 0.9), W * rng:NextNumber(0.4, 0.9)
				return ground(g + V(math.cos(a) * r1, 0, math.sin(a) * r1)) + V(0, 0.8, 0), ground(g + V(math.cos(b) * r2, 0, math.sin(b) * r2)) + V(0, rng:NextNumber(1, 4), 0)
			end, { gap = 0.07, w = 0.9 })
			Fx.heroSound(heroId, "b1", heart)
			for i, at in { 0.28, 0.5, 0.8 } do -- и разряды по воронке, всё тише к концу
				Swell.when(at, function()
					Fx.heroSound(heroId, "t1", heart, 1.2 - 0.18 * i)
				end)
			end
			light(heart, 2.4, focus)
		end)
	end

	function Azure.step(dt)
		clock += dt
		local more = Azure.pen and Azure.pen.step(dt)
		if not (casts[1] or flights[1] or blasts[1] or marks[1] or more) then
			if busy then
				busy = false
				Ribbons.flush()
			end
			return
		end
		local cam = workspace.CurrentCamera
		local on = state == "on" and cam
		if on then
			busy = true
			Paint.begin(Ribbons.aim(cam.CFrame.Position), Ribbons.draw, Ribbons.lay)
		end
		for i = #casts, 1, -1 do
			local c = casts[i]
			local t = clock - c.at
			if t > c.wind + 0.55 or not alive(c.rig) or not c.rig.frames.handR then
				table.remove(casts, i)
			elseif on then
				local clip = c.rig.clip
				local now = clip and clip.t or t
				local b = blade(c)
				Slash.charge(now, b, (c.rig.frames.torso or c.rig.frames.root).Position, c.seed)
				if clip then
					Slash.swing(now, b)
				end
			end
		end
		for i = #flights, 1, -1 do
			local p = flights[i]
			local age = clock - p.t0
			local long = (p.to - p.from).Magnitude
			-- дорожка по земле под разрезом: блок сломали, и она падает вместе с ним
			while p.next < long and p.next / long * p.fly <= age do
				local q = p.from + p.dir * p.next
				local g = ground(q)
				if math.abs(g.Y - q.Y) < 9 and math.abs(p.dir.Y) < 0.8 then
					table.insert(marks, { t = clock, base = lie(g, 1.8), at = g, normal = UP, dir = p.dir, power = 1, piece = p.piece })
				else
					p.piece += 1
				end
				p.next += 5
			end
			if age >= p.fly + 0.02 then
				table.remove(flights, i)
			elseif on then
				Slash.slash(p, clock)
			end
		end
		for i = #marks, 1, -1 do
			if clock - marks[i].t > 1.7 then
				table.remove(marks, i)
			else
				marks[i].at = marks[i].base.p
			end
		end
		if on then
			Slash.wake(marks, clock)
		end
		for i = #blasts, 1, -1 do
			if clock - blasts[i].t0 > Blast.Life then
				table.remove(blasts, i)
			elseif on then
				Blast.draw(blasts[i], clock)
			end
		end
		if on then
			if more then
				Azure.pen.draw()
			end
			Ribbons.flush()
		end
	end
	return Azure
end
