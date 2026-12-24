-- SLAG SHOT (Brannok): из руки вытекает раскалённый ствол, чёрные плиты нагоняют его и смыкаются в пушку ростом с самого героя. Один выстрел: огромное чёрное ядро уходит в землю,
-- земля встаёт, из неё раздувается пузырь в чёрной корке. Плиты расходятся, в швах белеет жар, бьют лучи, и он лопается: вспышка, волна блоков, пять глыб летят дугой и становятся лужами.
-- Магма тут не горит, а давит изнутри: ни языков пламени, ни высокого столба (он у вулкана в R), ни рыжего света на всю землю.
-- ready: замах и пушка (она живёт сама и осыпается в конце), burst: выстрел, ядро, пузырь, взрыв и лужи. Время: S.slagFly полёт вместе с пузырём, S.SlagSwell сам пузырь, S.PoolStart глыбы долетели.
-- Формы из FxSlagMesh: gunN (плиты ствола, последняя: заглушка сзади), bore1 (жар внутри), iron1 и ironcore (ядро), cystN и yolk1 (плиты пузыря и жар в нём), scabN (корка лужи). Глыбы те же, что у вулкана: bombN снаружи, emberN внутри.
return function(Fx, kit, lib)
	local Slag = {}
	local Forms, Light, Cine, Drop = Fx.Forms, Fx.Light, Fx.Cine, Fx.Drop
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local S, Kit = require(Shared.SkillShapes), require(Shared.FxSlagMesh)
	local ground, flatDir, alive, hold, ss, out3, drop, lie = lib.ground, lib.flatDir, lib.alive, lib.hold, lib.ss, lib.out3, lib.drop, lib.lie
	-- общее с акулой и вулканом
	local glow, crumbs, dust, gob, heave, puddle, raised = lib.glow, lib.crumbs, lib.dust, lib.gob, lib.heave, lib.puddle, lib.raised
	local perch = lib.perch
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, BASALT = Enum.Material.Neon, Enum.Material.Basalt
	local hex = Color3.fromHex
	local WHITE, YEL, ORG, RED, WINE, COAL = hex("FFF0B4"), hex("FFC23A"), hex("FF6A14"), hex("D42A08"), hex("5E0F06"), hex("1B1313")
	local STONES = { hex("1F1716"), hex("261C1B"), hex("191212") }
	local FUME, ASH, DARK = hex("6A5B54"), hex("3B3230"), hex("1C0705")
	local LOW = kit.QUALITY < 1
	local TAU, HIDE = math.pi * 2, CF(0, 1e4, 0)
	local GUN, CYST, SCAB = Kit.gun, Kit.cyst, Kit.scab
	local LONG = 7.2 -- от кисти до дула, в размерах героя
	local SIZE = 1.05
	local rng = Random.new()

	---------------------------------------------------------------------------
	-- ПОМОЩНИКИ
	local function many(n, few)
		return LOW and few or n
	end
	local function rnd(a, b)
		return rng:NextNumber(a, b)
	end
	local function round(a)
		return V(math.cos(a), 0, math.sin(a))
	end
	-- сделать позже по часам кадров: на стоп-кадре ждёт вместе со всем эффектом
	local function after(sec, fn)
		Forms.act(1, {}, function()
			fn()
			return true
		end, sec)
	end
	local function flat(v)
		return V(v.X, 0, v.Z).Magnitude
	end
	local function me(rig)
		return alive(rig) and rig.frames.root * Vector3.zero or nil
	end
	local function screen(at)
		local cam = workspace.CurrentCamera
		local d = cam and flatDir(at - cam.CFrame.Position) or V(0, 0, -1)
		return d, d:Cross(V(0, 1, 0))
	end
	-- пар: прозрачные клубы, а не камни
	local function steam(pos, n, size, speed)
		kit.puff(pos, n, { texture = kit.PUFF, color = FUME, color2 = ASH, size = size, size2 = size * 2.6, tr = 0.55, life = 0.8, speed = speed, up = 5 })
	end
	local function feel(pos, shake, stop, focus)
		Fx.addShake(shake, pos)
		if focus then
			Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + stop)
		end
	end
	local function spit(g, n, speed, size, up)
		for _ = 1, n do
			local d = round(rnd(0, TAU))
			gob(g + d * 0.6 + V(0, 0.4, 0), d * speed * rnd(0.3, 1) + V(0, speed * up * rnd(0.6, 1.25), 0), size * rnd(0.6, 1.4), rnd(0.5, 0.7), g.Y)
		end
	end
	-- куда лёг кусок: на землю (падает вместе с ней) или на вывернутый блок (едет и кренится с ним)
	local function bed(p, g, life)
		local own = perch(p)
		local base = own and { p = p, r = CF() } or lie(g, life)
		base.r = CF()
		local at = own and own.top:PointToObjectSpace(p) or nil
		function base.step()
			if own and own.top then
				base.p, base.r = own.top * V(at.X, 0, at.Z), own.top.Rotation
			elseif own and own.gone then
				-- блок сел на место или его сломали
				own = nil
				local now = ground(base.p + V(0, 2, 0))
				base.p, base.r = V(base.p.X, now and now.Y or g.Y, base.p.Z), CF()
			end
		end
		return base
	end
	-- высота земли под куском: у поднятого блока это его верх
	local function top(p, floor)
		local own = perch(p)
		return own and own.top.Position.Y or floor, own
	end
	-- клякса лавы: растеклась, корка смыкается, щели гаснут
	local function splat(p, g, size, hot, life)
		local pud, lid = hold("pud1", glow(hot)), hold("scabs", COAL, BASALT)
		local base, turn = bed(p, g, life), ANG(0, rnd(0, TAU), 0)
		Forms.act(life, { pud, lid }, function(t, k)
			base.step()
			local w = size * (0.25 + 0.75 * out3(t / 0.16)) * (1 - 0.4 * ss(0.85, 1, k))
			local thin = 1 - ss(0.82, 1, k)
			local cf = CF(base.p) * base.r * turn
			Forms.put(pud, cf * CF(0, 0.05, 0), V(w, 0.3 * thin, w))
			Forms.paint(pud, glow(hot * (1 - ss(0.2, 0.92, k))))
			Forms.put(lid, cf * CF(0, 0.02, 0), V(w * 1.08, 0.7 * thin, w * 1.08))
		end)
	end
	-- КУДА: пузырь ростом с дом. Прицел под ногами: он меньше и встаёт за героем, чтобы не закрыть его
	local function seat(aim, feet, k)
		local to = ground(aim)
		local R = 6 * k
		local need, high = R * 0.8 + 3.2, 0
		if feet and flat(to - feet) < need then
			-- в узкой яме, где камера смотрит круто вниз, ещё меньше: взрыв должен остаться в кадре
			R *= 0.94 - 0.16 * lib.steepness()
			-- и выше из земли: иначе его закроют герой и ствол
			high = 0.24
			need = R * 0.8 + 3.2
			local away, right = screen(feet)
			-- и чуть левее героя: справа вытянут ствол, он закрыл бы половину пузыря
			local d = V(to.X - feet.X, 0, to.Z - feet.Z) - right * 2.6 * k
			-- сдвигаем только вглубь экрана и ровно настолько, чтобы герой остался перед пузырём
			local along, side = d:Dot(away), d - away * d:Dot(away)
			side *= math.min(1, need * 0.6 / math.max(0.01, side.Magnitude))
			local deep = math.sqrt(math.max(0, need * need - side.Magnitude ^ 2))
			to = ground(V(feet.X, to.Y, feet.Z) + side + away * math.max(along, deep)) or to
		end
		-- в низком туннеле пузырь не лезет в потолок
		return to, math.min(R, math.max(3, kit.room(to + V(0, 1, 0), 16) * 0.75)), high
	end

	---------------------------------------------------------------------------
	-- ПУШКА. Ноль в кисти, ствол смотрит в цель. Работает на скине и на модели: место берём от кисти
	-- hit: через сколько после выстрела взрыв. Пушка осыпается только после него, даже если стреляли далеко
	local function newGun(rig, wind, aim, floor, hit)
		local gs = rig.scale * SIZE
		local gun = { shed = wind + math.max(many(0.68, 0.6), hit + 0.04), kick = 0, lit = 0, floor = floor }
		local bore, melted = hold("bore1", ORG), hold("melt1", ORG)
		local eye, rear = Light.board("glow", { bright = 1.6, z = 0.6 }), Light.board("glow", { bright = 1.2, z = 0.2 })
		local list, info = { bore, melted, eye, rear }, {}
		for i = 1, GUN do
			local m, cap = Forms.mid("gun" .. i), i == GUN
			local h = hold("gun" .. i, STONES[i % 3 + 1], BASALT)
			h.free = true
			table.insert(list, h)
			-- плиты бегут от кисти к дулу следом за лавой
			local far = math.clamp((1.4 - m.Z) / 7.4, 0, 1)
			info[i] = {
				h = h, name = "gun" .. i, m = m, out = cap and V(0, 0, 1) or V(m.X, m.Y, 0).Unit, stone = STONES[i % 3 + 1], far = far,
				born = wind * (cap and 0.32 or 0.15 + 0.36 * far + rnd(0, 0.06)), len = wind * 0.32,
				fall = 0.34 * (1 - far) + rnd(0, 0.06), turn = rnd(-0.9, 0.9),
			}
		end
		local dripAt, mine, back = 0, rig.dancing, 0
		Forms.act(wind + 4, list, function(t, _, dt)
			if not alive(rig) then
				return true
			end
			-- начал другое движение: пушка осыпается сразу
			if rig.dancing ~= mine and t > 0.05 then
				gun.shed = math.min(gun.shed, t)
			end
			local hand, root = rig.frames.fistR, rig.frames.root
			local arm = -hand.UpVector
			local want = aim - hand.Position
			want = want.Magnitude > 1 and want.Unit or root.LookVector
			-- круче 60 градусов вниз не смотрит: иначе это столб у ноги, а не пушка
			local level = V(want.X, 0, want.Z)
			level = level.Magnitude > 0.1 and level.Unit or flatDir(root.LookVector)
			local pitch = math.clamp(math.asin(math.clamp(want.Y, -1, 1)), -1.05, 1.2)
			local goal = level * math.cos(pitch) + V(0, math.sin(pitch), 0)
			local shed = t - gun.shed
			-- отдача уводит ствол за рукой вбок: он не стоит перед взрывом, и видно его целиком
			local turn = ss(wind * 0.12, wind * 0.62, t) * (1 - ss(wind + 0.03, wind + 0.24, t))
			local ax = arm:Lerp(goal, turn)
			ax = ax.Magnitude > 0.05 and ax.Unit or goal
			gun.kick = math.max(0, gun.kick - dt * 3.4)
			local kick = gun.kick * gun.kick
			-- отдача: ствол вскинуло
			local right = ax:Cross(V(0, 1, 0))
			right = right.Magnitude > 0.05 and right.Unit or root.RightVector
			ax = CFrame.fromAxisAngle(right, 0.3 * kick) * ax
			-- лава вытекает из кисти стволом
			local grow = ss(wind * 0.08, wind * 0.6, t) * (1 - ss(0.02, 0.42, shed))
			local pos = hand.Position + root.RightVector * 0.7 * gs * math.min(1, grow * 1.6) - ax * 1.7 * gs * kick
			-- дуло не лезет в землю: пушка поднимается вдоль ствола, казённик встаёт над плечом
			local low = pos.Y + ax.Y * LONG * gs * grow - (floor + 1.9 * gs * grow)
			-- (короткую и остывшую не поднимает: плиты полезли бы герою на спину)
			local need = low < 0 and ax.Y < -0.05 and shed < -0.1 and math.min(low / ax.Y, 5.5 * gs) * ss(0.25, 0.6, grow) or 0
			back += (need - back) * (1 - math.exp(-dt * 22))
			local up = math.abs(ax.Y) > 0.95 and level or V(0, 1, 0)
			local shake = 0.05 * gs * ss(wind * 0.6, wind, t) * (t < wind and 1 or 0)
			local cf = CFrame.lookAt(pos, pos + ax, up) * CF(math.sin(t * 91) * shake, math.cos(t * 83) * shake, back)
			gun.cf, gun.mouth, gun.axis = cf, cf * V(0, 0, -(LONG - 0.2) * gs), ax
			-- жар: вытек оранжевым, под плитами притих, перед выстрелом швы белеют от кисти к дулу, потом остывает
			gun.lit = math.max(0, gun.lit - dt * 1.5)
			local hot = 0.72 - 0.12 * ss(wind * 0.3, wind * 0.6, t) + 0.4 * ss(wind * 0.6, wind * 0.98, t)
			if t > wind then
				hot = 0.56 + 0.44 * gun.lit - 0.56 * ss(wind + 0.35, gun.shed + 0.35, t)
			end
			-- сначала тонкая тяжёлая струя, под плитами она раздаётся в ствол
			local thick = 0.3 + 0.7 * ss(wind * 0.26, wind * 0.66, t)
			Forms.put(bore, grow > 0.06 and cf * CF(0, 0, 1.2 * gs * (1 - grow)) or HIDE, V(thick, thick, 0.12 + 0.88 * grow) * gs)
			Forms.paint(bore, glow(hot))
			-- рука от локтя до кисти оплыла
			local ooze = ss(0, wind * 0.25, t) * (1 - ss(0.2, 0.62, shed))
			Forms.put(melted, ooze > 0.02 and CFrame.lookAt(hand.Position, hand.Position + arm, hand.LookVector) * CF(0, 0, 1.1 * gs) or HIDE, V(1, 1, 0.8) * (0.4 + 0.75 * ooze) * gs)
			Forms.paint(melted, glow(0.6 * ooze * (1 - ss(-0.4, 0.4, shed))))
			-- свет в жерле и в казённике: со спины видно, как он набирает силу
			local charge = ss(wind * 0.5, wind, t) * (t < wind and 1 or 0) + gun.lit * (t >= wind and 1 or 0)
			if charge > 0.02 then
				Light.show(eye, gun.mouth + ax * 0.4 * gs, (4 + 11 * charge) * gs, glow(0.7 + 0.25 * charge), 0.25 + 0.75 * (1 - charge))
				Light.show(rear, cf * V(0, 0, 1.6 * gs), (2 + 4.5 * charge) * gs, glow(0.62 + 0.2 * charge), 0.35 + 0.65 * (1 - charge))
			else
				Light.off(eye)
				Light.off(rear)
			end
			for i, p in info do
				if p.off then
					continue
				end
				if shed >= p.fall then
					p.off = true
					Forms.put(p.h, HIDE, Vector3.one)
					local at = cf * CF(p.m * gs)
					if LOW and i % 2 == 0 then
						continue
					end
					Forms.fling(p.name, at.Position, cf:VectorToWorldSpace(p.out) * rnd(1.5, 4) + root.RightVector * (rnd(3, 6) + 6 * (1 - p.far)) + V(0, rnd(0, 3), 0), V(gs, gs, gs) * 0.9, i % 3 == 0 and WINE or p.stone, { cf = at, mat = BASALT, g = 80, spin = 5, floor = floor, life = rnd(0.45, 0.7) * (0.55 + 0.45 * p.far) })
					if i % many(5, 9) == 0 then
						crumbs(at.Position, 1, 0.5, 4, 3, 0.5 * gs, COAL, BASALT, floor)
					end
					continue
				end
				local u = (t - p.born) / p.len
				if u <= 0 then
					continue
				end
				-- выдавило из лавы наружу и захлопнуло на место
				local q = math.min(1, u)
				local size = 0.25 + 0.75 * out3(q * 1.25)
				-- выстрел раздвигает плиты, волна бежит к дулу
				local gape = (0.16 + 0.34 * p.far) * kick
				-- пока струя тонкая, плиты жмутся к ней: иначе первое кольцо обхватило бы самого героя
				local off = 0.95 * (thick - 0.2) * math.sin(q * math.pi) ^ 0.8 * (1 - 0.4 * q) + gape + 0.07 * charge * (t < wind and 1 or 0) + 0.06 * ss(-0.3, 0, shed)
				local side = p.out:Cross(V(0, 0, 1))
				local tilt = side.Magnitude > 0.1 and CFrame.fromAxisAngle(side, -(1 - q) ^ 2 * 0.8 - 0.1 * kick * p.far) or CF()
				local at = cf * CF((V(p.m.X * (0.4 + 0.6 * thick), p.m.Y * (0.4 + 0.6 * thick), p.m.Z) + p.out * off + V(0, 0, 1.2 * (1 - grow) * (t < wind and 1 or 0))) * gs) * tilt * ANG(0, 0, p.turn * (1 - q) ^ 2)
				Forms.put(p.h, at, V(gs, gs, gs) * size)
				Forms.paint(p.h, glow(0.34):Lerp(p.stone, ss(0.2, 1, u)))
			end
			-- тяжёлые капли падают с руки и ствола и прожигают землю
			if t >= dripAt and hot > 0.45 and shed < 0 and t < wind + 0.35 then
				dripAt = t + many(0.12, 0.22) * rnd(0.8, 1.3)
				local at = cf * V(rnd(-0.8, 0.8) * gs, -1.1 * gs, -rnd(0, 6) * gs * grow)
				if at.Y > floor + 0.5 then
					gob(at, V(rnd(-1, 1), -2, rnd(-1, 1)), rnd(0.45, 0.95) * gs, 0.72, ground(at).Y)
				end
			end
			return shed > 0.75
		end)
		return gun
	end

	---------------------------------------------------------------------------
	-- ЛУЖА: глыба упала и растеклась тяжёлой лавой под чёрной коркой. Каждая плита лежит на своём блоке и падает вместе с ним. На каждом ударе плиты подбрасывает, швы вспыхивают, из середины вздувается и лопается пузырь
	local function newPool(o)
		local c, turn, r = ground(o.c), ANG(0, rnd(0, TAU), 0), o.r
		local p = { till = os.clock() + o.life }
		-- у ног героя лужа плоская и пузыри мелкие: иначе она закрывает его со спины
		local tall = (LOW and 0.5 or 0.95) * (o.near and 0.65 or 1)
		local list, cells = {}, {}
		local function cell(h, off, d, g)
			local e = { hot = h, off = off, d = d, y = g.Y, seed = rnd(0, 9), stone = STONES[rng:NextInteger(1, 3)] }
			e.drop = Drop.add({ pos = g, move = function(dy)
				e.y += dy
			end })
			table.insert(cells, e)
			return e
		end
		if LOW then
			local e = cell(hold("pud1", RED), Vector3.zero, 0.3, c)
			e.lid = hold("scabs", STONES[1], BASALT)
			list = { e.hot, e.lid }
		else
			for i = 1, SCAB do
				local m = Forms.mid("scab" .. i)
				local off = turn * V(m.X, 0, m.Z) * r
				local g = ground(c + off)
				-- упёрлась в стену: тут лавы нет
				if g.Y < c.Y + 1.5 then
					local e = cell(nil, off, math.min(1, V(m.X, 0, m.Z).Magnitude / 0.66), g)
					e.name, e.lid = "scab" .. i, hold("scab" .. i, STONES[1], BASALT)
					e.lid.free = true
					table.insert(list, e.lid)
				end
			end
		end
		if #cells == 0 then
			return p
		end
		local mid = cells[1]
		-- жар под коркой: один лист на всю лужу. Блоки под ней разъехались: у каждой плиты свой кусок
		local sheet = not LOW and hold("pud1", RED) or nil
		if sheet then
			table.insert(list, sheet)
		end
		-- пузырь берём только на время: иначе в каждой луже лежат две лишние детали
		local bub, crust
		local function swap(on)
			if on and not bub then
				bub, crust = hold("ember1", YEL), hold("bomb1", COAL, BASALT)
				table.insert(list, bub)
				table.insert(list, crust)
			elseif not on and bub then
				for _, h in { bub, crust } do
					table.remove(list, table.find(list, h))
					Forms.give(h)
				end
				bub, crust = nil, nil
			end
		end
		-- в яме саму лаву с игровой камеры не видно: над лужей дышит свет, а пузыри лопаются выше края
		local air = Light.board("glow", { bright = 1.3, z = -0.5 })
		table.insert(list, air)
		local split = false
		local f, tick, pulse, popAt, spot, rot = 0, 0, 1, nil, Vector3.zero, ANG(0, 0, 0)
		Forms.act(o.life + 6, list, function(t, _, dt)
			local over = os.clock() - p.till
			if over >= 0.75 then
				for _, e in cells do
					e.drop.dead = true
				end
				return true
			end
			-- f: насколько остыла. Лужу погасили раньше срока: корка догоняет быстро, но не рывком
			f += (math.clamp(1 + over / o.life, 0, 1) - f) * math.min(1, dt * 8)
			local bye = ss(0.1, 0.7, over)
			local wide = 0.4 + 0.6 * Forms.over(math.min(1, t / 0.3))
			pulse *= math.exp(-dt * 5)
			if math.floor(t / S.BurnTick) > tick and over < -0.2 then
				tick += 1
				pulse = 1
				if f < 0.8 then
					popAt = t + 0.26
					spot = round(rnd(0, TAU)) * r * rnd(0.05, 0.4)
					rot = ANG(rnd(0, TAU), rnd(0, TAU), 0)
				end
			end
			local heat = (0.74 - 0.3 * f + 0.24 * pulse) * (1 - ss(-0.5, 0.1, over))
			local size = r * wide * (1 - 0.35 * bye)
			if sheet and not split then
				for _, e in cells do
					split = split or math.abs(e.y - mid.y) > 0.4
				end
				if split then
					Forms.put(sheet, HIDE, Vector3.one)
					for _, e in cells do
						e.hot = hold(e.name, RED)
						e.hot.free = true
						table.insert(list, e.hot)
					end
				else
					Forms.put(sheet, CF(c.X, mid.y + 0.04, c.Z) * turn, V(size * 0.98, 0.3 * (1 - bye), size * 0.98))
					Forms.paint(sheet, glow(heat - 0.06 + 0.04 * math.sin(t * 3)))
				end
			end
			for _, e in cells do
				local at = V(c.X + e.off.X * wide, e.y, c.Z + e.off.Z * wide)
				if e.hot then
					-- один кусок на всю лужу не должен торчать из-под корки ярким ободком
					local rim = LOW and 0.84 or 1.12
					Forms.put(e.hot, CF(at + V(0, 0.04, 0)) * turn, V(size * rim, 0.45 * (1 - bye), size * rim))
					Forms.paint(e.hot, glow(heat - 0.14 * e.d + 0.04 * math.sin(t * 3 + e.seed)))
				end
				-- корка смыкается сразу, как упала глыба: сначала тёмно-красная, потом чёрная
				local shut = 0.7 + 0.26 * ss(0.05, 0.5, t) + 0.05 * f - 0.05 * pulse
				local jump = pulse * math.sin(math.min(1, (1 - pulse) * 3) * math.pi) * 0.7
				Forms.put(e.lid, CF(at + V(0, 0.1 + 0.44 * tall * (1 - e.d) + jump * (1.2 - e.d) * tall - 0.3 * bye, 0)) * turn * ANG(0.16 * math.sin(e.seed) * jump, 0, 0.16 * math.cos(e.seed) * jump), V(size * shut, tall * (1 - bye), size * shut))
				Forms.paint(e.lid, glow(0.4):Lerp(e.stone, ss(0, 0.45, t)))
				if over > 0.1 and not e.broke then
					e.broke = true
					crumbs(at + V(0, 0.3, 0), many(1, 2), 0.8, 4, 5, 0.5, COAL, BASALT, at.Y)
				end
			end
			Light.show(air, V(c.X, mid.y + 1.6, c.Z), r * (2.6 + 0.9 * pulse), glow(0.5 + 0.16 * pulse), math.min(1, 0.72 + 0.25 * f - 0.4 * pulse * (1 - 0.6 * f) + 0.5 * ss(-0.4, 0.2, over)), 0, 1.4)
			-- пузырь: вздулся сквозь корку, побелел, лопнул
			local u = popAt and 1 - (popAt - t) / 0.26 or 1
			if u < 1 then
				swap(true)
				local b = math.clamp(r / 3, 0.7, 1.5) * (o.near and 1.5 or o.first and 4 or 2.8) * (1 - 0.45 * f) * math.sin(u * 1.5)
				local cf = CF(V(c.X, mid.y, c.Z) + spot + V(0, 0.1 + 0.2 * b, 0)) * rot
				Forms.put(bub, cf, V(b, b, b))
				Forms.paint(bub, glow(0.6 + 0.36 * u))
				Forms.put(crust, cf, V(b, b, b) * (0.96 + 0.05 * u))
			elseif popAt then
				popAt = nil
				swap(false)
				for _ = 1, many(o.first and 3 or 1, 1) do
					local d = round(rnd(0, TAU))
					gob(V(c.X, mid.y + 0.5, c.Z) + spot, d * rnd(3, 8) + V(0, rnd(26, 34) * (1 - 0.3 * f), 0), rnd(0.9, 1.6), 0.86 - 0.2 * f, mid.y)
				end
			end
		end)
		return p
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ
	function Slag.ready(c, s, wind, heroId, feet, focus)
		local rig = c.rig
		local k = math.clamp(s.r / 5.5, 0.8, 2)
		local stand = rig.frames.root * Vector3.zero
		c.seat, c.wide, c.high = seat(s.a, feet, k)
		local to = c.seat
		-- стреляет почти под себя: смотрит туда же, куда и смотрел
		if flat(s.a - stand) < 1.2 then
			c.dir = flatDir(to - stand)
		end
		-- на сколько опустить или поднять руку
		local from = rig.frames.torso * V(1.4 * rig.scale, 0.6 * rig.scale, 0)
		local pitch = math.atan2(to.Y - from.Y, math.max(0.6, flat(to - from)))
		rig:dance("slag", wind, c.dir, { pitch = pitch, late = math.max(0, s.t - 0.64) })
		if focus then
			Cine.hold(6, wind + s.t)
		end
		c.gun = newGun(rig, wind, to + V(0, 1.5, 0), feet.Y, s.t)

		-- под ним плавится земля: чёрная корка, в щелях жар
		local stay = wind + s.t + 0.7
		local r, turn, base = 3.6 * math.clamp(rig.scale, 1, 1.6), ANG(0, rnd(0, TAU), 0), lie(feet, stay)
		local pud, lid = hold("pud1", RED), hold("scabs", COAL, BASALT)
		Forms.act(stay, { pud, lid }, function(t)
			local open, gone = out3(t / (wind * 0.9)), ss(stay - 0.4, stay, t)
			local wide, y = r * open * (1 - 0.35 * gone), -0.7 * gone
			Forms.put(pud, CF(base.p + V(0, 0.03 + y, 0)) * turn, V(wide, 0.3, wide))
			Forms.paint(pud, glow((0.4 + 0.3 * open) * (1 - ss(stay - 0.7, stay - 0.1, t))))
			Forms.put(lid, CF(base.p + V(0, 0.08 + y, 0)) * turn, V(wide * 1.06, 0.6, wide * 1.06))
		end)
		-- с первого кадра видно, что земля под ним уже плавится: два кольца жара расходятся от ног
		for i = 0, many(1, 0) do
			Light.ripple(function()
				return CF(base.p + V(0, 0.3, 0))
			end, r * 0.4, r * (1.7 + 0.7 * i), 0.5 * k, i == 0 and YEL or ORG, 0.36, { bright = 1.8, wait = 0.09 * i })
		end
		-- небо одной плавной кривой: темнеет, пока растёт пушка, темнее всего у пузыря, потом сразу светлеет
		if focus then
			local E = wind + s.t
			Forms.act(E + 1.3, {}, function(t)
				Cine.night((0.5 * ss(0, wind, t) + 0.12 * ss(E - 0.3, E - 0.05, t)) * (1 - ss(E + 0.2, E + 1.2, t)), 0.1, DARK)
			end)
		end
		-- пушка осыпалась
		local shed = c.gun.shed
		after(shed + 0.1, function()
			if alive(rig) and c.gun.shed == shed then
				Fx.heroSound(heroId, "d1", feet)
			end
		end)
		-- плиты сомкнулись
		after(wind * 0.8, function()
			if alive(rig) then
				Fx.heroSound(heroId, "k1", feet)
				crumbs(c.gun.mouth, many(5, 1), 1.5, 7, 6, 0.7 * rig.scale, COAL, BASALT, feet.Y)
			end
		end)
	end

	---------------------------------------------------------------------------
	-- ЯДРО: больше героя, чёрное, в швах жар, за ним раскалённый след. Блоки под ним расступаются
	local function shot(from, to, size, sec, floor, feet)
		local core, crust = hold("ironcore", YEL), hold("iron1", COAL, BASALT)
		local tail, tip = Light.line("glow", { bright = 2, z = -0.5 }), Light.line("solid", { bright = 2.2, z = -0.3 })
		local d = to - from
		local go = d.Magnitude > 0.05 and d.Unit or V(0, -1, 0)
		local spin = rng:NextUnitVector()
		Forms.act(sec + 0.05, { core, crust, tail, tip }, function(t)
			local f = t / sec
			local pos = from + d * math.min(1, f) + go * size * 0.55 * math.max(0, f - 1) * sec / 0.05
			local z = size * (0.55 + 0.45 * ss(0, 0.05, t))
			local rot = CFrame.fromAxisAngle(spin, 0.6 + t * 7)
			Forms.put(core, CF(pos) * rot, V(z, z, z))
			Forms.paint(core, glow(0.88))
			Forms.put(crust, CF(pos) * rot, V(z, z, z))
			local long = math.min((pos - from).Magnitude + 1, size * 3.2)
			Light.put(tail, pos + go * z * 1.1, pos - go * long * 1.15, z * 2.3, z * 1.3, glow(0.62), 0, 0.35)
			Light.put(tip, pos, pos - go * long, z * 0.72, 0.1, glow(0.9), 0.05, 1)
		end)
		-- след по земле: ряды блоков по бокам приподняло
		local path = V(d.X, 0, d.Z)
		if path.Magnitude > 9 then
			local dir = path.Unit
			local cross = dir:Cross(V(0, 1, 0))
			local mid = V(from.X, floor, from.Z) + path * 0.5
			heave(mid, path.Magnitude * 0.5, function(o)
				local x = math.abs(o:Dot(cross))
				return x > 1.5 and x < 7.5 and math.abs(o:Dot(dir)) < path.Magnitude * 0.4 and 1 or 0
			end, feet, { high = 1.3, lean = 0.24, life = 0.8, speed = 90, quiet = true, away = function(o)
				return cross * (o:Dot(cross) > 0 and 1 or -1)
			end, max = many(10, 3), seen = {} })
		end
	end

	-- ПУЗЫРЬ: лава давит из-под земли, чёрные плиты расходятся, швы белеют, бьют лучи. Отдаёт ручку: взрыв раскидает плиты с тех же мест
	local function swell(to, R, sec, high)
		local b = { plates = {}, base = lie(to, sec), turn = ANG(0, rnd(0, TAU), 0) }
		local yolk = hold("yolk1", ORG)
		local halo = Light.board("glow", { bright = 1.3, z = -R })
		local list = { yolk, halo }
		for i = 1, CYST do
			local m = Forms.mid("cyst" .. i)
			local h = hold("cyst" .. i, STONES[i % 3 + 1], BASALT)
			h.free = true
			b.plates[i] = { h = h, name = "cyst" .. i, m = m, d = m.Unit, seed = rnd(0.7, 1.3) }
			table.insert(list, h)
		end
		local rays = {}
		for i = 1, many(9, 5) do
			local a, y = i * 2.4 + rnd(-0.3, 0.3), rnd(0.25, 1)
			rays[i] = { h = Light.line("glow", { bright = 2.2, z = 0.3 }), d = (round(a) + V(0, y, 0)).Unit, t0 = rnd(0.3, 0.6), long = rnd(0.9, 1.7) }
			table.insert(list, rays[i].h)
		end
		Forms.act(sec + 0.14, list, function(t)
			local u = math.min(1, t / sec)
			-- два толчка: вспучился, осел и раздулся до предела. За миг до взрыва дрожит
			local z = 0.7 * out3(u / 0.4) - 0.05 * ss(0.36, 0.54, u) + 0.35 * ss(0.5, 1, u)
			local tremble = 0.025 * R * ss(0.6, 1, u)
			local at = b.base.p + V(math.sin(t * 131) * tremble, R * (-0.62 + (0.95 + high) * z), math.cos(t * 117) * tremble)
			local size = R * (0.45 + 0.55 * z)
			-- приплюснут и ходит ходуном: кипит, а не катится мячом
			local boil = 0.05 * math.sin(t * 46) * u
			local form = V(1.14 - boil, 0.84 + boil * 1.6, 1.14 + boil * 0.6) * size
			local cf = CF(at) * b.turn
			local fly = t > sec
			-- лопнул: жар раздуло, и он сошёл на нет, плиты летят чёрными на белом
			local pop = math.min(1, math.max(0, t - sec) / 0.05)
			Forms.put(yolk, cf * CF(0, R * 0.25 * pop, 0), form * (1 + 0.04 * u) * V(1 - 0.25 * pop, 1 + 0.5 * pop, 1 - 0.25 * pop))
			local heat = 0.84 + 0.08 * ss(0.1, 0.75, u) + 0.08 * ss(0.8, 1, u)
			Forms.paint(yolk, glow(heat))
			Forms.fade(yolk, ss(0, 1, pop))
			-- плиты улетели: детали возвращаем сразу, их тут же берут осколки
			if fly and not b.open then
				b.open = true
				for _, p in b.plates do
					table.remove(list, table.find(list, p.h))
					Forms.give(p.h)
				end
			end
			for _, p in b.open and {} or b.plates do
				local out = (0.09 + 0.07 * ss(0.2, 1, u)) * p.seed
				p.cf = cf * CF((p.m + p.d * out) * form)
				p.size = form
				Forms.put(p.h, p.cf, form)
			end
			Light.show(halo, at + V(0, size * 0.4, 0), size * (3.2 + 1.2 * u), glow(heat - 0.12), math.min(1, 0.16 - 0.1 * u + pop))
			for _, r in rays do
				local q = ss(r.t0, 1, u)
				local bye = math.max(0, t - sec) / 0.1
				local dir = b.turn * r.d
				if q > 0 then
					Light.put(r.h, at + dir * size * (0.8 + bye), at + dir * size * (1 + r.long * q + bye), size * 0.3 * (1 - 0.6 * bye), size * 0.75 * (1 - 0.6 * bye), glow(0.92), 0.1 + 0.9 * bye, 1)
				end
			end
		end)
		return b
	end

	-- корка на лету: плиты сначала сами раскалены докрасна, потом чернеют и становятся камнем. k: насколько остыла
	local function chill(crust, hot, k)
		if crust.stone then
			return
		end
		Forms.paint(crust, glow(hot * (1 - k)):Lerp(COAL, ss(0.6, 1, k)))
		if k >= 1 then
			crust.stone = true
			for _, q in crust.parts do
				q.Material = BASALT
			end
		end
	end
	-- КУСОК ЛАВЫ: вылетел белым и вытянутым, по дороге обрастает коркой, упал лужицей
	local function clot(p, v, size, floor)
		local n = rng:NextInteger(1, 3)
		local h, crust = hold("ember" .. n, WHITE), hold("bomb" .. n, ORG)
		local rot, axis, w = ANG(rnd(0, TAU), rnd(0, TAU), 0), rng:NextUnitVector(), rnd(2, 6)
		-- у каждого куска свой жар и своё время корки: вместе они не сливаются в одно жёлтое пятно
		local hot, late = rnd(0.82, 1), rnd(0.34, 0.62)
		Forms.act(3, { h, crust }, function(t, _, dt)
			v -= V(0, 78 * dt, 0)
			p += v * dt
			rot = ANG(axis.X * w * dt, axis.Y * w * dt, axis.Z * w * dt) * rot
			local high, own = top(p, floor)
			if v.Y < 0 and p.Y < high + size * 0.25 then
				local g = ground(p + V(0, 2, 0)) or V(p.X, floor, p.Z)
				if not own and g.Y < floor - 1.5 then
					floor = g.Y
				else
					splat(p, g, size * 1.15, 0.74, rnd(2.4, 3.6))
					return true
				end
			end
			local cool = ss(0.12, 0.7, t)
			local tall = 1 + 1.3 * (1 - ss(0, 0.45, t))
			local z = size * (0.7 + 0.3 * ss(0, 0.12, t))
			local along = kit.look(p, v.Magnitude > 0.5 and v.Unit or V(0, 1, 0))
			local cf, sz = along:Lerp(CF(p) * rot, ss(0.1, 0.6, t)), V(z, z, z * tall)
			Forms.put(h, cf, sz)
			Forms.paint(h, glow(hot + (1 - hot) * (1 - ss(0.08, 0.2, t)) - 0.3 * cool * hot - 0.06 * t))
			Forms.put(crust, cf, sz * 0.97)
			chill(crust, math.max(hot * 0.86, 1.05 - 2.2 * t), ss(0.08, late, t))
		end)
	end

	-- ГЛЫБА летит по дуге точно туда, где будет лужа
	local function chunk(from, s, size, high, sec)
		local to, look, n = ground(s.a), 0, rng:NextInteger(1, 3)
		local h, crust = hold("ember" .. n, YEL), hold("bomb" .. n, ORG)
		local rot, axis = ANG(rnd(0, 6), rnd(0, 6), 0), rng:NextUnitVector()
		local function arc(q)
			return from:Lerp(to, q) + V(0, 4 * high * q * (1 - q), 0)
		end
		Forms.act(sec, { h, crust }, function(t, q)
			-- взрыв сломал блоки: место, куда падать, могло уйти вниз
			if t > look then
				look = t + 0.08
				to = ground(s.a)
			end
			local pos = arc(q)
			local z = size * (0.6 + 0.4 * ss(0, 0.2, q))
			local cf = CF(pos) * CFrame.fromAxisAngle(axis, t * 6) * rot
			Forms.put(h, cf, V(z * 1.15, z, z))
			Forms.paint(h, glow(1 - 0.36 * q))
			Forms.put(crust, cf, V(z * 1.15, z, z))
			chill(crust, 0.8, ss(0.1, 0.95, q))
		end)
	end

	-- ПЛИТА ПУЗЫРЯ: тяжёлая, крутится, бьётся о землю. Большая втыкается и тлеет, пока живы лужи, потом крошится
	local function stab(p, cf, g, away, till)
		local z = p.size.X
		local life = till - os.clock() + rnd(-0.5, 0.2)
		local h, pud, lid = hold(p.name, COAL, BASALT), hold("pud1", ORG), hold("scabs", COAL, BASALT)
		h.free = true
		local base, turn = bed(cf.Position, g, life), ANG(0, rnd(0, TAU), 0)
		-- стоит торчком, широкой стороной к небу под углом, как вывернутая льдина
		local lean = flatDir(V(cf.Position.X - g.X, 0, cf.Position.Z - g.Z) + away * 0.01)
		local stood = kit.look(Vector3.zero, (p.d.Magnitude > 0 and p.d or V(0, 1, 0)))
		local want = kit.look(Vector3.zero, (away + V(0, rnd(0.5, 1.1), 0)).Unit) * ANG(0, 0, rnd(-0.5, 0.5)) * stood:Inverse()
		local rot0 = cf.Rotation
		Forms.act(life, { h, pud, lid }, function(t)
			base.step()
			local q, bye = out3(math.min(1, t / 0.12)), ss(life - 0.4, life, t)
			local floor = CF(base.p) * base.r
			local heat = 0.76 * (1 - 0.6 * ss(0.1, life * 0.8, t))
			Forms.put(h, floor * CF(V(0, z * (0.22 + 0.06 * Forms.over(math.min(1, t / 0.2)) - 0.4 * bye), 0)) * rot0:Lerp(want, q), p.size * (1 - 0.3 * bye))
			Forms.paint(h, glow(0.3):Lerp(p.stone or COAL, ss(0, 0.5, t)))
			local w = z * 0.4 * q * (1 - 0.6 * bye)
			Forms.put(pud, floor * CF(0, 0.05, 0) * turn, V(w, 0.3 * (1 - bye), w))
			Forms.paint(pud, glow(heat * (1 - bye)))
			Forms.put(lid, floor * CF(0, 0.02, 0) * turn, V(w * 1.08, 0.7 * (1 - bye), w * 1.08))
			if bye > 0.3 and not p.gone then
				p.gone = true
				crumbs(base.p + V(0, z * 0.12, 0), many(3, 2), z * 0.2, 6, 7, z * 0.12, COAL, BASALT, base.p.Y)
			end
		end)
	end
	local function shell(p, v, floor, away, till, hide)
		local cf, axis, w = p.cf, rng:NextUnitVector(), rnd(3, 7)
		local h = hold(p.name, COAL, BASALT)
		h.free = true
		Forms.act(2, { h }, function(t, _, dt)
			v -= V(0, 84 * dt, 0)
			cf = CF(cf.Position + v * dt) * CFrame.fromAxisAngle(axis, w * dt) * cf.Rotation
			Forms.put(h, cf, p.size)
			local high, own = top(cf.Position, floor)
			if v.Y < 0 and cf.Position.Y < high + p.size.X * 0.12 then
				local g = ground(cf.Position + V(0, 3, 0))
				if not own and g and g.Y < floor - 1.5 then
					floor = g.Y
					return
				end
				-- прямо за героем плита торчала бы у него из-за головы
				if till and g and (own or math.abs(g.Y - floor) < 1.5) and not hide(g) then
					stab(p, cf, g, away, till)
					return true
				end
				crumbs(cf.Position + V(0, 0.4, 0), many(3, 1), p.size.X * 0.25, 9, 11, p.size.X * 0.17, COAL, BASALT, floor)
				return true
			end
		end)
	end

	---------------------------------------------------------------------------
	-- УДАР
	function Slag.burst(shapes, c, heroId, focus)
		local s, rig = shapes[1], c and c.rig
		local k = math.clamp(s.r / 5.5, 0.8, 2)
		local feet = me(rig) and ground(me(rig)) or nil
		local to, R, high
		if c and c.seat then
			to, R, high = ground(c.seat), c.wide, c.high
		else
			to, R, high = seat(s.a, feet, k)
		end
		local gun = c and c.gun
		local from = alive(rig) and gun and gun.mouth or to + V(0, 8, 0)
		-- ядро летит быстрее, чем считает сервер: лишнее время уходит пузырю, урон всё равно в s.t
		local fly = math.max(0.06, (s.t - S.SlagSwell) * 0.62)
		local go = (to - from).Magnitude > 0.1 and (to - from).Unit or V(0, -1, 0)
		local away, right = screen(to)
		if focus then
			-- стоп-кадр выстрела не сдвигает взрыв от урона
			Fx.sync(s.t)
			Cine.punch(5)
		end

		-- ВЫСТРЕЛ: белая вспышка в жерле, кольцо поперёк ствола, пар бьёт из казённика назад
		if gun then
			gun.kick, gun.lit = 1, 1
		end
		Light.flare(from, 26 * k, ORG, 0.2, { long = 0.9 })
		Light.ripple(kit.look(from + go * 1.2, go) * ANG(math.pi / 2, 0, 0), 1.6 * k, 7.5 * k, 0.7 * k, YEL, 0.26, { bright = 2 })
		for i = 1, many(4, 2) do
			local d = (go * 1.1 + rng:NextUnitVector()).Unit
			gob(from + d, d * rnd(16, 30) + V(0, 6, 0), rnd(0.8, 1.4) * k, 0.9, feet and feet.Y or to.Y)
		end
		if gun and gun.cf then
			local rear = gun.cf * V(0, 0, 2 * (rig.scale or 1))
			steam(rear, many(7, 3), 1.5 * k, 9)
		end
		dust((feet or to) + V(0, 0.6, 0), many(8, 3), 2.4 * k, 16, kit.stuff(feet or to))
		after(0.03, function()
			feel(from, 0.6, 0.05, focus)
		end)
		shot(from, to, 6 * k * math.min(1, R / (6 * k) + 0.1), fly, feet and feet.Y or to.Y, feet)

		-- ПОПАДАНИЕ: ядро ушло в землю, она встаёт кругом, из середины раздувается пузырь
		local bub
		-- вывернутые блоки вокруг воронки остаются, пока живы лужи
		local seen, rest = {}, nil
		after(fly, function()
			to = ground(to)
			local color, mat = kit.stuff(to)
			crumbs(to + V(0, 1, 0), many(7, 3), R * 0.4, 18, 24, 1.6 * k, color, mat, to.Y)
			dust(to + V(0, 1, 0), many(8, 3), 3 * k, 18, color)
			Light.flare(to + V(0, 1.5, 0), 22 * k, ORG, 0.2, { long = 0.8 })
			local hole = to + V(0, 0.7, 0)
			Light.ripple(CF(hole), R * 0.4, R * 1.9, 0.8 * k, YEL, 0.3, { bright = 1.8 })
			Forms.cracks(to, 5, R * 1.9, s.t - fly + 0.5, COAL, ORG)
			bub = swell(to, R, s.t - fly, high)
			rest = { sec = many(3.8, 2.6), k = 0.26, me = function()
				return me(rig)
			end }
			heave(to, R * 1.7, function(d)
				local m = d.Magnitude
				local near = m < 0.1 and 0 or 1 - 0.8 * ss(-0.1, 0.75, -d.Unit:Dot(away))
				return m > R * 0.55 and m < R * 1.7 and (1.2 - 0.4 * m / R) * near or 0
			end, feet, { high = 3.4 * k, lean = 0.42, life = s.t - fly + 1, speed = 90, rest = rest, away = function(d)
				return d.Unit
			end, max = many(8, 4), seen = seen })
			Fx.addShake(0.45, to)
			Fx.heroSound(heroId, "u1", to)
		end)

		-- ВЗРЫВ ровно в миг урона
		after(s.t, function()
			-- земля вокруг воронки: над самой ямой куски долетают до дна сами
			local floor = to.Y
			local mid = to + V(0, R * 0.45, 0)
			local till = os.clock() + S.PoolStart + S.BurnTick * 9
			for i, p in bub and bub.plates or {} do
				-- мелкие плиты сгорают во вспышке
				if p.cf and i % many(5, 3) < many(3, 1) then
					local d = bub.turn * p.d
					-- те, что летели бы на экран, уходят вбок: не закрывают ни героя, ни картинку
					local side = V(d.X, 0, d.Z)
					side -= away * math.min(0, side:Dot(away)) * 1.8
					if side.Magnitude < 0.5 then
						side = right * (d:Dot(right) > 0 and 0.6 or -0.6)
					end
					shell(p, side * rnd(20, 34) * k ^ 0.5 + V(0, (10 + 22 * math.max(0, d.Y)) * rnd(0.8, 1.2), 0), floor, side.Unit, i % many(3, 2) < many(2, 1) and till or nil, function(p)
						return feet ~= nil and math.abs((p - feet):Dot(right)) < 3.2 * math.max(1, rig.scale)
					end)
				end
			end
			-- лава: тяжёлая корона из кусков, ниже дома, валится наружу
			local a0 = rnd(0, TAU)
			for i = 1, many(6, 3) do
				local d = round(a0 + i / many(6, 3) * TAU + rnd(-0.25, 0.25))
				local soft = d:Dot(away) < -0.3 and 0.45 or 1
				clot(mid + d * R * 0.35, d * rnd(10, 22) * soft * k ^ 0.5 + V(0, rnd(22, 36), 0), rnd(2.8, 4.4) * k * (soft < 1 and 0.6 or 1), floor)
			end
			local sec
			for _, b in shapes do
				if b.burn == 1 then
					sec = b.t - s.t
					-- глыба к ногам героя меньше: она пролетает прямо перед ним
					local near = feet and flat(b.a - feet) < 6 and 0.6 or 1
					chunk(mid, b, 3.6 * k * near * math.clamp(b.r / 3, 0.8, 1.25), rnd(6, 9) * k, sec)
				end
			end
			-- весь свет за взрывом: чёрные плиты на вспышке
			local rear = mid + away * R * 0.8
			Light.flare(rear, 54 * k, ORG, 0.34, { long = 0.9 })
			local halo, core = Light.board("glow", { bright = 1.7, z = -1 }), Light.board("glow", { bright = 2.6 })
			Forms.act(0.75, { halo, core }, function(_, q)
				Light.show(halo, rear, 52 * k * (0.7 + 0.4 * out3(q)), YEL:Lerp(RED, ss(0, 0.6, q)), ss(0.1, 1, q))
				Light.show(core, mid, R * (5.6 - 2.4 * q), WHITE:Lerp(ORG, ss(0.15, 0.6, q)), ss(0.1, 0.7, q))
			end)
			local base = lie(V(to.X, to.Y, to.Z), 0.6)
			Light.ripple(function()
				return CF(base.p + V(0, 0.8, 0))
			end, R * 0.7, R * 3, 1.1 * k, WHITE, 0.42, { bright = 2 })
			heave(to, R * 2.5, function(d)
				local m = d.Magnitude
				local near = m < 0.1 and 0 or 1 - 0.7 * ss(-0.1, 0.75, -d.Unit:Dot(away))
				return m > R * 1.1 and m < R * 2.5 and (1.3 - 0.35 * m / R) * near or 0
			end, feet, { high = 4.4 * k, lean = 0.4, life = 1.2, speed = 170, rest = rest, away = function(d)
				return d.Unit
			end, max = many(11, 4), seen = seen })
			-- дальше по земле бежит низкая волна: ряд блоков приподняло и опустило
			if not LOW then
				heave(to, R * 3.9, function(d)
					local m = d.Magnitude
					return m > R * 2.4 and m < R * 3.9 and 1 or 0
				end, feet, { high = 2.4 * k, lean = 0.24, life = 0.46, speed = 190, quiet = true, away = function(d)
					return d.Unit
				end, max = 12, seen = seen })
			end
			dust(to + V(0, 1, 0), many(12, 4), 3.6 * k, 24, kit.stuff(to))
			after(0.06, function()
				feel(to, 1, 0.08, focus)
				if focus then
					Cine.punch(8)
				end
			end)
			Fx.heroSound(heroId, "h1", to)
		end)

		-- ЛУЖИ
		local group, first = lib.newGroup(rig), nil
		for _, b in shapes do
			if b.burn == 1 then
				local lead = first == nil
				first = first or b
				after(b.t, function()
					if group.on then
						group.till = os.clock() + (b.till - b.t)
						group.list[b.pool] = newPool({ c = b.a, r = b.r * 1.08, life = b.till - b.t, first = lead, near = feet ~= nil and flat(b.a - feet) < 6 })
						spit(ground(b.a), many(3, 1), 13, 0.9 * k, 1.1)
						dust(ground(b.a) + V(0, 0.5, 0), many(3, 1), 1.8 * k, 10, ASH)
						if lead then
							Fx.addShake(0.35, b.a)
							Fx.heroSound(heroId, "p1", b.a)
						end
					end
				end)
			end
		end
		if first then
			local loop
			Forms.act(first.till - first.t + 1, {}, function(t)
				loop = loop or Fx.heroLoop(heroId, "b1", first.a)
				if t >= first.till - first.t or not group.on then
					Fx.fadeLoop(loop, 0.8)
					return true
				end
			end, first.t)
		end
	end

	return Slag
end
