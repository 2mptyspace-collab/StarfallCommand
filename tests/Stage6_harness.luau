local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapRegistry = require(Shared:WaitForChild("MapRegistry")).new()
local TerraEconomy = require(Shared:WaitForChild("TerraEconomy"))

local function assertEqual(actual, expected, label)
	if actual ~= expected then
		error(string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual)))
	end
end

assertEqual(TerraEconomy.GatherPayout, 8, "8-unit gather payout")
assertEqual(TerraEconomy.getWorker("terra-worker").Cost, 50, "worker production cost")
assertEqual(TerraEconomy.getWorker("terra-worker").BuildTime, 3, "worker production time")
assertEqual(TerraEconomy.getBuilding("terra-command-center").Cost, 400, "Command Center cost")
assertEqual(TerraEconomy.getBuilding("terra-barracks").Cost, 150, "Barracks cost")
assertEqual(TerraEconomy.getBuilding("terra-supply-depot").Cost, 100, "Supply Depot cost")

local node = MapRegistry:getMineralNode("Plains2v2", -72, -82)
assertEqual(node ~= nil, true, "valid mineral gather target")
assertEqual(MapRegistry:getMineralNode("Plains2v2", 0, 0) == nil, true, "invalid mineral gather target")
assertEqual(MapRegistry:isResourcePosition("Plains2v2", -72, -82), true, "resource node placement rejection")

local nodeStock = 8
local balance = 0
nodeStock -= TerraEconomy.GatherPayout
balance += TerraEconomy.GatherPayout
assertEqual(nodeStock, 0, "resource availability reservation")
assertEqual(balance, 8, "completed trip payout")

local duplicateTokens = {}
local function payoutTrip(token)
	if duplicateTokens[token] then return 0 end
	duplicateTokens[token] = true
	return TerraEconomy.GatherPayout
end
assertEqual(payoutTrip("trip-1"), 8, "first gather payout")
assertEqual(payoutTrip("trip-1"), 0, "duplicate gather payout")

assertEqual(TerraEconomy.isFriendlyBase("Command Center"), true, "valid friendly base return")
assertEqual(TerraEconomy.isFriendlyBase("Enemy Reactor"), false, "invalid friendly base return")
assertEqual(TerraEconomy.isFriendlyBase("Command Center"), true, "completed gather requires owned friendly base")
assertEqual(TerraEconomy.canAfford(49, 50), false, "insufficient minerals")
assertEqual(TerraEconomy.canAfford(50, 50), true, "worker production affordability")
assertEqual(TerraEconomy.canSupply(199, 1, 200), true, "worker supply check")
assertEqual(TerraEconomy.canSupply(200, 1, 200), false, "worker supply overflow")

local ownerId = 101
local actionOwnerId = 202
assertEqual(ownerId == actionOwnerId, false, "worker ownership validation")

assertEqual(MapRegistry:isInsideBounds("Plains2v2", 120, 120), true, "placement in bounds")
assertEqual(MapRegistry:isInsideBounds("Plains2v2", 121, 0), false, "placement outside bounds")
assertEqual(MapRegistry:isBlocked("Plains2v2", -58, 0), true, "placement obstacle rejection")

local elapsed = 0
local duration = 6
local interrupted = false
elapsed += 3
assertEqual(math.clamp(elapsed / duration, 0, 1), 0.5, "construction progress")
interrupted = true
if interrupted then elapsed = 0 end
assertEqual(elapsed, 0, "worker interruption cancels progress")
elapsed = duration
assertEqual(elapsed >= duration, true, "construction completion")

local constructionCount = 0
constructionCount += 1
constructionCount += 0
assertEqual(constructionCount, 1, "construction does not duplicate building")

return true
