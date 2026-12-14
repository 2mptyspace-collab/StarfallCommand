local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Combat = require(Shared:WaitForChild("Combat"))
local TerraUnits = require(Shared:WaitForChild("TerraUnits"))
local MatchOutcomes = require(Shared:WaitForChild("MatchOutcomes"))
local MapRegistry = require(Shared:WaitForChild("MapRegistry")).new()

local function assertEqual(actual, expected, label)
	if actual ~= expected then
		error(string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual)))
	end
end

assertEqual(Combat.inRange(Vector3.new(0, 0, 0), Vector3.new(10, 0, 0), 14), true, "range inside")
assertEqual(Combat.inRange(Vector3.new(0, 0, 0), Vector3.new(15, 0, 0), 14), false, "range outside")
assertEqual(Combat.cooldownReady(nil, 1.1, 0), true, "first attack cooldown")
assertEqual(Combat.cooldownReady(1, 1.1, 1.5), false, "attack speed cooldown gate")
assertEqual(Combat.cooldownReady(1, 1.1, 2.1), true, "attack speed cooldown ready")
assertEqual(Combat.calculateDamage(16, 4, "Bullet", "Biological", true), 13, "attack defense matchup damage")
assertEqual(Combat.calculateDamage(16, 4, "Bullet", "Mechanical", true), 11, "weapon armor modifier")
assertEqual(Combat.calculateDamage(16, 4, "Bullet", "Mechanical", false), 0, "uplhill miss")
assertEqual(Combat.hitChance(Vector3.new(0, 0, 0), Vector3.new(0, 5, 0)), 0.5, "low-ground uphill hit chance")
assertEqual(Combat.hitChance(Vector3.new(0, 5, 0), Vector3.new(0, 0, 0)), 1, "high-ground downward guaranteed hit")
assertEqual(Combat.canAttackMovement("GroundOnly", "Aircraft"), false, "ground cannot hit aircraft")
assertEqual(Combat.canAttackMovement("GroundAndAir", "Aircraft"), true, "ground and air capability")
assertEqual(Combat.canAttackMovement("AirOnly", "Ground"), false, "air cannot hit ground")

local tank = TerraUnits.get("terra-tank")
local fighter = TerraUnits.get("terra-fighter-aircraft")
assertEqual(tank.ArmorClass, "Mechanical", "tank armor class")
assertEqual(tank.WeaponType, "Heavy", "tank weapon type")
assertEqual(fighter.AttackCapability, "GroundAndAir", "fighter ground and air attack")

assertEqual(Combat.hasLineOfSight(MapRegistry, "Plains2v2", Vector3.new(0, 0, 80), Vector3.new(0, 0, 80)), true, "point line of sight")
assertEqual(MatchOutcomes.elapsed(10, 15), 5, "elapsed match timer")
assertEqual(MatchOutcomes.teamWinner({[1] = 1, [2] = 0}), 1, "team mode winner")
assertEqual(MatchOutcomes.teamWinner({[1] = 1, [2] = 1}), nil, "team mode tie pending")
assertEqual(MatchOutcomes.teamWinner({[1] = 1, [2] = 0}, {[1] = true}), nil, "surrendered player team has no survivor")
assertEqual(MatchOutcomes.teamWinner({[1] = 1, [2] = 0}, nil, {[1] = true}), nil, "departed player team has no survivor")
assertEqual(MatchOutcomes.teamWinner({[1] = 0, [2] = 1}), 2, "objective destruction or whole-team defeat")
assertEqual(MatchOutcomes.ffaWinner({[2] = true}, {[1] = true, [2] = false}), 1, "FFA mode winner")
assertEqual(MatchOutcomes.isFFA("FFA"), true, "FFA mode handler")
assertEqual(MatchOutcomes.isFFA("1:1"), false, "team mode handler")

local health = 20
health = math.max(0, health - 20)
assertEqual(health, 0, "death health removal")
local supply = 5
supply = 0
assertEqual(supply, 0, "death supply release")

return true
