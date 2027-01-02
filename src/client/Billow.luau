-- УЛЬТА HODREK В МИРЕ, собранная из катсцены владельца (src/quake), только уменьшенная: сферы на кулаках, треснувший воздух, те же две волны и столкновение.
-- Слово владельца (2027-01-02): «когда скипаю, вижу старые волны, сделай новые, просто уменьшенные». Прежняя вода (Ocean) удалена.
-- Модули сцены те же самые, размер им задаёт Fx.K, сколько источников брызг: Fx.few. Время у каждого куска своё: update(секунда сцены).
return function(Fx, LOW)
	local V, CF = Vector3.new, CFrame.new
	local Billow = {}
	local R -- модули сцены

	local function load()
		if not R then
			local root = game:GetService("ReplicatedStorage"):WaitForChild("QuakeUltimate")
			R = { assets = root.Assets }
			for _, name in { "Fx", "CasterAnim", "StrikeFX", "WaveView", "WaveSpray", "WaveCrest", "WaveCrash", "PlumeView", "WaveRig" } do
				R[name] = require(root[name])
			end
		end
		return R
	end
	function Billow.anim()
		return load().CasterAnim
	end
	-- собрать кусок сцены в размере K. Не вышло: убрать за собой и вернуть nil, удар пройдёт без него
	local function build(name, K, make)
		local stage = Instance.new("Folder")
		stage.Name = name
		local M = load()
		local F = M.Fx
		F.K, F.few, F.mid = K, LOW and 0.4 or 0.7, 120
		local ok, out = pcall(make, M, stage)
		F.K, F.few, F.mid = 1, 1, nil
		if not ok then
			warn("Twin Leviathans: " .. tostring(out))
			stage:Destroy()
			return nil
		end
		stage.Parent = workspace:FindFirstChild("Fx") or workspace
		return out, stage
	end
	local function sound(stage, name, at, volume, speed, from)
		local one = load().assets.Sounds:FindFirstChild(name)
		if not one then
			return
		end
		local p = Instance.new("Part")
		p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CFrame = Vector3.one, 1, true, false, false, false, CF(at)
		local s = one:Clone()
		s.Looped, s.Volume, s.PlaybackSpeed = false, one.Volume * volume, speed or 1
		s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 40, 260
		s.Parent, p.Parent = p, stage
		if from then
			s.TimePosition = from
		end
		s:Play()
	end
	-- кусок живёт, пока его зовут. drop: больше не сыплет, остатки долетают и всё пропадает
	local function handle(stage, update)
		local h, gone = {}, false
		function h.update(t)
			if gone then
				return
			end
			local ok, err = pcall(update, t)
			if not ok then
				warn("Twin Leviathans: " .. tostring(err))
				h.drop(0)
			end
		end
		function h.drop(wait)
			if gone then
				return
			end
			gone = true
			for _, d in stage:GetDescendants() do
				if d:IsA("ParticleEmitter") or d:IsA("Beam") then
					d.Enabled = false
				elseif d:IsA("BasePart") then
					d.Transparency = 1
				elseif d:IsA("Texture") or d:IsA("Decal") then
					d.Transparency = 1
				elseif d:IsA("PointLight") then
					d.Enabled = false
				end
			end
			task.delay(wait or 2, function()
				stage:Destroy()
			end)
		end
		function h.sound(name, at, volume, speed, from)
			if not gone then
				sound(stage, name, at, volume, speed, from)
			end
		end
		return h
	end

	-- КУЛАКИ: сферы с молниями, удар в обе стороны, осколки воздуха. origin: между ступнями, k: во сколько раз герой больше обычного
	function Billow.fists(origin, k)
		local out, stage = build("BillowFists", k, function(M, stage)
			return M.StrikeFX.new(stage, origin, M.CasterAnim.Events, LOW and 0.4 or 0.8)
		end)
		if not out then
			return nil
		end
		local hands
		local h = handle(stage, function(t)
			out:update(t, hands)
		end)
		local update = h.update
		function h.update(t, left, right)
			hands = { Left = left, Right = right }
			update(t)
		end
		return h
	end

	-- ДВЕ ВОЛНЫ. origin: где сойдутся, ось X в сторону правой волны. W: как далеко от середины они встают. Время сцены: 7.2 поднялись, 13.42 столкнулись, 17.2 всё утихло
	Billow.Rise, Billow.Hit, Billow.Over = 7.2, 13.42, 16.6
	local WAY = { { 7.2, 360 }, { 10, 305 }, { 12.98, 232 }, { 13.35, 188 }, { 13.7, 128 }, { 14.0, 88 }, { 14.5, 60 }, { 15.4, 46 }, { 17.4, 40 } }
	function Billow.size(W)
		return math.clamp(W * 0.0045, 0.11, 0.24)
	end
	function Billow.waves(origin, W)
		local K = Billow.size(W)
		local out, stage = build("BillowWaves", K, function(M, stage)
			local budget = LOW and 0.35 or 0.7
			local list = {}
			local function far(t)
				return M.WaveRig.curve(WAY, t)
			end
			for i, side in { -1, 1 } do
				local model = M.assets[side < 0 and "WaveA" or "WaveB"]:Clone()
				model.Parent = stage
				local view = M.WaveView.new(model, origin, side, i == 1 and 0.4 or 2.6)
				view.distance, view.shift, view.flow.still = far, 0, LOW
				table.insert(list, view)
				table.insert(list, M.WaveSpray.new(view, side, budget, stage))
				table.insert(list, M.WaveCrest.new(view, side, budget, stage))
			end
			local plume = M.assets.Plume:Clone()
			plume.Parent = stage
			table.insert(list, M.PlumeView.new(plume, origin))
			table.insert(list, M.WaveCrash.new(stage, origin, budget))
			return list
		end)
		if not out then
			return nil
		end
		return handle(stage, function(t)
			for _, one in out do
				one:update(t)
			end
		end), K
	end
	return Billow
end
