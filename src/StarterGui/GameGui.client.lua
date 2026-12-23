local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")
local remotes = ReplicatedStorage:WaitForChild("RemoteEvents")
local actionRemote = remotes:WaitForChild("Action")
local stateRemote = remotes:WaitForChild("State")
local noticeRemote = remotes:WaitForChild("Notice")
local prizeRemote = remotes:WaitForChild("Prize")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "TaubenGUI"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 10
screenGui.Parent = playerGui

local latestState
local shopFrame
local inventoryFrame
local throwFrame
local menuFrame
local coinsLabel
local strengthLabel
local worldLabel
local noticeLabel
local noticeSerial = 0
local shopList
local inventoryList
local throwConnection
local throwValue = 0
local throwIndicator
local prizeQueue = {}
local currentPrize
local prizeFrame
local prizeNameLabel
local prizeInfoLabel

local function newFrame(parent, name, position, size, color, transparency)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Position = position
	frame.Size = size
	frame.BackgroundColor3 = color or Color3.fromRGB(20, 20, 20)
	frame.BackgroundTransparency = transparency or 0
	frame.BorderSizePixel = 0
	frame.Parent = parent
	return frame
end

local function newText(parent, name, text, position, size, textSize)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Text = text
	label.Position = position
	label.Size = size
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(245, 245, 245)
	label.Font = Enum.Font.Gotham
	label.TextSize = textSize or 16
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.Parent = parent
	return label
end

local function newButton(parent, name, text, position, size, callback)
	local button = Instance.new("TextButton")
	button.Name = name
	button.Text = text
	button.Position = position
	button.Size = size
	button.BackgroundColor3 = Color3.fromRGB(35, 35, 35)
	button.BackgroundTransparency = 0.1
	button.BorderSizePixel = 0
	button.TextColor3 = Color3.fromRGB(255, 255, 255)
	button.Font = Enum.Font.Gotham
	button.TextSize = 15
	button.Parent = parent
	button.MouseButton1Click:Connect(callback)
	return button
end

local function clear(frame)
	for _, child in ipairs(frame:GetChildren()) do
		child:Destroy()
	end
end

local function formatNumber(value)
	value = tonumber(value) or 0
	if value >= 1000000000 then
		return string.format("%.1f Mrd.", value / 1000000000)
	elseif value >= 1000000 then
		return string.format("%.1f Mio.", value / 1000000)
	elseif value >= 10000 then
		return string.format("%.1f Tsd.", value / 1000)
	end
	return tostring(math.floor(value))
end

local function send(action, payload)
	actionRemote:FireServer(action, payload or {})
end

local function isEquipped(pigeon)
	if not latestState then
		return false
	end
	for _, id in ipairs(latestState.equipped or {}) do
		if id == pigeon.id then
			return true
		end
	end
	return false
end

local function updateLabels()
	if not latestState then
		return
	end
	coinsLabel.Text = "Münzen: " .. formatNumber(latestState.coins)
	strengthLabel.Text = "Stärke: " .. formatNumber(latestState.strength)
	worldLabel.Text = "Welt " .. tostring(latestState.lastWorld) .. "/20"
end

local function showNotice(text)
	noticeSerial += 1
	local serial = noticeSerial
	noticeLabel.Text = text
	noticeLabel.Visible = true
	task.delay(2.5, function()
		if serial == noticeSerial then
			noticeLabel.Visible = false
		end
	end)
end

local function closePanels()
	shopFrame.Visible = false
	inventoryFrame.Visible = false
	throwFrame.Visible = false
	if throwConnection then
		throwConnection:Disconnect()
		throwConnection = nil
	end
	menuFrame.Visible = true
end

local function makeList(parent, height)
	local scrolling = Instance.new("ScrollingFrame")
	scrolling.Name = "List"
	scrolling.Position = UDim2.new(0, 10, 0, 50)
	scrolling.Size = UDim2.new(1, -20, 0, height)
	scrolling.BackgroundTransparency = 1
	scrolling.ScrollBarThickness = 4
	scrolling.CanvasSize = UDim2.new(0, 0, 0, 1200)
	scrolling.Parent = parent
	local content = newFrame(scrolling, "Content", UDim2.new(0, 0, 0, 0), UDim2.new(1, -8, 0, 1200), Color3.fromRGB(0, 0, 0), 1)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.Parent = content
	return content
end

local function rebuildShop()
	if not shopFrame or not shopFrame.Visible then
		return
	end
	clear(shopList)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.Parent = shopList
	for _, food in ipairs(Config.Food) do
		local locked = latestState and latestState.highestWorld < food.unlockWorld
		local count = latestState and latestState.food[food.index] or 0
		local row = newFrame(shopList, "Food" .. food.index, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 42), Color3.fromRGB(45, 45, 45), 0.1)
		local selectButton = newButton(row, "Select", food.name .. (locked and " (Welt " .. food.unlockWorld .. ")" or ""), UDim2.new(0, 4, 0, 4), UDim2.new(0.65, -8, 1, -8), function()
			if not locked then
				send("selectFood", {index = food.index})
			end
		end)
		selectButton.TextXAlignment = Enum.TextXAlignment.Left
		selectButton.TextTruncate = Enum.TextTruncate.AtEnd
		local buyButton = newButton(row, "Buy", locked and "Gesperrt" or (food.price == 0 and "Kostenlos" or formatNumber(food.price)), UDim2.new(0.67, 0, 0, 4), UDim2.new(0.33, -8, 1, -8), function()
			if not locked then
				send("buyFood", {index = food.index})
			end
		end)
		buyButton.Text = (not locked and count and tostring(count) or "") .. " | " .. buyButton.Text
		if locked then
			selectButton.Active = false
			buyButton.Active = false
			selectButton.BackgroundTransparency = 0.5
			buyButton.BackgroundTransparency = 0.5
		end
	end
end

local function rebuildInventory()
	if not inventoryFrame or not inventoryFrame.Visible then
		return
	end
	clear(inventoryList)
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.Parent = inventoryList
	local inventory = latestState and latestState.inventory or {}
	if #inventory == 0 then
		newText(inventoryList, "Empty", "Noch keine Tauben gesammelt.", UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 42), 15)
		return
	end
	for _, pigeon in ipairs(inventory) do
		local equippedText = isEquipped(pigeon) and " | ausgerüstet" or ""
		newText(inventoryList, "Pigeon" .. tostring(pigeon.id), pigeon.name .. " | " .. pigeon.rarity .. " | " .. pigeon.variant .. " | " .. formatNumber(pigeon.coinsPerSecond) .. " Münzen/s" .. equippedText, UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, 42), 14)
	end
end

local function openShop()
	closePanels()
	menuFrame.Visible = false
	shopFrame.Visible = true
	rebuildShop()
end

local function openInventory()
	closePanels()
	menuFrame.Visible = false
	inventoryFrame.Visible = true
	rebuildInventory()
end

local function stopThrow()
	if throwConnection then
		throwConnection:Disconnect()
		throwConnection = nil
	end
	throwFrame.Visible = false
	menuFrame.Visible = true
end

local function openThrow()
	closePanels()
	menuFrame.Visible = false
	throwFrame.Visible = true
	throwValue = 0
	local started = os.clock()
	throwConnection = RunService.Heartbeat:Connect(function()
		local elapsed = os.clock() - started
		local cycle = elapsed % 2
		local t = cycle < 1 and cycle or 2 - cycle
		throwValue = math.floor(t * 20 + 0.5)
		throwIndicator.Position = UDim2.new(t, -2, 0, 0)
	end)
end

local function showNextPrize()
	if currentPrize or #prizeQueue == 0 then
		return
	end
	currentPrize = table.remove(prizeQueue, 1)
	local pigeon = currentPrize.pigeon
	prizeNameLabel.Text = pigeon.name
	prizeInfoLabel.Text = pigeon.rarity .. " | " .. pigeon.variant .. "\n" .. formatNumber(pigeon.coinsPerSecond) .. " Münzen/s"
	prizeFrame.Visible = true
end

local topBar = newFrame(screenGui, "TopBar", UDim2.new(0, 10, 0, 10), UDim2.new(1, -20, 0, 42), Color3.fromRGB(20, 20, 20), 0.15)
coinsLabel = newText(topBar, "Coins", "Münzen: 0", UDim2.new(0, 8, 0, 0), UDim2.new(0.34, 0, 1, 0), 16)
worldLabel = newText(topBar, "World", "Welt 1/20", UDim2.new(0.34, 0, 0, 0), UDim2.new(0.32, 0, 1, 0), 16)
strengthLabel = newText(topBar, "Strength", "Stärke: 1", UDim2.new(0.66, 0, 0, 0), UDim2.new(0.34, -8, 1, 0), 16)

menuFrame = newFrame(screenGui, "Menu", UDim2.new(0, 10, 0.16, 0), UDim2.new(0, 150, 0, 274), Color3.fromRGB(20, 20, 20), 0.2)
newButton(menuFrame, "Train", "Trainieren", UDim2.new(0, 8, 0, 8), UDim2.new(1, -16, 0, 36), function()
	send("train")
end)
newButton(menuFrame, "Upgrade", "Training kaufen", UDim2.new(0, 8, 0, 50), UDim2.new(1, -16, 0, 36), function()
	send("upgradeTraining")
end)
newButton(menuFrame, "Shop", "Futter-Shop", UDim2.new(0, 8, 0, 92), UDim2.new(1, -16, 0, 36), openShop)
newButton(menuFrame, "Inventory", "Inventar", UDim2.new(0, 8, 0, 134), UDim2.new(1, -16, 0, 36), openInventory)
newButton(menuFrame, "EquipBest", "Beste ausrüsten", UDim2.new(0, 8, 0, 176), UDim2.new(1, -16, 0, 36), function()
	send("equipBest")
end)
newButton(menuFrame, "Throw", "Futter werfen", UDim2.new(0, 8, 0, 218), UDim2.new(1, -16, 0, 36), openThrow)

shopFrame = newFrame(screenGui, "Shop", UDim2.new(0.5, -160, 0.5, -220), UDim2.new(0, 320, 0, 440), Color3.fromRGB(20, 20, 20), 0.1)
shopFrame.Visible = false
newText(shopFrame, "Title", "Futter-Shop", UDim2.new(0, 0, 0, 8), UDim2.new(1, 0, 0, 32), 18)
newButton(shopFrame, "Close", "Schließen", UDim2.new(1, -90, 0, 8), UDim2.new(0, 80, 0, 32), closePanels)
shopList = makeList(shopFrame, 360)

inventoryFrame = newFrame(screenGui, "Inventory", UDim2.new(0.5, -160, 0.5, -220), UDim2.new(0, 320, 0, 440), Color3.fromRGB(20, 20, 20), 0.1)
inventoryFrame.Visible = false
newText(inventoryFrame, "Title", "Inventar", UDim2.new(0, 0, 0, 8), UDim2.new(1, 0, 0, 32), 18)
newButton(inventoryFrame, "Close", "Schließen", UDim2.new(1, -90, 0, 8), UDim2.new(0, 80, 0, 32), closePanels)
inventoryList = makeList(inventoryFrame, 360)

throwFrame = newFrame(screenGui, "Throw", UDim2.new(0.5, -140, 1, -170), UDim2.new(0, 280, 0, 150), Color3.fromRGB(20, 20, 20), 0.1)
throwFrame.Visible = false
newText(throwFrame, "Title", "Timing: 0 bis 20", UDim2.new(0, 0, 0, 8), UDim2.new(1, 0, 0, 30), 16)
local bar = newFrame(throwFrame, "Bar", UDim2.new(0, 20, 0, 50), UDim2.new(1, -40, 0, 20), Color3.fromRGB(80, 80, 80), 0)
throwIndicator = newFrame(bar, "Indicator", UDim2.new(0, -2, 0, 0), UDim2.new(0, 4, 1, 0), Color3.fromRGB(255, 255, 255), 0)
newButton(throwFrame, "Confirm", "Jetzt werfen", UDim2.new(0, 20, 0, 90), UDim2.new(0.6, -24, 0, 40), function()
	local timing = throwValue
	stopThrow()
	send("throw", {foodIndex = latestState and latestState.selectedFood or 1, timing = timing})
end)
newButton(throwFrame, "Cancel", "Abbrechen", UDim2.new(0.62, 0, 0, 90), UDim2.new(0.38, -20, 0, 40), stopThrow)

prizeFrame = newFrame(screenGui, "Prize", UDim2.new(0.5, -130, 0.5, -100), UDim2.new(0, 260, 0, 200), Color3.fromRGB(20, 20, 20), 0.05)
prizeFrame.Visible = false
prizeNameLabel = newText(prizeFrame, "Name", "", UDim2.new(0, 10, 0, 12), UDim2.new(1, -20, 0, 36), 18)
prizeInfoLabel = newText(prizeFrame, "Info", "", UDim2.new(0, 10, 0, 54), UDim2.new(1, -20, 0, 70), 15)
newButton(prizeFrame, "Collect", "Einsammeln", UDim2.new(0, 20, 1, -52), UDim2.new(1, -40, 0, 40), function()
	if currentPrize then
		send("collectPrize", {prizeId = currentPrize.id})
		currentPrize = nil
		prizeFrame.Visible = false
		task.delay(0.2, showNextPrize)
	end
end)

noticeLabel = newText(screenGui, "Notice", "", UDim2.new(0.2, 0, 1, -58), UDim2.new(0.6, 0, 0, 40), 16)
noticeLabel.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
noticeLabel.BackgroundTransparency = 0.2
noticeLabel.Visible = false

stateRemote.OnClientEvent:Connect(function(state)
	latestState = state
	updateLabels()
	rebuildShop()
	rebuildInventory()
end)

noticeRemote.OnClientEvent:Connect(showNotice)
prizeRemote.OnClientEvent:Connect(function(prize)
	table.insert(prizeQueue, prize)
	showNextPrize()
end)

send("requestState")
