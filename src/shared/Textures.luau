-- КАРТИНКИ ДЛЯ ЭФФЕКТОВ. Сами файлы лежат в assets/fx, рисует их tools/fx_textures.py.
-- Загружены 2026-12-23 на личный аккаунт владельца. При переезде игры в группу загрузить заново и поменять номера здесь (Image, не Decal).
-- Эффект берёт картинки, только если вписаны все нужные ему (Textures.ready). Иначе рисует по-старому, без картинок.
local Textures = {}

Textures.Lib = {
	flame = "75032925288666", -- flame_sheet.png: язык пламени, 16 кадров по кругу
	burst = "86228427108925", -- burst_sheet.png: взрыв, 16 кадров
	smoke = "122400321062285", -- smoke_sheet.png: клуб дыма, 16 кадров, белый (цвет даёт код)
	ring = "81198212516201", -- shock_ring.png: огненная волна на земле
	cracks = "85334035854710", -- lava_cracks.png: раскалённые трещины и гарь на земле
	flare = "75851818838542", -- hit_flare.png: вспышка в момент удара

	-- новые: ключ = имя файла. Белые красит код, *_sheet это 16 кадров
	soft_glow = "115487616549922", -- белая: мягкое свечение
	star_white = "97576500452463", -- белая: вспышка удара звездой
	shock_white = "102911527330840", -- белая: ударная волна сверху
	slash = "87585463095133", -- белая: след клинка, острый край вверху
	vortex = "129596195706794", -- белая: воронка сверху
	bolt_sheet = "110173727002864", -- белая: 4 молнии по 4 кадра (ряд = одна молния), бьёт сверху вниз
	frost = "127557742939264", -- морозный узор на земле
	ice_sheet = "116269623703479", -- кристаллы вырастают и лопаются
	splash_sheet = "74877258716172", -- водяная корона сбоку
	bloom_sheet = "139714663387748", -- цветок сверху: раскрылся и облетел
	void = "81251056725709", -- чёрная линза гравитации
	sky_glass = "118154046704735", -- небо треснуло, как стекло

	-- из Brackeys VFX Bundle, CC0 (assets/fx/CREDITS.txt). Все белые, кроме energy_sheet
	ghost_wisp = "94062758870668", -- призрачная дымка
	smoke_ring = "80726160372195", -- кольцо дыма
	jet = "76298472910276", -- столб удара, бьёт из земли вверх
	dirt = "104802176074132", -- брызги земли и камешков
	spark_web = "88186181210425", -- сетка разрядов внутри тучи
	bolt_beam = "131626383139623", -- молния слева направо, края стыкуются: для Beam
	speed_lines = "87955948788506", -- линии скорости из середины
	swirl_arc = "100877893481009", -- закрученный след
	energy_sheet = "126346116461016", -- энергия закручивается и схлопывается, от фиолетового к голубому
	hit_sheet = "81496000735274", -- штрихи от удара
}

-- сторона картинки в точках, если она не 1024 (нужна, чтобы отразить её зеркально)
Textures.size = { bolt_beam = 512, dirt = 512, ghost_wisp = 512, flare = 512, jet = 512, ring = 512, smoke_ring = 512, soft_glow = 256, spark_web = 512, speed_lines = 512, star_white = 512, swirl_arc = 512, void = 512 }

-- ИКОНКИ в меню: по одному листу 1024 на 1024, рисует tools/icons.py, файлы лежат в assets/icons.
-- Руды: ряд это мир, столбик это порядок в мире. Именные реликвии (relics): по порядку героев в Heroes.List, по 5 в ряд.
-- Обычные реликвии (gear): ряд это вид, как в Relics.Slots, столбик это мир.
-- Сокровища мировых боссов (loot): по порядку в Treasures.List, за ними Treasures.Evo, по 5 в ряд.
-- Иконки интерфейса и товары (wares): порядок Order в Wares.
-- Пока номер пустой, меню показывает ту же модель живьём (ViewportFrame): вид тот же, но картинка легче для телефона.
Textures.Icons = { ores = "", relics = "", gear = "", loot = "", wares = "" }
Textures.IconCell = 204
-- картинка и место в листе или nil, если лист ещё не загружен
function Textures.icon(sheet, col, row)
	local n = string.match(tostring(Textures.Icons[sheet] or ""), "%d+")
	if n then
		return "rbxassetid://" .. n, Vector2.new((col - 1) * Textures.IconCell, (row - 1) * Textures.IconCell), Vector2.new(Textures.IconCell, Textures.IconCell)
	end
end

-- ЗАГРУЗКА. Пока картинка не приехала (или её не пропустила проверка Roblox), луч и блик с ней видны как сплошной светящийся квадрат.
-- Поэтому клиент грузит все картинки сразу при входе, держит их в памяти, а эффект без готовой картинки рисуется по-другому или не рисуется совсем.
local waiting = {} -- [имя] = true: ещё не загрузилась
function Textures.live(name)
	return not waiting[name]
end
-- onBad(имя): картинка не загрузилась
function Textures.load(gui, onBad)
	local ask, names = {}, {}
	for name in Textures.Lib do
		local id = Textures.id(name)
		if id then
			waiting[name] = true
			-- почти невидимая точка на экране: Roblox выбрасывает из памяти то, чего не видно, и первый удар снова ждал бы загрузку
			local pin = Instance.new("ImageLabel")
			pin.Name, pin.BackgroundTransparency, pin.ImageTransparency = name, 1, 0.98
			pin.Size, pin.Position, pin.Image = UDim2.fromOffset(3, 3), UDim2.fromOffset(#ask * 3, 0), id
			pin.Parent = gui
			table.insert(ask, pin)
			names[id] = name
		end
	end
	local ok = pcall(function()
		game:GetService("ContentProvider"):PreloadAsync(ask, function(id, status)
			local name = names[tostring(id)]
			if not name then
				return
			end
			if status == Enum.AssetFetchStatus.Success then
				waiting[name] = nil
			elseif onBad then
				onBad(name)
			end
		end)
	end)
	if not ok then
		waiting = {}
	end
end

-- номер картинки в виде "rbxassetid://123" или nil, если его ещё нет
function Textures.id(name)
	local n = string.match(tostring(Textures.Lib[name] or ""), "%d+")
	return n and "rbxassetid://" .. n
end

local FIRE = { "flame", "burst", "smoke", "ring", "cracks", "flare" }

-- все нужные картинки на месте: Textures.ready({ "slash", "soft_glow" }). Без списка: набор для огня
function Textures.ready(names)
	for _, name in names or FIRE do
		if not Textures.id(name) or not Textures.live(name) then
			return false
		end
	end
	return true
end

return Textures
