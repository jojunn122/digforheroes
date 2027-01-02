-- MOLTEN CRAWL (Brannok): магма-акула. Под ногами раскрывается лужа, он уходит в неё стоя, и из того же места встаёт огромный чёрный плавник с жаром в трещинах.
-- Плавник идёт за настоящим местом игрока: кренится в поворотах, бьёт хвостом, опускается вместе с полом. Игрок стоит: акула кружит вокруг него, а не замирает.
-- Сзади остаётся борозда: плиты выворочены, лава чернеет от краёв к середине. В конце акула заваливается набок и ныряет, земля трескается, и она вылетает вверх с раскрытой пастью.
-- Пасть захлопывается ровно в миг последнего удара. Жар уходит снизу вверх, акула каменеет, её бок отваливается, и из неё выходит он. Остальное рушится за его спиной.
-- Столба лавы вверх тут нет, он у вулкана в R. Модель: Shared/SharkMesh (assets/models/shark), каждый сустав цельный кусок, поэтому разваливается сама акула, а не подмена.
-- Формы из FxSharkMesh: scaleN (корка борозды), flow1 (лава под ней), heapN (плиты по краям), spallN (плита взлома).
return function(Fx, kit, lib)
	local Shark = {}
	local Forms, Light, Cine, Creature = Fx.Forms, Fx.Light, Fx.Cine, Fx.Creature
	local ground, flatDir, alive, hold, ss, out3, drop, lie = lib.ground, lib.flatDir, lib.alive, lib.hold, lib.ss, lib.out3, lib.drop, lib.lie
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, BASALT, SMOOTH = Enum.Material.Neon, Enum.Material.Basalt, Enum.Material.SmoothPlastic
	local hex = Color3.fromHex
	local WHITE, YEL, ORG, RED, WINE, COAL = hex("FFF0B4"), hex("FFC23A"), hex("FF6A14"), hex("D42A08"), hex("5E0F06"), hex("1B1313")
	local FUME, ASH = hex("6A5B54"), hex("3B3230")
	local LOW = kit.QUALITY < 1
	local UP, TAU, HIDE = Vector3.yAxis, math.pi * 2, CF(0, 1e4, 0)
	local rng = Random.new()
	local S = require(game:GetService("ReplicatedStorage").Shared.SkillShapes)
	local KIND = Creature.load("SharkMesh")
	-- плывёт: над землёй видны только спина и плавник. Хвоста нет: он ближе к экрану и выглядел отдельным лезвием. Остальное собираем к прыжку
	local BACK = { dorsal = true, neckL = true, neckR = true, trunkL = true, trunkR = true, rump = true }
	local UNIT = 2.45 -- студов в единице модели, пока плывёт. Плавник тогда выше героя почти втрое
	local LEAP = 3.3 -- и в прыжке: пасть накрывает всю зону последнего удара
	local FIN = 1.3 -- плавник крупнее, чем у модели
	local RISE = 0.48 -- за сколько до последнего удара пробивает землю
	local HUSH = 0.14 -- тишина перед этим
	local JAW = 1.18 -- в прыжке голова крупнее тела
	local HINGE = V(0, -0.25, -1.4) -- где держится пасть
	local list = {}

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
	-- жар: 0 чёрный камень, 0.25 тёмно-красный, 0.5 красный, 0.7 оранжевый, 0.88 жёлтый, 1 жёлто-белый
	local STEPS = { { 0, COAL }, { 0.25, WINE }, { 0.5, RED }, { 0.7, ORG }, { 0.88, YEL }, { 1, WHITE } }
	local function glow(k)
		k = math.clamp(k, 0, 1)
		for i = 2, #STEPS do
			local a, b = STEPS[i - 1], STEPS[i]
			if k <= b[1] then
				return a[2]:Lerp(b[2], (k - a[1]) / (b[1] - a[1]))
			end
		end
		return WHITE
	end
	local function shade(color)
		return color:Lerp(rng:NextNumber() < 0.35 and WHITE or COAL, rnd(0, 0.18))
	end
	local function crumbs(pos, n, r, speed, up, size, color, mat, floor)
		for _ = 1, n do
			local d = round(rnd(0, TAU))
			Forms.fling("cobble" .. rng:NextInteger(1, 3), pos + d * r * rnd(0.6, 1), d * speed * rnd(0.3, 1) + V(0, up * rnd(0.6, 1.2), 0), size * rnd(0.5, 1.5), shade(color), { mat = mat, g = 85, floor = floor, life = rnd(0.55, 0.95) })
		end
	end
	local function dust(pos, n, size, speed, color)
		kit.puff(pos, n, { texture = kit.PUFF, color = color:Lerp(FUME, 0.4), color2 = color:Lerp(ASH, 0.6), size = size, size2 = size * 2.6, tr = 0.5, life = 0.9, speed = speed, up = 4 })
	end
	-- какие клетки сейчас подняты волной: лужа, упавшая туда, легла бы под блок и потом вынырнула
	local lifted = {}
	local function raised(p)
		local C = S.Cell
		for x = -0.4, 0.4, 0.8 do
			for z = -0.4, 0.4, 0.8 do
				local till = lifted[math.floor(p.X / C + x) .. "," .. math.floor(p.Z / C + z)]
				if till and till.till > os.clock() then
					return true
				end
			end
		end
		return false
	end
	-- ЛУЖИЦА от упавшего куска: растеклась, щели темнеют вместе с коркой, потом она оседает. Гаснуть раньше корки жар не может: сквозь щели видно землю, и выходит футбольный мяч
	local function puddle(g, size, hot)
		local pud, lid = hold("pud1", glow(hot)), hold("scabs", COAL, BASALT)
		local life, rot = rnd(1.5, 1.9), ANG(0, rnd(0, TAU), 0)
		local base = lie(g, life)
		Forms.act(life, { pud, lid }, function(t, k)
			local w = size * (0.25 + 0.75 * out3(t / 0.16)) * (1 - 0.35 * ss(0.78, 1, k))
			local thin = 1 - ss(0.7, 1, k)
			Forms.put(pud, CF(base.p + V(0, 0.05, 0)) * rot, V(w, 0.3 * thin, w))
			Forms.paint(pud, glow(hot * (1 - ss(0.25, 0.85, k))))
			Forms.put(lid, CF(base.p + V(0, 0.02, 0)) * rot, V(w * 1.08, 0.62 * thin, w * 1.08))
		end)
	end
	-- поднятый блок под точкой: { top = его верх сейчас (CFrame), gone = опустился или сломан }. На него кусок может лечь и ехать вместе с ним
	local function perch(p)
		local C = S.Cell
		local best, near = nil, C * 0.55
		for x = -1, 1 do
			for z = -1, 1 do
				local own = lifted[math.floor(p.X / C + x) .. "," .. math.floor(p.Z / C + z)]
				local d = own and own.top and math.max(math.abs(own.c.X - p.X), math.abs(own.c.Z - p.Z)) or near
				if d < near then
					best, near = own, d
				end
			end
		end
		return best
	end
	-- КУСОК МАГМЫ: чёрные грани, в щелях жар. Тяжёлый, крутится, упал: лепёшка с чёрной коркой и гаснущей серединой
	local function gob(p, v, size, hot, floor, wake)
		local form0 = rng:NextInteger(1, 3)
		local h, crust = hold("ember" .. form0, glow(hot)), hold("bomb" .. form0, COAL, BASALT)
		local form = V(rnd(1.15, 1.6), rnd(0.8, 1.05), rnd(0.95, 1.25)) * size
		local arc = wake and Light.line("glow", { bright = 2, n = LOW and 5 or 8 }) or nil
		local axis, w, rot = rng:NextUnitVector(), rnd(4, 9), ANG(rnd(0, TAU), rnd(0, TAU), 0)
		Forms.act(1.6, { h, crust, arc }, function(t, _, dt)
			v -= V(0, 78 * dt, 0)
			p += v * dt
			rot = ANG(axis.X * w * dt, axis.Y * w * dt, axis.Z * w * dt) * rot
			if p.Y < floor + size * 0.3 and v.Y < 0 then
				local g = ground(p + V(0, 2, 0)) or V(p.X, floor, p.Z)
				if g.Y < floor - 1.5 then
					floor = g.Y -- блок под ним сломали: летит дальше
				elseif raised(g) then
					crumbs(g + V(0, 2, 0), many(3, 1), size * 0.4, 9, 14, size * 0.5, COAL, BASALT, g.Y)
					return true
				else
					puddle(g, size * 1.25, hot - 0.1)
					return true
				end
			end
			Forms.put(h, CF(p) * rot, form)
			Forms.paint(h, glow(hot - 0.12 * t))
			Forms.put(crust, CF(p) * rot, form)
			if arc then
				-- где кусок был wake секунд назад: дуга точно по его пути
				local back = math.min(t, wake)
				local from = p - v * back - V(0, 39 * back * back, 0)
				Light.put(arc, p, from, size * 1.5, size * 0.4, glow(hot + 0.06 - 0.25 * t), 0.05, 1, p - v * back / 3, from + (v + V(0, 78 * back, 0)) * back / 3)
			end
		end)
	end
	local function spit(pos, n, speed, size, up, floor, side)
		for _ = 1, n do
			local d = side and (side * (rng:NextNumber() < 0.5 and -1 or 1) + round(rnd(0, TAU)) * 0.55) or round(rnd(0, TAU))
			gob(pos + d * 0.5, d * speed * rnd(0.35, 1) + V(0, up * rnd(0.3, 1.2), 0), size * rnd(0.55, 1.5), rnd(0.56, 0.78), floor)
		end
	end
	-- куда смотрит экран: прыжок поворачивается к нему боком, иначе пасть не прочитать
	local function screen(at)
		local cam = workspace.CurrentCamera
		local d = cam and flatDir(at - cam.CFrame.Position) or V(0, 0, -1)
		return d, d:Cross(UP)
	end
	local function basis(pos, look, up)
		local right = look:Cross(up).Unit
		return CFrame.fromMatrix(pos, right, right:Cross(look), -look)
	end

	---------------------------------------------------------------------------
	-- ПУЛ брусков: копии настоящих блоков и свет под ними
	local pool = {}
	local function box(color, mat)
		local q = table.remove(pool) or lib.part(Vector3.one, HIDE, color, 1, nil, mat)
		q.Color, q.Material, q.Transparency = color, mat, 1
		return q
	end
	local function unbox(q)
		q.Transparency, q.CFrame = 1, HIDE
		if #pool < 120 then
			table.insert(pool, q)
		else
			q:Destroy()
		end
	end

	-- ЗЕМЛЯ ВСТАЁТ: настоящие блоки поднимает и заваливает наружу, в щелях под ними жар. Блок на этом экране прячем, вместо него копия.
	-- pick(d) -> сила 0..1 по сдвигу от середины. o: high (на сколько поднять), lean, life, speed (как быстро идёт волна), inward (волна идёт от края к середине), away(d) куда валит, max, seen (кого уже подняли)
	local function heave(g, reach, pick, me, o)
		local C, count = S.Cell, 0
		local n = math.ceil(reach / C)
		local spots = {}
		for x = -n, n do
			for z = -n, n do
				table.insert(spots, V(x * C, 0, z * C))
			end
		end
		-- от ближних к дальним: иначе запас кончается на одной стороне, а вторая стоит
		table.sort(spots, function(a, b)
			return a.Magnitude < b.Magnitude
		end)
		do
			for _, d in spots do
				local h = count < o.max and pick(d) > 0 and kit.cast(g + d + V(0, 7, 0), V(0, -13, 0))
				local b = h and h.Instance
				if not b or not b:IsA("BasePart") or b.Transparency > 0.05 or #b:GetChildren() > 0 or o.seen[b] then
					continue
				end
				if math.abs(b.Size.X - C) > 0.5 or math.abs(b.Size.Z - C) > 0.5 or math.abs(b.Size.Y - C) > 0.5 then
					continue -- цельный пол арены: там хватает плит
				end
				local top = V(b.Position.X, h.Position.Y, b.Position.Z)
				d = V(top.X - g.X, 0, top.Z - g.Z)
				local force = pick(d)
				local over = kit.cast(top + V(0, C + 0.5, 0), V(0, -C, 0))
				local cam = workspace.CurrentCamera
				if force <= 0 or over and over.Position.Y > top.Y + 1 or cam and (cam.CFrame.Position - top).Magnitude < C * 1.8 or me and me.Y > top.Y - 1 and V(me.X - top.X, 0, me.Z - top.Z).Magnitude < C * 0.75 then
					continue
				end
				count += 1
				o.seen[b] = true
				local out = o.away(d)
				local axis = UP:Cross(out)
				local wait = (o.inward and math.max(0, reach - d.Magnitude) or d.Magnitude) / o.speed
				local high, lean, yaw = o.high * force * rnd(0.75, 1.25), o.lean * force * rnd(0.75, 1.25), rnd(-0.08, 0.08)
				local color, mat = b.Color, b.Material
				local q, lit = box(color, mat), box(ORG, NEON)
				local cell = math.floor(top.X / C) .. "," .. math.floor(top.Z / C)
				-- rest = { sec, k, me }: опустился не до конца. Блок ещё sec секунд лежит вывернутым на высоте k, в шве тлеет жар; под героем (me) он садится на место
				local rest = o.rest
				local all, sunk = o.life + (rest and rest.sec or 0), 0
				local own = { till = os.clock() + all + wait, c = top }
				lifted[cell] = own
				function own:give()
					if b.Parent then
						b.LocalTransparencyModifier = 0
					end
					unbox(q)
					unbox(lit)
					own.top, own.gone = nil, true
					if lifted[cell] == own then
						lifted[cell] = nil
					end
				end
				Forms.act(all + wait, { own }, function(t, _, dt)
					local u = t - wait
					if u <= 0 then
						return
					end
					if not b.Parent then
						if not o.quiet and q.Transparency < 1 then
							-- разнесло этим же ударом: от блока летят крупные куски
							crumbs(top + V(0, high, 0), many(2, 1), 1.5, 15, 24, 1.7, color, mat, top.Y - C)
						end
						return true
					end
					local up = Forms.over(math.clamp(u / 0.17, 0, 1)) * (1 - (1 - (rest and rest.k or 0)) * ss(o.life - 0.5, o.life, u))
					if rest then
						local p = u > o.life - 0.3 and rest.me()
						local near = p and p.Y > top.Y - 1 and V(p.X - top.X, 0, p.Z - top.Z).Magnitude < C * 0.75
						sunk = math.clamp(sunk + (near and dt or -dt) * 6, 0, 1)
						up *= (1 - ss(0, 1, sunk)) * (1 - ss(all - 0.6, all, u))
					end
					local at = CF(top + V(0, high * up, 0) + out * high * 0.18 * up) * CFrame.fromAxisAngle(axis, lean * up) * ANG(0, yaw * up, 0)
					own.top = at
					b.LocalTransparencyModifier = 1
					q.Size, q.CFrame, q.Transparency = V(C, C, C), at * CF(0, -C / 2, 0), 0
					local heat = up * (1 - ss(0.25, o.life * 0.75, u))
					if rest then
						heat = math.max(heat, 0.42 * (1 - ss(o.life, all - 0.4, u)) * math.min(1, u))
					end
					-- чуть шире блока: виден ровным кантом по всему шву, а не случайной чёрточкой из-под угла
					lit.Size, lit.CFrame, lit.Color = V(C + 0.44, 0.3, C + 0.44), CF(top + V(0, -0.1, 0)), glow(0.2 + (o.quiet and 0.4 or 0.68) * heat)
					-- пока блок не поднялся, плитка накрыла бы его сверху красным квадратом
					lit.Transparency = heat > 0.03 and high * up > 0.3 and 0 or 1
				end)
			end
		end
	end

	---------------------------------------------------------------------------
	-- БОРОЗДА: звено за звеном. Сначала вся светится, корка нарастает от краёв, свет уходит в щели и гаснет
	local function furrow(at, dir, w, long, soil, mat)
		local life = 2.5
		local base = lie(at, life)
		local rot = CFrame.lookAt(Vector3.zero, dir)
		local flow, crust = hold("flow1", ORG), hold("scale" .. rng:NextInteger(1, 2), COAL, BASALT)
		local heap = hold("heap" .. rng:NextInteger(1, 2), soil:Lerp(COAL, 0.32), mat)
		local tall, turn = rnd(2.2, 3.1), rng:NextNumber() < 0.5 and ANG(0, math.pi, 0) or CF()
		Forms.act(life, { flow, crust, heap }, function(t, k)
			local grow, bye = ss(0, 0.14, t), ss(0.78, 1, k)
			local cool = ss(0.1, 1.5, t)
			local cf = CF(base.p) * rot
			Forms.put(flow, cf * CF(0, 0.06, 0), V(w * (0.35 + 0.65 * grow), 0.3 * (1 - ss(0.95, 1, k)), long))
			Forms.paint(flow, glow(0.84 - 0.68 * cool))
			local shut = 0.55 + 0.45 * ss(0.02, 0.6, t)
			Forms.put(crust, cf * turn * CF(0, 0.05 - 0.4 * (1 - shut), 0), V(w * (0.6 + 0.42 * grow), (0.25 + 0.75 * shut) * (1 - 0.9 * bye), long))
			-- плиты выворачивает волной: выше, чем надо, и осели
			local up = Forms.over(math.min(1, t / 0.26)) * (1 - bye)
			Forms.put(heap, cf * turn * CF(0, -0.3, 0), V(w * (0.9 + 0.12 * grow), math.max(0.05, tall * up), long * 1.05))
		end)
	end

	---------------------------------------------------------------------------
	-- ЛУЖА, в которую он уходит: земля под ним чернеет и плавится, густая лава поднимается валиком вокруг ног и опадает вместе с ним. Его самого видно до конца
	local function mouthpool(v, feet)
		local k = v.k
		local life = v.wind + 1.3
		local base = lie(feet, life)
		local pud, crust, lip, lip2 = hold("pud1", RED), hold("scabs", COAL, BASALT), hold("gush2", ORG), hold("gush1", RED)
		local turn = ANG(0, rnd(0, TAU), 0)
		Forms.act(life, { pud, crust, lip, lip2 }, function(t)
			local open = out3(t / 0.34)
			local bye = ss(v.wind + 0.5, life, t)
			local r = 5.2 * k * open
			local cf = CF(base.p) * turn
			Forms.put(pud, cf * CF(0, 0.03, 0), V(r, 0.3, r))
			Forms.paint(pud, glow(0.74 - 0.62 * bye))
			Forms.put(crust, cf * CF(0, -0.05, 0), V(r * 1.06, (0.35 + 0.7 * bye) * k * (1 - ss(0.85, 1, t / life)), r * 1.06))
			-- валик: вытеснило его телом, осел, и второй раз его поднимает плавник
			local a = math.sin(math.clamp(t / 0.5, 0, 1) * math.pi)
			local b = math.sin(math.clamp((t - v.wind * 0.85) / 0.5, 0, 1) * math.pi)
			Forms.put(lip, cf, V(2.1 * k * (0.8 + 0.3 * open), 0.05 + 1.5 * k * a, 2.1 * k * (0.8 + 0.3 * open)))
			Forms.paint(lip, glow(0.78 - 0.3 * ss(0, 0.6, t)))
			Forms.put(lip2, cf * ANG(0, 1, 0), V(3.3 * k, 0.05 + 3 * k * b, 3.3 * k))
			Forms.paint(lip2, glow(0.72 - 0.4 * ss(v.wind, v.wind + 0.5, t)))
		end)
		Forms.cracks(feet, many(7, 5), 6 * k, 1.8, COAL, ORG)
	end

	---------------------------------------------------------------------------
	-- ТРЕЩИНЫ ПО ВЕРХУ: идут от середины к краю зоны, каждая на своём блоке, внутри разгорается жар
	local function web(at, R, life, away)
		for i = 1, many(11, 5) do
			local a = i / many(11, 5) * TAU + rnd(-0.2, 0.2)
			local far = R * 0.22
			for q = 1, 2 do
				local p = at + round(a) * far
				local long = R * rnd(0.36, 0.48) * (q == 1 and 1 or 0.85)
				a += rnd(-0.4, 0.4)
				local g = ground(V(p.X, at.Y + 8, p.Z))
				-- та, что бежит прямо на экран, торчала бы колом перед героем
				if g and not (away and round(a):Dot(away) < -0.15) then
					local rot = CFrame.lookAt(Vector3.zero, round(a))
					local w = math.min(1.1, R * (q == 1 and 0.12 or 0.07))
					Forms.stay("needle", g + V(0, 0.05, 0), rot, V(w * 1.6, 0.14, long * 1.15), COAL, life, { grow = 0.12, wait = q * 0.04 - 0.04, mat = BASALT })
					Forms.stay("needle", g + V(0, 0.1, 0), rot, V(w * 0.7, 0.2, long), ORG, life * 0.7, { grow = 0.12, wait = q * 0.04 - 0.04, mat = NEON })
				end
				far += long * 0.85
			end
		end
	end

	-- между экраном и героем земля почти не встаёт, иначе закроет его, когда он выходит
	local function near(v, d)
		return d.Magnitude < 0.1 and 0.2 or 1 - 0.8 * ss(-0.1, 0.75, -d.Unit:Dot(v.away))
	end

	-- ЗЕМЛЮ ВЗЛОМАЛО: плиты встают кольцом и валятся наружу, под ними бугор лавы, вокруг шеи толстый всплеск
	local function breach(v, at)
		local k, R = v.k, v.R
		local life = RISE + 2
		local base = lie(at, life)
		local soil, mat = kit.stuff(at)
		local n = many(8, 5)
		local slabs, info, spots = {}, {}, {}
		for i = 1, n do
			local a = (i + rnd(-0.25, 0.25)) / n * TAU
			slabs[i] = hold("spall" .. rng:NextInteger(1, 3), shade(soil:Lerp(COAL, 0.12)), mat)
			local low = 0.4 + 0.6 * near(v, round(a))
			info[i] = { a = a, r = R * rnd(0.62, 0.95), h = R * rnd(0.55, 0.95) * low, w = R * rnd(0.55, 0.8), lean = rnd(0.55, 0.95), wait = rnd(0, 0.07), yaw = rnd(-0.3, 0.3) }
			-- каждая стоит на своём блоке: и на краю траншеи, и на дне
			local p = at + round(a) * info[i].r
			spots[i] = lie(ground(V(p.X, at.Y + 8, p.Z)) or p, life)
		end
		local mound, crust, ring = hold("dome1", YEL), hold("scabs", COAL, BASALT), hold("gush1", YEL)
		local all = { mound, crust, ring, table.unpack(slabs) }
		Forms.act(life, all, function(t)
			local s = t - RISE
			local bye = ss(life - 0.45, life, t)
			for i, h in slabs do
				local q = info[i]
				local up = Forms.over(math.clamp((t - q.wait) / 0.2, 0, 1))
				local kick = s > 0 and 0.16 * math.exp(-s * 9) * math.sin(s * 34) or 0
				local d = round(q.a)
				-- окаменевшая голова валится на дальние плиты и вминает их: иначе они встают перед ней и закрывают, как она крошится
				local under = v.aim and math.clamp(d:Dot(v.aim) * 1.6, 0, 1) or 0
				kick += under * (1.42 - q.lean) * ss(0.62, 0.84, s)
				local cf = basis(spots[i].p - d * q.r * 0.2 * (1 - up) - V(0, q.h * (1 - up) + q.h * 1.3 * bye, 0), -d:Cross(UP), UP) * ANG(0, q.yaw, 0) * ANG(0, 0, -(q.lean * up + kick))
				Forms.put(h, cf, V(q.w, q.h, q.w))
			end
			local open = out3(t / 0.22)
			local cool = ss(0.02, 1.25, s)
			local r = R * 0.74 * open
			Forms.put(mound, CF(base.p), V(r, (R * 0.3 * (1 - 0.72 * ss(0, 0.5, s)) * open + 0.05) * (1 - bye), r))
			Forms.paint(mound, glow(0.7 - 0.6 * cool))
			-- корка смыкается уже после удара
			local shut = 0.55 + 0.45 * ss(0.05, 0.6, s)
			Forms.put(crust, CF(base.p + V(0, R * 0.03, 0)), V(r * (0.7 + 0.42 * shut), (0.05 + R * 0.24 * shut) * (1 - bye) * open, r * (0.7 + 0.42 * shut)))
			-- всплеск вокруг шеи: взлетел и тяжело упал
			local fly = out3(t / 0.24) * (1 - ss(0.26, 0.62, t))
			local wide = R * (0.42 + 0.3 * out3(t / 0.5))
			Forms.put(ring, CF(base.p) * ANG(0, 0.4, 0), V(wide, math.max(0.05, R * 0.72 * fly), wide))
			Forms.paint(ring, glow(0.78 - 0.4 * ss(0.12, 0.55, t)))
		end)
		heave(at, R * 1.3, function(d)
			return d.Magnitude < R * 1.3 and near(v, d) or 0
		end, nil, { high = 3.4 * k, lean = 0.5, life = 1.7, speed = 90, away = function(d)
			return d.Magnitude > 1 and d.Unit or v.aim
		end, max = many(20, 6), seen = v.seen })
		crumbs(at, many(12, 5), R * 0.5, 22, 46, 1.8 * k, soil, mat, at.Y)
		dust(at + V(0, 1, 0), many(14, 5), 3.2 * k, 16, soil)
	end

	---------------------------------------------------------------------------
	function Shark.ready(rig, shapes, wind, dir, heroId, feet, focus)
		for _, v in list do
			if v.rig == rig then
				v.stop = true
			end
		end
		local last = shapes[#shapes]
		local k = math.clamp(rig.scale, 1, 1.5)
		local v = {
			rig = rig, t = 0, wind = wind, E = wind + last.t, R = last.r, k = k, dir = dir, heroId = heroId, focus = focus,
			pos = feet, at = feet, y = feet.Y, vel = Vector3.zero, bank = 0, ring = 0, turn = math.atan2(dir.Z, dir.X) - 1.4, ph = rnd(0, TAU), mark = nil, drip = 0, seen = {}, laid = {}, weave = rnd(0, TAU),
		}
		mouthpool(v, feet)
		table.insert(list, v)
		return v
	end

	local function close(v)
		if v.body then
			Creature.drop(v.body)
			v.body = nil
		end
		v.rig.sunk = nil
		Fx.fadeLoop(v.sound or {}, 0.4)
	end
	-- жар каждого куска. fn(сустав, покрытие) -> 0..1. Холодный кусок уже не светится сам
	local function tint(body, fn)
		for i, p in body.parts do
			local b = body.defs[i]
			if b.finish ~= "matte" then
				local h = fn(b.joint, b.finish)
				p.Color, p.Material = glow(h), h > 0.06 and NEON or SMOOTH
			end
		end
	end

	-- насколько круто вниз смотрит камера: 0 обычный вид, 1 узкая яма
	local function steepness()
		local cam = workspace.CurrentCamera
		return cam and ss(0.55, 0.9, -cam.CFrame.LookVector.Y) or 0
	end

	-- ПЛЫВЁТ
	local function cruise(v, dt, feet)
		local t, k, rig = v.t, v.k, v.rig
		-- в узкой яме плавник в полный рост загородил бы весь экран
		v.steep = v.steep and v.steep + (steepness() - v.steep) * (1 - math.exp(-dt * 5)) or steepness()
		local K = UNIT * k * (1 - 0.22 * v.steep)
		local old = v.pos
		v.pos = v.pos:Lerp(V(feet.X, 0, feet.Z), 1 - math.exp(-dt * 15))
		if dt > 0 then
			v.vel = v.vel:Lerp((v.pos - V(old.X, 0, old.Z)) / dt, 1 - math.exp(-dt * 9))
		end
		local sp = V(v.vel.X, 0, v.vel.Z).Magnitude
		local free = ss(v.wind + 0.3, v.wind + 0.7, t)
		v.ring += ((1 - ss(3, 10, sp)) * free - v.ring) * math.min(1, dt * 3.2)
		v.turn += dt * 2.5 * v.ring
		local at = v.pos + round(v.turn) * 3.3 * k * v.ring
		local go = at - V(v.at.X, 0, v.at.Z)
		v.at = at
		local want = dt > 0 and go.Magnitude / dt > 1.5 and go.Unit or v.dir
		local before = v.dir
		v.dir = flatDir(v.dir:Lerp(want, math.min(1, dt * 6.5)) + before:Cross(UP) * 0.001)
		local swing = dt > 0 and math.atan2(before:Cross(v.dir).Y, before:Dot(v.dir)) / dt or 0
		v.bank += (math.clamp(swing * 0.1, -0.24, 0.24) - v.bank) * math.min(1, dt * 5)
		local fast = math.min(1, math.max(sp, 8 * v.ring) / 18)
		v.ph += dt * (6 + 6 * fast)
		-- пол под плавником. Блоки сломали: опускается вместе с ними
		local g = ground(V(at.X, feet.Y + 1, at.Z))
		local y = g and math.clamp(g.Y, feet.Y - 9, feet.Y + 2) or feet.Y
		v.y += (y - v.y) * (1 - math.exp(-dt * 12))
		-- в траншее спина идёт выше дна: плавник всегда торчит над краем
		local edge = v.y
		for x = -1, 1, 2 do
			local p = v.dir:Cross(UP) * x * S.Cell * 1.3
			local e = ground(V(at.X + p.X, feet.Y + S.Cell * 1.5, at.Z + p.Z))
			edge = math.max(edge, e and e.Y or edge)
		end
		v.lift = (v.lift or 0) + (math.min(S.Cell, edge - v.y) * 0.55 - (v.lift or 0)) * (1 - math.exp(-dt * 7))
		local ride = v.y + v.lift

		local up = Forms.over(math.clamp((t - v.wind * 0.9) / 0.42, 0, 1))
		local dive = math.clamp((t - (v.E - RISE - HUSH - 0.34)) / 0.34, 0, 1)
		local down = dive * dive
		local wave = math.sin(v.ph)
		-- режет слаломом: со спины плавник то одним боком, то другим, а не ребром
		-- в нырке поворот замирает: плавник тонет прямо там, где резал, и край траншеи не делит акулу на две
		v.weave += dt * 5.6 * (1 - dive) ^ 2
		local sway = free * (1 - v.ring)
		local side = math.sin(v.weave) * 2.3 * k * sway
		-- ребром к экрану он узкий, как рог: в этот миг он сильнее накренён. Ускорять поворот нельзя: плавник перекидывает рывком
		local yaw = math.cos(v.weave)
		local calm = 1 - dive
		local B = CFrame.lookAt(V(at.X, ride - K * (1.25 + 5.6 * (1 - up) + 6.2 * down), at.Z), V(at.X, ride - K * (1.25 + 5.6 * (1 - up) + 6.2 * down), at.Z) + v.dir)
			* CF(side, 0, 0) * ANG(-0.3 * dive + 0.03 * math.sin(v.ph * 0.5), -0.85 * yaw * sway + 0.06 * math.cos(v.ph), v.bank + 0.05 * wave + 0.27 * math.sin(v.weave) * sway)
		local home = KIND.home
		local J = {}
		for n in BACK do
			J[n] = B * CF(home[n] * K)
		end
		-- спина изгибается с опозданием: волна идёт от плавника назад
		local r = B * CF(0, 0, 3 * K) * ANG(0, (0.16 * math.sin(v.ph - 1) - v.bank * 0.4 + 0.3 * math.cos(v.weave - 0.5) * sway) * calm, 0)
		-- плавник выскакивает с перелётом, а круп за ним не торчит: выходит позже
		J.rump = r * CF((home.rump - V(0, 0, 3)) * K) - V(0, K * 2.4 * (1 - ss(v.wind * 0.9 + 0.3, v.wind * 0.9 + 0.8, t)), 0)
		-- плавник растёт от спины, а не от своей середины
		local fin = K * FIN * (1 - 0.22 * v.steep)
		J.dorsal = B * CF(0, 1.2 * K, 0) * ANG(0, 0, 0.06 * math.sin(v.ph - 0.4)) * CF((home.dorsal - V(0, 1.2, 0)) * fin)
		Creature.pose(v.body, J, function(b)
			local z = b.joint == "dorsal" and fin or K
			return V(z, z, z)
		end, 0)
		tint(v.body, function(joint)
			local pulse = 0.09 * math.sin(v.ph * 1.6 - home[joint].Z * 0.9)
			return (joint == "dorsal" and 0.72 or 0.64) + pulse + 0.14 * (1 - ss(v.wind, v.wind + 0.7, t)) + 0.2 * down
		end)

		-- борозда ложится от лопаток, пыль и камни летят из-под носа
		local gone = V(at.X, v.y, at.Z) - v.dir * 1.2 * K
		local long = LOW and 5.6 or 4.2
		if t > v.wind + 0.1 and dive < 0.5 and (not v.mark or (V(v.mark.X, 0, v.mark.Z) - V(gone.X, 0, gone.Z)).Magnitude > long * 0.82) then
			local d = v.mark and flatDir(gone - v.mark) or v.dir
			v.mark = gone
			table.insert(v.laid, gone)
			local floor = ground(gone) or gone
			local soil, mat = kit.stuff(floor)
			furrow(floor, d, 3.1 * k, long, soil, mat)
			local nose = V(at.X, v.y, at.Z) + v.dir * 2.2 * K
			local cross = d:Cross(UP)
			heave(gone + v.dir * 2 * K, 9, function(o)
				local x, z = math.abs(o:Dot(cross)), math.abs(o:Dot(d))
				return z < 4.5 and x > 3 and x < 8.6 and 1 - 0.09 * (x - 3) or 0
			end, nil, { high = 1.3 * k, lean = 0.26, life = 0.95, speed = 60, away = function(o)
				return cross * (o:Dot(cross) > 0 and 1 or -1)
			end, max = many(4, 2), seen = v.seen, quiet = true })
			crumbs(nose, many(4, 1), 1.6 * k, 13, 24, 0.75 * k, soil, mat, v.y)
			if not LOW or rng:NextNumber() < 0.5 then
				dust(nose, many(3, 1), 1.7 * k, 7, soil)
			end
			spit(gone, many(2, 1), 9, 0.95 * k, 16, v.y)
			-- над бороздой тянется чёрный дым
			kit.puff(floor + V(0, 1.2, 0), many(2, 1), { texture = kit.PUFF, color = hex("2A1F1D"), color2 = hex("4A3F3B"), size = 2.2 * k, size2 = 5.5 * k, tr = 0.45, life = 1.5, speed = 2, up = 7 })
			if v.focus then
				Fx.addShake(0.12, gone)
			end
		end
	end

	-- ПРЫЖОК И ВСЁ ПОСЛЕ НЕГО
	local ORDER = { rump = 0, trunkL = 0.1, trunkR = 0.1, pecL = 0.3, pecR = 0.3, neckL = 0.35, neckR = 0.35, dorsal = 0.3, maw = 0.6, jowl = 0.6, brow = 0.65, chin = 0.85, snout = 0.9, tail = 0 }
	-- ближний бок отваливается первым и открывает героя. Куда: x вдоль экрана (спина акулы вправо), z от зрителя, y вверх
	local SHELL = { neckL = { 0.23, V(-15, 7, -4) }, pecL = { 0.2, V(-10, 3, -8) }, trunkL = { 0.25, V(14, 5, -4) } }
	-- остальное валится целиком, как срубленная башня, и бьётся о землю: чем дальше от хвоста, тем позже касается
	local WRECK = { trunkR = 0, rump = 0, neckR = 0, dorsal = 0.02, pecR = 0.02, jowl = 0.03, maw = 0, brow = 0.04, chin = 0.06, snout = 0.07, tail = 0 }
	local function leap(v, dt, feet)
		local t, k = v.t, v.k
		-- в узкой яме полная акула выпрыгнула бы за верх экрана: она меньше и ложится от зрителя
		v.steep = v.steep or steepness()
		local K = LEAP * math.clamp(k * v.R / 8, 0.8, 1.25) * (1 - 0.56 * v.steep)
		local b, s = t - (v.E - RISE), t - v.E
		if not v.jump then
			-- вылетает там, где игрок сейчас, и до самого укуса идёт за ним
			v.jump = true
			Creature.drop(v.body)
			v.body = Creature.new(KIND)
			v.pos = V(feet.X, 0, feet.Z)
			v.away, v.right = screen(feet)
			-- наклон: по ходу, но всегда от экрана
			v.aim = flatDir(v.dir * 0.5 + v.away * 0.9)
			breach(v, V(feet.X, feet.Y, feet.Z))
			Fx.heroSound(v.heroId, "j2", feet)
			Fx.fadeLoop(v.sound or {}, 0.5)
			if v.focus then
				Cine.hold(12, RISE + 0.5)
				Cine.punch(3)
			end
			Fx.addShake(0.7, feet)
		end
		if s < 0 then
			v.pos = v.pos:Lerp(V(feet.X, 0, feet.Z), 1 - math.exp(-dt * 18))
		end
		v.y += (feet.Y - v.y) * (1 - math.exp(-dt * 14))
		-- место: ось чуть дальше от экрана, чем герой, он стоит в ближней половине
		local rise = 1 - (1 - math.clamp(b / RISE, 0, 1)) ^ 2.1
		local sag = s > 0 and 0.35 * ss(0, 0.12, s) or 0
		local shiver = s > 0 and s < 0.2 and 0.02 * math.sin(s * 190) * (1 - s / 0.2) or 0
		-- тяжёлая: сначала еле двигается, потом рушится
		v.fall = v.fall or 0
		if s > 0.2 and not v.down then
			v.speed = (v.speed or 0) + (1.2 + 9.5 * math.sin(math.min(1.5, 0.4 + v.fall))) * dt
			v.fall += v.speed * dt
			if v.fall >= 1.02 then
				v.fall, v.down = 1.02, s
			end
		end
		-- летит раскрытой пастью на зрителя, в укусе дёргает головой обратно, потом валится от него
		local yank = ss(-0.1, 0.05, s)
		local tilt = -0.1 - 0.34 * ss(0, 0.3, b) * (1 - yank) + (0.24 + 0.16 * v.steep) * yank + v.fall
		local look = (UP * math.cos(tilt) + v.aim * math.sin(tilt)).Unit
		local base = V(v.pos.X, v.y, v.pos.Z) + v.away * 2.2 * k - look * (6.3 - 7.6 * rise + sag) * K
		local spin = 0.9 * (1 - ss(0, 0.8, b / RISE)) -- вылетает, закручиваясь
		local B = basis(base, look, v.right) * ANG(0, 0, spin + shiver - 0.3)
		-- пасть: раскрылась на лету, захлопнулась за четыре кадра
		local shut = math.clamp((t - (v.E - 0.07)) / 0.07, 0, 1) ^ 2
		local open = ss(0.03, 0.27, b) * (1 - shut) + (s > 0 and 0.05 * math.exp(-s * 14) * math.abs(math.sin(s * 40)) or 0)
		local home = KIND.home
		local J, size = {}, {}
		local hinge = B * CF(HINGE * K)
		local top, low = hinge * ANG(0.62 * open, 0, 0), hinge * ANG(-0.74 * open, 0, 0)
		for n, h in home do
			local cf
			if n == "snout" or n == "brow" then
				size[n] = K * JAW
				cf = top * CF((h - HINGE) * K * JAW)
			elseif n == "chin" or n == "jowl" then
				size[n] = K * JAW
				cf = low * CF((h - HINGE) * K * JAW)
			elseif n == "pecL" or n == "pecR" then
				-- грудные плавники прижаты, пока летит, и расходятся в верхней точке
				local x = n == "pecL" and -1 or 1
				cf = B * CF((h - V(x * 0.3, 0, 0)) * K) * ANG(0, x * (0.7 * (1 - rise) - 0.25 * open), x * 0.2 * open)
			else
				cf = B * CF(h * K)
			end
			J[n], size[n] = cf, size[n] or K
		end
		-- разваливается: каждый кусок сам падает, крошится о землю и уходит в неё
		if s > 0 then
			v.rub = v.rub or {}
			for n, f in SHELL do
				if s >= f[1] and not v.rub[n] then
					local dir = (v.right * f[2].X + v.away * f[2].Z) * 1.25 * K / LEAP
					v.rub[n] = { cf = J[n], v = dir + V(0, f[2].Y * 1.5, 0), w = V(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)) * 1.6 + UP:Cross(dir) * 0.16, t = 0 }
				end
			end
			if v.down then
				for n, late in WRECK do
					if s >= v.down + late and not v.rub[n] then
						v.rub[n] = { cf = J[n], v = v.aim * rnd(2, 9) + v.right * rnd(-7, 7) + V(0, rnd(4, 11), 0), w = V(rnd(-1, 1), rnd(-1, 1), rnd(-1, 1)) * 3, t = 0 }
					end
				end
				if not v.crash then
					-- башня легла: удар по земле вдоль всего тела
					v.crash = true
					Fx.heroSound(v.heroId, "c2", v.bite or feet)
					for i = 1, many(6, 3) do
						local p = J.trunkR.Position:Lerp(J.snout.Position, i / many(6, 3))
						local g = ground(p + V(0, 3, 0)) or p
						dust(g, many(3, 1), 3 * k, 13, ASH)
						crumbs(g + V(0, 0.6, 0), many(2, 1), 2.6 * k, 14, 22, 2.2 * k, COAL, BASALT, g.Y)
					end
					Fx.addShake(0.8, v.bite or feet)
					if v.focus then
						Cine.punch(-2.5)
					end
				end
			end
			for n, q in v.rub do
				q.t += dt
				if not q.hit then
					q.v -= V(0, 72 * dt, 0)
					q.cf = CF(q.cf.Position + q.v * dt) * ANG(q.w.X * dt, q.w.Y * dt, q.w.Z * dt) * q.cf.Rotation
					local floor = ground(q.cf.Position + V(0, 2, 0))
					if q.cf.Position.Y < (floor and floor.Y or v.y) + 0.45 * K then
						q.hit = q.t
						local at = V(q.cf.Position.X, floor and floor.Y or v.y, q.cf.Position.Z)
						if SHELL[n] or n == "brow" or n == "dorsal" then
							crumbs(at + V(0, 0.6, 0), many(3, 1), 1.4 * k, 11, 15, 1.6 * k, COAL, BASALT, at.Y)
							dust(at, many(2, 1), 1.9 * k, 6, ASH)
							if v.focus then
								Fx.addShake(0.16, at)
							end
						end
					end
				end
				local gone = q.hit and ss(q.hit + 0.3, q.hit + 1, q.t) or 0
				J[n], size[n] = q.cf - V(0, gone * 0.8 * K, 0), size[n] * math.max(0.02, 1 - gone)
			end
		end
		local mawOut = ss(0.3, 0.45, s)
		size.maw = K * (0.95 + 0.25 * open) * math.max(0.02, 1 - mawOut)
		size.torso = K
		Creature.pose(v.body, J, function(q)
			local z = size[q.joint] or K
			return V(z, z, z)
		end, 0)
		tint(v.body, function(joint, finish)
			-- каменеет снизу вверх. Дальняя половина внутри тлеет дольше: на её фоне выходит герой
			local cold = ss(0.03 + 0.14 * ORDER[joint], 0.14 + 0.2 * ORDER[joint], s)
			local ember = (joint == "neckR" or joint == "trunkR") and 0.3 * (1 - ss(0.55, 0.95, s)) or 0
			local hot = finish == "eye" and 0.98 or finish == "edge" and 0.4 or joint == "maw" and 0.9 or 0.7
			return math.max(ember, hot * (1 - cold))
		end)
		v.bite = (top * V(0, 0, -2.6 * K) + low * V(0, 0, -2.6 * K)) / 2
		v.look = look

		if s >= -0.08 and not v.wave then
			-- земля подпрыгивает второй волной. Начинает вместе с зубами: на стоп-кадре она уже стоит
			v.wave = true
			heave(V(v.pos.X, v.y, v.pos.Z), v.R * 2.6, function(d)
				local m = d.Magnitude
				return m > v.R * 0.8 and m < v.R * 2.6 and (1.2 - 0.32 * m / v.R) * near(v, d) or 0
			end, nil, { high = 3.6 * k, lean = 0.42, life = 1.6, speed = 330, away = function(d)
				return d.Unit
			end, max = many(30, 8), seen = v.seen })
		end
		if s >= 0 and not v.shut then
			v.shut = true
			local at = v.bite
			local g = V(v.pos.X, v.y, v.pos.Z)
			local eye = workspace.CurrentCamera
			local front = eye and at + (eye.CFrame.Position - at).Unit * 6 * k or at
			-- лаву выдавило сквозь зубы в обе стороны
			spit(at - v.look * 2 * k, many(8, 4), 40, 2.3 * k, 26, g.Y, v.right)
			spit(at, many(7, 2), 24, 1.2 * k, 40, g.Y, v.right)
			-- весь свет бьёт из-за головы: морда чёрным силуэтом на вспышке
			-- в узкой яме за головой сразу дно: свет ближе к ней, иначе он уйдёт в землю
			local rear = eye and at - (eye.CFrame.Position - at).Unit * (7 - 5 * v.steep) * k or at
			Forms.glint(front, 8 * k, WHITE, 0.09)
			Light.flare(rear, 42 * k, ORG, 0.34, { long = 0.8 })
			local halo = Light.board("glow", { bright = 1.6, z = -1 })
			Forms.act(0.46, { halo }, function(_, q)
				local z = 50 * k * (0.75 + 0.35 * out3(q))
				Light.show(halo, rear, z, YEL:Lerp(RED, ss(0, 0.6, q)), ss(0.1, 1, q))
			end)
			local face = CFrame.fromMatrix(rear, -v.right, -v.away, v.look)
			Light.ripple(face, 6 * k, 24 * k, 0.7 * k, WHITE, 0.32, { n = 8, bright = 2 })
			local soil, mat = kit.stuff(g)
			for i = 1, many(10, 5) do
				local a = i / many(10, 5) * TAU
				dust(g + round(a) * v.R * 0.8 + V(0, 0.6, 0), 1, 3 * k, 14, soil)
			end
			crumbs(g, many(9, 4), v.R * 0.7, 26, 26, 2 * k, soil, mat, g.Y)
			Fx.addShake(1.5, g)
			if v.focus then
				Cine.punch(-7)
				Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.1)
			end
			Fx.heroSound(v.heroId, "h2", at)
		end
	end

	function Shark.step(dt)
		for i = #list, 1, -1 do
			local v = list[i]
			local rig = v.rig
			if v.stop or not alive(rig) or not rig.feetNow or v.t > v.E + 2.2 then
				close(v)
				table.remove(list, i)
				continue
			end
			local feet = rig.feetNow.Position + V(0, rig.sunk or 0, 0)
			v.t += dt
			local t = v.t
			if not v.body then
				v.body = Creature.new(KIND, BACK)
			end
			if t < v.E - RISE then
				cruise(v, dt, feet)
			else
				leap(v, dt, feet)
			end
			-- герой: уходит в лаву стоя, всё быстрее. Возвращается уже внутри окаменевшей акулы
			local deep = 6.4 * rig.scale
			local q = math.clamp((t - v.wind * 0.35) / (v.wind * 0.65 + 0.26), 0, 1)
			rig.sunk = t < v.E + 0.1 and deep * q ^ 1.7 or nil
			-- с плеч и рук капает, пока он тает
			v.drip -= dt
			if q < 0.8 and v.drip <= 0 then
				v.drip = LOW and 0.07 or 0.025
				local bone = rig.frames[({ "head", "armL", "armR", "torso" })[rng:NextInteger(1, 4)]] or rig.frames.torso
				local p = bone * V(rnd(-0.6, 0.6), rnd(-0.8, 0.4), rnd(-0.6, 0.6))
				if p.Y > feet.Y + 0.5 then
					drop(p, V(rnd(-1.5, 1.5), 0.5, rnd(-1.5, 1.5)), rnd(0.4, 0.85) * v.k, { hot = 0.42, floor = feet.Y, g = 30 })
				end
			end
			-- небо: весь скилл темнее (на солнце жар в щелях бледный), к прыжку почти ночь, потом рассвет. Одна плавная кривая, без ступенек
			if v.focus then
				local k = (0.58 * ss(0, 0.25, t) + 0.18 * ss(v.E - RISE - HUSH - 0.34, v.E - RISE, t)) * (1 - ss(v.E + 0.12, v.E + 1.5, t))
				Cine.night(k, 0.1, hex("1C0705"))
			end
			-- ушла вглубь: ряды блоков по кругу вздрагивают от края к середине, туда, где она выйдет
			if t > v.E - RISE - HUSH - 0.3 and not v.near then
				v.near = true
				local g = V(feet.X, feet.Y, feet.Z)
				heave(g, v.R * 2, function(d)
					-- вдоль борозды не трогаем: там лежат лава и лужи, поднятый блок спрятал бы их
					for _, m in v.laid do
						if V(g.X + d.X - m.X, 0, g.Z + d.Z - m.Z).Magnitude < 10 then
							return 0
						end
					end
					return d.Magnitude < v.R * 2 and 1 or 0
				end, nil, { high = 1.1 * v.k, lean = 0.1, life = 0.34, speed = v.R * 2 / 0.1, inward = true, quiet = true, away = function(d)
					return d.Magnitude > 1 and -d.Unit or v.dir
				end, max = many(26, 6), seen = {} })
			end
			-- перед прыжком: тишина, земля трескается и светится там, где он выйдет
			if t > v.E - RISE - HUSH and not v.hush then
				v.hush = true
				local g = V(feet.X, feet.Y, feet.Z) + V(v.vel.X, 0, v.vel.Z) * HUSH * 0.6
				web(g, v.R * 1.25, 2, (screen(g)))
				local boil, skin = hold("dome1", RED), hold("scabs", COAL, BASALT)
				local base = lie(ground(g) or g, 0.4)
				Forms.act(HUSH + 0.12, { boil, skin }, function(_, q)
					local rr = v.R * (0.35 + 0.35 * out3(q))
					Forms.put(boil, CF(base.p), V(rr, v.R * 0.42 * q * q + 0.1, rr))
					Forms.paint(boil, glow(0.45 + 0.45 * q))
					Forms.put(skin, CF(base.p + V(0, v.R * 0.16 * q * q, 0)), V(rr * 1.05, v.R * 0.3 * q + 0.1, rr * 1.05))
				end)
				Fx.addShake(0.35, g)
				Fx.heroSound(v.heroId, "q2", g)
			end
		end
	end
	function Shark.count()
		return #list
	end
	-- общее с вулканом (Volcano.luau): кусок магмы, вздыбленные блоки, жар, крошка и пыль
	Shark.kit = { steepness = steepness, raised = raised, perch = perch, puddle = puddle, gob = gob, heave = heave, glow = glow, crumbs = crumbs, dust = dust }
	return Shark
end
