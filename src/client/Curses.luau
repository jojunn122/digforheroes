-- ПОРЧА СОЛДАТ НА СВОЁМ ГЕРОЕ (числа и названия: Foes.Curse, вешает server/Dungeon). У каждой свой вид: игрок сразу понимает, что с ним и от кого.
-- stun: звёзды кружат над головой. poison: лиловые пузыри и круг под ногами. soot: сажа на экране. chain: ядро на цепи тащится следом.
-- disarm: над головой висит замок. Значки с таймером и замки на кнопках рисует Ui.curse, края экрана подкрашиваются здесь.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local TweenService = game:GetService("TweenService")
local List = require(Shared.Foes).Curse

return function(Fx, part)
	local kit, Light, Forms = Fx.kit, Fx.Light, Fx.Forms
	local LOW = kit.QUALITY < 1
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
	local SMOOTH, METAL = Enum.Material.SmoothPlastic, Enum.Material.Metal
	local rng = Random.new()
	local Curses = {}
	local till = {} -- порча -> когда кончится
	local COLOR = { stun = hex("FFC83D"), poison = hex("9A4DE0"), soot = hex("3A3440"), chain = hex("8FA0B8"), disarm = hex("6FA8FF") }
	Curses.COLOR = COLOR

	-- обычная деталь, которая сама уйдёт вместе с действием
	local function bit(shape, color, mat, tr)
		local h = { p = part(V(0.05, 0.05, 0.05), CF(0, 1e4, 0), color, tr or 0, shape, mat or SMOOTH) }
		function h.give()
			h.p:Destroy()
		end
		function h.at(size, cf)
			h.p.Size, h.p.CFrame = size, cf
		end
		return h
	end
	local function ball(color, tr)
		return bit(Enum.PartType.Ball, color, SMOOTH, tr)
	end
	local function ring(at, r0, r1, w, color, life)
		Light.ripple(CF(at), r0, r1 * 1.03, w * 1.4, color:Lerp(BLACK, 0.6), life, { bright = 1, le = 0, fade = 0.35 })
		Light.ripple(CF(at), r0, r1, w, color, life, { bright = 1.1, le = 0, z = 0.3 })
	end
	-- крутится, пока порча на герое. Её продлили: живёт дальше, вторую такую же не рисуем
	local function hold(kind, list, fn)
		Forms.act(60, list, function(t, _, dt)
			local left = till[kind] - os.clock()
			local root = left > 0 and Curses.root and Curses.root()
			if not root then
				till[kind] = 0
				return true
			end
			-- k: выросла в начале, сжалась в конце
			return fn(root.Position, t, math.min(1, t / 0.18, left / 0.2), dt, left)
		end)
	end

	local DO = {}
	function DO.stun(at)
		Light.flare(at + V(0, 2.4, 0), 8, COLOR.stun, 0.24)
		ring(at + V(0, -2.7, 0), 1, 6.5, 1.3, COLOR.stun, 0.36)
		kit.puff(at + V(0, 2.2, 0), LOW and 6 or 14, { color = hex("FFF0B0"), color2 = COLOR.stun, size = 0.8, life = 0.45, speed = 20 })
		Fx.addShake(1)
		local n = LOW and 3 or 5
		local list = { Light.hoop("solid", { bright = 1, le = 0.1, n = LOW and 5 or 9 }), Light.hoop("solid", { bright = 1, le = 0, n = LOW and 5 or 9 }) }
		for i = 1, n do
			list[#list + 1] = Light.board("star", { bright = 1.2, le = 0.25, z = 0.8 })
			list[#list + 1] = ball(hex("FFD75A"))
		end
		hold("stun", list, function(p, t, k)
			-- круг над головой качается, звёзды бегут по нему, вторая орбита навстречу
			local tilt = CF(p + V(0, 2.75, 0)) * ANG(0.2 * math.sin(t * 4), 0, 0.2 * math.cos(t * 4))
			Light.putHoop(list[1], tilt, 1.8 * k, 0.16, COLOR.stun, 0.15)
			Light.putHoop(list[2], tilt * CF(0, 0.55, 0) * ANG(0.3, 0, -0.25), 1.15 * k, 0.1, hex("C98A12"), 0.3)
			for i = 1, n do
				local a = i / n * 6.283 + t * 5.5
				local q = tilt * CF(math.cos(a) * 1.8 * k, 0.12 + 0.18 * math.sin(t * 9 + i * 2), math.sin(a) * 1.8 * k)
				Light.show(list[1 + i * 2], q.Position, (1.6 + 0.3 * math.sin(t * 12 + i)) * k, COLOR.stun, 0.05, t * 3 + i)
				list[2 + i * 2].at(V(1, 1, 1) * 0.46 * math.max(0.05, k), q)
			end
		end)
	end
	function DO.poison(at)
		ring(at + V(0, -2.7, 0), 0.8, 5, 1.2, COLOR.poison, 0.4)
		kit.puff(at, LOW and 6 or 14, { color = hex("D9A6FF"), color2 = hex("5A2A8C"), size = 1, life = 0.7, speed = 9, up = 8 })
		local foot, edge = Light.hoop("solid", { bright = 1, le = 0, n = LOW and 5 or 9 }), Light.hoop("solid", { bright = 1, le = 0.1, n = LOW and 5 or 9 })
		local out = 0
		hold("poison", { foot, edge }, function(p, t, k, dt)
			local r = (1.9 + 0.2 * math.sin(t * 6)) * k
			Light.putHoop(foot, CF(p - V(0, 2.75, 0)), r, 0.9, hex("3A1760"), 0.3)
			Light.putHoop(edge, CF(p - V(0, 2.7, 0)), r + 0.45, 0.16, hex("C77BFF"), 0.15)
			out -= dt
			if out <= 0 then
				out = LOW and 0.26 or 0.12
				-- пузырь всплывает вдоль тела и лопается над головой
				local a, d, size = rng:NextNumber(0, 6.28), rng:NextNumber(0.7, 1.6), rng:NextNumber(0.35, 0.85)
				local h, from = ball(hex(rng:NextNumber() < 0.5 and "B45CF5" or "7A2AC8"), 0.12), p
				Forms.act(0.75, { h }, function(_, u)
					local z = size * Forms.over(math.min(1, u * 3)) * (u > 0.9 and 0.05 or 1)
					h.at(V(z, z, z), CF(from + V(math.cos(a + u * 2) * d, -2.4 + 6 * u, math.sin(a + u * 2) * d)))
				end)
			end
		end)
	end
	function DO.soot(at)
		for i = 1, LOW and 4 or 9 do
			local a = i / 9 * 6.28
			local d = V(math.cos(a), 0.3, math.sin(a))
			Forms.puff(at + V(0, 2, 0) + d * 1.2, d * rng:NextNumber(3, 7), rng:NextNumber(1.4, 2.4), hex(i % 2 == 0 and "2A262E" or "48424C"), { life = rng:NextNumber(0.6, 1), up = 3 })
		end
		local out = 0
		hold("soot", {}, function(p, _, _, dt)
			out -= dt
			if out <= 0 then
				out = LOW and 0.4 or 0.2
				Forms.puff(p + V(rng:NextNumber(-0.8, 0.8), 2.6, rng:NextNumber(-0.8, 0.8)), V(0, 3, 0), rng:NextNumber(0.7, 1.2), hex("38323C"), { life = 0.6, up = 2, tr = 0.15 })
			end
		end)
	end
	-- ядро лежит, где лежало, пока цепь не натянется, потом едет следом
	local LINKS = LOW and 4 or 7
	function DO.chain(at)
		local iron = { ball(hex("363D4A")), ball(hex("9AA6B8")), bit(Enum.PartType.Cylinder, hex("59637A"), METAL) }
		for i = 1, LINKS do
			iron[3 + i] = bit(Enum.PartType.Cylinder, hex(i % 2 == 0 and "B4C0D2" or "8592A8"), METAL)
		end
		ring(at + V(0, -2.7, 0), 0.8, 4, 0.9, COLOR.chain, 0.3)
		kit.puff(at - V(0, 2.2, 0), LOW and 5 or 10, { color = hex("FFE7B0"), color2 = hex("FF9A3C"), size = 0.5, life = 0.4, speed = 18, up = 6 })
		local spot = at + V(rng:NextNumber(-1, 1), 0, 2.4)
		local spark = 0
		hold("chain", iron, function(p, _, k, dt)
			local floor = p.Y - 2.95
			local foot = V(p.X, floor + 0.5, p.Z)
			local d = V(spot.X - p.X, 0, spot.Z - p.Z)
			if d.Magnitude > 12 then
				d = V(0, 0, 3)
			end
			if d.Magnitude > 3.6 then
				d = d.Unit * 3.6
				spark -= dt
				if spark <= 0 then
					spark = LOW and 0.24 or 0.1
					kit.puff(V(p.X + d.X, floor + 0.1, p.Z + d.Z), 2, { color = hex("FFE7B0"), color2 = hex("FF9A3C"), size = 0.4, life = 0.3, speed = 10, up = 5 })
				end
			end
			spot = V(p.X + d.X, 0, p.Z + d.Z)
			local r = 0.95 * k
			local heart = V(spot.X, floor + r, spot.Z)
			iron[1].at(V(2, 2, 2) * math.max(0.05, r), CF(heart) * ANG(-spot.Z / 0.95, 0, spot.X / 0.95))
			iron[2].at(V(0.5, 0.5, 0.5) * math.max(0.1, k), CF(heart + V(-0.35, 0.72, 0.25) * r))
			-- кольцо кандалов на щиколотке
			iron[3].at(V(0.4 * k + 0.02, 1.3, 1.3), CF(foot) * ANG(0, 0, math.pi / 2))
			local from, to = foot + (heart - foot).Unit * 0.6, heart - (heart - foot).Unit * r * 0.9
			local slack = math.max(0, 3.6 - d.Magnitude) * 0.2
			for i = 1, LINKS do
				local u = (i - 0.5) / LINKS
				local q = from:Lerp(to, u) - V(0, slack * 4 * u * (1 - u) * 0.5, 0)
				q = V(q.X, math.max(q.Y, floor + 0.15), q.Z)
				iron[3 + i].at(V(0.16, 0.62, 0.42) * math.max(0.1, k), CFrame.lookAt(q, q + (to - from).Unit + V(0, 0.01, 0)) * ANG(0, 0, i % 2 * math.pi / 2))
			end
		end)
	end
	function DO.disarm(at)
		-- два стальных разреза крест-накрест перед героем: оружие выбили
		local cam = workspace.CurrentCamera.CFrame
		for i, k in { -1, 1 } do
			local d = cam.RightVector * 0.75 * k + cam.UpVector * 0.65
			local core, glow = Light.line("solid", { bright = 1.5, le = 0.4, z = 1 }), Light.line("glow", { bright = 1, le = 0.4, z = 0.8 })
			Forms.act(0.3, { core, glow }, function(_, q)
				local u = 1 - (1 - q) ^ 3
				Light.put(core, at - d * 5 * u, at + d * 5 * u, 0.05, 0.42 * (1 - q), hex("F2F7FF"), q * q)
				Light.put(glow, at - d * 5 * u, at + d * 5 * u, 0.4, 2 * (1 - q), COLOR.disarm, 0.35 + 0.6 * q)
			end, (i - 1) * 0.07)
		end
		for _ = 1, LOW and 3 or 7 do
			local d = rng:NextUnitVector()
			Forms.fling("shard" .. rng:NextInteger(1, 3), at + V(0, 1, 0), V(d.X * 16, rng:NextNumber(10, 22), d.Z * 16), rng:NextNumber(0.35, 0.8), hex("C8D6EA"), { floor = at.Y - 2.8, life = 0.8 })
		end
		-- замок: корпус, дужка из трёх частей, скважина
		local body, face, hole, slot = bit(nil, hex("3E68B8"), SMOOTH), bit(nil, hex("5F8FE8"), SMOOTH), bit(Enum.PartType.Cylinder, hex("131A2C"), SMOOTH), bit(nil, hex("131A2C"), SMOOTH)
		local bow = {}
		for i = 1, 5 do
			bow[i] = bit(Enum.PartType.Cylinder, hex("DCE6F4"), METAL)
		end
		hold("disarm", { body, face, hole, slot, table.unpack(bow) }, function(p, t, k, _, left)
			local open = 1 - math.clamp(left / 0.25, 0, 1) -- под конец дужка отскакивает
			local c = workspace.CurrentCamera.CFrame.Position
			local q = p + V(0, 4 + 0.2 * math.sin(t * 5), 0)
			local cf = CFrame.lookAt(q, V(c.X, q.Y, c.Z)) * ANG(0, 0, 0.12 * math.sin(t * 14) * math.max(0, 1 - t * 2))
			local s = math.max(0.05, 1.25 * Forms.over(math.min(1, t / 0.2)) * k)
			body.at(V(1.7, 1.35, 0.6) * s, cf)
			face.at(V(1.45, 1.1, 0.66) * s, cf)
			hole.at(V(0.72, 0.42, 0.42) * s, cf * CF(0, 0.14 * s, 0) * ANG(0, math.pi / 2, 0))
			slot.at(V(0.18, 0.5, 0.72) * s, cf * CF(0, -0.14 * s, 0))
			local lift = cf * CF(0, (0.62 + 0.4 * open) * s, 0)
			local last = V(-0.5, 0, 0)
			for i, b in { V(-0.5, 0.42, 0), V(-0.28, 0.78, 0), V(0.28, 0.78, 0), V(0.5, 0.42, 0), V(0.5, 0, 0) } do
				local a2, b2 = lift * (last * s), lift * (b * s)
				bow[i].at(V((b2 - a2).Magnitude + 0.1 * s, 0.24 * s, 0.24 * s), CFrame.lookAt((a2 + b2) / 2, b2, cf.LookVector) * ANG(0, math.pi / 2, 0))
				last = b
			end
		end)
	end

	---------------------------------------------------------------------------
	-- ЭКРАН: края подкрашены цветом порчи, для сажи ещё и кляксы. Красные зоны сквозь всё это видно
	local gui, edges, blots, veil
	local function screen()
		if gui then
			return
		end
		gui = Instance.new("ScreenGui")
		gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ResetOnSpawn = "Curses", true, -1, false
		edges, blots = {}, {}
		local function frame(pos, size, parent)
			local f = Instance.new("Frame")
			f.Position, f.Size, f.BorderSizePixel, f.BackgroundTransparency = pos, size, 0, 1
			f.Parent = parent or gui
			return f
		end
		for i, o in { { 0, 0, 1, 0.24, 90 }, { 0, 0.76, 1, 0.24, 270 }, { 0, 0, 0.16, 1, 0 }, { 0.84, 0, 0.16, 1, 180 } } do
			local f = frame(UDim2.fromScale(o[1], o[2]), UDim2.fromScale(o[3], o[4]))
			local g = Instance.new("UIGradient")
			g.Rotation, g.Transparency = o[5], NumberSequence.new(0, 1)
			g.Parent = f
			edges[i] = f
		end
		veil = frame(UDim2.fromScale(0, 0), UDim2.fromScale(1, 1))
		veil.BackgroundColor3 = hex("120F14")
		-- клякса: несколько кругов внахлёст и потёк вниз. Середину экрана почти не закрывают
		for i, o in { { 0.1, 0.2, 0.34 }, { 0.3, 0.07, 0.24 }, { 0.72, 0.1, 0.34 }, { 0.93, 0.34, 0.3 }, { 0.05, 0.62, 0.28 }, { 0.24, 0.84, 0.3 }, { 0.62, 0.92, 0.22 }, { 0.88, 0.76, 0.34 }, { 0.4, 0.36, 0.13 }, { 0.63, 0.56, 0.11 } } do
			local box = frame(UDim2.fromScale(o[1], o[2]), UDim2.fromScale(o[3], o[3]))
			box.SizeConstraint, box.AnchorPoint = Enum.SizeConstraint.RelativeYY, Vector2.new(0.5, 0.5)
			local list = {}
			for q = 1, 6 do
				local a, far = q * 1.05 + i, q == 1 and 0 or 0.34
				local s = q == 1 and 0.72 or 0.2 + (q * 7 + i * 3) % 5 * 0.07
				local f = frame(UDim2.fromScale(0.5 + math.cos(a) * far, 0.5 + math.sin(a) * far), UDim2.fromScale(s, s), box)
				f.AnchorPoint, f.BackgroundColor3 = Vector2.new(0.5, 0.5), hex(q % 2 == 0 and "1B171E" or "141116")
				local c = Instance.new("UICorner")
				c.CornerRadius, c.Parent = UDim.new(0.5, 0), f
				list[q] = f
			end
			blots[i] = { box = box, list = list, x = o[1], y = o[2] }
		end
		local home = game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
		gui.Parent = home
	end
	local function glow(kind)
		local color = COLOR[kind]
		for _, f in edges do
			f.BackgroundColor3 = color
			f.BackgroundTransparency = kind == "soot" and 0.2 or kind == "chain" and 0.75 or 0.5
			TweenService:Create(f, TweenInfo.new(till[kind] - os.clock(), Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
		end
	end
	local function splat(t)
		veil.BackgroundTransparency = 0.62
		TweenService:Create(veil, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
		for i, b in blots do
			b.box.Position = UDim2.fromScale(b.x, b.y)
			TweenService:Create(b.box, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Position = UDim2.fromScale(b.x, b.y + 0.05 + i % 3 * 0.02) }):Play()
			for q, f in b.list do
				f.BackgroundTransparency = q == 1 and 0.06 or 0.14
				TweenService:Create(f, TweenInfo.new(t * (0.7 + 0.3 * (i % 4) / 3), Enum.EasingStyle.Cubic, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
			end
		end
	end

	-- root(): где сейчас герой (ставит Main.client). t: сколько секунд
	function Curses.show(kind, t)
		local root = Curses.root and Curses.root()
		if not DO[kind] or not root then
			return
		end
		local again = (till[kind] or 0) > os.clock()
		till[kind] = os.clock() + t
		screen()
		glow(kind)
		if kind == "soot" then
			splat(t)
		end
		if again then
			return
		end
		Fx.text(root.Position + V(0, 6, 0), List[kind].name .. "!", COLOR[kind]:Lerp(WHITE, 0.25), 34)
		DO[kind](root.Position)
	end
	function Curses.on(kind)
		return (till[kind] or 0) > os.clock()
	end
	function Curses.clear()
		for kind in till do
			till[kind] = 0
		end
		if gui then
			for _, f in edges do
				f.BackgroundTransparency = 1
			end
			veil.BackgroundTransparency = 1
			for _, b in blots do
				for _, f in b.list do
					f.BackgroundTransparency = 1
				end
			end
		end
	end
	return Curses
end
