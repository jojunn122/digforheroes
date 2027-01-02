-- СКИН ИГРОКА. Обычный персонаж Roblox играет позы наших героев: Rig считает, где руки, ноги и корпус,
-- а этот модуль поворачивает так же суставы скина. Пока скилла нет, у скина идёт обычная анимация Roblox.
-- Работает с R15 и R6, со старыми суставами Motor6D и с новыми AnimationConstraint.
-- clone: копия скина для катсцены, её части двигаем сами, без физики.
return function()
	local Avatar = {}
	local CF, ANG = CFrame.new, CFrame.Angles
	-- что за сустав, видно по имени части, которую он двигает
	local ROLE = {
		LowerTorso = "root", UpperTorso = "torso", Head = "head", Torso = "body",
		LeftUpperArm = "armL", RightUpperArm = "armR", LeftLowerArm = "eL", RightLowerArm = "eR", LeftHand = "stillL", RightHand = "stillR",
		LeftUpperLeg = "legL", RightUpperLeg = "legR", LeftLowerLeg = "kL", RightLowerLeg = "kR", LeftFoot = "footL", RightFoot = "footR",
		["Left Arm"] = "armL", ["Right Arm"] = "armR", ["Left Leg"] = "legL", ["Right Leg"] = "legR",
	}
	local UPPER = { torso = true, head = true, armL = true, armR = true, eL = true, eR = true, stillL = true, stillR = true }
	local HOLD = { L = { armL = true, eL = true, stillL = true }, R = { armR = true, eR = true, stillR = true } } -- рука, которая всегда держит вещь
	local HIDE = {
		armL = { "LeftUpperArm", "LeftLowerArm", "LeftHand", "Left Arm" }, armR = { "RightUpperArm", "RightLowerArm", "RightHand", "Right Arm" },
		legL = { "LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "Left Leg" }, legR = { "RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg" },
	}
	-- от середины кисти скина до сустава кисти в Rig (R15 и R6), от таза скина до сустава pelvis
	local FIST, FIST6, HIPS = CF(0, 0.27, 0), CF(0, -0.6, 0), CF(0, 0.75, 0)
	local LEG = 2 -- длина ноги: столько в модели Rig

	-- сустав: из какой части какую двигает и где крепится
	local function read(j)
		if j:IsA("Motor6D") then
			return j.Part0, j.Part1, j.C0, j.C1
		elseif j.ClassName == "AnimationConstraint" then
			local a, b = j.Attachment0, j.Attachment1
			if a and b then
				return a.Parent, b.Parent, a.CFrame, b.CFrame
			end
		end
		return nil
	end

	function Avatar.bind(ch)
		local b = { ch = ch, joints = {}, root = ch:FindFirstChild("HumanoidRootPart"), wU = 0, wL = 0, at = os.clock() }
		for _, j in ch:GetDescendants() do
			local p0, p1, c0, c1 = read(j)
			local role = p0 and p1 and ROLE[p1.Name]
			if role then
				table.insert(b.joints, { j = j, p0 = p0, p1 = p1, c0 = c0, c1 = c1, role = role })
				if role == "body" then
					b.r6 = true
				end
			end
		end
		return b
	end

	-- герой с локтями и коленями: сгиб это поворот одной части относительно другой
	local BONE = { eL = { "armL", "foreL" }, eR = { "armR", "foreR" }, stillL = { "foreL", "fistL" }, stillR = { "foreR", "fistR" }, kL = { "legL", "shinL" }, kR = { "legR", "shinR" }, footL = { "shinL", "footL" }, footR = { "shinR", "footR" } }
	-- тот же сустав, но вся рука или нога смотрит вниз (-Y) на точку to
	local function along(j, to)
		local d = j.Position - to
		if d.Magnitude < 0.05 then
			return j
		end
		local y = d.Unit
		local x = j.RightVector - y * j.RightVector:Dot(y)
		x = x.Magnitude > 0.05 and x.Unit or j.LookVector:Cross(y).Unit
		return CFrame.fromMatrix(j.Position, x, y, x:Cross(y))
	end

	-- поворот каждого сустава по позе Rig. feet: точка между ступнями скина, hrp: где его корень
	local function solve(b, J, feet, hrp)
		local P = J.bend or {}
		local out = {}
		-- присел: корень ниже земли, значит колени согнуты настолько же
		local low = (feet:Inverse() * J.root).Position.Y + (J.sunk or 0)
		local upright = J.root.UpVector.Y > 0.7
		local bend = upright and low < -0.02 and math.acos(math.clamp(1 + low / LEG, -0.2, 1)) or 0
		local pelvis = b.r6 and J.torso or J.root
		for _, o in b.joints do
			local r = o.role
			local t
			if r == "root" or r == "body" then
				-- весь скин: прыжок, сальто, шаг вперёд
				local want
				if r == "root" then
					want = J.root * feet:Inverse() * hrp * o.c0 * o.c1:Inverse()
				else
					want = J.torso
				end
				t = o.c0:Inverse() * hrp:Inverse() * want * o.c1
			else
				local turn
				if r == "torso" then
					turn = (J.root:Inverse() * J.torso).Rotation
				elseif b.r6 and J.crew and (r == "armL" or r == "armR") then
					-- у R6 локтя нет: вся рука смотрит туда, где у модели кисть
					turn = (J.torso:Inverse() * along(J[r], J[r == "armL" and "fistL" or "fistR"].Position)).Rotation
				elseif r == "head" or r == "armL" or r == "armR" then
					turn = (J.torso:Inverse() * J[r]).Rotation
				elseif (J.crew or J.clip) and (r == "legL" or r == "legR") then
					-- герой с коленями: углы готовые (Crew.luau)
					turn = b.r6 and (pelvis:Inverse() * along(J[r], J[r == "legL" and "footL" or "footR"].Position)).Rotation or (pelvis:Inverse() * J[r]).Rotation
				elseif (J.crew or J.clip) and BONE[r] then
					turn = (J[BONE[r][1]]:Inverse() * J[BONE[r][2]]).Rotation
				elseif r == "legL" or r == "legR" then
					turn = (pelvis:Inverse() * J[r]).Rotation * ANG(bend + 0.5 * (P[r == "legL" and "kL" or "kR"] or 0), 0, 0)
				elseif r == "eL" or r == "eR" then
					turn = ANG(math.max(0.08, P[r] or 0), 0, 0)
				elseif r == "kL" or r == "kR" then
					turn = ANG(-2 * bend - math.max(0.05, P[r] or 0), 0, 0)
				elseif r == "footL" or r == "footR" then
					turn = ANG(bend, 0, 0)
				else
					turn = CF()
				end
				if J.clothed and (r == "armL" or r == "armR") then
					-- на плечах шинель: плечо скина это брусок, поднятое оно углом протыкало бы ткань сзади. Выдвигаем его вперёд
					local up = math.clamp((1 - turn.UpVector.Y) * 1.3, 0, 1)
					turn = CF(b.r6 and turn.UpVector * -0.4 * up + Vector3.new(0, 0, -0.12 * up) or Vector3.new(0, 0, -0.2 * up)) * turn
				end
				t = o.c0.Rotation:Inverse() * turn * o.c1.Rotation
			end
			out[o] = t
		end
		return out
	end

	-- каждый кадр после анимаций Roblox (RunService.Stepped).
	function Avatar.pose(b, rig, dt, feet)
		local J = rig.frames
		local up, down = rig:acting()
		if rig.own then
			-- стойка, бег и прыжок тоже наши, а не обычные из Roblox
			up, down = 1, 1
		end
		b.wU += (up - b.wU) * math.min(1, dt * 20)
		b.wL += (down - b.wL) * math.min(1, dt * 20)
		rig.skinW = b.wU
		local hold = HOLD[rig.holdArm]
		if b.wU < 0.01 and not hold or not J.root or not b.root then
			return
		end
		local t = solve(b, J, feet, b.root.CFrame)
		for _, o in b.joints do
			local w = hold and hold[o.role] and 1 or UPPER[o.role] and b.wU or b.wL
			if w > 0.01 then
				o.j.Transform = w > 0.98 and t[o] or o.j.Transform:Lerp(t[o], w)
			end
		end
	end

	-- настоящие руки, корпус и голова: за них держатся меч, посох и шляпа, из рук вылетают эффекты
	function Avatar.follow(b)
		return function(J)
			local ch = b.ch
			for _, side in { "L", "R" } do
				local name = side == "L" and "Left" or "Right"
				local hand = ch:FindFirstChild(name .. "Hand")
				local arm = ch:FindFirstChild(name .. " Arm")
				if hand then
					J["arm" .. side] = hand.CFrame * CF(0, 1.5, 0)
					J["fist" .. side] = hand.CFrame * FIST
				elseif arm then
					J["arm" .. side] = arm.CFrame * CF(0, 0.6, 0)
					J["fist" .. side] = arm.CFrame * FIST6
				end
			end
			local head, torso = ch:FindFirstChild("Head"), ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")
			J.head = head and head.CFrame or J.head
			J.torso = torso and torso.CFrame or J.torso
			local hips = ch:FindFirstChild("LowerTorso")
			J.pelvis = hips and hips.CFrame * HIPS or J.torso
		end
	end
	-- где окажутся кисти, корпус и голова скина в позе Rig: оружие встаёт в руку в том же кадре, без отставания.
	-- live: корпус идёт обычной анимацией Roblox, по-нашему стоит только рука с вещью
	function Avatar.reach(b)
		local by = {}
		for _, o in b.joints do
			by[o.p1.Name] = o
		end
		return function(J, feet, live)
			local hrp = b.hip and feet * CF(0, b.hip, 0) or b.root.CFrame
			local t = solve(b, J, feet, hrp)
			local done = {}
			local function at(p)
				local name = p.Name
				if done[name] then
					return done[name]
				end
				local o = by[name]
				local cf = not o and hrp or live and (name == "UpperTorso" or name == "Torso") and p.CFrame or at(o.p0) * o.c0 * t[o] * o.c1:Inverse()
				done[name] = cf
				return cf
			end
			local out = {}
			for _, side in { "L", "R" } do
				local name = side == "L" and "Left" or "Right"
				local hand, arm = by[name .. "Hand"], by[name .. " Arm"] or by[name .. "UpperArm"]
				out["fist" .. side] = hand and at(hand.p1) * FIST or arm and at(arm.p1) * FIST6 or nil
				out["arm" .. side] = arm and at(arm.p1) * arm.c1 or nil
			end
			local head, torso, hips = by.Head, by.UpperTorso or by.Torso, by.LowerTorso
			out.head = head and at(head.p1) or nil
			out.torso = torso and at(torso.p1) or nil
			out.pelvis = hips and at(hips.p1) * HIPS or out.torso
			return out
		end
	end
	function Avatar.body(b)
		local out = {}
		for _, o in b.joints do
			if o.p1.Transparency < 1 then
				table.insert(out, o.p1)
			end
		end
		return out
	end

	-- какого цвета рука у скина
	function Avatar.tone(b)
		local p = b.ch:FindFirstChild("RightLowerArm") or b.ch:FindFirstChild("Right Arm")
		return p and p.Color
	end

	-- спрятать руку (вместо неё растянутая) или всего героя (лужа Brannok). Прежняя прозрачность вернётся
	-- она лежит в атрибуте самой детали (виден только у себя, на сервер не уходит)
	local function set(p, on)
		local old = p:GetAttribute("PoseT")
		if on and old == nil then
			p:SetAttribute("PoseT", p.Transparency)
			p.Transparency = 1
		elseif not on and old ~= nil then
			p.Transparency = old
			p:SetAttribute("PoseT", nil)
		end
	end
	function Avatar.hide(b, joint, on)
		for _, n in HIDE[joint] or {} do
			local p = b.ch:FindFirstChild(n)
			if p then
				set(p, on)
			end
		end
	end
	function Avatar.vanish(b, on)
		for _, p in b.ch:GetDescendants() do
			if p:IsA("BasePart") or p:IsA("Decal") then
				set(p, on)
			end
		end
	end

	---------------------------------------------------------------------------
	-- копия скина для катсцены
	function Avatar.clone(ch)
		local could = ch.Archivable
		ch.Archivable = true
		local m = ch:Clone()
		ch.Archivable = could
		if not m then
			return nil
		end
		local b = Avatar.bind(m)
		if not b.root or #b.joints == 0 then
			m:Destroy()
			return nil
		end
		-- связи между частями: суставы и приклеенные вещи (волосы, шляпы)
		-- у каждой части свой номер, по нему и ищем
		local links, count = {}, 0
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				count += 1
				p:SetAttribute("N", count)
				links[count] = {}
			end
		end
		local function num(p)
			return p:GetAttribute("N")
		end
		for _, o in b.joints do
			table.insert(links[num(o.p0)], { to = o.p1, joint = o })
		end
		for _, w in m:GetDescendants() do
			if w:IsA("Weld") and w.Part0 and w.Part1 then
				-- приклеено может быть в любую сторону
				for _, e in { { w.Part0, w.Part1, w.C0 * w.C1:Inverse() }, { w.Part1, w.Part0, w.C1 * w.C0:Inverse() } } do
					if num(e[1]) and num(e[2]) then
						table.insert(links[num(e[1])], { to = e[2], off = e[3] })
					end
				end
			end
		end
		b.order = {}
		local seen, line = { [num(b.root)] = true }, { b.root }
		while #line > 0 do
			local p = table.remove(line, 1)
			for _, l in links[num(p)] do
				if not seen[num(l.to)] then
					seen[num(l.to)] = true
					table.insert(b.order, { from = num(p), id = num(l.to), to = l.to, joint = l.joint, off = l.off })
					table.insert(line, l.to)
				end
			end
		end
		local hum = m:FindFirstChildOfClass("Humanoid")
		b.hip = b.root.Size.Y / 2 + (hum and hum.HipHeight or 2)
		if b.r6 then
			b.hip = b.root.Size.Y / 2 + 2
		end
		if hum then
			pcall(function()
				hum.RequiresNeck, hum.BreakJointsOnDeath, hum.EvaluateStateMachine = false, false, false
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
				hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
			end)
		end
		Avatar.vanish(b, false)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
				if d ~= b.root then
					d.LocalTransparencyModifier = 0
				end
			elseif d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("Tool") or d:IsA("Trail") or d:IsA("Weld") or read(d) then
				d:Destroy()
			end
		end
		m.Name = "Double"
		b.model = m
		b.parts, b.first = { b.root }, num(b.root)
		for _, o in b.order do
			table.insert(b.parts, o.to)
		end
		return b
	end
	-- поставить копию в позу Rig
	function Avatar.place(b, J, feet)
		local root = feet * CF(0, b.hip, 0)
		local t = solve(b, J, feet, root)
		local at, cfs = { [b.first] = root }, { root }
		for i, o in b.order do
			local cf = at[o.from] * (o.joint and o.joint.c0 * t[o.joint] * o.joint.c1:Inverse() or o.off)
			at[o.id] = cf
			cfs[i + 1] = cf
		end
		workspace:BulkMoveTo(b.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end

	return Avatar
end
