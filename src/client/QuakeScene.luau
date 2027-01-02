-- КАТСЦЕНА УЛЬТЫ HODREK (Twin Leviathans, F): файл владельца QuakeUltimate (2027-01-02), 17.4 секунды. Прежняя TsunamiScene убрана по его слову.
-- Сама сцена лежит в src/quake (в игре ReplicatedStorage.QuakeUltimate): модели, звук, камера и время её собственные, мы их не меняем. Здесь только то, чем она держится за нашу игру:
-- где стоит, кто в главной роли, свет, кнопка SKIP и уборка. Урон от неё не зависит: сервер бьёт по своему времени (Leviathan рисует удар в мире для остальных).
-- Игрок в своём скине: снимается его персонаж (нужен R15). Надета модель героя или скин R6: снимается Hodrek.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

return function(Fx, FLOOR)
	local Rig, Heroes = require(Shared.Rig), require(Shared.Heroes)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local rad = math.rad
	local B = require(Shared.HodrekMesh).build
	local PALM = 1.12 -- от локтя до середины кулака, как в Titan
	local SIZE = 1.12 -- такой Hodrek достаёт кулаками ровно туда, где в сцене трескается воздух
	local D = { show = true }
	local parts -- модули сцены, грузятся один раз

	local function load()
		if not parts then
			local R = game:GetService("ReplicatedStorage"):WaitForChild("QuakeUltimate")
			parts = { Cutscene = require(R.Cutscene), Anim = require(R.CasterAnim), Strike = require(R.StrikeFX) }
		end
		return parts
	end
	local warmed = false
	-- картинки и модели сцены заранее, пока игрок ещё не нажал F
	function D.prepare()
		if warmed then
			return
		end
		warmed = true
		Fx.Quake.lev.ocean.load() -- живая вода для волн в мире: после SKIP их видно и ему
		local ok, err = pcall(function()
			load().Cutscene.preload()
		end)
		if not ok then
			warn("Twin Leviathans: " .. tostring(err))
		end
	end

	-- два звена, l1 и l2: где локоть (колено) и куда дотянулись. pole: куда смотрит сгиб
	local function reach(a, b, l1, l2, pole)
		local d = b - a
		local m = math.clamp(d.Magnitude, math.abs(l1 - l2) + 0.05, (l1 + l2) * 0.998)
		local dir = d.Unit
		local along = (m * m + l1 * l1 - l2 * l2) / (2 * m)
		local side = pole - dir * pole:Dot(dir)
		side = side.Magnitude > 0.01 and side.Unit or V(0, 0, 1)
		return a + dir * along + side * math.sqrt(math.max(0, l1 * l1 - along * along)), a + dir * m
	end
	-- кость: верх в a, вниз (-Y) к b, лицом к front
	local function bone(a, b, front)
		local y = (a - b).Unit
		local x = front:Cross(y)
		x = x.Magnitude > 0.01 and x.Unit or V(1, 0, 0)
		return CFrame.fromMatrix(a, x, y, x:Cross(y))
	end

	-- HODREK В РОЛИ: те же ключи сцены (CasterAnim), но суставы его. У него короче ноги, шире плечи и руки длиннее, чем у скина Roblox
	local function hodrek(stage, origin, hero, bare)
		local rig = Rig.new(hero.look, Heroes.Elements[hero.element], SIZE)
		if bare then
			rig:setBare() -- в главной роли скин игрока, от Hodrek только бисенто
		end
		rig.model.Parent = stage
		local Anim = load().Anim
		local E, s = Anim.Events, rig.scale
		local me = { out = {}, t = 0 }
		local L = (B.thigh + B.shin) * s / 1.93 -- во сколько раз нога длиннее той, под которую писали позы
		local A = (B.upper + PALM) * s / 1.57
		local wide = B.shoulderX * s / 1.47
		local hipY = (0.5 + B.thigh + B.shin) * s
		local now = 0
		rig.puppet = function(J)
			local t, p = now, Anim.sample(now)
			-- дрожь растёт вместе с силой и гаснет после удара
			local tense = t < E.DualImpact and math.clamp((t - E.ChargeStart) / 2.6, 0, 1) ^ 2 or 1.6 * math.exp(-(t - E.DualImpact) * 3.2)
			local function n(seed)
				return math.noise(t * 17, seed, 0.5) * 0.055 * tense * s
			end
			local fall = t < E.Stomp and p.lift or 0
			local hip = origin * CF(n(1), hipY + (p.y + math.sin(t * 2.4) * 0.02) * L + fall + n(2), p.z * L) * ANG(rad(p.pitch), rad(p.yaw), n(3) * 0.4)
			local root = hip * CF(0, -2 * s, 0)
			local torso = hip * ANG(rad(p.wx) + n(4) * 0.5, rad(p.wy), n(5) * 0.4) * CF(0, 0.95 * s, 0)
			J.root, J.torso, J.pelvis = root, torso, hip * CF(0, 0.95 * s, 0)
			J.head = torso * CF(0, 1.65 * s, 0) * ANG(rad(p.nx) + n(6) * 0.4, n(7) * 0.4, 0)
			for _, side in { "L", "R" } do
				local x = side == "L" and -1 or 1
				-- нога: ступня стоит, колено наружу
				local top = (root * CF(x * B.hipX * s, 2 * s, 0)).Position
				local out = origin.Rotation * ANG(0, rad(-x * 24), 0)
				local ankle = (origin * CF(x * p.st * L, B.ankle * s + fall + p.tuck * L, -x * p.fz * L)).Position
				local knee, low = reach(top, ankle, B.thigh * s, B.shin * s, origin:VectorToWorldSpace(V(x * 0.85, 0, -0.75)))
				J["leg" .. side], J["shin" .. side] = bone(top, knee, out.LookVector), bone(knee, low, out.LookVector)
				J["foot" .. side] = CF(low) * out * ANG(fall > 0.2 and rad(-22) or 0, 0, 0)
				-- рука: в позах кисть дана от корпуса. Когда руки скрещены, грудь у Hodrek шире и впереди борода: кулаки ставим сами
				local RS, RH, RP = p[side .. "S"], p[side .. "H"], p[side .. "P"]
				local cross = math.clamp(-RS.Z / 0.95, 0, 1)
				cross = cross * cross * (3 - 2 * cross)
				local base = V(x * B.shoulderX, B.shoulderY, B.shoulderZ) * s
				local rest = V(RS.X * wide, B.shoulderY * s + (RS.Y - 0.42) * A, B.shoulderZ * s)
				local goal = (rest + (RH - RS) * A):Lerp(V(-x * 0.42, x > 0 and 0.72 or 0.2, x > 0 and -1.72 or -1.42) * s, cross)
				base += V(-x * 0.16, 0, -0.42) * s * cross
				goal += V(n(8 + x), n(12 + x), n(16 + x))
				local elbow, fist = reach(base, goal, B.upper * s, PALM * s, RP)
				local front = torso:VectorToWorldSpace(-RP)
				elbow, fist, base = torso * elbow, torso * fist, torso * base
				J["arm" .. side], J["fore" .. side] = bone(base, elbow, front), bone(elbow, fist, front)
				J["fist" .. side] = J["fore" .. side] * CF(0, -PALM * s, 0)
				me.out[side == "L" and "Left" or "Right"] = J["fist" .. side]
			end
		end
		rig:dance("quakeshow", 0.1, origin.LookVector)
		function me.update(_, t)
			local dt = math.clamp(t - now, 0, 0.1)
			if now < E.DualImpact and t >= E.DualImpact then
				rig.gust = 2.4 -- плащ рвануло ударом
			end
			now = t
			workspace:BulkMoveTo(rig.parts, rig:step(dt, origin, 0), Enum.BulkMoveMode.FireCFrameChanged)
		end
		function me.destroy()
			rig:destroy()
		end
		return me
	end

	-- СКИН ИГРОКА: позы сцены как есть, рядом его бисенто
	local function skin(stage, origin, hero, ch)
		local could = ch.Archivable
		ch.Archivable = true
		local double = ch:Clone()
		ch.Archivable = could
		if not double then
			return nil
		end
		for _, d in double:GetDescendants() do
			if d:IsA("LuaSourceContainer") then
				d:Destroy()
			elseif d:IsA("BasePart") then
				d.CanCollide, d.Anchored = false, d.Name == "HumanoidRootPart"
			end
		end
		double.Name = "Caster"
		local base = double:FindFirstChild("HumanoidRootPart")
		if base then
			double:PivotTo(origin * CF(0, 3, 0)) -- всё тело разом на сцену, дальше его держат суставы
		end
		local body = load().Anim.new(double, origin)
		if not body then
			double:Destroy() -- не R15
			return nil
		end
		local hum = double:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.DisplayDistanceType, hum.EvaluateStateMachine = Enum.HumanoidDisplayDistanceType.None, false
			local animator = hum:FindFirstChildOfClass("Animator")
			if animator then
				animator:Destroy()
			end
		end
		double.Parent = stage
		local pole = hodrek(stage, origin, hero, true)
		local me = { out = body.out }
		function me.update(_, t)
			body:update(t)
			pole:update(t)
		end
		me.destroy = pole.destroy
		return me
	end

	function D.start(n, o)
		Fx.Day.hold(true)
		local ok, err = pcall(function()
			local Cutscene = load().Cutscene
			n.show = Cutscene.play({
				origin = CF(FLOOR), manual = true,
				caster = function(stage, origin)
					return o.ch and skin(stage, origin, o.hero, o.ch) or hodrek(stage, origin, o.hero)
				end,
			})
		end)
		if not ok then
			n.show = true -- сцена не запустилась: игра идёт дальше, удар виден в мире
			n.broken = true
			pcall(function()
				load().Cutscene.clean()
			end)
			warn("Twin Leviathans: " .. tostring(err))
		end
	end
	-- кадр. false: сцена кончилась
	function D.step(n, dt)
		if n.broken or n.over then
			return false
		end
		local ok, err = pcall(n.show.step, dt)
		if not ok then
			warn("Twin Leviathans: " .. tostring(err))
			return false
		end
		if not n.show.alive() then
			return false
		end
		Fx.fov.scene = n.show.fov - 70 -- угол обзора игра складывает сама (Cine)
		return true
	end
	function D.stop(n)
		if not n.broken then
			local ok, err = pcall(n.show.cancel)
			if not ok then
				warn("Twin Leviathans: " .. tostring(err))
			end
		end
		Fx.Day.hold(false)
	end
	-- сколько длится: сама сцена, темнота в начале и остановка кадра на ударе
	function D.length()
		local C = load().Cutscene
		return C.Finish + 0.24 + 0.07
	end
	return D
end
