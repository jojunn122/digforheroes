-- РЫВКИ И СТОЙКА СВОЕГО ГЕРОЯ. Раньше рывок толкал персонажа скоростью, а Roblox тут же её гасил: выпада не было видно.
-- Теперь герой каждый кадр едет по точному пути (S.leap), сквозь стены не проходит: упёрся в блок и ждёт, пока удар его сломает.
-- Пока скилл идёт (S.busy), ходить и прыгать нельзя, герой смотрит туда, куда бьёт. Потом сразу свободен.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Shapes, Balance = require(Shared.SkillShapes), require(Shared.Balance)

local V = Vector3.new
local WAIT = 0.35 -- столько герой ждёт, если путь закрыт блоком
local GAP = 1.6 -- ближе этого к стене не подъезжаем

return function(skip)
	-- skip(): что лучи не замечают (персонажи, модели, эффекты)
	local Dash = {}
	local go -- текущий рывок
	local busyTill, hoverTill = 0, 0
	local held = false

	local function flat(v)
		return V(v.X, 0, v.Z)
	end
	-- можно ли сдвинуться из a на d: три луча на высоте ступней, груди и головы
	local function free(a, d)
		local len = d.Magnitude
		if len < 1e-3 then
			return true
		end
		local rp = RaycastParams.new()
		rp.FilterType, rp.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
		rp.FilterDescendantsInstances = skip()
		local u = d.Unit
		-- вниз герой упирается ступнями, вбок краем тела
		local pad = GAP + 1.4 * math.abs(u.Y)
		for _, y in { -1.6, 0.4, 2 } do
			if workspace:Raycast(a + V(0, y, 0), u * (len + pad), rp) then
				return false
			end
		end
		return true
	end

	-- рывок скилла: shapes с сервера, через сколько секунд удар считает S.leap
	function Dash.start(kind, shapes)
		local o = Shapes.leap(kind, shapes)
		if o then
			go = { at = os.clock() + o.from, o = o, q = 0 }
		end
	end
	function Dash.stop()
		go = nil
	end
	function Dash.active()
		return go ~= nil and os.clock() >= go.at
	end

	-- герой занят ещё t секунд, лицом к точке look
	function Dash.hold(t, root, look)
		busyTill = math.max(busyTill, os.clock() + t)
		local d = root and look and flat(look - root.CFrame.Position)
		if d and d.Magnitude > 0.5 then
			root.CFrame = CFrame.lookAt(root.CFrame.Position, root.CFrame.Position + d)
		end
	end
	-- ЗАВИС: скилл начат в прыжке (S.Hangs), и герой держится в воздухе ещё t секунд, пока меч не ударит. Потом падает как обычно
	local sink = 1.2 -- с какой скоростью при этом опускается
	function Dash.hover(t, fall)
		hoverTill, sink = os.clock() + t, fall or sink
	end
	function Dash.hovering()
		return os.clock() < hoverTill
	end
	-- взлёт и разбег гаснут мягко, дальше он чуть оседает: в воздухе он висит, а не прибит
	local function float(root, dt)
		local v = root.AssemblyLinearVelocity
		local k = math.exp(-9 * dt)
		root.AssemblyLinearVelocity = V(v.X * k, math.max(v.Y * (v.Y > 0 and k or 1), -sink), v.Z * k)
	end
	function Dash.free()
		busyTill, hoverTill = 0, 0
	end
	function Dash.busy()
		return os.clock() < busyTill
	end

	local function stay(hum)
		local on = os.clock() < busyTill
		if on then
			held = true
			if hum.WalkSpeed ~= 0 then
				hum.WalkSpeed = 0
			end
			hum.AutoRotate = false
			hum.Jump = false
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
		elseif held then
			held = false
			hum.WalkSpeed = hum:GetAttribute("Speed") or Balance.WalkSpeed
			hum.AutoRotate = true
			hum:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
		end
	end

	function Dash.step(root, hum, dt)
		if hum then
			stay(hum)
		end
		if root and os.clock() < hoverTill then
			float(root, dt)
		end
		if not go or not root or os.clock() < go.at then
			return
		end
		local o = go.o
		if not go.p0 then
			go.p0 = root.CFrame.Position
			local d = o.by
			-- high: прыжок, летим дугой. Иначе по прямой
			go.d, go.till = d, go.at + o.time + (o.wait and WAIT or 0.05)
			if d.Magnitude < 1 then
				go = nil
				return
			end
		end
		local now = os.clock()
		local late = o.chase and go.q < (now - go.at) / o.time - 0.05 -- ждал у блока: догоняет своё время
		local want = math.min(1, go.q + dt / o.time * (late and 2 or 1))
		local function at(q)
			local e = (o.high or o.lin) and q or 1 - (1 - q) ^ 1.6 -- рывок: сразу быстро, в конце мягче
			return go.p0 + go.d * e + V(0, (o.high or 0) * 4 * q * (1 - q), 0)
		end
		local here, there = root.CFrame.Position, at(want)
		local step = there - here
		if free(here, step) then
			go.q = want
		elseif o.high and free(here, V(0, step.Y, 0)) and step.Y > 0 then
			-- стена впереди, а вверх можно: перелетаем ступеньку
			step, go.q = V(0, step.Y, 0), want
		else
			-- на быстром рывке кадр это 3-5 стадов: не влез целиком, подходим к стене вплотную
			local far
			for _, part in { 0.6, 0.3, 0.12 } do
				local q = go.q + (want - go.q) * part
				local s = at(q) - here
				if free(here, s) then
					far, go.q = s, q
					break
				end
			end
			step = far or Vector3.zero
			if not o.wait then
				go.till = math.min(go.till, now + 0.12)
			end
		end
		local face = flat(go.d)
		local p = here + step
		root.CFrame = face.Magnitude > 0.5 and CFrame.lookAt(p, p + face) or root.CFrame + step
		root.AssemblyLinearVelocity = step / math.max(dt, 1 / 240) * 0.5
		if go.q >= 1 or now > go.till then
			root.AssemblyLinearVelocity = Vector3.zero
			go = nil
		end
	end

	return Dash
end
