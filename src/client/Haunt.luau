-- ПОРТ МИРА 2. Порт строит сервер, он один на всех и пиратский. Игрок из белой пустыни видит на его месте свой: страшную таверну,
-- храм вместо корабля и башню вместо маяка. Меняем только вид и только у себя: опора, прилавки и места торговцев те же, ходить можно так же.
-- Модели (tools/model/map_crypt.py) встают на те же места, остальное перекрашиваем: дерево в кость, золото и красное в духовный огонь и запёкшуюся кровь.
-- Без Mesh API моделей нет, и порт просто перекрашен. Игрок ушёл в другой мир: off возвращает всё как было.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Props = require(Shared.Props)
local Layout = require(Shared.Layout)

local Haunt = { on = false, folder = nil }
local M = Enum.Material
local FEW = game:GetService("UserInputService").TouchEnabled and not game:GetService("UserInputService").MouseEnabled
local SOUL, PALE = Color3.fromHex("57F2D2"), Color3.fromHex("BFE9F5")
-- вещь порта -> чем заменить. false: просто убрать
local SKIN = {
	tavern2 = { "crypthall1", "cryptcore1" }, tavroof1 = { "cryptroof1" }, kraken1 = { "cryptlord1" }, xmas1 = false, pine1 = { "bare3" },
	stallsmith = { "cryptsmith1" }, stallnav = { "cryptnav1" }, stallshop = { "cryptshop1" },
	ship1 = { "fane1" }, crate1 = { "whitecube1" }, barrel1 = { "urn1" }, chest1 = { "tomb1" },
}
Haunt.ROOF = { "cryptroof1", "cryptlord1", "cryptlord1glow" } -- тает над игроком, как крыша таверны (Scenery.roof)
local TINT = { inkden1 = "8E9CC4" } -- шатёр чернил и так мрачный: только холоднее
local PAINTED = { "Square", "Ship", "Lighthouse", "Dock", "Gate", "Bridges", "Signs", "Booths", "InkDen", "Tavern" }

local was = {} -- список { деталь, что у неё было }. Номер в списке лежит у детали в атрибуте Haunt: Instance ключом таблицы не держим
local worn = {} -- вещи, которые уже заменены: у них атрибут Worn

local function touched(p)
	return p:GetAttribute("Haunt") ~= nil
end
local function done(s)
	table.insert(worn, s)
	s:SetAttribute("Worn", true)
end
local function keep(p, list)
	local old = was[p:GetAttribute("Haunt") or 0]
	if not old then
		old = { p, {} }
		table.insert(was, old)
		p:SetAttribute("Haunt", #was)
	end
	old = old[2]
	for k, v in list do
		if old[k] == nil then
			old[k] = p[k]
		end
		p[k] = v
	end
end

-- старый цвет -> цвет белой пустыни
local function haunted(c, neon)
	local h, s, v = c:ToHSV()
	if neon then
		return (h < 0.2 or h > 0.93) and s > 0.15 and SOUL or c:Lerp(PALE, 0.35)
	elseif s < 0.18 then -- камень и белое: чуть холоднее
		return Color3.fromHSV(0.585, 0.14 + 0.16 * (1 - v), math.clamp(v * 1.02, 0.1, 0.95))
	elseif h < 0.03 or h > 0.92 then -- красное: запёкшаяся кровь
		return Color3.fromHSV(0.965, 0.72, v * 0.55)
	elseif h < 0.19 then
		if v < 0.45 then -- тёмное дерево: чёрный камень
			return Color3.fromHSV(0.6, 0.38, 0.2 + v * 0.35)
		end
		return Color3.fromHSV(s > 0.75 and 0.12 or 0.585, 0.09, 0.4 + 0.5 * v) -- доски, песчаник, золото: кость и белая плита
	end
	return Color3.fromHSV(h, s * 0.55, v * 0.6)
end
local STONE = { [M.WoodPlanks] = M.Marble, [M.Wood] = M.Slate, [M.Metal] = M.Metal }

local function paint(p)
	if touched(p) or p.Name == "Ground" or p.Transparency >= 0.99 then
		return
	end
	local neon = p.Material == M.Neon
	keep(p, { Color = haunted(p.Color, neon), Material = STONE[p.Material] or p.Material })
end
local function hide(p)
	keep(p, { Transparency = 1, CastShadow = false })
end
local function relight(l)
	if not touched(l) and l.Parent and l.Parent.Name ~= "Portal" then
		local h = l.Color:ToHSV()
		if h < 0.2 then
			keep(l, { Color = SOUL, Brightness = l.Brightness * 0.9 })
		end
	end
end
local function dull(e) -- искры и дым кузни
	if not touched(e) then
		keep(e, { Color = ColorSequence.new(e.LightEmission > 0 and SOUL or Color3.fromHex("5C7A8C"), PALE) })
	end
end

local function put(name, cf, k)
	Props.put(Haunt.folder, name, cf, k, { soft = true })
	if Props.models[name .. "glow"] then
		Props.put(Haunt.folder, name .. "glow", cf, k, { soft = true, shadow = false, color = "6FF5DA" }).Material = M.Neon
	end
end

local function each(root, fn)
	for _, p in root and root:GetDescendants() or {} do
		if p:IsA("BasePart") then
			fn(p)
		elseif p.ClassName == "PointLight" then
			relight(p)
		elseif p.ClassName == "ParticleEmitter" then
			dull(p)
		end
	end
end

-- надеть. Зовём несколько раз в секунду: модели приходят не сразу, лишнего она не делает. parent: папка окружения, вместе с ней всё и уйдёт
function Haunt.step(street, parent)
	if not street then
		return
	end
	if not Haunt.on then
		Haunt.on = true
		Haunt.folder = Instance.new("Folder")
		Haunt.folder.Name = "Haunt"
		Haunt.folder.Parent = parent
		for _, name in PAINTED do
			each(street:FindFirstChild(name), paint)
		end
		-- гирлянды и флажки тут ни к чему
		local square, booths = street:FindFirstChild("Square"), street:FindFirstChild("Booths")
		each(square and square:FindFirstChild("Detail"), hide)
		for _, b in booths and booths:GetChildren() or {} do
			each(b:FindFirstChild("Bulbs"), hide)
		end
	end
	local swaps = street:FindFirstChild("Swaps")
	for _, s in swaps and swaps:GetChildren() or {} do
		local skin = SKIN[s.Name]
		local ready = Props.models.fane1 ~= nil and Props.models.bare1 ~= nil
		if s:GetAttribute("Worn") or not (ready or Props.ready) then
			continue
		end
		if ready and s.Name ~= "inkden1" and s.Name ~= "inkfist1" then
			-- обычная модель ещё не приехала: занимаем место, чтобы Scenery.swapServer не поставил её поверх нашей
			if not s:GetAttribute("Done") then
				s:SetAttribute("Done", true)
				s:SetAttribute("Held", true)
			end
			each(s, hide)
			done(s)
			for _, name in skin or {} do
				put(name, s:GetAttribute("At"), s:GetAttribute("K") * (s.Name == "pine1" and 0.8 or 1))
			end
		elseif skin == false or s.Name == "pine1" then
			done(s)
			each(s, hide)
		else
			local mesh = s:FindFirstChildOfClass("MeshPart")
			if mesh then
				done(s)
				if TINT[s.Name] then
					keep(mesh, { Color = Color3.fromHex(TINT[s.Name]) })
					local at = s:GetAttribute("At")
					if Props.models.dreadhorns1 then -- рога над навесом и маски по бокам
						put("dreadhorns1", at * CFrame.new(0, 11.8, 0), 6)
						for _, q in FEW and {} or { -1, 1 } do
							put("bonemask1", at * CFrame.new(q * 7.6, 0, -3) * CFrame.Angles(0, -q * 0.4, 0), 0.34)
						end
					end
				end
			elseif Props.ready then
				done(s)
				each(s, paint)
			end
		end
	end
	-- портал мирового босса: проход и вертящееся кольцо остаются, вокруг пасть
	local gate = street:FindFirstChild("Gate")
	if gate and not gate:GetAttribute("Worn") and Props.models.mawgate1 then
		done(gate)
		each(gate, function(p)
			if p.Name == "Portal" then
				keep(p, { Color = Color3.fromHex("1B0B2C"), Transparency = 0.12 })
			elseif not p:FindFirstAncestor("Spin") then
				hide(p)
			end
		end)
		put("mawgate1", Layout.face(90, 66, false), 1)
	end
	-- маяк сложен из деталей: скалу у подножия оставляем, выше ставим башню
	local house = street:FindFirstChild("Lighthouse")
	if house and not house:GetAttribute("Worn") and Props.models.spire1 then
		done(house)
		each(house, function(p)
			if p.CFrame.Position.Y > Layout.TOP + 6 then
				hide(p)
			end
		end)
		put("spire1", Layout.face(0, 69, false), 1)
	end
end

-- снять. Папку Haunt удалит Scenery вместе с остальным окружением
function Haunt.off()
	if not Haunt.on then
		return
	end
	for _, q in was do
		q[1]:SetAttribute("Haunt", nil)
		for k, v in q[2] do
			q[1][k] = v
		end
	end
	for _, s in worn do
		s:SetAttribute("Worn", nil)
		if s:GetAttribute("Held") then
			s:SetAttribute("Held", nil)
			s:SetAttribute("Done", nil)
		end
	end
	was, worn = {}, {}
	Haunt.on, Haunt.folder = false, nil
end

return Haunt
