-- Мини-движок для проверки: виртуальное время, события, сеть, физика падения
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local E = { now = 0, errors = {}, log = {} }
local Inst, V3 = roblox.Instance, roblox.Vector3
local RCF = roblox.CFrame
local CF = { new = RCF.new, identity = RCF.new(0, 0, 0), Angles = RCF.Angles, fromAxisAngle = RCF.fromAxisAngle, lookAt = function(a, b, up)
	local f = (b - a).Unit; local r = f:Cross(up or V3.yAxis).Unit; local u = r:Cross(f)
	return RCF.new(a.X, a.Y, a.Z, r.X, u.X, -f.X, r.Y, u.Y, -f.Y, r.Z, u.Z, -f.Z)
end, fromMatrix = function(a, x, y, z)
	-- зеркальный поворот: имитация его терпит, а в Studio деталь встаёт как попало (роза ветров, 2027-01-02)
	if z and x:Cross(y):Dot(z) < 0 then
		local at = debug.info(2, "s") .. ":" .. debug.info(2, "l")
		E.mirror = E.mirror or {}
		if not E.mirror[at] then E.mirror[at] = true; print("ERR mirrored CFrame.fromMatrix " .. at) end
	end
	z = z or x:Cross(y).Unit
	return RCF.new(a.X, a.Y, a.Z, x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z)
end }
E.CF = CF

-- планировщик
local queue = {}
local function report(co, err)
	local msg = tostring(err) .. "\n" .. debug.traceback(co)
	if not E.errors[msg] then E.errors[msg] = 0; print("ERROR @" .. string.format("%.2f", E.now), msg) end
	E.errors[msg] += 1
end
local function resume(co, ...)
	local r = table.pack(coroutine.resume(co, ...))
	if not r[1] then report(co, r[2]) end
end
local function asThread(f) return type(f) == "thread" and f or coroutine.create(f) end
local T = {}
function T.spawn(f, ...) local c = asThread(f); resume(c, ...); return c end
function T.defer(f, ...) local c = asThread(f); table.insert(queue, { t = E.now, c = c, a = table.pack(...) }); return c end
function T.delay(d, f, ...) local c = asThread(f); table.insert(queue, { t = E.now + (d or 0), c = c, a = table.pack(...) }); return c end
function T.wait(d) local s = E.now; table.insert(queue, { t = E.now + math.max(d or 0, 1/60), c = coroutine.running(), a = table.pack() }); coroutine.yield(); return E.now - s end
E.task = T

local function signal()
	local s = { fns = {} }
	function s:Connect(f) local c = { f = f, Connected = true }; table.insert(s.fns, c); function c:Disconnect() c.Connected = false; local i = table.find(s.fns, c); if i then table.remove(s.fns, i) end end; return c end
	function s:Once(f) return s:Connect(f) end
	function s:Fire(...) for _, c in table.clone(s.fns) do T.spawn(c.f, ...) end end
	return s
end
E.signal = signal
-- сигналы по объектам (ключ — объект; userdata сравниваются по ==, поэтому линейный поиск по id-атрибуту)
local store = {}
local ids = 0
local function idOf(i)
	local id = i:GetAttribute("__id")
	if not id then ids += 1; id = ids; i:SetAttribute("__id", id) end
	return id
end
E.idOf = idOf
local function sig(i, name)
	local id = idOf(i)
	store[id] = store[id] or {}
	store[id][name] = store[id][name] or signal()
	return store[id][name]
end
E.sig = sig
local function implSig(class, name) roblox.implementProperty(class, name, function(i) return sig(i, name) end) end
for class, names in {
	Players = { "PlayerAdded", "PlayerRemoving" }, Player = { "CharacterAdded" }, RunService = { "Heartbeat", "RenderStepped", "Stepped", "PreRender" },
	UserInputService = { "InputBegan", "InputChanged", "InputEnded", "TouchTapInWorld" }, TextBox = { "FocusLost" }, GuiObject = { "InputBegan", "InputEnded", "MouseEnter", "MouseLeave" }, GuiButton = { "Activated", "MouseButton1Down", "MouseButton1Up" },
	MarketplaceService = { "PromptGamePassPurchaseFinished" }, Humanoid = { "Died" }, Instance = { "DescendantAdded", "Destroying", "ChildAdded" },
	RemoteEvent = { "OnServerEvent", "OnClientEvent" }, UnreliableRemoteEvent = { "OnClientEvent" },
	BindableEvent = { "Event" }, ProximityPrompt = { "Triggered", "PromptShown", "PromptHidden" }, ProximityPromptService = { "PromptShown", "PromptHidden", "PromptTriggered" },
} do for _, n in names do implSig(class, n) end end

local sv = {} -- доп. свойства
local function implProp(class, name, default)
	roblox.implementProperty(class, name, function(i) local v = sv[idOf(i)]; v = v and v[name]; if v == nil then return default end; return v end,
		function(i, v) local id = idOf(i); sv[id] = sv[id] or {}; sv[id][name] = v end)
end
implProp("Player", "Character", nil); implProp("Player", "DisplayName", "Tester"); implProp("Player", "UserId", 123)
implProp("Players", "LocalPlayer", nil); implProp("Workspace", "CurrentCamera", nil); implProp("Camera", "ViewportSize", roblox.Vector2.new(1280, 720))
implProp("UserInputService", "TouchEnabled", E.touch or false); implProp("UserInputService", "MouseEnabled", true)
implProp("ViewportFrame", "CurrentCamera", nil); implProp("BasePart", "AssemblyLinearVelocity", V3.zero)

-- E.body = E.r15: персонаж с телом R15, суставами Motor6D и волосами, как у живого игрока
function E.r15(m, root)
	local made = { HumanoidRootPart = root }
	local function limb(name, size, from, c0, c1)
		local p = Inst.new("Part"); p.Name, p.Size, p.Color = name, size, roblox.Color3.fromHex("C08A60"); p.Parent = m
		p.CFrame = made[from].CFrame * c0 * c1:Inverse()
		made[name] = p
		local j = Inst.new("Motor6D"); j.Name, j.Part0, j.Part1, j.C0, j.C1 = name .. "Joint", made[from], p, c0, c1; j.Parent = p; j.Transform = CF.new(0, 0, 0)
	end
	local at = CF.new
	limb("LowerTorso", V3.new(2, 0.4, 1), "HumanoidRootPart", at(0, -1, 0), at(0, -0.2, 0))
	limb("UpperTorso", V3.new(2, 1.6, 1), "LowerTorso", at(0, 0.2, 0), at(0, -0.8, 0))
	limb("Head", V3.new(1.2, 1.2, 1.2), "UpperTorso", at(0, 0.8, 0), at(0, -0.6, 0))
	for side, x in { Left = -1, Right = 1 } do
		limb(side .. "UpperArm", V3.new(1, 1.2, 1), "UpperTorso", at(x, 0.56, 0), at(-x * 0.5, 0.4, 0))
		limb(side .. "LowerArm", V3.new(1, 1, 1), side .. "UpperArm", at(0, -0.33, 0), at(0, 0.26, 0))
		limb(side .. "Hand", V3.new(1, 0.3, 1), side .. "LowerArm", at(0, -0.5, 0), at(0, 0.12, 0))
		limb(side .. "UpperLeg", V3.new(1, 1.2, 1), "LowerTorso", at(x * 0.5, -0.2, 0), at(0, 0.42, 0))
		limb(side .. "LowerLeg", V3.new(1, 1.2, 1), side .. "UpperLeg", at(0, -0.4, 0), at(0, 0.38, 0))
		limb(side .. "Foot", V3.new(1, 0.3, 1), side .. "LowerLeg", at(0, -0.55, 0), at(0, 0.1, 0))
	end
	local a = Inst.new("Accessory"); a.Name = "Hair"; a.Parent = m
	local h = Inst.new("Part"); h.Name, h.Size, h.Color = "Handle", V3.new(1.4, 0.7, 1.4), roblox.Color3.fromHex("4A2A18"); h.CFrame = made.Head.CFrame * at(0, 0.6, 0); h.Parent = a
	local w = Inst.new("Weld"); w.Part0, w.Part1, w.C0, w.C1 = h, made.Head, at(0, 0, 0), at(0, 0.6, 0); w.Parent = h
	root.Transparency = 1
end

-- E.body = E.r6: старое тело из шести частей
function E.r6(m, root)
	local at = CF.new
	local function limb(name, size, from, c0, c1)
		local p = Inst.new("Part"); p.Name, p.Size, p.Color = name, size, roblox.Color3.fromHex("C08A60"); p.Parent = m
		p.CFrame = from.CFrame * c0 * c1:Inverse()
		local j = Inst.new("Motor6D"); j.Name, j.Part0, j.Part1, j.C0, j.C1 = name .. "Joint", from, p, c0, c1; j.Parent = p; j.Transform = CF.new(0, 0, 0)
		return p
	end
	local turn = CF.Angles(0, math.pi / 2, 0) -- у настоящего R6 суставы рук и ног повёрнуты
	local torso = limb("Torso", V3.new(2, 2, 1), root, at(0, 0, 0), at(0, 0, 0))
	local head = limb("Head", V3.new(1.2, 1.2, 1.2), torso, at(0, 1, 0), at(0, -0.6, 0))
	for side, x in { Left = -1, Right = 1 } do
		limb(side .. " Arm", V3.new(1, 2, 1), torso, at(x, 0.5, 0) * turn, at(-x * 0.5, 0.5, 0) * turn)
		limb(side .. " Leg", V3.new(1, 2, 1), torso, at(x * 0.5, -1, 0) * turn, at(0, 1, 0) * turn)
	end
	root.Transparency = 1
end

-- у настоящего скина R15 суставы зовутся так: по этим именам катсцена Hodrek узнаёт R15
function E.name15(ch)
	local real = { LowerTorso = "Root", UpperTorso = "Waist", Head = "Neck" }
	for _, s in { "Left", "Right" } do for part, j in { UpperArm = "Shoulder", LowerArm = "Elbow", Hand = "Wrist", UpperLeg = "Hip", LowerLeg = "Knee", Foot = "Ankle" } do real[s .. part] = s .. j end end
	for _, d in ch:GetDescendants() do if d.ClassName == "Motor6D" and real[d.Parent.Name] then d.Name = real[d.Parent.Name] end end
end

-- суставы двигают части скина, как в игре: часть = откуда * C0 * Transform * C1 обратно.
-- E.skinMoves = true: каждый кадр у персонажа игрока. Без этого рука скина стоит на месте, и тест не видит, что она крутится
function E.pullBody(m)
	local todo, done = {}, {}
	for _, j in m:GetDescendants() do if j.ClassName == "Motor6D" and j.Part0 and j.Part1 then table.insert(todo, j) end end
	local root = m:FindFirstChild("HumanoidRootPart")
	done[root.Name] = root.CFrame
	for _ = 1, #todo do
		local moved = false
		for _, j in todo do
			local a, b = j.Part0, j.Part1
			if done[a.Name] and not done[b.Name] then
				local cf = done[a.Name] * j.C0 * (j.Transform or CF.new(0, 0, 0)) * j.C1:Inverse()
				b.CFrame, done[b.Name], moved = cf, cf, true
			end
		end
		if not moved then break end
	end
end

local function deepcopy(v) -- RemoteEvent копирует таблицы и проверяет их
	if type(v) ~= "table" then
		if type(v) == "function" then error("function through remote") end
		return v
	end
	local out, n, hasStr, hasNum = {}, #v, false, false
	for k, x in v do
		if type(k) == "string" then hasStr = true elseif type(k) == "number" then hasNum = true else error("bad key type through remote: " .. type(k)) end
		out[k] = deepcopy(x)
	end
	if hasStr and hasNum then error("mixed table through remote") end
	return out
end
E.traffic = 0
local function fire(i, name, ...)
	local a = table.pack(...)
	for k = 1, a.n do a[k] = deepcopy(a[k]) end
	E.traffic += 1
	T.delay(0.05, function() sig(i, name):Fire(table.unpack(a, 1, a.n)) end)
end
for _, c in { "RemoteEvent", "UnreliableRemoteEvent" } do
	-- E.ears: игроков несколько, и каждый слышит только своё ([игрок] = функция, получает имя события сети и аргументы)
	roblox.implementMethod(c, "FireClient", function(i, player, ...)
		if E.ears then
			local k, a = E.ears[player], table.pack(...)
			return k and T.delay(0.05, function() k(i.Name, table.unpack(a, 1, a.n)) end)
		end
		fire(i, "OnClientEvent", ...)
	end)
end
-- загрузка картинок: E.lost = { [номер] = true } не приезжают
roblox.implementMethod("ContentProvider", "PreloadAsync", function(_, list, fn)
	for _, o in list do if fn then fn(o.Image, E.lost and E.lost[o.Image] and roblox.Enum.AssetFetchStatus.Failure or roblox.Enum.AssetFetchStatus.Success) end end
end)
roblox.implementMethod("RemoteEvent", "FireServer", function(i, ...) fire(i, "OnServerEvent", E.player, ...) end)
roblox.implementMethod("Instance", "WaitForChild", function(i, n, t)
	local s = E.now
	while true do
		local c = i:FindFirstChild(n); if c then return c end
		if t and E.now - s > t then return nil end
		if E.now - s > 20 then error("Infinite yield on " .. i:GetFullName() .. ":" .. n) end
		T.wait(0.03)
	end
end)
roblox.implementMethod("Instance", "GetPropertyChangedSignal", function(i, n) return sig(i, "prop" .. n) end)
roblox.implementMethod("Players", "GetPlayers", function() return E.everyone and table.clone(E.everyone) or E.player and { E.player } or {} end)
roblox.implementMethod("Players", "GetPlayerByUserId", function(_, id)
	for _, p in E.everyone or {} do if p.UserId == id then return p end end
	return not E.everyone and E.player or nil
end)
roblox.implementMethod("Player", "Kick", function(_, m) error("KICK " .. m) end)
roblox.implementMethod("Player", "LoadCharacter", function(p)
	if p.Character then p.Character:Destroy() end
	local m = Inst.new("Model"); m.Name = "Char"
	local r = Inst.new("Part"); r.Name = "HumanoidRootPart"; r.Size = V3.new(2, 2, 1); r.CFrame = CF.new(0, 1010, 0); r.AssemblyLinearVelocity = V3.zero; r.Parent = m
	local h = Inst.new("Humanoid"); h.HipHeight = 2; h.CameraOffset = V3.new(0, 0, 0); h.RigType = roblox.Enum.HumanoidRigType.R15; h.Parent = m
	if E.body then E.body(m, r) end
	m.Parent = E.game:GetService("Workspace"); p.Character = m
	sig(p, "CharacterAdded"):Fire(m)
end)
roblox.implementMethod("PVInstance", "PivotTo", function(i, cf) i:FindFirstChild("HumanoidRootPart").CFrame = cf end)
roblox.implementMethod("Humanoid", "GetState", function() return E.state or roblox.Enum.HumanoidStateType.Running end)
roblox.implementMethod("Humanoid", "SetStateEnabled", function(i, st, on) E.states = E.states or {}; E.states[st.Name] = on end)
roblox.implementMethod("RunService", "UnbindFromRenderStep", function() end)
roblox.implementMethod("RunService", "IsStudio", function() return E.studio ~= false end)
roblox.implementMethod("DataStoreService", "GetDataStore", function() if E.noStore then error("must publish") end; return { GetAsync = function(_, k) return E.saved end, SetAsync = function(_, k, v) E.saved = deepcopy(v) end } end)
roblox.implementMethod("MarketplaceService", "UserOwnsGamePassAsync", function() return false end)
roblox.implementMethod("MarketplaceService", "PromptGamePassPurchase", function() end)
roblox.implementMethod("DataModel", "BindToClose", function(_, f) E.onClose = f end)
roblox.implementMethod("StarterGui", "SetCoreGuiEnabled", function() end)
roblox.implementMethod("GuiService", "GetGuiInset", function() return roblox.Vector2.new(0, 36) end)
roblox.implementMethod("UserInputService", "GetMouseLocation", function() return E.mouse or roblox.Vector2.new(640, 400) end)
roblox.implementMethod("UserInputService", "GetLastInputType", function() return E.touch and roblox.Enum.UserInputType.Touch or roblox.Enum.UserInputType.MouseMovement end)
roblox.implementMethod("Sound", "Play", function() end)
roblox.implementMethod("ParticleEmitter", "Emit", function(e, n) if E.emit then E.emit(e, n) end end)
roblox.implementMethod("Trail", "Clear", function() end)
roblox.implementMethod("Model", "ScaleTo", function(m, k) for _, p in m:GetDescendants() do if p:IsA("BasePart") then p.Size *= k end end end)
roblox.implementMethod("BindableEvent", "Fire", function(i, ...) sig(i, "Event"):Fire(...) end)
for _, n in { "Stop", "Pause" } do roblox.implementMethod("Sound", n, function(i) i.Playing = false end) end
roblox.implementMethod("Debris", "AddItem", function(_, i, t) T.delay(t, function() i:Destroy() end) end)
-- теги ставит сама Lune (part:AddTag), а списка по тегу у неё нет: ищем среди блоков делянок, раз за шаг
local tags = {} -- [тег] = { at, list }
roblox.implementMethod("CollectionService", "GetTagged", function(_, name)
	local tagged = tags[name] and tags[name].at == E.now and tags[name].list
	if not tagged then
		tagged = {}; tags[name] = { at = E.now, list = tagged }
		local plots = E.game:GetService("Workspace"):FindFirstChild("Plots")
		for _, plot in plots and plots:GetChildren() or {} do
			local f = plot:FindFirstChild("Blocks")
			for _, p in f and f:GetChildren() or {} do if p:HasTag(name) then table.insert(tagged, p) end end
		end
	end
	return table.clone(tagged)
end)
local tws = {}
roblox.implementMethod("TweenService", "Create", function(_, o, info, props)
	return { Play = function()
		local st = {}
		for k in props do st[k] = o[k] end
		table.insert(tws, { o = o, st = st, to = props, t0 = E.now, t = info.t })
	end }
end)
local function stepTweens()
	for i = #tws, 1, -1 do
		local w = tws[i]
		local a = math.clamp((E.now - w.t0) / w.t, 0, 1)
		local k = 1 - (1 - a) ^ 2
		pcall(function() for p, v in w.to do local s0 = w.st[p]
			w.o[p] = type(v) == "number" and s0 + (v - s0) * k or s0:Lerp(v, k) end end)
		if a >= 1 then table.remove(tws, i) end
	end
end
E.stepTweens = stepTweens
-- E.cursor: точка в мире, на которую бот навёл мышь (nil: середина экрана, то есть сам герой)
roblox.implementMethod("Camera", "ViewportPointToRay", function(c, x, y) if E.pixel then return E.pixel(c, x, y) end; return { Origin = c.CFrame.Position, Direction = E.cursor and (E.cursor - c.CFrame.Position).Unit or c.CFrame.LookVector } end)
roblox.implementMethod("WorldRoot", "BulkMoveTo", function(_, parts, cfs)
	assert(#parts == #cfs, "BulkMoveTo size mismatch")
	if E.skipRigs then return end
	for i, p in parts do p.CFrame = cfs[i] end
end)
-- E.inBox(cf, размер): какие детали в коробке. Тест, которому это нужно, отвечает сам
roblox.implementMethod("WorldRoot", "GetPartBoundsInBox", function(_, cf, size) return E.inBox and E.inBox(cf, size) or {} end)
-- EditableMesh: хранит треугольники, чтобы их могли нарисовать film.luau и shot.luau, и ругается на неверные номера.
-- E.noMesh (NOMESH=1): как в игре, где Mesh API выключен
E.noMesh = require("@lune/process").env.NOMESH ~= nil
E.meshes, E.meshLive = {}, 0
-- МЕСТО ДЛЯ СЕТОК, как у игрока в Studio: 8 пустых EditableMesh, девятая выходит nil. Копия постоянного размера стоит по числу точек и граней.
-- E.meshUsed, E.meshPeak: сколько занято и сколько было самое большее. NOFIXED=1: копии не выходят (худший случай)
E.meshRoom, E.meshUsed, E.meshPeak, E.meshNil = 8, 0, 0, 0
local function room(d) E.meshUsed += d; E.meshPeak = math.max(E.meshPeak, E.meshUsed) end
local EM = {}
EM.__index = EM
local function need(ok, why) if not ok then error("EditableMesh: " .. why, 3) end end
function EM:AddVertex(p) need(typeof(p) == "Vector3" and p == p, "bad position"); table.insert(self.v, p); return #self.v end
function EM:AddNormal(n) -- без числа: нормаль считается сама по форме сетки, у общей вершины она гладкая
	if n == nil then self.auto = true; table.insert(self.n, false); return #self.n end
	need(typeof(n) == "Vector3" and math.abs(n.Magnitude - 1) < 0.01, "bad normal"); table.insert(self.n, n); return #self.n
end
function EM:AddColor(c, a) need(typeof(c) == "Color3" and type(a) == "number", "bad color"); table.insert(self.c, c); return #self.c end
function EM:AddTriangle(a, b, c)
	need(self.v[a] and self.v[b] and self.v[c] and a ~= b and b ~= c and a ~= c, "bad vertex id"); need(#self.f < 20000, "too many triangles")
	table.insert(self.f, { a, b, c }); return #self.f
end
function EM:SetFaceNormals(f, ids) need(self.f[f] and #ids == 3 and self.n[ids[1]] ~= nil and self.n[ids[2]] ~= nil and self.n[ids[3]] ~= nil, "bad normal ids"); self.f[f].n = ids end
function EM:SetFaceColors(f, ids) need(self.f[f] and #ids == 3 and self.c[ids[1]] and self.c[ids[2]] and self.c[ids[3]], "bad color ids"); self.f[f].c = ids end
-- точку сдвинули в готовой сетке: v0 хранит, как было
function EM:SetPosition(i, p)
	need(self.v[i] and typeof(p) == "Vector3" and p == p, "bad position"); need(not self.dead, "destroyed")
	self.v0 = self.v0 or table.clone(self.v); self.moved = self.moved or {}
	self.v[i] = p; self.moved[i] = p ~= self.v0[i] or nil; self.ver = (self.ver or 0) + 1
end
-- пачками (BatchAdd и остальные): номера нормалей начинаются с миллиона, цветов с двух, граней с четырёх, чтобы вид был понятен по номеру
function EM:BatchAdd(kind, list, alpha)
	need(not self.dead, "destroyed")
	local out = table.create(#list)
	if kind == "Face" then
		need(#self.f + #list <= 20000, "too many triangles")
		for i, f in list do need(#f == 3 and f[1] ~= f[2] and f[2] ~= f[3] and f[1] ~= f[3] and self.v[f[1]] and self.v[f[2]] and self.v[f[3]], "bad face"); table.insert(self.f, f); out[i] = 4e6 + #self.f end
		return out
	end
	local t = kind == "Vertex" and self.v or kind == "Normal" and self.n or kind == "Color" and self.c or error("bad kind")
	local base = kind == "Vertex" and 0 or kind == "Normal" and 1e6 or 2e6
	need(kind ~= "Vertex" or #t + #list <= 60000, "too many vertices"); need(kind ~= "Color" or alpha and #alpha == #list, "no alphas")
	for i, q in list do
		need(typeof(q) == (kind == "Color" and "Color3" or "Vector3") and (kind == "Color" or q == q), "bad value")
		need(kind ~= "Normal" or math.abs(q.Magnitude - 1) < 0.02, "bad normal"); table.insert(t, q); out[i] = base + #t
	end
	return out
end
function EM:BatchSetFaceAttributes(ids, list)
	need(#ids == #list, "length")
	local color = list[1][1] >= 2e6
	for i, id in ids do local f, q = self.f[id - 4e6], list[i]; need(f and #q == 3, "bad face"); if color then f.c = { q[1] - 2e6, q[2] - 2e6, q[3] - 2e6 } else f.n = { q[1] - 1e6, q[2] - 1e6, q[3] - 1e6 } end end
end
function EM:BatchSetValues(ids, list)
	need(not self.dead, "destroyed"); need(#ids == #list, "length")
	self.v0 = self.v0 or table.clone(self.v); self.moved = self.moved or { true }; self.batch = true
	for i, id in ids do local q = list[i]; need(id < 1e6 and q == q, "bad position"); self.v[id] = q end
	self.ver = (self.ver or 0) + 1
end
function EM:Destroy() need(not self.dead, "destroyed twice"); self.dead = true; E.meshLive -= 1; room(-(self.cost or 1)) end
function EM:GetVertices() local out = {}; for i in self.v do out[i] = i end; return out end
function EM:GetPosition(i) need(self.v[i], "bad vertex id"); return self.v[i] end
-- OWNMESH=1: сетки ведёт сам запускающий (awakening/tools/film.luau)
if not require("@lune/process").env.OWNMESH then
roblox.implementMethod("HttpService", "JSONDecode", function(_, s) return require("@lune/serde").decode("json", s) end)
roblox.implementMethod("ParticleEmitter", "Clear", function(e) if E.clear then E.clear(e) end end)
implProp("BasePart", "LocalTransparencyModifier", 0)
roblox.implementMethod("AssetService", "CreateEditableMesh", function()
	if E.noMesh then error("Mesh APIs are not enabled") end
	if E.meshUsed + 1 > E.meshRoom + 1e-6 then E.meshNil += 1; return nil end
	E.meshLive += 1; room(1)
	return setmetatable({ v = {}, n = {}, c = {}, f = {} }, EM)
end)
roblox.implementMethod("AssetService", "CreateEditableMeshAsync", function(_, c, o)
	need(c.mesh and not c.mesh.dead and o.FixedSize, "no source")
	if require("@lune/process").env.NOFIXED then error("not available") end
	local m = c.mesh
	local cost = math.max(#m.v / 60000, #m.f / 20000)
	if E.meshUsed + cost > E.meshRoom then return nil end
	E.meshLive += 1; room(cost)
	local function two(t) local r = {}; for i, q in t do r[i] = type(q) == "table" and table.clone(q) or q end; return r end
	return setmetatable({ v = table.clone(m.v), n = table.clone(m.n), c = table.clone(m.c), f = two(m.f), cost = cost, auto = m.auto }, EM)
end)
roblox.implementMethod("AssetService", "CreateDataModelContentAsync", function(_, c) if E.meshSlow then T.wait(0.02) end; return "Success", { mesh = c.mesh } end)
roblox.implementMethod("AssetService", "CreateMeshPartAsync", function(_, c, o)
	need(c.mesh and not c.mesh.dead and #c.mesh.f > 0, "empty content")
	need(o.CollisionFidelity and o.RenderFidelity, "no fidelity")
	c.mesh.v0, c.mesh.moved = nil, nil -- отсчёт движения точек: с этого мига
	local lo, hi = c.mesh.v[1], c.mesh.v[1]
	for _, p in c.mesh.v do lo, hi = lo:Min(p), hi:Max(p) end
	table.insert(E.meshes, { m = c.mesh, size = hi - lo, mid = (lo + hi) / 2 })
	local p = Inst.new("MeshPart"); p.Size = hi - lo; p:SetAttribute("Mesh", #E.meshes)
	return p
end)
end
roblox.implementMethod("WorldRoot", "Raycast", function(_, o, d, rp)
	if E.ray then return E.ray(o, d, 0) end -- свои лучи у отдельных сцен (azure/tools/sim.luau)
	-- "всё, кроме": так эффекты ищут пол, считаем, что он в 5 стадах ниже
	if rp.FilterType == roblox.Enum.RaycastFilterType.Exclude and d.Y > 0 and not (rp.RespectCanCollide and math.abs(d.X) + math.abs(d.Z) > 0.05) then return nil end
	if rp.FilterType == roblox.Enum.RaycastFilterType.Exclude then
		-- луч не прямо вниз: идём по нему шагами и ищем, где он ушёл под землю
		if math.abs(d.X) + math.abs(d.Z) > 0.05 then
			for i = 1, math.ceil(d.Magnitude * 2) do
				local p = o + d * math.min(1, i / (d.Magnitude * 2))
				local y = p.Y > 4000 and 5000 or E.floorAt and E.floorAt(p) or not E.floorAt and (E.floorY or o.Y - 5) or nil
				if y and p.Y <= y then return { Position = p, Instance = E.groundPart and E.groundPart(p) or nil, Distance = (p - o).Magnitude } end
			end
			return nil
		end
		-- сцена катсцены: пол на высоте 5000. E.floorAt: тест сам говорит, где земля (nil = пусто), E.groundPart: какая там деталь
		local y = o.Y > 4000 and 5000 or E.floorAt and E.floorAt(o) or not E.floorAt and (E.floorY or o.Y - 5) or nil
		return y and { Position = V3.new(o.X, y, o.Z), Instance = E.groundPart and E.groundPart(o) or nil } or nil
	end
	local best, bt
	for _, f in rp.FilterDescendantsInstances do
		if E.cacheT ~= E.now or E.cacheF ~= f then
			E.cacheT, E.cacheF, E.cache = E.now, f, {}
			for _, p in f:GetChildren() do local c = p.CFrame.Position; if math.abs(c.X - o.X) < 12 and math.abs(c.Z - o.Z) < 12 and math.abs(c.Y - o.Y) < 210 then table.insert(E.cache, { p, c, p.Size / 2 }) end end
		end
		for _, e in E.cache do
			local p, c, h = e[1], e[2], e[3]
			local t0, t1, ok = 0, 1, true
			for _, ax in { "X", "Y", "Z" } do
				local lo, hi = c[ax] - h[ax], c[ax] + h[ax]
				if math.abs(d[ax]) < 1e-9 then if o[ax] < lo or o[ax] > hi then ok = false break end
				else local a, b = (lo - o[ax]) / d[ax], (hi - o[ax]) / d[ax]; if a > b then a, b = b, a end; t0 = math.max(t0, a); t1 = math.min(t1, b); if t0 > t1 then ok = false break end end
			end
			if ok and t0 > 0 and (not bt or t0 < bt) and p.Parent then best, bt = p, t0 end
		end
	end
	return best and { Instance = best, Position = o + d * bt, Distance = d.Magnitude * bt } or nil
end)

-- Random
-- у меню есть место на экране: в имитации раскладки нет, поэтому всё лежит в нуле
local SCREEN = { ViewportFrame = true, ScrollingFrame = true }
local Made = setmetatable({ new = function(class)
	local i = Inst.new(class)
	if SCREEN[class] then i.AbsolutePosition, i.AbsoluteSize = roblox.Vector2.zero, roblox.Vector2.new(100, 100) end
	return i
end }, { __index = Inst })
local RandomM; RandomM = { new = function(seed)
	local x = (seed or (ids * 7919 + 12345 + (E.seed or 0) * 104729)) % 2147483647; if x == 0 then x = 1 end
	local r = {}
	local function nx() x = (x * 48271) % 2147483647; return x / 2147483647 end
	function r:NextNumber(a, b) local v = nx(); return a and a + (b - a) * v or v end
	function r:NextInteger(a, b) return a + math.floor(nx() * (b - a + 1)) end
	function r:NextUnitVector() local z, a = nx() * 2 - 1, nx() * 6.2832; local q = math.sqrt(1 - z * z); return V3.new(q * math.cos(a), q * math.sin(a), z) end
	return r
end }

E.Random = RandomM
function E.load(path)
	E.game = roblox.deserializePlace(fs.readFile(path))
	local game = E.game
	game:GetService("Workspace").CurrentCamera = Inst.new("Camera")
	game:GetService("Workspace").CurrentCamera.CFrame = CF.new(0, 1030, 30)
	-- звуки катсцены Hodrek: длину и место в записи знает только настоящая игра
	local show = game.ReplicatedStorage:FindFirstChild("QuakeUltimate")
	for _, s in show and show.Assets.Sounds:GetChildren() or {} do s.TimeLength, s.TimePosition, s.Playing = 6, 0, false end
	local real = {}
	local env
	local function req(i)
		local id = idOf(i)
		if not real[id] then real[id] = { E.run(i) } end
		return real[id][1]
	end
	function E.run(i)
		local e = table.clone(env); e.script = i; e.__E = E
		local src = i.Source
		-- в Roblox игрок всегда один и тот же объект (годится как ключ таблицы), а Lune отдаёт каждый раз новую обёртку
		src = src:gsub('Players%.LocalPlayer', '__E.player')
		for _, w in { 'root', 'b', 'p', 'r', 'portal', 'HumanoidRootPart' } do src = src:gsub('%f[%w]' .. w .. '%.Position', w .. '.CFrame.Position') end
		src = src:gsub('box%.Adornee = b', 'if b then box.Adornee = b end'):gsub('	tag%.Adornee = b', '	if b then tag.Adornee = b end')
		if i.Name == 'Main' and src:find('nearestMob') then src = src:gsub('local nextHit = 0', '__E.mobPos = function(p) local m = nearestMob(p); return m and m.pos end\nlocal nextHit = 0') end
		local f = luau.load(src, { debugName = i.Name, environment = e, injectGlobals = true })
		return f()
	end
	env = {
		CFrame = CF, game = game, workspace = game:GetService("Workspace"), Enum = roblox.Enum, Instance = Made, task = T, require = req, Random = RandomM, warn = function(...) print("WARN", ...) end,
		TweenInfo = { new = function(t, s, d) return { t = t } end }, RaycastParams = { new = function() return {} end },
		typeof = function(v) local t = typeof(v); if t == "userdata" then return tostring(v) end; return t end,
		os = { clock = function() return E.now end, time = os.time },
	}
	-- в Lune NumberSequence.new(a, b) и ColorSequence.new(a, b) теряют второе число: собираем из двух точек
	local NS, NK = roblox.NumberSequence, roblox.NumberSequenceKeypoint
	env.NumberSequence = { new = function(a, b) if type(a) == "number" then return NS.new({ NK.new(0, a), NK.new(1, b or a) }) end; return NS.new(a) end }
	local CS, CK = roblox.ColorSequence, roblox.ColorSequenceKeypoint
	env.ColorSequence = { new = function(a, b) if b then return CS.new({ CK.new(0, a), CK.new(1, b) }) end; return CS.new(a) end }
	for k, v in roblox do if env[k] == nil then env[k] = v end end
	for _, k in { "print", "pcall", "error", "assert", "type", "tostring", "tonumber", "setmetatable", "getmetatable", "select", "next", "pairs", "ipairs", "unpack", "math", "string", "table", "coroutine", "debug", "bit32", "utf8", "rawget", "rawset" } do
		env[k] = ({ print = print, pcall = pcall, error = error, assert = assert, type = type, tostring = tostring, tonumber = tonumber, setmetatable = setmetatable, getmetatable = getmetatable, select = select, next = next, pairs = pairs, ipairs = ipairs, unpack = unpack, math = math, string = string, table = table, coroutine = coroutine, debug = debug, bit32 = bit32, utf8 = utf8, rawget = rawget, rawset = rawset })[k]
	end
	env.buffer, env.Content = buffer, { fromObject = function(m) return { mesh = m } end }
	-- в этой версии Lune такого перечисления может не быть
	env.Enum = setmetatable({ CreateContentResult = { Success = "Success" }, MeshAttribute = { Vertex = "Vertex", Normal = "Normal", Color = "Color", UV = "UV", Face = "Face" } }, { __index = roblox.Enum })
	E.env = env; E.req = req
	local uis = game:GetService("UserInputService"); uis.TouchEnabled = E.touch or false; uis.MouseEnabled = not E.touch
	game:GetService("Workspace").CurrentCamera.ViewportSize = E.view or roblox.Vector2.new(1280, 720)
	return game
end

function E.join()
	local P = E.game:GetService("Players")
	local p = Inst.new("Player"); p.Name = "Tester"; p.UserId = 123; p.CameraMinZoomDistance, p.CameraMaxZoomDistance = 0.5, 128; pcall(function() p.DisplayName = "Tester" end)
	Inst.new("PlayerGui").Parent = p
	p.Parent = P; P.LocalPlayer = p; E.player = p
	sig(P, "PlayerAdded"):Fire(p)
end

E.q = queue; E.store = store
function E.step(dt)
	E.now += dt
	local due = {}
	for i = #queue, 1, -1 do if queue[i].t <= E.now then table.insert(due, table.remove(queue, i)) end end
	table.sort(due, function(a, b) return a.t < b.t end)
	for _, q in due do resume(q.c, table.unpack(q.a, 1, q.a.n)) end
	local ws = E.game:GetService("Workspace")
	local ch = E.player and E.player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if root and not E.freeze then
		-- гравитация: падаем на ближайший блок
		local pl = ws.Plots:FindFirstChildWhichIsA("Folder")
		local pos = root.CFrame.Position
		if pos.Y < 1300 and pl then
			local h = ws:Raycast(pos, V3.new(0, -200, 0), { FilterDescendantsInstances = { pl.Blocks } })
			-- E.deep: под ногами вырытая шахта, а блоки внизу сервер ещё прячет: падаем дальше, как в игре, пока не увидим дно
			if h then E.deep = nil end
			local floor = h and h.Position.Y + 3 or E.deep and -1e9 or pos.Y
			root.CFrame = root.CFrame.Rotation + V3.new(pos.X, math.max(floor, pos.Y - 50 * dt), pos.Z)
		end
		if not E.camFixed then ws.CurrentCamera.CFrame = CF.lookAt(root.CFrame.Position + V3.new(0, 14, 12), root.CFrame.Position) end
	end
	E.stepTweens()
	local RS = E.game:GetService("RunService")
	sig(RS, "Stepped"):Fire(E.now, dt)
	if E.skinMoves and ch then E.pullBody(ch) end
	sig(RS, "Heartbeat"):Fire(dt)
	sig(RS, "RenderStepped"):Fire(dt)
	sig(RS, "PreRender"):Fire(dt)
end
return E
