local TerraEconomy = require(script.Parent:WaitForChild("TerraEconomy"))

local TerraUnits = {}

local worker = TerraEconomy.getWorker("terra-worker")

TerraUnits.Units = table.freeze({
	["terra-worker"] = table.freeze({
		UnitId = "terra-worker",
		UnitName = "Worker",
		Race = "Terra Federation",
		Health = worker.Health,
		Attack = worker.Attack,
		Defense = worker.Defense,
		MoveSpeed = worker.MoveSpeed,
		AttackRange = worker.AttackRange,
		AttackSpeed = worker.AttackSpeed,
		MineralCost = worker.MineralCost,
		GasCost = 0,
		SupplyCost = worker.SupplyCost,
		ProductionTime = worker.ProductionTime,
		UnitType = "Worker",
		ArmorClass = "Biological",
		WeaponType = "Bullet",
		AttackCapability = "GroundOnly",
	}),
	["terra-assault-infantry"] = table.freeze({
		UnitId = "terra-assault-infantry",
		UnitName = "Assault Infantry",
		Race = "Terra Federation",
		Health = 110,
		Attack = 16,
		Defense = 4,
		MoveSpeed = 12,
		AttackRange = 14,
		AttackSpeed = 1.1,
		MineralCost = 75,
		GasCost = 0,
		SupplyCost = 2,
		ProductionTime = 8,
		UnitType = "Ground",
		ArmorClass = "Biological",
		WeaponType = "Bullet",
		AttackCapability = "GroundOnly",
	}),
	["terra-heavy-infantry"] = table.freeze({
		UnitId = "terra-heavy-infantry",
		UnitName = "Heavy Infantry",
		Race = "Terra Federation",
		Health = 220,
		Attack = 28,
		Defense = 8,
		MoveSpeed = 8,
		AttackRange = 12,
		AttackSpeed = 1.4,
		MineralCost = 125,
		GasCost = 0,
		SupplyCost = 4,
		ProductionTime = 12,
		UnitType = "Ground",
		ArmorClass = "Heavy",
		WeaponType = "Energy",
		AttackCapability = "GroundAndAir",
	}),
	["terra-recon-vehicle"] = table.freeze({
		UnitId = "terra-recon-vehicle",
		UnitName = "Recon Vehicle",
		Race = "Terra Federation",
		Health = 150,
		Attack = 12,
		Defense = 5,
		MoveSpeed = 20,
		AttackRange = 18,
		AttackSpeed = 0.8,
		MineralCost = 100,
		GasCost = 0,
		SupplyCost = 3,
		ProductionTime = 10,
		UnitType = "Ground",
		ArmorClass = "Light",
		WeaponType = "Bullet",
		AttackCapability = "GroundOnly",
	}),
	["terra-tank"] = table.freeze({
		UnitId = "terra-tank",
		UnitName = "Tank",
		Race = "Terra Federation",
		Health = 340,
		Attack = 42,
		Defense = 12,
		MoveSpeed = 7,
		AttackRange = 22,
		AttackSpeed = 1.8,
		MineralCost = 175,
		GasCost = 0,
		SupplyCost = 5,
		ProductionTime = 16,
		UnitType = "Ground",
		ArmorClass = "Mechanical",
		WeaponType = "Heavy",
		AttackCapability = "GroundOnly",
	}),
	["terra-fighter-aircraft"] = table.freeze({
		UnitId = "terra-fighter-aircraft",
		UnitName = "Fighter Aircraft",
		Race = "Terra Federation",
		Health = 130,
		Attack = 22,
		Defense = 3,
		MoveSpeed = 24,
		AttackRange = 20,
		AttackSpeed = 0.9,
		MineralCost = 150,
		GasCost = 0,
		SupplyCost = 4,
		ProductionTime = 14,
		UnitType = "Aircraft",
		ArmorClass = "Air",
		WeaponType = "AntiAir",
		AttackCapability = "GroundAndAir",
	}),
})

TerraUnits.BarracksUnits = table.freeze({
	"terra-assault-infantry",
	"terra-heavy-infantry",
	"terra-recon-vehicle",
	"terra-tank",
	"terra-fighter-aircraft",
})

TerraUnits.MAX_QUEUE_SIZE = 5
TerraUnits.UNIT_UPDATE_INTERVAL = 0.2

function TerraUnits.get(unitId: string?)
	return TerraUnits.Units[tostring(unitId or "")]
end

function TerraUnits.getByName(unitName: string?)
	for _, spec in TerraUnits.Units do
		if spec.UnitName == unitName then return spec end
	end
	return nil
end

function TerraUnits.isBarracksUnit(unitId: string?)
	local value = tostring(unitId or "")
	for _, barracksUnitId in TerraUnits.BarracksUnits do
		if barracksUnitId == value then return true end
	end
	return false
end

function TerraUnits.movementType(unitId: string?)
	local spec = TerraUnits.get(unitId)
	return spec and spec.UnitType or "Ground"
end

return table.freeze(TerraUnits)
