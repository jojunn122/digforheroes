-- БОЛЬШАЯ СЦЕНА RED RECKONING (Korrag, G). Эффекты, земля и небо из отдельной сцены `awakening`, герой: сама модель Korrag, при пробуждении вся красная.
-- Слово владельца (2026-12-31): модель взять чисто Korrag, эффекты оставить все, модель перекрасить в красный, удар намного мощнее.
-- Собирается заранее, понемногу в кадр, когда Korrag выбран (prepare). Не успела или Mesh API выключен: pick отдаёт запасную сцену (old, RageScene).
-- Reckon.Blaze рисует огонь, Reckon.Land землю и небо, Reckon.Hero помнит, где был меч. Свет на время сцены ставит Daylight.stage.
return function(Fx, _, FLOOR, old)
	local Storage = game:GetService("ReplicatedStorage")
	local S = require(Storage:WaitForChild("Shared").SkillShapes)
	local T = S.Rage
	local Cine = Fx.Cine
	local V, CF = Vector3.new, CFrame.new
	local hex = Color3.fromHex
	local folder = script.Parent:WaitForChild("Reckon")
	local Blob, Kit, Hero, Land, Blaze = require(folder.Blob), require(folder.Kit), require(folder.Hero), require(folder.Land), require(folder.Blaze)
	local RED = hex("FF282C")
	local ready, loading = false, false
	local stage
	Kit.floor = FLOOR

	local D = {
		model = true, FLASH = 0, from = Color3.new(), out = Color3.new(), dark = "1A2326", ink = "1C0206", sub = "FFB8B0", line = "FF2436", title = { "FFFFFF", "FFB0A8", "FF2436" },
		titleY = 0.8, titleW = 0.6, stroke = 4, dance = "reckon", glare = hex("FF9C92"), length = old.length, titleAt = old.titleAt, keys = old.keys, smooth = old.smooth, bars = false,
	}
	function D.white(t)
		local u = t - T.hit
		return math.max(t >= T.burst and 0.36 * math.exp(-(t - T.burst) * 14) or 0, u >= 0 and 0.9 * math.exp(-u * 17) or 0, u >= S.RageGap and 0.35 * math.exp(-(u - S.RageGap) * 15) or 0, u >= S.RageGap * 2 and 0.3 * math.exp(-(u - S.RageGap * 2) * 15) or 0)
	end
	-- пока грузим, игра идёт: не больше 4 мс подряд
	local mark = 0
	local function breathe()
		if os.clock() - mark > 0.004 then
			task.wait()
			mark = os.clock()
		end
	end
	function D.prepare()
		old.prepare()
		if loading then
			return
		end
		loading = true
		local room = Instance.new("Folder")
		room.Name = "Stage"
		local ok, why = pcall(function()
			Blob.load(Storage:WaitForChild("ReckonData"), breathe)
			local show = Blob.json("show")
			show.length = T.all
			Hero.load(show)
			Land.load(show, room, breathe)
			Blaze.load(show, room, breathe)
			Blob.data = nil -- сетки готовы, сами данные больше не нужны
		end)
		if ok then
			stage, ready = room, true
		else
			room:Destroy()
			for _, q in Blaze.batches or {} do
				for _, e in q.pages do
					pcall(function()
						e.em:Destroy()
					end)
				end
			end
			if not string.find(tostring(why), "not enabled") then
				warn("Red Reckoning: big scene is off, " .. tostring(why))
			end
		end
	end
	function D.pick()
		if ready then
			D.stage, D.walls = stage, D.walls or D.build()
			return D
		end
		return old
	end
	function D.ready()
		return ready
	end

	local lamps
	local function lamp(kind, color, range)
		local p = Kit.calm(Instance.new("Part"))
		p.Name, p.Size, p.Transparency = "Lamp", V(0.2, 0.2, 0.2), 1
		p.Parent = stage
		local l = Instance.new(kind)
		l.Color, l.Range, l.Brightness, l.Shadows = color, math.min(60, range * Kit.K), 0, false
		l.Parent = p
		return { p = p, l = l }
	end
	function D.build()
		lamps = { key = lamp("SpotLight", hex("C6D8E0"), 44), glow = lamp("PointLight", RED, 14), left = lamp("PointLight", RED, 10), right = lamp("PointLight", RED, 10), fire = lamp("PointLight", RED, 14), sky = lamp("PointLight", RED, 60), boom = lamp("PointLight", hex("FF5A3C"), 60), boom2 = lamp("PointLight", RED, 60) }
		lamps.key.l.Angle, lamps.key.l.Face = 70, Enum.NormalId.Front
		return {}
	end

	local function events(n)
		local id = n.hero.id
		local function sound(name)
			return function()
				Fx.heroSound(id, name, FLOOR)
			end
		end
		local list = {
			{ 0.02, sound("w5") }, { T.eye, sound("eye5") }, { T.roar, function()
				sound("roar5")()
				Fx.addShake(0.35)
			end },
			{ T.burst, function()
				n.rig.gust = 1.8
				sound("burst5")()
				Cine.quake(1, 0.7)
				n.loop = Fx.heroLoop(id, "r5", FLOOR)
			end },
			{ T.armor, sound("armor5") }, { T.lift, sound("lift5") }, { T.coil, sound("coil5") }, { T.hit - 0.4, sound("volt5") }, { T.hit - 0.2, sound("volt5") },
			{ T.hit, function()
				n.rig.gust = 2
				Fx.Rage.struck()
				sound("h5")()
				sound("burst5")()
				Cine.quake(2.6, 1.6)
				Fx.fadeLoop(n.loop or {}, 0.7)
				n.loop = nil
			end },
			-- земля рвётся ещё дважды, как и урон
			{ T.hit + S.RageGap, function()
				sound("h5")()
				Cine.quake(1.6, 1)
			end },
			{ T.hit + S.RageGap * 2, function()
				sound("h5")()
				sound("volt5")()
				Cine.quake(1.8, 1.4)
			end },
			{ T.hit + 0.6, sound("armor5") }, -- камни сыплются назад
		}
		table.sort(list, function(a, c)
			return a[1] < c[1]
		end)
		return list
	end

	function D.start(n)
		n.shapes[1].stage = true
		n.wake = Fx.Rage.wake(n.rig, { pure = true })
		n.list, n.next = events(n), 1
		Hero.reset()
		Blaze.reset()
		Fx.Day.stage({ clock = 8.2, sun = 1.1, ambient = Color3.new(0.29, 0.34, 0.36), diffuse = 0.2, specular = 0.35, bloom = { 0.9, 28, 0.95 } })
	end
	function D.stop(n)
		if n.wake then
			n.wake.drop()
		end
		Fx.fadeLoop(n.loop or {}, 0.4)
		Fx.Day.stage(nil)
		Blaze.reset()
	end

	local smooth = Land.smooth
	function D.step(n, t, _, dt)
		Fx.Rage.adapt(dt)
		local level = Fx.Rage.level()
		Land.quality = level
		Blaze.dense = 0.3 + 0.2 * level
		for _, q in Blaze.batches do
			q.share = math.clamp(0.35 + 0.17 * level, 0.45, 1)
		end
		local lens = workspace.CurrentCamera.CFrame
		Hero.record(t, n.rig.frames, lens)
		n.wake.step(t, dt)
		while n.list[n.next] and t >= n.list[n.next][1] do
			local e = n.list[n.next]
			n.next += 1
			if t - e[1] < 0.5 or e[1] == T.hit then
				e[2]()
			end
		end
		Land.pose(t)
		Blaze.step(t, dt, (lens.Position - FLOOR) / Kit.K, true)

		-- СВЕТ: холодный ключ слева сверху, остальное красное: грудь, меч, молния, удар
		local wake, blade = Hero.face(t, 5), Hero.face(t, 6)
		local blast = t >= T.burst and math.exp(-(t - T.burst) * 3.2) or 0
		local strike = t >= T.hit and math.exp(-(t - T.hit) * 2) or 0
		local volt = Blaze.flash
		local chest = Hero.bone(t, "torso").Position
		local rise = smooth(1.2, 1.9, t)
		local L = lamps
		Kit.put(L.key.p, CFrame.lookAt(chest + V(9, 9, -13), chest))
		L.key.l.Brightness = 2.6 - 0.2 * wake
		Kit.put(L.glow.p, CF(chest + V(0, -1.6, -3.6)))
		L.glow.l.Brightness = 0.5 * rise + 7 * blast + 0.12 * wake
		Kit.put(L.left.p, CF(chest + V(5, 1.6, 4)))
		Kit.put(L.right.p, CF(chest + V(-5, 1.6, 4)))
		L.left.l.Brightness = 2 * rise * (1 - 0.7 * wake) + 1.1 * wake + 6 * blast + 1.6 * volt
		L.right.l.Brightness = L.left.l.Brightness
		Kit.put(L.fire.p, Hero.sword(t) * CF(0, 0.4, 2.8))
		local charge = smooth(T.coil, T.hit, t) * (t < T.hit and 1 or 0)
		L.fire.l.Brightness = 1.9 * blade * (0.85 + 0.15 * math.sin(t * 23)) + 5 * charge
		Kit.put(L.sky.p, CF(chest + (Blaze.flashAt and (Blaze.flashAt - chest).Unit * 14 or V(0, 8, 14)) + V(0, 5, 0)))
		L.sky.l.Brightness = 1.1 * volt
		Kit.put(L.boom.p, CF(Blaze.hit + V(0, 2, 0)))
		Kit.put(L.boom2.p, CF(Blaze.hit + V(0, 9, 0)))
		L.boom.l.Brightness, L.boom2.l.Brightness = 18 * strike, 9 * strike
		-- НЕБО: краснеет вместе с силой. Перед ударом темнеет, в миг удара вспыхивает всё
		local power = 0.2 * smooth(3.2, 3.7, t) + 0.14 * smooth(5, 6.4, t)
		local hush = smooth(T.coil + 0.1, T.hit - 0.05, t) * (t < T.hit and 1 or 0)
		Land.sky(math.clamp((power + 0.3 * volt + 0.2 * blast) * (1 - 0.7 * hush) + 0.95 * (t >= T.hit and math.exp(-(t - T.hit) * 1.3) or 0), 0, 0.96), 0.25 * wake + 0.5 * hush)
	end
	D.shot = old.shot
	return D
end
