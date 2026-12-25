-- РУДА В ШАХТЕ: у каждой из 25 руд своя модель (shared/Trinkets), она торчит из каждой открытой грани блока.
-- Сервер ставит обычный блок с тегом Ore и атрибутами ore, open (какие стороны открыты, порядок как NEIGHBORS в Mine).
-- Собираем только то, что рядом с камерой, и по нескольку за раз: когда скилл открыл сразу полшахты, игра не дёргается.
local CollectionService = game:GetService("CollectionService")

return function(Fx)
	local kit = Fx.kit
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Trinkets, Worlds, Textures = require(Shared.Trinkets), require(Shared.Worlds), require(Shared.Textures)
	local LOW = kit.QUALITY < 1 -- телефон
	local Ores = {}
	local V3, CF, ANG, PI = Vector3.new, CFrame.new, CFrame.Angles, math.pi
	local BUILD, DROP = LOW and 42 or 72, LOW and 52 or 86 -- ближе собираем, дальше убираем
	local MAX, BATCH = LOW and 14 or 46, LOW and 2 or 6 -- сколько блоков с рудой собрано сразу и сколько строим за один шаг
	local FLY = LOW and 3 or 7 -- сколько находок летит к игроку сразу

	local folder = Instance.new("Folder")
	folder.Name = "Ores"
	folder.Parent = workspace

	-- куда смотрит открытая сторона: +Z модели наружу
	local SIDES = { ANG(0, PI / 2, 0), ANG(0, -PI / 2, 0), ANG(PI / 2, 0, 0), ANG(-PI / 2, 0, 0), CF(), ANG(0, PI, 0) }

	-- номер находки лежит в атрибуте блока shown: искать по самому блоку как по ключу нельзя, запись может потеряться
	local live, count, lastId = {}, 0, 0 -- [номер] = { p, ore, model, faces, cf }
	local function drop(id)
		local o = live[id]
		o.model:Destroy()
		if o.p.Parent then
			o.p:SetAttribute("shown", nil)
		end
		live[id] = nil
		count -= 1
	end

	local function openFace(o, i)
		o.faces[i] = true
		-- у каждого блока находка чуть повёрнута, чтобы две соседние не были близнецами
		local at = o.cf * SIDES[i] * CF(0, 0, 3) * ANG(0, 0, o.turn)
		Trinkets.build(o.model, Trinkets.ore(o.ore.id, o.ore.color, o.rock), at, 0.94, LOW and Trinkets.Phone or nil)
		-- редкая руда поблёскивает
		if o.ore.tier >= 3 and not LOW and not o.shine then
			o.shine = true
			local src = Instance.new("Part")
			src.Anchored, src.CanCollide, src.CanQuery, src.CanTouch, src.Transparency = true, false, false, false, 1
			src.Size, src.CFrame = V3(3.6, 3.6, 0.2), at * CF(0, 0, 1.4)
			src.Parent = o.model
			kit.emitter(src, { texture = Textures.id("star_white"), color = Color3.new(1, 1, 1), color2 = o.ore.color, size = 0.2, size2 = 1.1, life = 0.7, speed = 0.2, rate = 0.5 + (o.ore.tier - 3) * 0.5 })
			if o.ore.tier == 5 then
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness = o.ore.color, 11, 1.4
				l.Parent = src
			end
		end
	end

	local function build(p)
		local ore = Worlds.Ores[p:GetAttribute("ore")]
		local k = p:GetAttribute("k") or 0
		lastId += 1
		local o = { p = p, ore = ore, model = Instance.new("Model"), faces = {}, cf = p.CFrame, rock = p.Color, turn = ((k * 7) % 5 - 2) * 0.13 }
		o.model.Parent = folder
		live[lastId] = o
		p:SetAttribute("shown", lastId)
		count += 1
		-- самую редкую руду мира видно сразу, как только её открыли
		if ore.tier == 5 and not p:GetAttribute("lit") then
			p:SetAttribute("lit", true)
			kit.light(p.CFrame.Position, ore.color, 24, 3, 0.6)
			kit.puff(p.CFrame.Position, 16, { color = Color3.new(1, 1, 1), color2 = ore.color, size = 0.8, life = 0.7, speed = 18 })
		end
		return o
	end

	-- НАХОДКА ЛЕТИТ К ИГРОКУ. to: функция, где он сейчас
	local flying = {}
	function Ores.fly(id, pos, to)
		if #flying >= FLY then
			return
		end
		local ore = Worlds.Ores[id]
		local model = Instance.new("Model")
		local list = Trinkets.ore(id, ore.color)
		local parts = Trinkets.build(model, list, CF(pos), 0.34, LOW and 6 or 14)
		local at = {}
		for i, p in parts do
			at[i] = CF(pos):Inverse() * p.CFrame
		end
		model.Parent = folder
		table.insert(flying, { model = model, parts = parts, at = at, from = pos, to = to, t = 0, color = ore.color, side = (#flying % 3 - 1) * 2.4 })
	end

	local moved, cfs = {}, {}
	local function stepFlying(dt)
		table.clear(moved)
		table.clear(cfs)
		for i = #flying, 1, -1 do
			local f = flying[i]
			f.t += dt / 0.6
			local goal = f.to()
			if f.t >= 1 or not goal then
				if goal then
					kit.puff(goal, 5, { color = Color3.new(1, 1, 1), color2 = f.color, size = 0.45, life = 0.35, speed = 9 })
				end
				f.model:Destroy()
				table.remove(flying, i)
			else
				-- сначала подскок, потом рывок к игроку
				local u = f.t * f.t
				local p = f.from:Lerp(goal, u) + V3(f.side * (1 - u), math.sin(f.t * PI) * 4.5, 0)
				local cf = CF(p) * ANG(f.t * 5, f.t * 9, 0)
				for k, q in f.parts do
					table.insert(moved, q)
					table.insert(cfs, cf * f.at[k])
				end
			end
		end
		if #moved > 0 then
			workspace:BulkMoveTo(moved, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end

	local slow = 0
	function Ores.step(dt, eye)
		stepFlying(dt)
		slow -= dt
		if slow > 0 then
			return
		end
		slow = 0.12
		local far, farAt
		for id, o in live do
			local d = (o.cf.Position - eye).Magnitude
			if not o.p.Parent or d > DROP then
				drop(id)
			elseif not farAt or d > farAt then
				far, farAt = id, d
			end
		end
		local wait = {}
		for _, p in CollectionService:GetTagged("Ore") do
			if p.Parent then
				local d = (p.CFrame.Position - eye).Magnitude
				if d < BUILD then
					local o = live[p:GetAttribute("shown") or 0]
					if not o then
						table.insert(wait, { p, d })
					else
						local open = p:GetAttribute("open") or 0
						for i = 1, 6 do
							if not o.faces[i] and bit32.btest(open, bit32.lshift(1, i - 1)) then
								openFace(o, i)
							end
						end
					end
				end
			end
		end
		table.sort(wait, function(a, b)
			return a[2] < b[2]
		end)
		for i = 1, math.min(BATCH, #wait) do
			local p, d = wait[i][1], wait[i][2]
			if count >= MAX then
				-- мест нет: меняем самую дальнюю находку на ближнюю
				if not far or d > farAt - 12 or not live[far] then
					break
				end
				drop(far)
				far = nil
			end
			local o = build(p)
			local open = p:GetAttribute("open") or 0
			for f = 1, 6 do
				if bit32.btest(open, bit32.lshift(1, f - 1)) then
					openFace(o, f)
				end
			end
		end
	end

	return Ores
end
