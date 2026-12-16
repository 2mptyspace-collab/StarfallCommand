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
		Health = 40,
		Attack = 8,
		Defense = 0,
		MoveSpeed = 13,
		AttackRange = 16,
		AttackSpeed = 0.75,
		MineralCost = 50,
		GasCost = 0,
		SupplyCost = 1,
		ProductionTime = 4,
		UnitType = "Ground",
		ArmorClass = "Biological",
		WeaponType = "Bullet",
		AttackCapability = "GroundAndAir",
		StimpackEnabled = true,
		StimHpCost = 10,
		StimMinHp = 16,
		StimDuration = 10,
		StimFireRateMult = 1.5,
		StimMoveSpeedMult = 1.45,
	}),
	["terra-heavy-infantry"] = table.freeze({
		UnitId = "terra-heavy-infantry",
		UnitName = "Heavy Infantry",
		Race = "Terra Federation",
		Health = 125,
		Attack = 16,
		Defense = 1,
		MoveSpeed = 11,
		AttackRange = 14,
		AttackSpeed = 1.15,
		MineralCost = 100,
		GasCost = 25,
		SupplyCost = 2,
		ProductionTime = 7,
		UnitType = "Ground",
		ArmorClass = "Heavy",
		WeaponType = "Energy",
		AttackCapability = "GroundAndAir",
	}),
	["terra-recon-vehicle"] = table.freeze({
		UnitId = "terra-recon-vehicle",
		UnitName = "Recon Vehicle",
		Race = "Terra Federation",
		Health = 80,
		Attack = 20,
		Defense = 0,
		MoveSpeed = 20,
		AttackRange = 16,
		AttackSpeed = 1.1,
		MineralCost = 75,
		GasCost = 0,
		SupplyCost = 2,
		ProductionTime = 6,
		UnitType = "Ground",
		ArmorClass = "Light",
		WeaponType = "Bullet",
		AttackCapability = "GroundOnly",
	}),
	["terra-tank"] = table.freeze({
		UnitId = "terra-tank",
		UnitName = "Tank",
		Race = "Terra Federation",
		Health = 150,
		Attack = 30,
		Defense = 1,
		MoveSpeed = 10,
		AttackRange = 22,
		AttackSpeed = 1.5,
		MineralCost = 150,
		GasCost = 100,
		SupplyCost = 2,
		ProductionTime = 8,
		UnitType = "Ground",
		ArmorClass = "Mechanical",
		WeaponType = "Heavy",
		AttackCapability = "GroundOnly",
		SiegeModeEnabled = true,
		SiegeAttack = 70,
		SiegeAttackRange = 38,
		SiegeAttackSpeed = 2.4,
		SiegeSplashRadius = 8,
	}),
	["terra-dropship"] = table.freeze({
		UnitId = "terra-dropship",
		UnitName = "Dropship",
		Race = "Terra Federation",
		Health = 150,
		Attack = 0,
		Defense = 1,
		MoveSpeed = 22,
		AttackRange = 0,
		AttackSpeed = 1.0,
		MineralCost = 100,
		GasCost = 100,
		SupplyCost = 2,
		ProductionTime = 7,
		UnitType = "Aircraft",
		ArmorClass = "Air",
		WeaponType = "Bullet",
		AttackCapability = "GroundOnly",
	}),
	["terra-fighter-aircraft"] = table.freeze({
		UnitId = "terra-fighter-aircraft",
		UnitName = "Fighter Aircraft",
		Race = "Terra Federation",
		Health = 200,
		Attack = 26,
		Defense = 2,
		MoveSpeed = 24,
		AttackRange = 22,
		AttackSpeed = 1.1,
		MineralCost = 250,
		GasCost = 125,
		SupplyCost = 3,
		ProductionTime = 9,
		UnitType = "Aircraft",
		ArmorClass = "Air",
		WeaponType = "AntiAir",
		AttackCapability = "GroundAndAir",
	}),
	["terra-battlecruiser"] = table.freeze({
		UnitId = "terra-battlecruiser",
		UnitName = "Battlecruiser",
		Race = "Terra Federation",
		Health = 500,
		Attack = 35,
		Defense = 3,
		MoveSpeed = 14,
		AttackRange = 24,
		AttackSpeed = 1.2,
		MineralCost = 400,
		GasCost = 300,
		SupplyCost = 6,
		ProductionTime = 14,
		UnitType = "Aircraft",
		ArmorClass = "Air",
		WeaponType = "Energy",
		AttackCapability = "GroundAndAir",
	}),
})

TerraUnits.BarracksUnits = table.freeze({
	"terra-assault-infantry",
	"terra-heavy-infantry",
	"terra-recon-vehicle",
	"terra-tank",
	"terra-dropship",
	"terra-fighter-aircraft",
	"terra-battlecruiser",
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
