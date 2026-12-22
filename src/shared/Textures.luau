-- КАРТИНКИ ДЛЯ ЭФФЕКТОВ. Сами файлы лежат в assets/fx, рисует их tools/fx_textures.py.
-- Загрузи их в Roblox и впиши сюда номер картинки (Image, не Decal), например flame = "123456".
-- Пока хоть одна строка пустая, эффекты рисуются по-старому, без картинок.
local Textures = {}

Textures.Lib = {
	flame = "", -- flame_sheet.png: язык пламени, 16 кадров по кругу
	burst = "", -- burst_sheet.png: взрыв, 16 кадров
	smoke = "", -- smoke_sheet.png: клуб дыма, 16 кадров, белый (цвет даёт код)
	ring = "", -- shock_ring.png: огненная волна на земле
	cracks = "", -- lava_cracks.png: раскалённые трещины и гарь на земле
	flare = "", -- hit_flare.png: вспышка в момент удара
}

-- номер картинки в виде "rbxassetid://123" или nil, если его ещё нет
function Textures.id(name)
	local n = string.match(tostring(Textures.Lib[name] or ""), "%d+")
	return n and "rbxassetid://" .. n
end

-- все картинки на месте
function Textures.ready()
	for name in Textures.Lib do
		if not Textures.id(name) then
			return false
		end
	end
	return true
end

return Textures
