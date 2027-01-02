-- ТРЯСКА КАМЕРЫ, слоями: у каждого события своя сила и длина. Далёкий игрок чувствует волну тогда, когда она до него дошла, а не вместе со всеми
-- Выключено «меньше движения» в настройках Roblox: Cine сам ничего не трясёт
return function(Fx, Config)
	local Cine = Fx.Cine
	local Shake = {}
	-- сила, секунды, толчок обзора, наклон
	Shake.Events = {
		charge = { 0.12, 0.5, 0, 0 }, punch = { 0.55, 0.16, 7, -0.9 }, fracture = { 0.42, 0.4, 0, 0.5 }, flight = { 0.14, 0.35, 0, 0 }, explosion = { 2.0, 1.0, 13, -1.4 },
		pulse1 = { 1.0, 0.8, 3, 0.5 }, pulse2 = { 1.5, 1.0, 5, -0.9 }, pulse3 = { 2.3, 1.5, 8, 1.4 }, aftershock = { 0.5, 3.2, 0, 0 },
	}
	local function mine(name, now)
		local me = game:GetService("Players").LocalPlayer
		return me and me:GetAttribute(name) and 0.35 or now
	end
	function Shake.flash() -- насколько яркие вспышки у этого игрока
		return mine("LessFlash", Config.Flash)
	end
	function Shake.play(name, k)
		local e = Shake.Events[name]
		k = (k or 1) * mine("LessShake", Config.Shake)
		if k < 0.03 then
			return
		end
		Cine.quake(e[1] * k, e[2])
		if e[3] > 0 and k > 0.25 then
			Cine.punch(e[3] * k)
		end
		if e[4] ~= 0 and k > 0.25 then
			Cine.roll(e[4] * k)
		end
	end
	-- где слушатель: камера. Вернёт силу от расстояния
	function Shake.near(at, far)
		local cam = workspace.CurrentCamera
		local d = cam and (cam.CFrame.Position - at).Magnitude or 0
		return math.clamp(1.15 - d / far, 0, 1), d
	end
	return Shake
end
