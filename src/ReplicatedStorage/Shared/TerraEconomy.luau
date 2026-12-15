local TerraEconomy = {}

TerraEconomy.FactionId = "terra-federation"
TerraEconomy.FactionName = "Terra Federation"
TerraEconomy.GatherPayout = 8

-- Prototype values are intentionally small and centralized for balancing.
TerraEconomy.Workers = table.freeze({
	["terra-worker"] = table.freeze({
		UnitId = "terra-worker",
		Name = "Engineer",
		Cost = 50,
		Supply = 1,
		BuildTime = 3,
		Kind = "Worker",
		UnitName = "Worker",
		Race = "Terra Federation",
		Health = 55,
		Attack = 6,
		Defense = 1,
		MoveSpeed = 12,
		AttackRange = 6,
		AttackSpeed = 1.2,
		MineralCost = 50,
		GasCost = 0,
		SupplyCost = 1,
		ProductionTime = 3,
		UnitType = "Worker",
	}),
})

TerraEconomy.Buildings = table.freeze({
	["terra-command-center"] = table.freeze({
		BuildingId = "terra-command-center",
		Name = "Command Center",
		Cost = 300,
		BuildTime = 8,
		Supply = 10,
		Size = table.freeze({X = 12, Y = 5, Z = 12}),
	}),
	["terra-barracks"] = table.freeze({
		BuildingId = "terra-barracks",
		Name = "Barracks",
		Cost = 100,
		BuildTime = 6,
		Supply = 0,
		Size = table.freeze({X = 10, Y = 5, Z = 10}),
	}),
	["terra-supply-depot"] = table.freeze({
		BuildingId = "terra-supply-depot",
		Name = "Supply Depot",
		Cost = 100,
		BuildTime = 5,
		Supply = 8,
		Size = table.freeze({X = 8, Y = 4, Z = 8}),
	}),
})

-- Stage 7 Barracks production hooks.
TerraEconomy.ProductionHooks = table.freeze({
	["terra-assault-infantry"] = table.freeze({
		UnitId = "terra-assault-infantry",
		From = "terra-barracks",
		Cost = 75,
		Supply = 2,
		BuildTime = 8,
		Enabled = true,
	}),
})

function TerraEconomy.getWorker(unitId: string?)
	return TerraEconomy.Workers[tostring(unitId or "")]
end

function TerraEconomy.getBuilding(buildingId: string?)
	return TerraEconomy.Buildings[tostring(buildingId or "")]
end

function TerraEconomy.canAfford(minerals: number, cost: number)
	return type(minerals) == "number" and type(cost) == "number" and minerals >= cost
end

function TerraEconomy.canSupply(currentSupply: number, addedSupply: number, maxSupply: number)
	return type(currentSupply) == "number"
		and type(addedSupply) == "number"
		and type(maxSupply) == "number"
		and currentSupply + addedSupply <= maxSupply
end

function TerraEconomy.isFriendlyBase(kind: string?)
	local value = tostring(kind or "")
	return value == "Command Center" or value == "Command" or value == "Barracks"
end

return table.freeze(TerraEconomy)
