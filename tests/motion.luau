-- ТЕСТ ДВИЖЕНИЙ: удар виден в теле, а не только в эффектах. lune run tests/motion.luau [Герой]
-- Меряет каждый скилл (кроме катсцен) и ЛКМ у каждого героя, 60 кадров в секунду:
--   twist   корпус между замахом и ударом повернулся хотя бы на 35 градусов (quiet = true: герой нарочно почти неподвижен, Brannok и Selka)
--   speed   пик скорости кулака, ступни или клинка в ударе хотя бы в 4 раза выше средней в замахе
--   hold    поза удара держится от 0.06 с: бьющая часть почти стоит
--   snap    ни один сустав не прыгает: не больше 80 градусов за кадр
--   pose    силуэт удара у каждого скилла свой
local process = require("@lune/process")
local E = require("./env")
local ONLY = process.args[1]
local game = E.load(process.env.PLACE or "DigForHeroes.rbxl")
E.join()
local V3, CF = E.env.Vector3, E.CF
local S = game.ReplicatedStorage.Shared
local Rig, Heroes, Shapes = E.req(S.Rig), E.req(S.Heroes), E.req(S.SkillShapes)
local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
for _ = 1, 60 do E.step(0.05) end
E.floorY = 1000
local bad = 0
local TWIST, SPEED, HOLD, SNAP = 35, 4, 0.06, 80
local SCENES = { forge = true, moonfall = true, tsunami = true, reckon = true } -- катсцены не переделывались
local JOINTS = { "torso", "head", "armL", "armR", "foreL", "foreR", "legL", "legR", "shinL", "shinR" }
local DT = 1 / 60
local poses = {}

local function angle(a, b)
	local _, w = (a.Rotation:Inverse() * b.Rotation):ToAxisAngle()
	w = math.abs(w) % (2 * math.pi)
	return math.deg(math.min(w, 2 * math.pi - w))
end
-- поворот корпуса вокруг вертикали: и скручивание, и разворот всего тела
local function yawOf(rig)
	local d = rig.dancing or rig.jab
	if rig.clip and rig.clip.w then -- запись из Blender (Azure Slash): углов позы нет, меряем по самому корпусу
		local l = rig.frames.torso.LookVector
		return math.deg(math.atan2(-l.X, -l.Z))
	end
	local P = rig.lastDance
	if rig.jab then P = rig.lastP end
	return P and math.deg((P.tw or 0) + (P.yaw or 0)) or 0
end

local function measure(name, rig, go, hitAt, toolName, quiet, stop)
	local pos = CF.new(0, 1000, 0)
	for _ = 1, 40 do rig:step(DT, pos, 0) end
	local yaw0 = rig.lastP and math.deg(rig.lastP.tw or 0) or 0 -- стойка до замаха
	go()
	local d = rig.dancing or rig.jab
	local keys = d.keys
	hitAt, toolName, quiet = keys.hit or hitAt, keys.tool or toolName, keys.quiet or quiet
	local frames, last, worst, worstAt = {}, nil, 0, ""
	for i = 1, math.ceil((stop or hitAt + 1.2) / DT) do
		rig:step(DT, pos, 0)
		local J = rig.frames
		local now = {}
		for _, j in JOINTS do
			if J[j] then
				now[j] = J[j]
				if last and last[j] then
					local a = angle(last[j], J[j])
					if a > worst then worst, worstAt = a, string.format("%s at %.2f", j, i * DT) end
				end
			end
		end
		last = now
		local tool
		if toolName == "blade" then
			local h = J.handR; tool = h and (h * CF.new(0, 0, -2 * rig.scale)).Position
		elseif toolName == "bladeL" then
			local h = J.handL; tool = h and (h * CF.new(0, 0, -2 * rig.scale)).Position
		elseif toolName == "bis" then tool = rig:bisTip(1).Position
		else tool = (J[toolName] or J[toolName:gsub("fist", "fore")]) * CF.new(0, -0.3 * rig.scale, 0); tool = tool.Position end
		frames[i] = { t = i * DT, tool = tool, yaw = yawOf(rig) }
	end
	local v = {}
	for i = 2, #frames do v[i] = (frames[i].tool - frames[i - 1].tool).Magnitude / DT end
	v[1] = v[2] or 0
	-- замах: от начала до последней десятой перед ударом
	local sum, n, peak = 0, 0, 0
	local lo, hi = yaw0, yaw0
	local cut = hitAt - math.max(0.1, (hitAt - (keys.from or 0)) * 0.15)
	for i, f in frames do
		-- from: до него было другое действие (Bramble сначала ставит рогатку)
		if f.t < cut and f.t >= (keys.from or 0) or i == 1 and not keys.from then sum += v[i]; n += 1 end
		if f.t < hitAt - 0.03 or i == 1 then lo, hi = math.min(lo, f.yaw), math.max(hi, f.yaw) end
		if math.abs(f.t - hitAt) < 0.13 then peak = math.max(peak, v[i]) end
	end
	local at = frames[math.clamp(math.floor(hitAt / DT + 0.5) + 1, 1, #frames)]
	local twist = math.max(math.abs(at.yaw - lo), math.abs(at.yaw - hi))
	for i, f in frames do if f.t >= hitAt and f.t < hitAt + 0.1 then twist = math.max(twist, math.abs(f.yaw - lo), math.abs(f.yaw - hi)) end end
	local slow = sum / math.max(1, n)
	-- самая длинная остановка сразу после удара
	local run, best = 0, 0
	for i, f in frames do
		if f.t > hitAt - 0.02 and f.t < hitAt + 0.35 then
			if v[i] < peak * 0.16 then run += DT; best = math.max(best, run) else run = 0 end
		end
	end
	local short = hitAt < 0.1 -- ЛКМ: замаха почти нет, его роль играет кадр перед ударом
	local ok1 = quiet or twist >= TWIST
	local ok2 = short or keys.quick or peak >= SPEED * slow -- quick: удар из серии нажатий, замах 0.15 с, как в ЛКМ
	local ok3 = short or best >= HOLD - 0.001
	local ok4 = worst <= SNAP
	local ok = ok1 and ok2 and ok3 and ok4
	if not ok then bad += 1 end
	print(string.format("%s %-34s twist %4.0f%s  speed x%-5.1f%s hold %.2f%s  most turn %3.0f%s", ok and "ok " or "BAD", name, twist, ok1 and (quiet and "q" or " ") or "!", peak / math.max(0.01, slow), ok2 and " " or "!", best, ok3 and " " or "!", worst, ok4 and " " or "! " .. worstAt))
end

for _, hero in Heroes.List do
	if ONLY and hero.id ~= ONLY then continue end
	local function new() return Rig.new(hero.look, Heroes.Elements[hero.element], hero.size or 1) end
	if hero.look.crew then
		local rig = new()
		for k = 1, 2 do
			measure(hero.id .. " LMB " .. k, rig, function() rig:punch() end, 0.07, "fistR", false, 0.3)
			for _ = 1, 30 do rig:step(DT, CF.new(0, 1000, 0), 0) end
		end
		rig:destroy()
	end
	for i, sk in hero.skills do
		if SCENES[sk.kind] then continue end
		local rig = new()
		local o = V3.new(0, 1003, 0)
		local shapes = Shapes.make(sk.kind, sk.radius, o, o + V3.new(0, -3, -14), E.Random.new(3), sk.len, sk)
		local wind = Shapes.delay(sk.kind)
		measure(hero.id .. " " .. sk.name, rig, function()
			Fx.blade(rig, sk.kind, shapes, wind, hero.id, "w" .. i, true)
			-- поза удара: углы корпуса, рук и ног. Двух одинаковых быть не должно
			local keys = rig.dancing.keys
			local P = Rig.Moves.pose(keys, keys.hit or wind)
			local row = {}
			for _, f in { "y", "lean", "tw", "flip", "yaw", "roll", "lL", "lR", "sL", "sR", "kL", "kR", "aL", "aR", "oL", "oR", "eL", "eR" } do table.insert(row, P[f] or 0) end
			-- удар записан в Blender: в танце только пустая подложка, сравниваем саму запись (кисть с мечом в миг удара)
			local clip = keys.clip
			if clip then
				local hand = E.req(E.game.ReplicatedStorage.Shared.AzureClip).hand({ name = (clip.set or "") .. "Ground", pitch = 0 }, keys.hit or wind)
				for _, x in { hand:GetComponents() } do table.insert(row, x) end
			end
			table.insert(poses, { hero.id .. " " .. sk.name, row })
		end, wind, "fistR", false)
		rig:destroy()
	end
end
-- СЕРИЯ ЛКМ: держит кнопку, удар каждые 0.28 с, потом отпустил. Каждый удар начинается из середины прошлого: ни рывка, ни раскрутки обратно
for _, hero in Heroes.List do
	if hero.look.crew ~= "tazo" or ONLY and hero.id ~= ONLY then continue end
	for _, low in { false, true } do
		local rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
		local pos = CF.new(0, 1000, 0)
		for _ = 1, 40 do rig:step(DT, pos, 0) end
		local last, worst, at, next, hits, seen, spin = {}, 0, "", 0, 0, {}, 0
		for i = 0, math.ceil(3.6 / DT) do
			local t = i * DT
			if t >= next and t < 2.3 then next += 0.28; hits += 1; rig:punch(low and V3.new(0, 996, -1) or nil); seen[rig.combo] = true end
			rig:step(DT, pos, 0)
			for _, j in JOINTS do
				local a = last[j] and angle(last[j], rig.frames[j]) or 0
				if a > worst then worst, at = a, string.format("%s at %.2f, hit %d", j, t, rig.combo) end
				last[j] = rig.frames[j]
			end
			if t > 3 then spin = math.max(spin, math.abs(rig.lastP.yaw or 0) + math.abs(rig.lastP.roll or 0)) end
		end
		local ok = worst <= 88 and #seen == rig.comboN and spin < 0.05 and not rig.jab
		if not ok then bad += 1 end
		print(string.format("%s %s LMB chain%s %d hits, %d kinds  most turn %3.0f (%s)", ok and "ok " or "BAD", hero.id, low and " down" or "", hits, #seen, worst, at))
		rig:destroy()
	end
end
for i, a in poses do
	for j = i + 1, #poses do
		local d = 0
		for k = 1, math.max(#a[2], #poses[j][2]) do d += math.abs((a[2][k] or 0) - (poses[j][2][k] or 0)) end
		if d < 2.2 then bad += 1; print(string.format("BAD the same pose (%.1f): %s and %s", d, a[1], poses[j][1])) end
	end
end
for e in E.errors do bad += 1; print("ERR", e) end
print("motion test " .. (bad == 0 and "PASS" or "FAIL " .. bad))
if bad > 0 then process.exit(1) end
