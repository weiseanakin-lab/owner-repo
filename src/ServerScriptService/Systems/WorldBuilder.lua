local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config")

local WorldBuilder = {}
local nextOffset = 0

local function createPart(parent, name, size, position, color, canCollide)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Color = color
	part.Anchored = true
	part.CanCollide = canCollide
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function pigeonColor(pigeon)
	if pigeon.variant == "Gold" then
		return Color3.fromRGB(255, 215, 0)
	elseif pigeon.variant == "Diamant" then
		return Color3.fromRGB(0, 188, 212)
	end
	local world = Config.Worlds[pigeon.world] or Config.Worlds[1]
	return world.color
end

function WorldBuilder.CreatePigeonModel(parent, pigeon, position)
	local model = Instance.new("Model")
	model.Name = "Pigeon_" .. tostring(pigeon.id)
	local color = pigeonColor(pigeon)
	local body = createPart(model, "Body", Vector3.new(1, 0.7, 1.2), position, color, false)
	local head = createPart(model, "Head", Vector3.new(0.6, 0.6, 0.6), position + Vector3.new(0, 0.6, -0.6), color, false)
	createPart(model, "Beak", Vector3.new(0.25, 0.2, 0.35), position + Vector3.new(0, 0.55, -1), Color3.fromRGB(255, 152, 0), false)
	createPart(model, "LeftWing", Vector3.new(0.2, 0.5, 0.9), position + Vector3.new(-0.6, 0.1, 0), color, false)
	createPart(model, "RightWing", Vector3.new(0.2, 0.5, 0.9), position + Vector3.new(0.6, 0.1, 0), color, false)
	model.PrimaryPart = body
	model:PivotTo(body:GetPivot())
	return model, head
end

function WorldBuilder.MoveModel(model, target, duration)
	if typeof(target) == "Vector3" then
		target = CFrame.new(target)
	end
	local start = model:GetPivot()
	local started = os.clock()
	local connection
	connection = RunService.Heartbeat:Connect(function()
		if not model.Parent then
			connection:Disconnect()
			return
		end
		local t = math.clamp((os.clock() - started) / duration, 0, 1)
		model:PivotTo(start:lerp(target, t))
		if t >= 1 then
			connection:Disconnect()
		end
	end)
end

function WorldBuilder.Create(player)
	nextOffset += 1
	local offset = Vector3.new(nextOffset * 1000, 0, 0)
	local root = Instance.new("Folder")
	root.Name = "PlayerArea_" .. tostring(player.UserId)
	root.Parent = Workspace

	local function pos(x, y, z)
		return offset + Vector3.new(x, y, z)
	end

	createPart(root, "AreaBase", Vector3.new(24, 2, 24), pos(0, -1, 0), Color3.fromRGB(120, 180, 120), true)
	createPart(root, "BackWall", Vector3.new(24, 4, 1), pos(0, 2, 12), Color3.fromRGB(100, 150, 100), true)
	createPart(root, "LeftWall", Vector3.new(1, 4, 24), pos(-12, 2, 0), Color3.fromRGB(100, 150, 100), true)
	createPart(root, "RightWall", Vector3.new(1, 4, 24), pos(12, 2, 0), Color3.fromRGB(100, 150, 100), true)

	local pens = {}
	for index = 1, 4 do
		local x = -6 + (index - 1) * 4
		createPart(root, "PenBase" .. index, Vector3.new(3.5, 0.2, 4), pos(x, 0.1, 0), Color3.fromRGB(190, 170, 120), true)
		createPart(root, "PenFront" .. index, Vector3.new(3.5, 1, 0.2), pos(x, 0.6, -2), Color3.fromRGB(120, 90, 60), true)
		createPart(root, "PenBack" .. index, Vector3.new(3.5, 1, 0.2), pos(x, 0.6, 2), Color3.fromRGB(120, 90, 60), true)
		createPart(root, "PenLeft" .. index, Vector3.new(0.2, 1, 4), pos(x - 1.75, 0.6, 0), Color3.fromRGB(120, 90, 60), true)
		createPart(root, "PenRight" .. index, Vector3.new(0.2, 1, 4), pos(x + 1.75, 0.6, 0), Color3.fromRGB(120, 90, 60), true)
		table.insert(pens, pos(x, 0.8, 0))
	end

	createPart(root, "TrainingBase", Vector3.new(4, 0.2, 4), pos(0, 0.1, 8), Color3.fromRGB(160, 160, 160), true)
	createPart(root, "TrainingPostLeft", Vector3.new(0.3, 3, 0.3), pos(-1, 1.5, 8), Color3.fromRGB(80, 80, 80), true)
	createPart(root, "TrainingPostRight", Vector3.new(0.3, 3, 0.3), pos(1, 1.5, 8), Color3.fromRGB(80, 80, 80), true)
	createPart(root, "TrainingBar", Vector3.new(2.3, 0.3, 0.3), pos(0, 3, 8), Color3.fromRGB(80, 80, 80), true)

	createPart(root, "ShopCounter", Vector3.new(4, 1, 1), pos(0, 0.5, -7), Color3.fromRGB(150, 100, 60), true)
	createPart(root, "ThrowLine", Vector3.new(12, 0.1, 0.5), pos(0, 0.05, -12), Color3.fromRGB(255, 0, 0), false)
	createPart(root, "ConnectorGround", Vector3.new(Config.CorridorWidth, 1, 3), pos(0, -0.5, -13.5), Color3.fromRGB(120, 180, 120), true)

	for index, world in ipairs(Config.Worlds) do
		local z = -15 - (index - 1) * Config.SectionLength - Config.SectionLength / 2
		createPart(root, "World" .. index .. "Ground", Vector3.new(Config.CorridorWidth, 1, Config.SectionLength), pos(0, -0.5, z), world.color, true)
		createPart(root, "World" .. index .. "LeftWall", Vector3.new(1, 4, Config.SectionLength), pos(-Config.CorridorWidth / 2 - 0.5, 2, z), world.accent, true)
		createPart(root, "World" .. index .. "RightWall", Vector3.new(1, 4, Config.SectionLength), pos(Config.CorridorWidth / 2 + 0.5, 2, z), world.accent, true)
	end

	return {
		root = root,
		offset = offset,
		spawnPosition = pos(0, 1, 10),
		trainingPosition = pos(0, 0, 8),
		shopPosition = pos(0, 0, -7),
		throwLinePosition = pos(0, 0, -12),
		throwOrigin = pos(0, 1.5, -13),
		forward = Vector3.new(0, 0, -1),
		sectionLength = Config.SectionLength,
		corridorStart = pos(0, 0, -15),
		pens = pens,
		penModels = {},
		groundY = 0.5,
	}
end

function WorldBuilder.SetPens(world, pigeons)
	for _, model in ipairs(world.penModels) do
		model:Destroy()
	end
	world.penModels = {}
	for index, pigeon in ipairs(pigeons) do
		local position = world.pens[index]
		if position then
			local model = WorldBuilder.CreatePigeonModel(world.root, pigeon, position)
			table.insert(world.penModels, model)
		end
	end
end

function WorldBuilder.Destroy(world)
	if world and world.root then
		world.root:Destroy()
	end
end

return WorldBuilder
