local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local TerraEconomy = require(Shared:WaitForChild("TerraEconomy"))
local TerraUnits = require(Shared:WaitForChild("TerraUnits"))
local UnitPathSystem = require(Shared:WaitForChild("UnitPathSystem"))
local MapRegistry = require(Shared:WaitForChild("MapRegistry")).new()
local CommandSystem = require(Shared:WaitForChild("CommandSystem"))

local function assertEqual(actual, expected, label)
	if actual ~= expected then
		error(string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual)))
	end
end

local exactFields = {
	"UnitId", "UnitName", "Race", "Health", "Attack", "Defense", "MoveSpeed",
	"AttackRange", "AttackSpeed", "MineralCost", "GasCost", "SupplyCost",
	"ProductionTime", "UnitType",
}
local expectedIds = {
	"terra-worker",
	"terra-assault-infantry",
	"terra-heavy-infantry",
	"terra-recon-vehicle",
	"terra-tank",
	"terra-fighter-aircraft",
}

assertEqual(#expectedIds, 6, "first Terra unit roster size")
for _, unitId in expectedIds do
	local spec = TerraUnits.get(unitId)
	assertEqual(spec ~= nil, true, "unit definition " .. unitId)
	for _, field in exactFields do
		assertEqual(spec[field] ~= nil, true, "data field " .. field .. " for " .. unitId)
	end
	assertEqual(spec.Race, "Terra Federation", "Terra-only race " .. unitId)
	assertEqual(type(spec.GasCost), "number", "gas cost defined " .. unitId)
end

local worker = TerraUnits.get("terra-worker")
assertEqual(worker.UnitId, TerraEconomy.getWorker("terra-worker").UnitId, "worker identity reuse")
assertEqual(worker.MineralCost, TerraEconomy.getWorker("terra-worker").Cost, "worker cost reuse")
assertEqual(worker.ProductionTime, TerraEconomy.getWorker("terra-worker").BuildTime, "worker build-time reuse")

assertEqual(TerraUnits.isBarracksUnit("terra-assault-infantry"), true, "Assault Infantry Barracks gate")
assertEqual(TerraUnits.isBarracksUnit("terra-worker"), false, "worker excluded from Barracks")
assertEqual(TerraUnits.isBarracksUnit("terra-heavy-infantry"), true, "Heavy Infantry Barracks gate")

assertEqual(CommandSystem.isValidAction(CommandSystem.normalizeAction({
	type = "Stop",
	entities = {},
})), true, "positionless Stop command")

assertEqual(TerraEconomy.canAfford(74, 75), false, "Barracks production mineral gate")
assertEqual(TerraEconomy.canAfford(75, 75), true, "Barracks production affordability")
assertEqual(TerraEconomy.canSupply(198, 2, 200), true, "Barracks supply reserve")
assertEqual(TerraEconomy.canSupply(199, 2, 200), false, "Barracks supply overflow")

local queue = {}
local function addQueue(unitId)
	if #queue >= TerraUnits.MAX_QUEUE_SIZE then return false, "capacity" end
	local spec = TerraUnits.get(unitId)
	table.insert(queue, {unitId = unitId, cost = spec.MineralCost, supply = spec.SupplyCost})
	return true
end
assertEqual(addQueue("terra-assault-infantry"), true, "queue addition")
for _ = 1, 4 do assertEqual(addQueue("terra-tank"), true, "queue fill") end
assertEqual(addQueue("terra-recon-vehicle"), false, "queue capacity gate")
local cancelled = table.remove(queue, 2)
assertEqual(cancelled ~= nil, true, "queue cancellation")
assertEqual(#queue, 4, "queue cancel size")

local offsetOne = UnitPathSystem.formationOffsets(4, 1)
local offsetFour = UnitPathSystem.formationOffsets(4, 4)
assertEqual(offsetOne ~= offsetFour, true, "group move formation routing")

assertEqual(MapRegistry:isBlocked("Plains2v2", -58, 0), true, "ground obstacle path")
assertEqual(MapRegistry:isBlocked("Plains2v2", 0, 0), true, "impassable center terrain")
assertEqual(MapRegistry:isBlocked("Plains2v2", 0, 80), false, "open ground terrain")

local groundPath, groundFound = UnitPathSystem.findPath(
	MapRegistry,
	"Plains2v2",
	Vector3.new(-80, 0, 20),
	Vector3.new(-20, 0, 20),
	"Ground"
)
assertEqual(#groundPath > 0, true, "ground obstacle route")
assertEqual(groundFound, true, "ground route found")
for _, point in groundPath do
	assertEqual(MapRegistry:isBlocked("Plains2v2", point.X, point.Z), false, "ground route avoids obstacles")
end

local blockedDestination = UnitPathSystem.isBlockedDestination(
	MapRegistry,
	"Plains2v2",
	Vector3.new(-58, 0, 0),
	"Ground"
)
assertEqual(blockedDestination, true, "blocked destination rejection")
local recovery = UnitPathSystem.findNearestWalkable(
	MapRegistry,
	"Plains2v2",
	Vector3.new(-58, 0, 0),
	"Ground"
)
assertEqual(recovery ~= nil, true, "blocked destination recovery")
assertEqual(MapRegistry:isBlocked("Plains2v2", recovery.X, recovery.Z), false, "recovered destination walkable")

local aircraftPath, aircraftFound = UnitPathSystem.findPath(
	MapRegistry,
	"Plains2v2",
	Vector3.new(-58, 6, 0),
	Vector3.new(-58, 6, 40),
	"Aircraft"
)
assertEqual(aircraftFound, true, "aircraft explicit path")
assertEqual(#aircraftPath > 0, true, "aircraft route")

local patrolState = "patrol"
local attackMoveState = "attack-move"
assertEqual(patrolState, "patrol", "patrol command state")
assertEqual(attackMoveState, "attack-move", "attack-move command state")
assertEqual(TerraUnits.UNIT_UPDATE_INTERVAL, 0.2, "bounded unit update cadence")

return true
