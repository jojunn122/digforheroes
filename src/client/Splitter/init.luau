-- WORLD SPLITTER (Hodrek, E), по заданию владельца 2027-01-02 (notes/briefs/world_splitter.md).
-- Перехватил бисенто двумя руками, сжал вокруг клинка прозрачную сферу, занёс над головой и один раз ударил в землю. Воздух лопнул, как стекло, от клинка побежала трещина,
-- за ней плиты по обе стороны теряют опору и падают, левый край встаёт, правый оседает, остаётся глубокий каньон. Снарядов, куполов и повторных взрывов нет: всё от одного удара.
-- Кто что делает: Config числа вида, Crack бегущая трещина, Plates плиты, Canyon стены и глубина, Pit делянка: там разлом настоящий. Сфера, разбитый воздух, тряска и уборка общие с Seismic.
-- Тело и бисенто: shared/SplitterClipData (Blender, папка splitter). Когда и куда бьёт: SkillShapes (splitter), то же время у сервера.
return function(Fx, kit, lib, Swell)
	local Splitter = {}
	local Forms, Light, Cine = Fx.Forms, Fx.Light, Fx.Cine
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local S = require(Shared.SkillShapes)
	local data = require(Shared.FxSplitNearMesh)
	local Players = game:GetService("Players")
	local V, CF = Vector3.new, CFrame.new
	local LOW = kit.QUALITY < 1
	local ss, when = Forms.ss, Swell.when
	local Config = require(script.Config)
	local Seis = script.Parent.Seismic
	local SeisConfig = require(Seis.Config)
	local Cleanup = require(Seis.Cleanup)(Forms)
	local env = { Swell = Swell, S = S, take = lib.take, give = lib.give, ground = lib.ground, flatDir = lib.flatDir, bag = Cleanup.new }
	function env.eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame.Position or V(0, 20, 20)
	end
	function env.people(rig)
		local out = {}
		if lib.alive(rig) then
			table.insert(out, rig.frames.root * Vector3.zero)
		end
		local me = Players.LocalPlayer and Players.LocalPlayer.Character
		local root = me and me:FindFirstChild("HumanoidRootPart")
		if root then
			table.insert(out, root.CFrame.Position)
		end
		return out
	end
	local Fist = require(Seis.Fist)(Fx, SeisConfig, env)
	local Fracture = require(Seis.Fracture)(Fx, SeisConfig, env)
	local Shake = require(Seis.Shake)(Fx, SeisConfig)
	-- сила, секунды, толчок обзора, наклон
	for name, e in {
		step = { 0.35, 0.18, 3, 0 }, strike = { 2.1, 0.5, 15, -1.1 }, run = { 0.55, 0.8, 0, 0.5 }, tectonic = { 1.1, 1.5, 3, 1.5 }, plate = { 0.8, 0.4, 2, 0 }, residual = { 0.45, 3.4, 0, 0 },
	} do
		Shake.Events[name] = e
	end
	local Crack = require(script.Crack)(Fx, Config, env)
	local Plates = require(script.Plates)(Fx, Config, env)
	local Canyon = require(script.Canyon)(Fx, Config, env)
	local Pit = require(script.Pit)(Fx, Config, env)
	Splitter.Config, Splitter.Plates = Config, Plates
	Splitter.swallow, Splitter.step, Splitter.count = Pit.swallow, Pit.step, Pit.count

	local function quality(tune)
		if tune.quality then
			return Config.Quality[tune.quality]
		end
		local _, name = Fx.Seismic.quality()
		return Config.Quality[name or "ULTRA"]
	end
	-- плиты куются в запас, пока он замахивается: в миг удара ничего не создаётся
	local function stock(q, z)
		local many = math.ceil(q.far / (data.long * z)) + 1
		local need, made, i = {}, {}, 0
		for _ = 1, many do
			for n in data.plates do
				table.insert(need, "wplate" .. n)
			end
		end
		Forms.act(1.4, { { give = function()
			for _, h in made do
				Forms.give(h)
			end
		end } }, function()
			for _ = 1, LOW and 4 or 9 do
				i += 1
				if not need[i] then
					return true
				end
				if Forms.solid(need[i]) then
					table.insert(made, Forms.take(need[i], Config.STONE, Enum.Material.SmoothPlastic, 1))
				end
			end
		end)
	end
	local function blade(rig, f)
		local m = lib.alive(rig) and rig.frames.bis and rig:bisMid(f or 0.5) -- модель могла ещё не собраться
		return m and m.Position or nil
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ
	function Splitter.ready(c, shapes, wind, heroId, focus)
		local rig, k = c.rig, c.k
		local tune = Splitter.Cine or {} -- длинная сцена растягивает время (splitter/film.luau)
		local form = tune.form or { 0.22, 0.52 }
		local bag = env.bag()
		local draw, threads = Fist.ball(bag), Fist.threads(bag, LOW and 3 or 8)
		local own = lib.ground(c.feet + V(0, 1, 0))
		local _, under = nil, kit.cast(own + V(0, 2, 0), V(0, -6, 0))
		c.z = tune.z or under and under.Instance and under.Instance:IsA("BasePart") and Plates.cell(under.Instance) and Config.Mine or 1
		if not shapes[1].ax then
			stock(quality(tune), c.z)
		end
		if focus then
			Cine.night(tune.night or Config.Night, wind + (tune.dark or 2.8), Config.DEEP)
			Cine.hold(-7, wind - 0.04)
			for i = 1, 3 do
				when(wind * (0.28 + 0.2 * i), function()
					if lib.alive(rig) then
						Shake.play("charge", 0.5 + 0.4 * i)
					end
				end)
			end
		end
		for i, q in tune.cracks or { 0.26, 0.42, 0.56, 0.7, 0.8 } do -- воздух у клинка поскрипывает, всё выше
			when(q, function()
				if lib.alive(rig) then
					Fx.heroSound(heroId, "k2", c.feet, 0.8 + 0.13 * i)
				end
			end)
		end
		-- СФЕРА сидит на клинке и едет за ним до самой земли
		local R0 = Config.Orb * k
		Forms.act(wind + 0.02, { { give = function()
			bag:clean()
		end } }, function(t)
			local p = blade(rig)
			if not p or c.hit then
				return true
			end
			local on = ss(form[1], form[2], t)
			local R = R0 * (0.35 + 0.65 * Forms.over(math.clamp((t - form[1]) / (form[2] - form[1]), 0, 1))) * (1 - 0.1 * ss(wind - 0.3, wind - 0.16, t))
			draw(p, R, on * (0.4 + 0.6 * ss(form[2], wind, t)), t < form[1] and 1 or 1 - on, t)
			threads(p, R0, math.clamp((t - form[1] * 0.5) / (form[2] - form[1] * 0.5), 0, 1), t)
			c.orbR, c.orbAt = R, p -- смотрят тесты
		end)
		-- СЛЕД КЛИНКА: широкая полупрозрачная полоса сжатого воздуха, живёт пару мгновений. Никуда не летит
		local N = LOW and 8 or 24
		local trail, was = {}, {}
		for i = 1, N do
			trail[i] = { Light.line("solid", { bright = 1.3 }), Light.line("glow", { bright = 1.1 }) }
		end
		local flat = {}
		for _, e in trail do
			table.insert(flat, e[1])
			table.insert(flat, e[2])
		end
		Forms.act(wind + 0.2, flat, function(t)
			local has = lib.alive(rig) and rig.frames.bis ~= nil
			local tip, base = has and rig:bisMid(1), has and rig:bisMid(0.3)
			if tip and base and t > wind - (tune.trail or 0.15) and t < wind + 0.03 then
				local now = { tip.Position, base.Position, t }
				local a, b = was[#was - 1], was[#was]
				if a and b then -- между кадрами клинок прошёл дугу, а не прямую: вставляем точку на ней
					for i = 1, 2 do
						local p0, p1, p2 = a[i], b[i], now[i]
						now[i + 3] = (p1 + p2) / 2 + ((p1 - p0) - (p2 - p1)) / 8
					end
					table.insert(was, { now[4], now[5], (b[3] + t) / 2 })
				end
				table.insert(was, now)
			end
			while was[1] and t - was[1][3] > 0.11 do
				table.remove(was, 1)
			end
			for i, e in trail do
				local j = #was - i + 1
				local p, q = was[j], was[j - 1]
				if p and q and (p[1] - q[1]).Magnitude > 0.05 then
					local f = 1 - (i - 1) / N
					local old = math.clamp((t - p[3]) / 0.11, 0, 1)
					Light.put(e[1], q[1]:Lerp(p[1], -0.12), p[1]:Lerp(q[1], -0.12), 0.5 * k * f, 0.6 * k * f, Config.WHITE, 0.35 + 0.6 * old, 0.3 + 0.6 * old)
					Light.put(e[2], (q[1] + q[2]) / 2, (p[1] + p[2]) / 2, 3.2 * k * f, 3.4 * k * f, Config.ICE, 0.72 + 0.27 * old, 0.72 + 0.27 * old)
				else
					Light.off(e[1])
					Light.off(e[2])
				end
			end
		end)
		-- камешки приподнимаются, пыль тянет от него
		local color, mat = kit.stuff(c.feet)
		local n = math.ceil((LOW and 5 or 16) * (tune.stones or 1))
		for i = 1, n do
			when(form[1] + (wind - form[1] - 0.15) * i / n, function()
				if lib.alive(rig) and not c.hit then
					local a = i * 2.4
					local p = c.feet + V(math.cos(a), 0, math.sin(a)) * (2.5 + 6 * ((i * 0.618) % 1)) * k
					Forms.fling("qrock" .. i % 6 + 1, p + V(0, 0.2, 0), V(0, 8 + 7 * ((i * 0.38) % 1), 0), 0.35 + 0.6 * ((i * 0.77) % 1), Swell.shade(color), { mat = mat, g = 20, floor = p.Y + 0.1, life = 1.1, spin = 4 })
				end
			end)
		end
		when(wind * 0.5, function()
			if lib.alive(rig) then
				Swell.dust(c.feet, LOW and 4 or 9, 2 * k, 15, 1.3 * k, color)
			end
		end)
		when(wind - 0.055, function() -- передняя ступня встала всем весом
			if lib.alive(rig) and not (rig.inAir or (rig.airW or 0) > 0.4) then
				local at = lib.ground(c.feet + c.dir * 3.2 * k)
				Swell.dust(at, LOW and 5 or 11, 1.2 * k, 20, 1.4 * k, color)
				Swell.rocks(at + V(0, 0.3, 0), color, mat, { n = LOW and 4 or 9, r = 1.4 * k, speed = 20, size = 0.7 * k, slab = 0.3, open = true })
				if focus then
					Shake.play("step")
				end
			end
		end)
		if Swell.lamp then
			Swell.lamp(wind, 30, Config.ICE, function(t)
				return blade(rig), 3 * ss(form[1], wind, t)
			end)
		end
	end

	---------------------------------------------------------------------------
	-- УДАР
	function Splitter.burst(shapes, c, heroId, focus)
		local tune = Splitter.Cine or {}
		local rig = c and lib.alive(c.rig) and c.rig or nil
		local k = c and c.k or 1.5
		local z = c and c.z or 1
		local q = quality(tune)
		local s = shapes[1]
		local dir = lib.flatDir(s.d)
		if c then
			c.hit = true
		end
		local tip = rig and blade(rig, 0.45) or s.a
		local feet = c and c.feet or s.a
		local g = lib.ground(V(tip.X, math.max(tip.Y, feet.Y) + 2, tip.Z))
		local F = CFrame.lookAt(g, g + dir)
		local flash = Shake.flash()
		local near = math.max(Shake.near(g, 190), focus and 0.6 or 0)
		local color, mat = kit.stuff(g)
		local pale = color:Lerp(Config.WHITE, 0.42) -- пыль светлее земли, иначе её не видно

		-- МИГ УДАРА: вспышка, стоп-кадр, воздух лопнул
		Light.flare(g + V(0, 1.2, 0), 9 * k * (0.4 + 0.6 * flash), Config.WHITE, 0.14, { long = 1.6 })
		kit.light(g + V(0, 3, 0), Config.ICE, 46, 8 * flash, 0.3)
		local eye = env.eye()
		local to = V(g.X - eye.X, 0, g.Z - eye.Z)
		to = to.Magnitude > 1 and to.Unit or dir
		to = to:Dot(dir) < 0 and -to or to
		local face = dir:Lerp(to, math.abs(to:Dot(dir)) < 0.45 and 0.5 or 0.2)
		local web = g + V(0, 2.2 * k, 0) + dir * 1.5
		Fracture(CFrame.lookAt(web, web + face), Config.Web * math.sqrt(k / 1.5) * (tune.web or 1), { life = tune.webLife or 0.62, hold = tune.webHold or 0.16, slow = tune.webSlow, push = dir * 30 + V(0, -14, 0), floor = g.Y + 0.2 })
		Light.ripple(CF(g + V(0, 0.4, 0)), 2 * k, 15 * k, 0.5 * k, Config.WHITE, 0.3)
		Fx.heroSound(heroId, "x2", g)
		if not LOW then
			for i = -2, 2 do
				Fx.Dust.plume(g + V(0, 0.8, 0), F:VectorToWorldSpace(V(i * 0.55, 0.22 + 0.1 * (i % 2), -1 + 0.25 * math.abs(i))).Unit, 4, { size = 8, speed = 58, life = 1.1, spread = 18, color = pale })
			end
		end
		Swell.dust(g, LOW and 6 or 14, 2 * k, 40, 1.8 * k, color)
		Swell.rocks(g + V(0, 0.4, 0), color, mat, { n = LOW and 8 or 24, r = 2 * k, speed = 42, size = 1.1 * k, slab = 0.3, up = { 0.6, 2 }, open = true })
		if focus then
			if (tune.hold or 12) > 0 then
				Cine.hold(tune.hold or 12, 2.2)
			end
			if not tune.quality then -- камера отходит назад и вверх: каньон видно целиком, крутит её по-прежнему игрок
				Cine.pull((s.ax and 4.5 or 8) * k, 3.4, 0)
			end
			Shake.play("strike")
			if not tune.quality then
				task.delay(0.02, function()
					Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + Config.Jolt)
				end)
				Fx.sync(0.5)
			end
		else
			Shake.play("strike", 0.8 * near)
		end

		-- ДЕЛЯНКА: настоящий разлом
		if s.ax then
			Pit.run({ shapes = shapes, rig = rig, near = near, q = q, sound = function(...)
				Fx.heroSound(heroId, ...)
			end, shake = function(name, power)
				Shake.play(name, power * near)
			end })
			local roar = Fx.heroLoop(heroId, "l2", g)
			Shake.play("run", near)
			when(S.Chasm.fall, function()
				Shake.play("tectonic", near)
				Fx.heroSound(heroId, "r2", g)
			end)
			when(S.Chasm.calm - 0.8, function()
				Fx.fadeLoop(roar, 1.2)
			end)
			return
		end

		-- ЗЕМЛЯ
		local speed, calm = tune.speed or S.Split.speed, tune.calm or S.Split.calm
		local want = math.min(s.far, q.far)
		local L, good = Plates.survey(F, want, z)
		Splitter.last = { F = F, L = L, good = good, z = z } -- для тестов
		if s.d.Y < -0.6 or L < 14 or good < 0.55 then
			Splitter.rough(F, rig, math.min(want, 60), z, calm, color, mat, near)
			return
		end
		local bag = env.bag()
		local booms = 0
		local o = { F = F, L = L, z = z, q = q, speed = speed, data = data, bag = bag, rig = rig, calm = calm, slow = tune.slow }
		function o.fall(u, late) -- плита сорвалась: с края сыплется
			if u.w > 7 * z and booms < 40 then
				Swell.rocks(u.mid, u.color, u.mat, { n = math.ceil(3 * q.rocks), r = u.w * 0.3, speed = 9, size = 1.3 * z, slab = 0.3, up = { 0, 0.6 }, life = 1.4 })
			end
			if late then
				Fx.heroSound(heroId, "b2", u.mid, 0.9)
			end
		end
		function o.land(u, big) -- долетела до дна: глухой удар и пыль из глубины
			booms += 1
			if big or booms % 9 == 1 then
				Fx.heroSound(heroId, "b2", u.mid, big and 0.75 or 1.05)
				Shake.play("plate", (big and 1 or 0.45) * Shake.near(u.mid, 150))
			end
			if booms % (LOW and 9 or 4) == 1 then
				Fx.Dust.plume(u.mid - V(0, 30 * z, 0), Vector3.yAxis, math.ceil(3 * q.dust), { size = 10, speed = 32 * z, life = 2, spread = 30, color = pale, tr = 0.5, grain = false, area = V(6 * z, 1, 6 * z) })
			end
		end
		local plates = Plates.new(o)
		local crack = Crack.new(o)
		local canyon = Canyon.new(o)
		Splitter.land = plates
		plates.scan(LOW and 30 or 90)
		local roar = Fx.heroLoop(heroId, "l2", g)
		if Swell.lamp then
			Swell.lamp(L / speed, 34, Config.ICE, function(t) -- белый отсвет на бегущем конце
				return (F * CF(0, 2, -math.min(L, t * speed))).Position, 4 * flash
			end)
		end
		Shake.play("run", near)
		when(tune.heave or 0.5, function()
			Shake.play("tectonic", near)
			Fx.heroSound(heroId, "r2", (F * CF(0, 0, -math.min(L, 40) / 2)).Position)
		end)
		when(tune.rest or 1.5, function()
			Shake.play("residual", near)
		end)
		when(calm - 0.6, function()
			Fx.fadeLoop(roar, 1.2)
		end)
		when(calm - 0.25, function() -- пыль накрывает место, под ней земля возвращается
			for p = 6, math.min(L, q.far), LOW and 26 or 13 do
				Fx.Dust.plume((F * CF(0, -6 * z, -p)).Position, Vector3.yAxis, math.ceil(5 * q.dust), { size = 10, speed = 15, life = 2, spread = 60, color = pale, tr = 0.3, grain = false, area = V(30 * z, 2, 12), drag = 2 })
			end
		end)
		local age = 0
		Forms.act(calm + (tune.stay or 1.05), { { give = function()
			bag:clean()
		end } }, function(t)
			age = t
			plates.scan(LOW and 12 or 30)
			local fade = tune.stay and 0 or ss(calm, calm + 1, t)
			plates.step(t, fade)
			crack(t, fade)
			canyon(t, fade)
		end)
	end

	-- НЕРОВНОЕ МЕСТО (шахта, ступени, удар вниз): плиты бы повисли, поэтому ходят настоящие блоки по той же мысли: середина проседает, слева встаёт, справа оседает
	function Splitter.rough(F, rig, L, z, calm, color, mat, near)
		local life = math.min(calm, 3)
		local speed = S.Split.speed * 0.5
		Swell.run({
			at = (F * CF(0, 0, -6)).Position, rows = LOW and 3 or 5, life = life, rig = rig, calm = 1.5, tall = S.Cell * 2, clear = true,
			move = function(col, t)
				local r = F:PointToObjectSpace(V(col.x, F.Y, col.z))
				local lt = t - math.max(0, -r.Z) / speed - 0.12 * col.n
				if lt <= 0 or -r.Z < -4 then
					return 0, 0
				end
				local k = (1 - math.exp(-5 * lt) * math.cos(8 * lt)) * (1 - ss(life - 1, life - 0.2, t))
				local w = math.abs(r.X)
				if w < 7 then
					return -3.5 * k, 0.1 * (col.n - 0.5) * k
				end
				return (r.X < 0 and 3 + 3 * col.n or -1.5 - 2 * col.n) * k * (1 - ss(20, 34, w)), 0.22 * k * (1 - ss(20, 34, w))
			end,
		})
		for i = 1, LOW and 4 or 9 do
			when(i * 0.05, function()
				local p = lib.ground((F * CF(0, 3, -i * L / 12)).Position)
				Fx.Dust.plume(p, Vector3.yAxis, LOW and 2 or 4, { size = 8, speed = 34, life = 1.3, spread = 26, color = color })
				Swell.rocks(p, color, mat, { n = LOW and 2 or 5, r = 2, speed = 30, size = 1.5, slab = 0.35, up = { 0.8, 2 }, open = true })
			end)
		end
		Shake.play("tectonic", near)
		when(0.9, function()
			Shake.play("residual", near * 0.8)
		end)
	end
	return Splitter
end
