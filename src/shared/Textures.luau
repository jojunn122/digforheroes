-- КАРТИНКИ ДЛЯ ЭФФЕКТОВ. Сами файлы лежат в assets/fx, рисует их tools/fx_textures.py.
-- Загрузи их в Roblox и впиши сюда номер картинки (Image, не Decal), например flame = "123456".
-- Эффект берёт картинки, только если вписаны все нужные ему (Textures.ready). Иначе рисует по-старому, без картинок.
local Textures = {}

Textures.Lib = {
	flame = "", -- flame_sheet.png: язык пламени, 16 кадров по кругу
	burst = "", -- burst_sheet.png: взрыв, 16 кадров
	smoke = "", -- smoke_sheet.png: клуб дыма, 16 кадров, белый (цвет даёт код)
	ring = "", -- shock_ring.png: огненная волна на земле
	cracks = "", -- lava_cracks.png: раскалённые трещины и гарь на земле
	flare = "", -- hit_flare.png: вспышка в момент удара

	-- новые: ключ = имя файла. Белые красит код, *_sheet это 16 кадров
	soft_glow = "", -- белая: мягкое свечение
	star_white = "", -- белая: вспышка удара звездой
	shock_white = "", -- белая: ударная волна сверху
	slash = "", -- белая: след клинка, острый край вверху
	vortex = "", -- белая: воронка сверху
	bolt_sheet = "", -- белая: 4 молнии по 4 кадра (ряд = одна молния), бьёт сверху вниз
	frost = "", -- морозный узор на земле
	ice_sheet = "", -- кристаллы вырастают и лопаются
	splash_sheet = "", -- водяная корона сбоку
	bloom_sheet = "", -- цветок сверху: раскрылся и облетел
	void = "", -- чёрная линза гравитации
	sky_glass = "", -- небо треснуло, как стекло
}

-- номер картинки в виде "rbxassetid://123" или nil, если его ещё нет
function Textures.id(name)
	local n = string.match(tostring(Textures.Lib[name] or ""), "%d+")
	return n and "rbxassetid://" .. n
end

local FIRE = { "flame", "burst", "smoke", "ring", "cracks", "flare" }

-- все нужные картинки на месте: Textures.ready({ "slash", "soft_glow" }). Без списка: набор для огня
function Textures.ready(names)
	for _, name in names or FIRE do
		if not Textures.id(name) then
			return false
		end
	end
	return true
end

return Textures
