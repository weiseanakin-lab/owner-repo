local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")

local PlayerData = {}
local store = DataStoreService:GetDataStore("TaubenSimulatorPlayerDataV1")
local dataByPlayer = {}

local function defaultData()
	return {
		coins = Config.StartingCoins,
		strength = Config.StartingStrength,
		trainingLevel = 0,
		highestWorld = 1,
		food = {[1] = Config.StartingFood},
		inventory = {},
		equipped = {},
	}
end

local function numberOr(value, fallback, minimum)
	if type(value) ~= "number" or value ~= value or value == math.huge or value == -math.huge then
		return fallback
	end
	return math.max(minimum, value)
end

local function sanitizePigeon(pigeon)
	if type(pigeon) ~= "table" or type(pigeon.id) ~= "number" then
		return nil
	end
	local world = math.floor(numberOr(pigeon.world, 1, 1))
	world = math.min(20, world)
	return {
		id = pigeon.id,
		world = world,
		name = type(pigeon.name) == "string" and pigeon.name or "Taube",
		rarity = type(pigeon.rarity) == "string" and pigeon.rarity or "Common",
		variant = type(pigeon.variant) == "string" and pigeon.variant or "Normal",
		coinsPerSecond = numberOr(pigeon.coinsPerSecond, 0, 0),
	}
end

local function sanitize(saved)
	local data = defaultData()
	if type(saved) ~= "table" then
		return data
	end
	data.coins = numberOr(saved.coins, data.coins, 0)
	data.strength = numberOr(saved.strength, data.strength, 1)
	data.trainingLevel = math.floor(numberOr(saved.trainingLevel, 0, 0))
	data.highestWorld = math.floor(numberOr(saved.highestWorld, 1, 1))
	data.highestWorld = math.min(20, data.highestWorld)
	if type(saved.food) == "table" then
		data.food = {}
		for index = 1, #Config.Food do
			local count = math.floor(numberOr(saved.food[index], 0, 0))
			if count > 0 then
				data.food[index] = count
			end
		end
	end
	if type(saved.inventory) == "table" then
		for _, pigeon in ipairs(saved.inventory) do
			local clean = sanitizePigeon(pigeon)
			if clean then
				table.insert(data.inventory, clean)
			end
		end
	end
	local validIds = {}
	for _, pigeon in ipairs(data.inventory) do
		validIds[pigeon.id] = true
	end
	if type(saved.equipped) == "table" then
		local seen = {}
		for _, id in ipairs(saved.equipped) do
			if validIds[id] and not seen[id] and #data.equipped < 4 then
				table.insert(data.equipped, id)
				seen[id] = true
			end
		end
	end
	return data
end

function PlayerData.Load(player)
	local key = "Player_" .. tostring(player.UserId)
	local ok, saved = pcall(function()
		return store:GetAsync(key)
	end)
	local data = sanitize(ok and saved or nil)
	dataByPlayer[player] = data
	return data
end

function PlayerData.Get(player)
	return dataByPlayer[player]
end

function PlayerData.Save(player)
	local data = dataByPlayer[player]
	if not data then
		return false
	end
	local key = "Player_" .. tostring(player.UserId)
	return pcall(function()
		store:SetAsync(key, data)
	end)
end

function PlayerData.SaveAll()
	for player in pairs(dataByPlayer) do
		PlayerData.Save(player)
	end
end

function PlayerData.Release(player)
	dataByPlayer[player] = nil
end

return PlayerData
