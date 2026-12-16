local TerraEconomy = {}

TerraEconomy.FactionId = "terra-federation"
TerraEconomy.FactionName = "Terra Federation"
TerraEconomy.GatherPayout = 8
TerraEconomy.GasPayout = 8

-- Classic StarCraft 1 Terran economy & structure stats.
TerraEconomy.Workers = table.freeze({
	["terra-worker"] = table.freeze({
		UnitId = "terra-worker",
		Name = "SCV",
		Cost = 50,
		Supply = 1,
		BuildTime = 3,
		Kind = "Worker",
		UnitName = "Worker",
		Race = "Terra Federation",
		Health = 60,
		Attack = 5,
		Defense = 0,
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
		Cost = 400,
		Health = 1500,
		Defense = 1,
		BuildTime = 10,
		Supply = 10,
		Size = table.freeze({X = 12, Y = 5, Z = 12}),
	}),
	["terra-barracks"] = table.freeze({
		BuildingId = "terra-barracks",
		Name = "Barracks",
		Cost = 150,
		Health = 1000,
		Defense = 1,
		BuildTime = 7,
		Supply = 0,
		Size = table.freeze({X = 10, Y = 5, Z = 10}),
	}),
	["terra-supply-depot"] = table.freeze({
		BuildingId = "terra-supply-depot",
		Name = "Supply Depot",
		Cost = 100,
		Health = 500,
		Defense = 1,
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
		Cost = 50,
		Supply = 1,
		BuildTime = 4,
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
