-- БОСС ДАНЖА ЖДЁТ НА ПОМОСТЕ И ВЫХОДИТ БИТЬСЯ. У каждого героя свой режиссёр в IntroActs: декорации, как он ждёт, что меняется с каждой волной
-- (crack) и само появление. Позы: shared/Entrances, длина и место выхода: Foes.Intro, Foes.IntroAt. Сервер в это время держит босса неуязвимым.
-- Фигура, которая ждала, потом и дерётся: Main.client забирает её (take), поэтому скачка между ними нет.
-- Камеру и чёрные полосы видит только игрок этого данжа. Если включено «меньше движения» или идёт его катсцена, босс выходит без камеры.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Foes, Rig, MeshKit = require(Shared.Foes), require(Shared.Rig), require(Shared.MeshKit)
local Data = require(Shared.StageMesh)
local Plain = require(script.Parent:WaitForChild("StagePlain"))

return function(Fx, part)
	local Intro = { active = false } -- active: камера у появления, игрок только смотрит
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local kit, Forms = Fx.kit, Fx.Forms
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
	local M = Enum.Material
	local FINISH = { matte = M.SmoothPlastic, metal = M.Metal, gem = M.Neon }
	local HIDE = CF(0, 1e4, 0)
	local Acts = {}
	local now -- появление, которое идёт

	---------------------------------------------------------------------------
	-- ДЕКОРАЦИЯ: кусок модели Stage на своём суставе. put(cf): поставить, tint(c): перекрасить светящееся, give(): убрать.
	-- Сетки нет: те же вещи из обычных деталей (поле simple модели, а для льда, печи и других пустых внутри: StagePlain)
	local AT = {}
	for _, f in Data.build.follow do
		AT[f.name] = f.at
	end
	local function prop(joint, k)
		local h = { parts = {}, offs = {}, lit = {}, at = AT[joint] * k }
		if MeshKit.kits.StageMesh then
			for _, q in MeshKit.kits.StageMesh do
				if q.joint == joint then
					local p = q.part:Clone()
					p.Size, p.Material, p.CastShadow = q.size * k, FINISH[q.finish] or M.SmoothPlastic, q.size.Magnitude * k > 4 and q.finish ~= "gem"
					p.CFrame, p.Parent = HIDE, Fx.folder
					table.insert(h.parts, p)
					table.insert(h.offs, CF(q.at * k))
					if q.finish == "gem" then
						table.insert(h.lit, p)
					end
				end
			end
		else
			local list, left = {}, Plain.keep[joint]
			for _, r in Data.simple do
				if r[1] == joint and (not left or left[r[2]]) then
					table.insert(list, r)
				end
			end
			local body = { model = Fx.folder, scale = k, parts = h.parts, joints = {}, offsets = h.offs }
			Rig.plainBody(body, { simple = list, paints = Data.paints })
			local gems = body.lit.gem
			if left then
				Rig.plainBody(body, { simple = Plain.joints[joint], paints = Plain.paints })
				table.move(gems, 1, #gems, #body.lit.gem + 1, body.lit.gem)
			end
			for _, p in h.parts do
				p.CFrame = HIDE
				Fx.soft(p)
			end
			h.lit = body.lit.gem
		end
		local cfs = {}
		function h.put(cf)
			h.cf = cf
			for i, o in h.offs do
				cfs[i] = cf * o
			end
			workspace:BulkMoveTo(h.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		function h.tint(c)
			for _, p in h.lit do
				p.Color = c
			end
		end
		function h.give()
			for _, p in h.parts do
				p:Destroy()
			end
			table.clear(h.parts)
			h.gone = true
		end
		return h
	end

	-- кусок декорации летит, отскакивает от пола и остаётся лежать, под конец уходит в пол.
	-- v: скорость, w: вращение (радиан в секунду по осям мира), o: floor, r (на сколько его середина выше пола, когда лежит), life, g,
	-- mid (его середина), lay и laid (тяжёлое не кувыркается, а заваливается на этот угол за столько секунд), thud (упал)
	local function toss(s, h, v, w, o)
		o = o or {}
		s.free(h)
		local floor, r, life, g = o.floor or s.floor, o.r or 0.6, o.life or 5, o.g or 70
		local p, rot, hops = h.cf.Position, h.cf.Rotation, 0
		-- вращается вокруг своей середины, а не вокруг сустава
		local mid = o.mid or Vector3.zero
		p = h.cf * mid
		local rot0 = rot
		Forms.act(life, { h }, function(t, _, dt)
			if h.gone then
				return true
			end
			if hops < 3 then
				v -= V(0, g * dt, 0)
				p += v * dt
				rot = ANG(w.X * dt, w.Y * dt, w.Z * dt) * rot
				if p.Y < floor + r and v.Y < 0 then
					hops += 1
					if o.thud and hops == 1 then
						o.thud(V(p.X, floor, p.Z))
					end
					p = V(p.X, floor + r, p.Z)
					v, w = V(v.X * 0.45, -v.Y * 0.28, v.Z * 0.45), w * 0.4
				end
			end
			if o.lay then
				local k = math.min(1, t / o.laid)
				rot = rot0:Lerp(o.lay * rot0, k * k)
			end
			local down = Forms.ss(life - 0.9, life, t) * (r * 2 + 3)
			h.put(CF(p - V(0, down, 0)) * rot * CF(-mid))
		end)
	end

	---------------------------------------------------------------------------
	-- КАМЕРА ПО КЛЮЧАМ { время, глаз x y z, взгляд x y z, угол обзора, cut = true }: координаты от верха помоста, z в сторону зала.
	-- Идёт плавной кривой через все точки, cut: в эту точку перескакивает
	local function shot(keys, t)
		local i = 1
		while i < #keys and t >= keys[i + 1][1] do
			i += 1
		end
		local a, b = keys[i], keys[i + 1]
		if not b or b.cut then
			-- между точками последнего куска камера чуть плывёт дальше сама
			return a
		end
		local p, n = i > 1 and not a.cut and keys[i - 1] or a, keys[i + 2] and not keys[i + 2].cut and keys[i + 2] or b
		local len = b[1] - a[1]
		local k = math.clamp((t - a[1]) / len, 0, 1)
		local out = {}
		for f = 2, 8 do
			local m0, m1 = (b[f] - p[f]) / math.max(0.05, b[1] - p[1]) * len, (n[f] - a[f]) / math.max(0.05, n[1] - a[1]) * len
			out[f] = a[f] * (2 * k ^ 3 - 3 * k * k + 1) + m0 * (k ^ 3 - 2 * k * k + k) + b[f] * (3 * k * k - 2 * k ^ 3) + m1 * (k ^ 3 - k * k)
		end
		return out
	end

	---------------------------------------------------------------------------
	-- ЭКРАН СЦЕНЫ: камера, полосы, имя и SKIP. open в начале (вернёт, что было с камерой, и экран), close возвращает всё игроку
	local function open(colors, words)
		local cam, root = workspace.CurrentCamera, Intro.root and Intro.root()
		local was = { type = cam.CameraType, cf = cam.CFrame, root = root and root.Position }
		Intro.active = true
		cam.CameraType = Enum.CameraType.Scriptable
		local gui = Fx.Scene.screen()
		gui.onSkip = Intro.skip
		local c1, c2 = colors[1], colors[2]
		gui.grad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.5, c2:Lerp(c1, 0.35)), ColorSequenceKeypoint.new(1, c1) })
		gui.title.Font, gui.stroke.Thickness, gui.title.MaxVisibleGraphemes = Enum.Font.GothamBlack, 3, -1
		gui.sub.Font = Enum.Font.GothamBlack
		gui.box.Position, gui.box.Size = UDim2.fromScale(0.5, 0.76), UDim2.fromScale(0.8, 0.19)
		gui.stroke.Color, gui.sub.TextColor3, gui.line.BackgroundColor3 = c1:Lerp(BLACK, 0.82), WHITE, c1
		gui.title.Text, gui.sub.Text = words[1], words[2]
		gui.white.BackgroundTransparency, gui.white.BackgroundColor3, gui.white.ZIndex, gui.box.Visible = 1, c2:Lerp(WHITE, 0.5), 1, false
		gui.g.Enabled = true
		return was, gui
	end
	local function close(n)
		Intro.active = false
		n.gui.g.Enabled, n.gui.onSkip = false, nil
		n.gui.white.BackgroundTransparency, n.gui.white.ZIndex = 1, 6
		Fx.fov.scene = nil
		local cam = workspace.CurrentCamera
		local root = Intro.root and Intro.root()
		cam.CameraType = n.cam.type
		cam.CFrame = root and n.cam.root and n.cam.cf + (root.Position - n.cam.root) or n.cam.cf
	end

	---------------------------------------------------------------------------
	-- СЦЕНА ОДНОГО ГЕРОЯ. arena(): зал с сервера, make(масштаб): сделать фигуру
	function Intro.hall(hero, colors, arena, make)
		local s = { hero = hero, colors = colors, t = 0, waves = 1, list = {}, temp = {}, waited = 0 }
		local D = Acts[hero.id] or Acts.Any
		task.spawn(MeshKit.load, "StageMesh", Data)
		s.scale = Foes.bossScale(hero.rarity) * (hero.size and Foes.Boss.giant or 1)

		-- точка сцены: x вправо от игрока, y от верха помоста, z в сторону зала
		function s.W(x, y, z)
			return s.top + V(x, y, z)
		end
		-- фигура стоит в точке p лицом к залу
		function s.face(p)
			return CFrame.lookAt(p, p + V(0, 0, 1))
		end
		-- вещь стоит, пока не кончится данж. temp: только до конца появления
		function s.own(h, temp)
			table.insert(temp and s.temp or s.list, h)
			return h
		end
		function s.prop(joint, k)
			return s.own(prop(joint, s.scale * (k or 1)))
		end
		function s.free(h)
			for _, list in { s.list, s.temp } do
				local i = table.find(list, h)
				if i then
					table.remove(list, i)
				end
			end
		end
		function s.toss(h, v, w, o)
			toss(s, h, v, w, o)
		end
		-- раз в sec секунд
		local beats = {}
		function s.every(name, sec, dt)
			beats[name] = (beats[name] or 0) + dt
			if beats[name] >= sec * (kit.QUALITY < 1 and 1.8 or 1) then
				beats[name] = 0
				return true
			end
			return false
		end
		local function drop(list)
			for _, h in list do
				Forms.give(h)
			end
			table.clear(list)
		end

		-- зал приходит с сервера, сетки декораций собираются в фоне: ждём то и другое, но не дольше пары секунд
		function s.find(dt)
			if s.rig or s.done then
				return s.rig
			end
			s.waited += dt or 0
			local g = arena() and arena():FindFirstChild("Prison")
			local core = g and g:FindFirstChild("Core")
			if not core or not MeshKit.kits.StageMesh and not MeshKit.failed.StageMesh and dt and s.waited < 3 then
				return nil
			end
			s.top = core.CFrame.Position
			s.floor = s.top.Y - 0.9
			s.exit = V(s.top.X, s.floor, s.top.Z + Foes.IntroAt.Z - Foes.Cell.Z)
			s.rig = make(s.scale)
			s.rig:waiting(true)
			D.build(s)
			return s.rig
		end
		local function place(cf, dt)
			workspace:BulkMoveTo(s.rig.parts, s.rig:step(dt, cf, 0), Enum.BulkMoveMode.FireCFrameChanged)
			s.feet = cf
		end
		function s.step(dt)
			if s.done or s.taken or not s.find(dt) then
				return
			end
			s.t += dt
			local cf = D.idle(s, dt)
			-- вмёрз в лёд: пара шагов, чтобы одежда легла, дальше не шевелится
			place(cf, D.still and s.t > 0.4 and 0 or dt)
		end
		-- волна пройдена: тюрьма поддаётся. k: какая волна началась
		function s.crack(k)
			if not s.done and not s.taken and s.find() then
				s.waves = k
				D.crack(s, k)
			end
		end
		-- фигуру забирают в бой
		function s.take()
			if s.done or s.taken or not s.find() then
				return nil
			end
			s.taken = true
			return s.rig
		end
		function s.stop()
			if now and now.s == s then
				Intro.stop(true)
			end
			if s.rig and not s.taken then
				s.rig:destroy()
			end
			drop(s.temp)
			drop(s.list)
			s.done = true
		end

		-- ПОЯВЛЕНИЕ. m: босс из Main.client, len: длина с сервера, words: { имя, титул }, onEnd(пропущено): полоса босса, управление
		function s.play(m, len, words, onEnd)
			Intro.stop(true)
			local cam = workspace.CurrentCamera
			local see = not Fx.Scene.calm() and not Fx.Scene.active and cam ~= nil
			now = { s = s, m = m, D = D, t = 0, len = len, onEnd = onEnd, words = words, cue = 1, see = see }
			s.t = 0
			s.feet = s.feet or s.face(s.top)
			m.stage = true
			m.pos, m.to = s.exit, s.exit
			if D.start0 then
				D.start0(s)
			end
			if not see then
				return
			end
			now.cam, now.gui = open(colors, words)
			local c1 = colors[1]
			Fx.Cine.night(0.42, len - 0.5, c1:Lerp(BLACK, 0.86))
			-- лампа сбоку от камеры: вокруг темно, а босса видно
			local lamp = part(V(0.2, 0.2, 0.2), CF(s.top), WHITE, 1)
			now.lamp = lamp
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = WHITE:Lerp(c1, 0.12), 26, Fx.lux(1.7), false, lamp
			table.insert(s.temp, { give = function()
				lamp:Destroy()
			end })
			Intro.look(0)
		end
		return s
	end

	local ss = Forms.ss
	-- СЦЕНА БЕЗ ДАНЖА: выход и смерть мирового босса (client/CrimsonShow). Фигуру и декорации ведёт сам хозяин, здесь только камера, имя и SKIP.
	-- o: W(x, y, z) -> точка мира, keys (как cam у режиссёров), len, words = { имя, титул }, name = { с какой секунды, до какой }, colors, onEnd(пропущено).
	-- Камеру брать нельзя (меньше движения, идёт катсцена игрока): вернёт false и сразу позовёт onEnd
	function Intro.reel(o)
		Intro.stop(true)
		if Fx.Scene.calm() or Fx.Scene.active or not workspace.CurrentCamera then
			o.onEnd(false)
			return false
		end
		now = { reel = o, t = 0, len = o.len, onEnd = o.onEnd, see = true }
		now.cam, now.gui = open(o.colors, o.words)
		Intro.look(0)
		return true
	end
	-- камера и надписи
	function Intro.look(t)
		local n = now
		local s, D, reel = n.s, n.D, n.reel
		local k = shot(reel and reel.keys or D.cam, t)
		local cam = workspace.CurrentCamera
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		local W = (reel or s).W
		cam.CFrame = CFrame.lookAt(W(k[2], k[3], k[4]), W(k[5], k[6], k[7]))
		if n.lamp then
			local chest = s.feet.Position + V(0, 4 * s.scale, 0)
			local out = W(k[2], k[3], k[4]) - chest
			n.lamp.CFrame = CF(chest + V(out.X, 0, out.Z).Unit * 9 + V(-3, 5, 0))
		end
		Fx.fov.scene = k[8] - 70
		local gui = n.gui
		local bars = ss(0, 0.3, t) * (1 - ss(n.len - 0.25, n.len, t))
		for _, b in gui.bars do
			b.Size = UDim2.fromScale(1, 0.11 * bars)
		end
		-- имя влетает большим и вбивается на место
		local a, z = reel and reel.name[1] or D and D.name, reel and reel.name[2] or n.len - 0.1
		local on = t > a and t < z
		gui.box.Visible = on
		if on then
			local q = math.clamp((t - a) / 0.16, 0, 1)
			gui.scale.Scale, gui.box.Rotation = (1 + 2 * (1 - q) ^ 2) * (1 + 0.04 * (t - a)), -3 + 6 * (1 - q)
			local gone = math.max(1 - q, ss(z - 0.2, z, t))
			gui.title.TextTransparency, gui.stroke.Transparency, gui.sub.TextTransparency, gui.line.BackgroundTransparency = gone, gone, gone, gone
			gui.line.Size = UDim2.new(0.6 * ss(a + 0.12, a + 0.4, t), 0, 0, 5)
			if q == 1 and not n.slam then
				n.slam = t
				Fx.addShake(0.45)
				Fx.Cine.punch(3)
				if s then
					Fx.sound("heavy", 0.9)
					Acts.finale(s)
				end
			end
		end
		-- короткая вспышка, когда имя вбилось, и перед возвратом к игроку: склейка не режет глаз
		local lit = n.slam and 0.4 * (1 - ss(0, 0.16, t - n.slam)) or 0
		gui.white.BackgroundTransparency = 1 - math.max(lit, s and 0.9 * ss(n.len - 0.16, n.len, t) or 0)
	end

	-- quiet: данж кончился раньше, босса уже нет
	function Intro.stop(quiet, skipped)
		local n = now
		if not n then
			return
		end
		now = nil
		if n.reel then
			close(n)
			if not quiet then
				n.onEnd(skipped)
			end
			return
		end
		local s, m = n.s, n.m
		for _, h in s.temp do
			Forms.give(h)
		end
		table.clear(s.temp)
		if skipped then
			-- оборвали на середине: декорации могли остаться целыми, убираем их вместе
			for _, h in s.list do
				Forms.give(h)
			end
			table.clear(s.list)
			s.off = true
		end
		m.stage = nil
		m.face = V(0, 0, 1)
		if skipped and not m.rig.dead then
			m.rig.dancing, m.rig.fadeOut, m.rig.lastDance = nil, 1, nil
			m.rig:waiting(false)
		end
		if n.see then
			close(n)
			Fx.Cine.dawn()
		end
		if n.onEnd and not quiet then
			n.onEnd(skipped)
		end
	end
	function Intro.skip()
		if now and now.t > 0.25 then
			Intro.stop(false, true)
		end
	end

	-- каждый кадр, вместе с мобами
	function Intro.step(dt)
		local n = now
		if not n or dt <= 0 then
			return
		end
		if n.reel then
			n.t += dt
			if n.t >= n.len then
				return Intro.stop(false, false)
			end
			return Intro.look(n.t)
		end
		local s, D, m = n.s, n.D, n.m
		if m.gone or m.rig.dead then
			return Intro.stop(true)
		end
		n.t += dt
		s.t = n.t
		local t = n.t
		if not n.go and t >= D.start then
			n.go = true
			m.rig:arrive()
		end
		local cf = D.move(s, t)
		workspace:BulkMoveTo(m.rig.parts, m.rig:step(D.still and not n.go and 0 or dt, cf, 0), Enum.BulkMoveMode.FireCFrameChanged)
		s.feet = cf
		while now == n and D.cues[n.cue] and t >= D.cues[n.cue][1] do
			n.cue += 1
			D.cues[n.cue - 1][2](s, t)
		end
		if D.tick then
			D.tick(s, t, dt)
		end
		if t >= n.len then
			return Intro.stop(false, false)
		end
		if n.see then
			Intro.look(t)
		end
	end
	function Intro.playing()
		return now ~= nil
	end
	Intro.Acts = Acts
	require(script.Parent.IntroActs)(Fx, part, Acts)
	return Intro
end
