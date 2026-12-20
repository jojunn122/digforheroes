-- Профиль игрока и сохранения.
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)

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
	}
end

local function fill(t, def)
	for k, v in def do
		if t[k] == nil then
			t[k] = v
		end
	end
	return t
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
				profile = fill(type(res) == "table" and res or {}, template())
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
