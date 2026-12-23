local Config = {}

Config.SectionLength = 40
Config.CorridorWidth = 12
Config.StartingCoins = 0
Config.StartingStrength = 1
Config.StartingFood = 10
Config.SaveInterval = 60

Config.Worlds = {
	{name = "Grüne Welt", color = Color3.fromRGB(76, 175, 80), accent = Color3.fromRGB(46, 125, 50), pigeon = "Grüntaube"},
	{name = "Sommerwelt", color = Color3.fromRGB(255, 193, 7), accent = Color3.fromRGB(255, 143, 0), pigeon = "Sontaube"},
	{name = "Schneewelt", color = Color3.fromRGB(225, 242, 255), accent = Color3.fromRGB(144, 202, 249), pigeon = "Schneetaube"},
	{name = "Herbstwelt", color = Color3.fromRGB(239, 108, 0), accent = Color3.fromRGB(183, 28, 28), pigeon = "Herbsttaube"},
	{name = "Dschungelwelt", color = Color3.fromRGB(27, 94, 32), accent = Color3.fromRGB(102, 187, 106), pigeon = "Dschungeltaube"},
	{name = "Vulkanwelt", color = Color3.fromRGB(183, 28, 28), accent = Color3.fromRGB(95, 33, 32), pigeon = "Vulkan Taube"},
	{name = "Dinosaurierwelt", color = Color3.fromRGB(109, 76, 65), accent = Color3.fromRGB(139, 195, 74), pigeon = "Dino Taube"},
	{name = "Nachtwelt", color = Color3.fromRGB(26, 35, 126), accent = Color3.fromRGB(57, 73, 171), pigeon = "Nacht Taube"},
	{name = "Eiswelt", color = Color3.fromRGB(128, 223, 239), accent = Color3.fromRGB(77, 208, 225), pigeon = "Eistaube"},
	{name = "Wüstenwelt", color = Color3.fromRGB(255, 213, 79), accent = Color3.fromRGB(255, 183, 77), pigeon = "Wüstentaube"},
	{name = "Pilzwelt", color = Color3.fromRGB(186, 104, 200), accent = Color3.fromRGB(240, 98, 146), pigeon = "Pilz Taube"},
	{name = "Unterwasserwelt", color = Color3.fromRGB(30, 136, 229), accent = Color3.fromRGB(0, 188, 212), pigeon = "Wasser Taube"},
	{name = "Kristallwelt", color = Color3.fromRGB(149, 117, 205), accent = Color3.fromRGB(179, 136, 255), pigeon = "Kristall Taube"},
	{name = "Wolkenwelt", color = Color3.fromRGB(236, 239, 241), accent = Color3.fromRGB(176, 190, 197), pigeon = "Wolken Taube"},
	{name = "Geisterwelt", color = Color3.fromRGB(96, 125, 139), accent = Color3.fromRGB(188, 170, 250), pigeon = "Geister Taube"},
	{name = "Magische Welt", color = Color3.fromRGB(216, 27, 96), accent = Color3.fromRGB(171, 71, 188), pigeon = "Magie Taube"},
	{name = "Weltraumwelt", color = Color3.fromRGB(33, 33, 33), accent = Color3.fromRGB(63, 81, 181), pigeon = "Weltraum Taube"},
	{name = "Lavawelt", color = Color3.fromRGB(255, 87, 36), accent = Color3.fromRGB(211, 47, 47), pigeon = "Lava Taube"},
	{name = "Diamantwelt", color = Color3.fromRGB(0, 188, 212), accent = Color3.fromRGB(3, 169, 244), pigeon = "Diamant Taube"},
	{name = "Secret-Welt", color = Color3.fromRGB(255, 215, 0), accent = Color3.fromRGB(255, 160, 0), pigeon = "Secret Taube"},
}

Config.FoodNames = {
	"Normale Körner",
	"Goldene Körner",
	"Brot",
	"Baguette",
	"Mais",
	"Sonnenblumenkerne",
	"Haferkörner",
	"Weizenkörner",
	"Erbsen",
	"Linsen",
	"Hanfsamen",
	"Kürbiskerne",
	"Leinsamen",
	"Chiasamen",
	"Hirse",
	"Buchweizen",
	"Gerste",
	"Roggen",
	"Kichererbsen",
	"Bohnen",
	"Erdnüsse",
	"Secret-Mix",
}

Config.Food = {}
for index, name in ipairs(Config.FoodNames) do
	table.insert(Config.Food, {
		index = index,
		name = name,
		price = index == 1 and 0 or 120 * (3 ^ (index - 2)),
		unlockWorld = math.max(1, math.min(20, index - 1)),
	})
end

Config.Rarities = {
	{name = "Common", multiplier = 1, weight = 80, growth = -4},
	{name = "Uncommon", multiplier = 1.5, weight = 50, growth = -2},
	{name = "Rare", multiplier = 2.5, weight = 25, growth = 1},
	{name = "Epic", multiplier = 4, weight = 10, growth = 2},
	{name = "Legendary", multiplier = 7, weight = 4, growth = 2},
	{name = "Mythic", multiplier = 12, weight = 1.5, growth = 1},
	{name = "Secret", multiplier = 20, weight = 0.5, growth = 0.5},
}

Config.Variants = {
	{name = "Normal", multiplier = 1, weight = 80},
	{name = "Gold", multiplier = 2, weight = 15},
	{name = "Diamant", multiplier = 4, weight = 5},
}

function Config.GetTrainingReward(level)
	return 2 ^ level
end

function Config.GetUpgradeCost(level)
	return 40 * (2 ^ level)
end

function Config.GetRarity(worldIndex)
	local total = 0
	local weighted = {}
	for _, rarity in ipairs(Config.Rarities) do
		local weight = math.max(0.1, rarity.weight + rarity.growth * worldIndex)
		total += weight
		table.insert(weighted, {rarity = rarity, weight = weight})
	end
	local roll = math.random() * total
	for _, entry in ipairs(weighted) do
		roll -= entry.weight
		if roll <= 0 then
			return entry.rarity
		end
	end
	return Config.Rarities[1]
end

function Config.GetVariant()
	local roll = math.random(100)
	if roll <= 5 then
		return Config.Variants[3]
	elseif roll <= 20 then
		return Config.Variants[2]
	end
	return Config.Variants[1]
end

function Config.CreatePigeon(worldIndex, id)
	local world = Config.Worlds[worldIndex]
	local rarity = Config.GetRarity(worldIndex)
	local variant = Config.GetVariant()
	return {
		id = id,
		world = worldIndex,
		name = world.pigeon .. " " .. tostring(id),
		rarity = rarity.name,
		variant = variant.name,
		coinsPerSecond = math.floor(worldIndex * 10 * rarity.multiplier * variant.multiplier),
	}
end

return Config
