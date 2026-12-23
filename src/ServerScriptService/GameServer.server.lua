local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DataStoreService = game:GetService("DataStoreService")
local TweenService = game:GetService("TweenService")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local Systems = script.Parent:WaitForChild("Systems")
local PlayerData = Systems:WaitForChild("PlayerData")
local WorldBuilder = Systems:WaitForChild("WorldBuilder")

local remotes = Instance.new("Folder")
remotes.Name = "RemoteEvents"
remotes.Parent = ReplicatedStorage

local function createRemote(name)
	local remote = Instance.new("RemoteEvent")
	remote.Name = name
	remote.Parent = remotes
	return remote
end

local actionRemote = createRemote("Action")
local stateRemote = createRemote("State")
local noticeRemote = createRemote("Notice")
local prizeRemote = createRemote("Prize")

local players = {}

local function sendNotice(player, text)
	noticeRemote:FireClient(player, text)
end

local function equippedPigeons(data)
	local byId = {}
	for _, pigeon in ipairs(data.inventory) do
		if type(pigeon) == "table" and type(pigeon.id) == "number" then
			byId[pigeon.id] = pigeon
		end
	end
	local result = {}
	for _, id in ipairs(data.equipped) do
		local pigeon = byId[id]
		if pigeon then
			table.insert(result, pigeon)
		end
	end
	return result
end

local function coinsPerSecond(data)
	local total = 0
	for _, pigeon in ipairs(equippedPigeons(data)) do
		total += type(pigeon.coinsPerSecond) == "number" and pigeon.coinsPerSecond or 0
	end
	return total
end

local function makeState(player, state)
	local data = PlayerData.Get(player)
	return {
		coins = data.coins,
		strength = data.strength,
		trainingLevel = data.trainingLevel,
		trainingReward = Config.GetTrainingReward(data.trainingLevel),
		upgradeCost = Config.GetUpgradeCost(data.trainingLevel),
		highestWorld = data.highestWorld,
		lastWorld = state.lastWorld or data.highestWorld,
		food = data.food,
		selectedFood = state.selectedFood,
		inventory = data.inventory,
		equipped = data.equipped,
		coinsPerSecond = coinsPerSecond(data),
	}
end

local function sendState(player, state)
	if players[player] then
		stateRemote:FireClient(player, makeState(player, state))
	end
end

local function near(player, position, maximumDistance)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return false
	end
	return (root.Position - position).Magnitude <= maximumDistance
end

local function placeCharacter(player, character)
	local state = players[player]
	if not state then
		return
	end
	local root = character:WaitForChild("HumanoidRootPart", 15)
	if root and players[player] == state then
		root:PivotTo(CFrame.new(state.world.spawnPosition))
	end
end

local function highestPigeonId(inventory)
	local highest = 0
	for _, pigeon in ipairs(inventory) do
		if type(pigeon) == "table" and type(pigeon.id) == "number" then
			highest = math.max(highest, pigeon.id)
		end
	end
	return highest
end

local function setupPlayer(player)
	local data = PlayerData.Load(player)
	local state = {
		world = WorldBuilder.Create(player),
		selectedFood = 1,
		lastWorld = data.highestWorld,
		lastActions = {},
		pendingPrizes = {},
		nextPigeonId = highestPigeonId(data.inventory),
		nextPrizeId = 0,
		throwBusy = false,
		trainingBusy = false,
	}
	players[player] = state
	player.CharacterAdded:Connect(function(character)
		placeCharacter(player, character)
	end)
	if player.Character then
		placeCharacter(player, player.Character)
	end
	sendState(player, state)
end

local function cooldown(state, key, seconds)
	local now = os.clock()
	local last = state.lastActions[key] or 0
	if now - last < seconds then
		return false
	end
	state.lastActions[key] = now
	return true
end

local function train(player, state)
	if state.trainingBusy then
		return
	end
	if not near(player, state.world.trainingPosition, 8) then
		sendNotice(player, "Gehe zum Trainingsplatz.")
		return
	end
	state.trainingBusy = true
	sendNotice(player, "Training läuft ...")
	task.delay(1, function()
		if not players[player] then
			return
		end
		local data = PlayerData.Get(player)
		local reward = Config.GetTrainingReward(data.trainingLevel)
		data.strength += reward
		state.trainingBusy = false
		sendNotice(player, "+" .. tostring(reward) .. " Stärke")
		sendState(player, state)
	end)
end

local function upgradeTraining(player, state)
	local data = PlayerData.Get(player)
	local cost = Config.GetUpgradeCost(data.trainingLevel)
	if data.coins < cost then
		sendNotice(player, "Nicht genug Münzen.")
		return
	end
	data.coins -= cost
	data.trainingLevel += 1
	sendNotice(player, "Training aufgestuft.")
	sendState(player, state)
end

local function buyFood(player, state, payload)
	local index = tonumber(payload.index)
	local food = index and Config.Food[index]
	if not food then
		return
	end
	local data = PlayerData.Get(player)
	if data.highestWorld < food.unlockWorld then
		sendNotice(player, "Diese Futtersorte ist noch gesperrt.")
		return
	end
	if data.coins < food.price then
		sendNotice(player, "Nicht genug Münzen.")
		return
	end
	data.coins -= food.price
	data.food[index] = (data.food[index] or 0) + 1
	state.selectedFood = index
	sendState(player, state)
end

local function selectFood(player, state, payload)
	local index = tonumber(payload.index)
	local food = index and Config.Food[index]
	if not food then
		return
	end
	local data = PlayerData.Get(player)
	if data.highestWorld < food.unlockWorld then
		return
	end
	state.selectedFood = index
	sendState(player, state)
end

local function equipBest(player, state)
	local data = PlayerData.Get(player)
	table.sort(data.inventory, function(a, b)
		return (a.coinsPerSecond or 0) > (b.coinsPerSecond or 0)
	end)
	data.equipped = {}
	for index = 1, math.min(4, #data.inventory) do
		table.insert(data.equipped, data.inventory[index].id)
	end
	WorldBuilder.SetPens(state.world, equippedPigeons(data))
	sendNotice(player, "Die besten vier Tauben sind ausgerüstet.")
	sendState(player, state)
end

local function spawnPigeon(player, state, worldIndex, position)
	state.nextPigeonId += 1
	local pigeon = Config.CreatePigeon(worldIndex, state.nextPigeonId)
	local model, head = WorldBuilder.CreatePigeonModel(state.world.root, pigeon, position + Vector3.new(2, 0, 0))
	WorldBuilder.MoveModel(model, CFrame.new(position + Vector3.new(0, 0.2, 0)), 1)
	task.delay(1.2, function()
		if not model.Parent then
			return
		end
		local base = head.CFrame
		for _ = 1, 3 do
			if not model.Parent then
				return
			end
			head.CFrame = base * CFrame.Angles(math.rad(35), 0, 0)
			task.wait(0.15)
			head.CFrame = base
			task.wait(0.15)
		end
		model:Destroy()
		state.nextPrizeId += 1
		local prize = {id = state.nextPrizeId, pigeon = pigeon}
		state.pendingPrizes[prize.id] = prize
		prizeRemote:FireClient(player, prize)
	end)
end

local function throwFood(player, state, payload)
	if state.throwBusy then
		return
	end
	if not near(player, state.world.throwLinePosition, 8) then
		sendNotice(player, "Stelle dich an die rote Wurflinie.")
		return
	end
	if not cooldown(state, "throw", 2) then
		return
	end
	local data = PlayerData.Get(player)
	local foodIndex = tonumber(payload.foodIndex) or state.selectedFood
	local food = Config.Food[foodIndex]
	if not food or data.highestWorld < food.unlockWorld then
		return
	end
	if (data.food[foodIndex] or 0) <= 0 then
		sendNotice(player, "Keine Futtersorte ausgewählt oder vorrätig.")
		return
	end
	data.food[foodIndex] -= 1
	state.throwBusy = true
	local timing = math.clamp(tonumber(payload.timing) or 10, 0, 20)
	local distance = 20 + data.strength * 2 + timing * 2
	local maximumDistance = #Config.Worlds * state.world.sectionLength
	distance = math.min(distance, maximumDistance)
	local origin = state.world.throwOrigin
	local target = state.world.corridorStart + state.world.forward * distance
	target = Vector3.new(target.X, state.world.groundY + 0.5, target.Z)
	local travelTime = math.max(0.6, distance / 40)
	local foodPart = Instance.new("Part")
	foodPart.Name = "Futter"
	foodPart.Size = Vector3.new(0.6, 0.6, 0.6)
	foodPart.Color = Color3.fromRGB(255, 193, 7)
	foodPart.Anchored = true
	foodPart.CanCollide = false
	foodPart.Position = origin
	foodPart.Parent = state.world.root
	local middle = origin:lerp(target, 0.5) + Vector3.new(0, 5, 0)
	local firstTween = TweenService:Create(foodPart, TweenInfo.new(travelTime / 2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = middle})
	firstTween:Play()
	task.delay(travelTime / 2, function()
		if not foodPart.Parent then
			return
		end
		local secondTween = TweenService:Create(foodPart, TweenInfo.new(travelTime / 2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Position = target})
		secondTween:Play()
		task.delay(travelTime / 2, function()
			if not players[player] then
				foodPart:Destroy()
				return
			end
			foodPart:Destroy()
			local worldIndex = math.clamp(math.floor(distance / state.world.sectionLength) + 1, 1, #Config.Worlds)
			state.lastWorld = worldIndex
			data.highestWorld = math.max(data.highestWorld, worldIndex)
			spawnPigeon(player, state, worldIndex, target)
			state.throwBusy = false
			sendState(player, state)
		end)
	end)
end

local function collectPrize(player, state, payload)
	local prizeId = tonumber(payload.prizeId)
	local prize = prizeId and state.pendingPrizes[prizeId]
	if not prize then
		return
	end
	local data = PlayerData.Get(player)
	table.insert(data.inventory, prize.pigeon)
	state.pendingPrizes[prizeId] = nil
	sendNotice(player, prize.pigeon.name .. " wurde eingesammelt.")
	sendState(player, state)
end

actionRemote.OnServerEvent:Connect(function(player, action, payload)
	local state = players[player]
	if not state then
		return
	end
	payload = type(payload) == "table" and payload or {}
	if action == "train" then
		train(player, state)
	elseif action == "upgradeTraining" then
		upgradeTraining(player, state)
	elseif action == "buyFood" then
		buyFood(player, state, payload)
	elseif action == "selectFood" then
		selectFood(player, state, payload)
	elseif action == "throw" then
		throwFood(player, state, payload)
	elseif action == "collectPrize" then
		collectPrize(player, state, payload)
	elseif action == "equipBest" then
		equipBest(player, state)
	elseif action == "requestState" then
		sendState(player, state)
	end
end)

Players.PlayerAdded:Connect(setupPlayer)
Players.PlayerRemoving:Connect(function(player)
	local state = players[player]
	if state then
		players[player] = nil
		WorldBuilder.Destroy(state.world)
		task.spawn(function()
			PlayerData.Save(player)
			PlayerData.Release(player)
		end)
	else
		PlayerData.Release(player)
	end
end)

for _, player in ipairs(Players:GetPlayers()) do
	setupPlayer(player)
end

task.spawn(function()
	while true do
		task.wait(1)
		for player in pairs(players) do
			local data = PlayerData.Get(player)
			if data then
				local income = coinsPerSecond(data)
				if income > 0 then
					data.coins += income
					sendState(player, players[player])
				end
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(Config.SaveInterval)
		PlayerData.SaveAll()
	end
end)

DataStoreService:BindToClose("TaubenSimulator", function()
	PlayerData.SaveAll()
end)
