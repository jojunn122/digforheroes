-- Профиль игрока и сохранения.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Heroes = require(Shared.Heroes)
local Balance = require(Shared.Balance)

local Data = { profiles = {}, dirty = {} }

local store
do
	local ok, res = pcall(function()
		return DataStoreService:GetDataStore(Config.StoreName)
	end)
	if ok then
		store = res
	else
		warn("[Dig] Сохранения выключены: сначала опубликуй игру и включи Studio Access to API Services.")
	end
end

local function template()
	return {
		coins = 0, ores = {}, relics = {}, heroes = {}, equipped = "",
		rolled = false, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 0, blocks = 0,
		-- торговец: shop = купленные вещи, wear = что надето, boosts = до какого os.time() действует зелье
		shop = {}, wear = {}, boosts = {},
		-- costume[герой] = true: игрок надел модель этого героя. Обычно её нет, и видно его собственный скин Roblox
		costume = {},
		-- pity: сколько данжей подряд выиграно без своего героя (Balance.PityWins)
		pity = 0,
		-- какой глубины был мир, когда записан best. Мир растянули: best пересчитает deepen
		deep = Config.Layers,
		-- сокровища мировых боссов (Treasures): loot[id] = есть, worn[id] = надето
		loot = {}, worn = {},
		-- shards: осколки с босса мира 2, один пробуждает героя (heroes[id].woke)
		-- shardMiss: сколько полных побед над ним подряд осколка не было (Balance.WB.Sure)
		shards = 0, shardMiss = 0,
		-- ink: цвет обводки Iron Will, шесть hex-знаков. Меняет мастер чернил
		ink = Balance.Wills.iron.color,
	}
end

-- Мир стал глубже (Config.Layers), а в сохранении метры старые: сохраняем долю пути. Раньше поля deep не было, и мир был 100 м
local function deepen(p)
	local was = tonumber(p.deep) or 100
	if type(p.best) == "table" and was ~= Config.Layers and was > 0 then
		for w, d in p.best do
			p.best[w] = math.clamp(math.floor((tonumber(d) or 0) / was * Config.Layers), 0, Config.Layers)
		end
	end
	p.deep = Config.Layers
	return p
end

local function fill(t, def)
	for k, v in def do
		if t[k] == nil then
			t[k] = v
		end
	end
	return t
end

-- Героев иногда убирают из игры. Вместо пропавших игрок получает героя своего мира:
-- лучший уровень и звёзды переходят к нему, надетые реликвии возвращаются в сумку.
function Data.fixHeroes(p)
	local lost, level, stars = false, 1, 0
	for id, e in table.clone(p.heroes) do
		if not Heroes.ById[id] then
			lost = true
			if type(e) == "table" then
				level = math.max(level, tonumber(e.l) or 1)
				stars = math.max(stars, tonumber(e.s) or 0)
				for _, relic in type(e.r) == "table" and e.r or {} do
					p.relics[relic] = (p.relics[relic] or 0) + 1
				end
			end
			p.heroes[id] = nil
		end
	end
	-- герои мира 2, полученные раньше, приходили слишком слабыми: поднимаем до первого уровня их мира
	for id, e in p.heroes do
		e.l = math.max(tonumber(e.l) or 1, Balance.firstLevel(id))
	end
	if not lost and (not p.rolled or p.heroes[p.equipped]) then
		return
	end
	local id = Heroes.ofWorld(p.world)[1].id
	local e = p.heroes[id]
	if e then
		e.l, e.s = math.max(e.l, level), math.max(e.s, stars)
	else
		p.heroes[id] = { l = math.max(level, Balance.firstLevel(id)), s = stars, r = {} }
	end
	p.rolled = true
	if not p.heroes[p.equipped] then
		p.equipped = id
	end
end

-- возвращает профиль или nil, если данные не загрузились на живом сервере
function Data.load(player)
	local profile
	if store then
		for try = 1, 4 do
			local ok, res = pcall(function()
				return store:GetAsync("u" .. player.UserId)
			end)
			if ok then
				profile = fill(deepen(type(res) == "table" and res or {}), template())
				profile._save = true
				break
			end
			if RunService:IsStudio() then
				warn("[Dig] Нет доступа к сохранениям, играем без них: " .. tostring(res))
				break
			end
			task.wait(try * 1.5)
		end
		if not profile and not RunService:IsStudio() then
			return nil
		end
	end
	profile = profile or template()
	Data.fixHeroes(profile)
	if player.Parent then
		Data.profiles[player] = profile
	end
	return profile
end

function Data.save(player)
	local p = Data.profiles[player]
	if not (store and p and p._save) then
		return
	end
	local copy = table.clone(p)
	copy._save = nil
	for try = 1, 3 do
		local ok, err = pcall(function()
			store:SetAsync("u" .. player.UserId, copy, { player.UserId })
		end)
		if ok then
			return
		end
		warn("[Dig] Не сохранилось: " .. tostring(err))
		task.wait(try)
	end
end

function Data.get(player)
	return Data.profiles[player]
end

function Data.touch(player)
	Data.dirty[player] = true
end

function Data.release(player)
	Data.save(player)
	Data.profiles[player] = nil
	Data.dirty[player] = nil
end

return Data
