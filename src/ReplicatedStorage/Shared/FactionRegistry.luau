local Factions = {}

Factions["Terra Federation"] = {
	name = "Vanguard",
	color = Color3.fromRGB(72, 139, 225),
	workers = {name = "Engineer", health = 55, speed = 12, damage = 6},
	units = {
		Ranger = {health = 100, speed = 15, damage = 14, cost = 50, supply = 2},
		Titan = {health = 260, speed = 9, damage = 32, cost = 130, supply = 5},
	},
	buildings = {"Command Center", "Armory"},
}

Factions["Vanguard"] = Factions["Terra Federation"]

Factions["Bio-Hive"] = {
	name = "Bio-Hive",
	color = Color3.fromRGB(82, 196, 115),
	workers = {name = "Droneling", health = 48, speed = 13, damage = 7},
	units = {
		Swarmling = {health = 72, speed = 18, damage = 11, cost = 40, supply = 1},
		Bruiser = {health = 230, speed = 10, damage = 28, cost = 120, supply = 4},
	},
	buildings = {"Hive Core", "Mutation Chamber"},
}

Factions.Aetherion = {
	name = "Aetherion",
	color = Color3.fromRGB(170, 118, 245),
	workers = {name = "Weaver", health = 52, speed = 14, damage = 5},
	units = {
		Lancer = {health = 88, speed = 16, damage = 16, cost = 55, supply = 2},
		Sentinel = {health = 210, speed = 11, damage = 34, cost = 140, supply = 5},
	},
	buildings = {"Nexus", "Phase Foundry"},
}

return table.freeze(Factions)
