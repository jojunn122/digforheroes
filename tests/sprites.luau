-- Картинки в ударе Q у Rukko: с номерами и без них нет ошибок, картинки появляются и убираются.
-- Заодно Bloom: от удара Fx.glow растёт и потом возвращается к нулю.
-- Камера, цвет и полосы (Cine) после каждого скилла возвращаются к обычным, фигуры огня (Inferno) исчезают.
-- Саму картинку имитация не показывает. lune run tests/sprites.luau
local E = require("./env")
local game = E.load("DigForHeroes.rbxl")
E.join()
local V3, CF = E.env.Vector3, E.CF
local S = game.ReplicatedStorage.Shared
local Rig, Heroes, Shapes, Tex = E.req(S.Rig), E.req(S.Heroes), E.req(S.SkillShapes), E.req(S.Textures)
E.req(S.Balance)
game.Workspace.CurrentCamera.CFrame = CF.new(0, 1010, 20)
E.floorY = 1000
local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
local hero, base = Heroes.ById.Rukko, V3.new(0, 1000, 0)
local feet = CF.lookAt(base, base + V3.new(0, 0, -1))
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local FOV = game.Workspace.CurrentCamera.FieldOfView
local rig
local function tick(dt)
	E.now += dt
	local due = {}
	for i = #E.q, 1, -1 do if E.q[i].t <= E.now then table.insert(due, table.remove(E.q, i)) end end
	for _, q in due do
		local ok, err = coroutine.resume(q.c, table.unpack(q.a, 1, q.a.n))
		if not ok then bad += 1; print("ERR", err) end
	end
	local cfs = rig:step(dt, feet, 0)
	for i, p in rig.parts do p.CFrame = cfs[i] end
	Fx.step(dt)
	E.stepTweens()
end
local soft = false -- был ли мягкий дым
-- один удар; что было видно за всё время и что осталось в конце
local function cast(scale, i)
	i = i or 1
	rig = Rig.new(hero.look, Heroes.Elements[hero.element], scale)
	rig.model.Parent = game.Workspace
	tick(0.01)
	local sk, o = hero.skills[i], base + V3.new(0, 1.5, 0)
	local shapes = Shapes.make(sk.kind, sk.radius * scale, o, o + V3.new(0, 0, -12), E.Random.new(3), sk.len, sk)
	local wind, t0 = Shapes.delay(sk.kind), E.now
	Fx.blade(rig, sk.kind, shapes, wind, hero.id, "w" .. i, true)
	E.task.delay(wind, Fx.burst, shapes, Heroes.Elements[hero.element], sk.kind, hero.id, "s" .. i, true)
	local seen, most, peak = {}, 0, 0
	local function scan()
		local now = {}
		for _, d in game.Workspace.Fx:GetDescendants() do
			local id
			if d.ClassName == "ParticleEmitter" then
				id = d.Texture
			elseif d.ClassName == "ImageLabel" and d.Parent.Parent.CFrame.Position.Y < 5000 then
				id = d.Image
			end
			local n = id and string.match(tostring(id), "^rbxassetid://(%d)$")
			if n then now[n] = true; seen[n] = true end
			if id and string.find(tostring(id), "smoke_main", 1, true) then soft = true end
		end
		local vis = 0
		for _, p in game.Workspace.Fx:GetChildren() do if p.Transparency < 0.98 then vis += 1 end end
		most = math.max(most, vis)
		return now, vis
	end
	while E.now - t0 < 9 do tick(1 / 60); peak = math.max(peak, Fx.glow); scan() end
	check("glow rises, stays in 0..1, returns to 0", peak > 0.3 and peak <= 1 and Fx.glow == 0)
	local left, vis = scan()
	check("skill " .. i .. ": camera, colour and bars back to normal", Fx.Cine.idle() and game.Workspace.CurrentCamera.FieldOfView == FOV)
	check("skill " .. i .. ": no fire shapes left", select(4, Fx.Bonfire.count()) == 0)
	rig:destroy()
	return seen, most, left, vis
end
local function count(t) local n = 0; for _ in t do n += 1 end; return n end

for k in Tex.Lib do Tex.Lib[k] = "" end -- номера могут быть уже вписаны, а проверяем и без них
check("no ids: not ready", not Tex.ready())
local seen, old, _, vis = cast(1)
check("no ids: old effect, no pictures", count(seen) == 0 and old > 0)
check("no ids: nothing visible left", vis == 0)
for i = 2, 3 do
	local _, _, _, vis = cast(1, i)
	check("skill " .. i .. ": nothing visible left", vis == 0)
end
Tex.Lib.flame = "1"
check("one id is not enough", not Tex.ready())
for i, k in { "flame", "burst", "smoke", "ring", "cracks", "flare" } do Tex.Lib[k] = i % 2 == 0 and tostring(i) or "rbxassetid://" .. i end
check("all ids: ready", Tex.ready())
-- новые картинки пустые: огню это не мешает, а сами они не готовы
check("new pictures are asked by name", not Tex.ready({ "slash" }) and not Tex.ready({ "flame", "slash" }) and Tex.ready({ "flame", "smoke" }))
for i = 2, 3 do
	local seen, _, left, vis = cast(1, i)
	check("skill " .. i .. " with pictures: shown and gone", count(seen) >= 3 and not seen["2"] and not seen["3"] and count(left) == 0 and vis == 0)
end
for _, scale in { 1, 2 } do
	soft = false
	local seen, most, left, vis = cast(scale)
	-- burst и smoke нарисованы круглыми комьями, владелец просил их убрать (2026-12-27 и 2026-12-31): вместо них языки, взрыв земли и мягкий дым Roblox
	check("scale " .. scale .. ": 4 pictures and soft smoke shown", count(seen) == 4 and soft)
	check("scale " .. scale .. ": no round lumps", not seen["2"] and not seen["3"]) -- номера burst и smoke из строки выше
	check("scale " .. scale .. ": pictures and parts gone", count(left) == 0 and vis == 0)
	print("most visible parts", most, "old effect", old)
end
for e in E.errors do bad += 1; print("ERR", e) end
print("sprites test", bad == 0 and "PASS" or "FAIL")
