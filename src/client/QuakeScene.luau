-- КАТСЦЕНА УЛЬТЫ HODREK (Twin Leviathans, F): файл владельца QuakeUltimate (2027-01-02), 17.4 секунды. Прежняя TsunamiScene убрана по его слову.
-- Сама сцена лежит в src/quake (в игре ReplicatedStorage.QuakeUltimate): модели, звук, камера и время её собственные, мы их не меняем. Здесь только то, чем она держится за нашу игру:
-- где стоит, кто в главной роли, свет, кнопка SKIP и уборка. Урон от неё не зависит: сервер бьёт по своему времени (Leviathan рисует удар в мире для остальных).
-- Игрок в своём скине: снимается его персонаж (нужен R15). Надета модель героя или скин R6: снимается Hodrek.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

return function(Fx, FLOOR)
	local Rig, Heroes = require(Shared.Rig), require(Shared.Heroes)
	local CF = CFrame.new
	local Pose = require(script.Parent.QuakePose)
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
		local ok, err = pcall(function()
			load().Cutscene.preload()
		end)
		if not ok then
			warn("Twin Leviathans: " .. tostring(err))
		end
	end

	-- HODREK В РОЛИ: те же ключи сцены, но суставы его (QuakePose)
	local function hodrek(stage, origin, hero, bare)
		local rig = Rig.new(hero.look, Heroes.Elements[hero.element], SIZE)
		if bare then
			rig:setBare() -- в главной роли скин игрока, от Hodrek только бисенто
		end
		rig.model.Parent = stage
		local Anim = load().Anim
		local E = Anim.Events
		local me = { out = {}, t = 0 }
		local pose = Pose(rig, Anim)
		local now = 0
		rig.puppet = function(J)
			pose(J, origin, now, me.out)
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
