-- БЕЛАЯ ПУСТЫНЯ МИРОВОГО БОССА МИРА 2: всё, что видно вокруг серверной опоры (server/Wastes). Гряда дюн, врата, развалины, рёбра и маски из песка, мёртвые деревья,
-- дворец и месяц на горизонте, красные трещины света между дюн. Модели те же, что у мира 2 (tools/model/map_hueco.py). Mesh API выключен: холмы и колонны из деталей.
-- Собирается один раз, когда игрок рядом с ареной, и прячется вдали. mood: месяц, туман и свет в трещинах краснеют с каждой фазой. gust: порыв, песок летит от удара.
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.Balance)
local MeshKit = require(Shared.MeshKit)
local Props = require(Shared.Props)

local Waste = { ready = false }
local M = Enum.Material
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local add = Props.add
local sin, cos, rad, pi = math.sin, math.cos, math.rad, math.pi
local TAU = pi * 2
local hex = Color3.fromHex
local FEW = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
local BALL = Enum.PartType.Ball
local C = Balance.WBById.colossus.center
local R = Balance.WB.Plaza
local NEAR = 1300

local folder, base
local state = "none" -- none -> work -> done
local tinted, veils = {}, {} -- { деталь, какая краска, оттенок }, { дымка, место, сдвиг }
local wind, now, shown = 0, 0, false

local function at(deg, r, y)
	local a = rad(deg)
	local p = C + V(sin(a) * r, y or 0, -cos(a) * r)
	return CFrame.lookAt(p, V(C.X, p.Y, C.Z))
end

local CALM = { moon = hex("E9FAFF"), mist = hex("9FC2D8"), glow = hex("7FB8CC"), keep = hex("7FB8CC") }
local mood, from, to, moodK = table.clone(CALM), CALM, CALM, 1
local function tone(moon, mist, glow, keep)
	return { moon = hex(moon), mist = hex(mist), glow = hex(glow), keep = hex(keep) }
end
-- по фазам, четвёртая: ярость, пятая: пал, пустыня снова белая
Waste.MOODS = { tone("FFE4DC", "A88E9C", "FF5A60", "9A7C96"), tone("FF9A90", "8E5664", "FF3444", "B04A5A"), tone("FF4A50", "6E2A3A", "FF1E34", "D02840"), tone("FF1E30", "58101E", "FF2A3C", "FF2A3C"), CALM }

local function hill(f, cf, r, h, color)
	local p = add(f, V(r * 2, h * 2, r * 2), cf, color, M.Sand, { shape = BALL })
	p.CastShadow = false
	return p
end
local FAR = { soft = true, shadow = false }

local function around(f, solid, breathe)
	local rng = Random.new(12)
	-- гряда сразу за оградой и ряды дюн до горизонта. На севере, за спиной босса, ниже: там дворец
	for row, q in { { R + 34, 0.62, 16 }, { R + 92, 1.0, 14 }, { R + 190, 1.55, 11 }, { R + 330, 2.2, 9 } } do
		local n = FEW and math.ceil(q[3] * 0.6) or q[3]
		for i = 1, n do
			local deg = (i + row * 0.5) / n * 360 + rng:NextNumber(-6, 6)
			local off = math.abs((deg + 180) % 360 - 180)
			local k = q[2] * rng:NextNumber(0.85, 1.2) * (off < 30 and row > 1 and 0.62 or 1)
			local cf = at(deg, q[1] + rng:NextNumber(-10, 10), -2.4)
			if row == 1 and math.abs(deg % 360 - 180) < 16 then
				continue -- тут врата
			elseif solid then
				Props.put(f, i % 3 == 0 and "dune1" or "dune2", cf * A(0, rng:NextNumber(-0.3, 0.3) + ((i + row) % 3 == 0 and 0 or pi), 0), k, FAR)
			else
				hill(f, cf * CF(0, -2, 0), 46 * k, 13 * k, (i + row) % 3 == 0 and "D5D8E8" or "A6A8C2")
			end
			breathe()
		end
	end
	-- дворец и месяц за спиной босса
	local far = at(6, 860, -8)
	if solid then
		local p = Props.put(f, "palace1", far, 1.8, FAR)
		p.Material = M.Neon
		local rim = Props.put(f, "palace1rim", far, 1.8, FAR)
		rim.Material = M.Neon
		table.insert(tinted, { rim, "keep" })
		local moon = Props.put(f, "moon1", CFrame.lookAt(at(-26, 900, 330).Position, C) * A(0, 0, rad(20)), 82, FAR)
		moon.Material = M.Neon
		table.insert(tinted, { moon, "moon" })
	else
		add(f, V(300, 300, 300), far * CF(0, -70, 0), "4F6A86", M.SmoothPlastic, { shape = BALL })
		for i = 1, 13 do
			local a = 0.75 + (i - 1) / 12 * (TAU - 1.5)
			local p = add(f, V(18 * sin((i - 0.5) / 13 * pi) + 2, 30, 2), CFrame.lookAt(at(-26, 900, 330).Position, C) * A(0, 0, a + rad(20)) * CF(82, 0, 0), "E9FAFF", M.Neon)
			table.insert(tinted, { p, "moon" })
		end
	end
	breathe()
	-- туман у подножия
	for i = 0, FEW and 5 or 11 do
		local cf = at(i / (FEW and 6 or 12) * 360 + 9, R + 150 + i % 3 * 50, 12)
		local p = add(f, V(330, 26 + i % 3 * 10, 5), cf, "9FC2D8", M.SmoothPlastic, { t = 0.8 })
		p.CastShadow = false
		table.insert(tinted, { p, "mist" })
		table.insert(veils, { p, cf, i })
	end
end

-- что стоит у самой ограды: вещи великана, всё в полтора-три раза больше, чем в порту
local THINGS = {
	{ "bonemask1", "bonemask", -38, 22, 2.6 }, { "ribs1", "ribs", 44, 24, 3.1 }, { "ruin1", "ruin", 78, 20, 2.3 }, { "bonemask1", "bonemask", 116, 26, 2.0 }, { "ruin1", "ruin", -84, 22, 2.6 }, { "ribs1", "ribs", -122, 26, 2.7 },
	{ "whitegate1", "whitegate", 146, 26, 2.2 }, { "whitegate1", "whitegate", -150, 24, 2.0 }, { "whitegate1", "whitegate", 14, 40, 2.6 },
}
local function things(f, breathe)
	local rng = Random.new(5)
	for i, q in THINGS do
		if FEW and i > 6 then
			break
		end
		Props[q[2]](f, at(q[3], R + q[4], -1) * A(0, rng:NextNumber(-0.25, 0.25), 0), q[5])
		breathe()
	end
	for i = 0, FEW and 7 or 17 do
		local deg = i * 360 / (FEW and 8 or 18) + 11
		if math.abs(deg % 360 - 180) > 14 then
			Props.bare(f, at(deg, R + 15 + i % 3 * 6, -0.6), rng:NextNumber(1.5, 2.5), rng, FEW)
		end
		breathe()
	end
	-- трещины красного света у ограды: по ним видно фазу
	for i = 0, FEW and 11 or 27 do
		local deg = i * 360 / (FEW and 12 or 28) + rng:NextNumber(-3, 3)
		local p = add(f, V(rng:NextNumber(0.5, 1), 0.2, rng:NextNumber(9, 17)), at(deg, R - 3, 0.12) * A(0, rng:NextNumber(-0.7, 0.7), 0), "7FB8CC", M.Neon)
		p.CastShadow = false
		table.insert(tinted, { p, "glow" })
	end
end

function Waste.build()
	if state ~= "none" then
		return
	end
	base = workspace:FindFirstChild("Wastes")
	if not base then
		return
	end
	state = "work"
	task.spawn(function()
		local t0 = os.clock()
		local function breathe()
			if os.clock() - t0 > MeshKit.slice then
				task.wait()
				t0 = os.clock()
			end
		end
		local ok, err = pcall(function()
			local solid = Props.models.dune1 ~= nil
			local f = Instance.new("Folder")
			f.Name = "Wasteland"
			folder = f
			around(f, solid, breathe)
			things(f, breathe)
			for _, p in f:GetDescendants() do
				if p:IsA("BasePart") then
					p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
				end
			end
			-- дюны на месте: плиты гряды больше не нужны
			if solid then
				for _, p in base.Lite:GetChildren() do
					if p.Name == "Ridge" then
						p:Destroy()
					end
				end
			end
			-- песок до горизонта уходит вместе с украшениями: из порта его не видно
			local far = base:FindFirstChild("Desert")
			if far then
				far.Parent = f
			end
		end)
		state = "done"
		Waste.ready = ok
		moodK = 0
		if not ok then
			warn("wasteland: " .. tostring(err))
		end
	end)
end

-- nil: спокойная ночь
function Waste.mood(o)
	local new = o or CALM
	if new == to then
		return
	end
	from, to, moodK = table.clone(mood), new, 0
end
function Waste.gust(k)
	wind = math.min(1, math.max(wind, k))
end

function Waste.step(dt, cam)
	local near = (cam.CFrame.Position - C).Magnitude < NEAR
	if state == "none" then
		if near and Props.ready then
			Waste.build()
		end
		return
	elseif not folder or state ~= "done" then
		return
	end
	if near ~= shown then
		shown = near
		folder.Parent = near and workspace or nil
	end
	if not near then
		return
	end
	now += dt
	wind *= math.exp(-1.3 * dt)
	if moodK < 1 then
		moodK = math.min(1, moodK + dt / 1.6)
		for k, v in to do
			mood[k] = from[k]:Lerp(v, moodK)
		end
		for _, q in tinted do
			q[1].Color = mood[q[2]]
		end
	end
	-- дымка ползёт и поднимается от ударов
	for _, q in veils do
		local i = q[3]
		q[1].CFrame = q[2] * CF(sin(now * 0.07 + i) * 60, 4 * sin(now * 0.3 + i * 2) + 26 * wind, 0)
		q[1].Transparency = 0.82 + 0.05 * sin(now * 0.4 + i) - 0.22 * wind
	end
end

-- для тестов: собрать сразу и показать
function Waste.now()
	local keep = MeshKit.slice
	MeshKit.slice = 1e9
	Waste.build()
	MeshKit.slice = keep
	if folder then
		shown, folder.Parent = true, workspace
	end
	return folder
end

return Waste
