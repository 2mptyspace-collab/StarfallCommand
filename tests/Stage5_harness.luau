local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local MapRegistry = require(Shared:WaitForChild("MapRegistry")).new()
local MapRenderer = require(Shared:WaitForChild("MapRenderer"))

local function assertEqual(actual, expected, label)
	if actual ~= expected then
		error(string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual)))
	end
end

local plains, err = MapRegistry:get("Plains2v2")
if not plains then error(err) end

local invalidValid, invalidErrors = MapRegistry:validate({})
assertEqual(invalidValid, false, "invalid map data fails validation")
if #invalidErrors == 0 then error("invalid map data returned no visible validation errors") end

assertEqual(plains.MapId, "Plains2v2", "stable map ID")
assertEqual(plains.Version, "1.0.0", "stable map version")
assertEqual(plains.MapSize.Width, 240, "map width")
assertEqual(plains.MapSize.Length, 240, "map length")
assertEqual(plains.MaxPlayers, 4, "2v2 map capacity")
assertEqual(plains.GameModes[1], "2:2", "2v2 game mode")

assertEqual(#plains.StartLocations, 4, "2v2 spawn count")
local teamOne = {}
local teamTwo = {}
for _, spawn in plains.StartLocations do
	if spawn.Team == 1 then table.insert(teamOne, spawn.Position) end
	if spawn.Team == 2 then table.insert(teamTwo, spawn.Position) end
end
assertEqual(#teamOne, 2, "team one spawn count")
assertEqual(#teamTwo, 2, "team two spawn count")
for _, teamOneSpawn in teamOne do
	for _, teamTwoSpawn in teamTwo do
		local distance = ((teamOneSpawn.X - teamTwoSpawn.X) ^ 2 + (teamOneSpawn.Z - teamTwoSpawn.Z) ^ 2) ^ 0.5
		if distance < 120 then error("2v2 spawn separation is too small") end
	end
end

assertEqual(MapRegistry:isInsideBounds("Plains2v2", 120, 120), true, "map bounds include edge")
assertEqual(MapRegistry:isInsideBounds("Plains2v2", 121, 0), false, "map bounds reject outside edge")
assertEqual(MapRegistry:isBlocked("Plains2v2", -58, 0), true, "obstacle collision")
assertEqual(MapRegistry:isBlocked("Plains2v2", 58, 0), true, "second obstacle collision")
assertEqual(MapRegistry:isBlocked("Plains2v2", 0, 80), false, "open walkable area")

assertEqual(#plains.MineralNodes >= 4, true, "mineral node count")
assertEqual(#plains.GasNodes >= 1, true, "gas node count")
for _, node in plains.MineralNodes do
	assertEqual(MapRegistry:isInsideBounds("Plains2v2", node.Position.X, node.Position.Z), true, "mineral node bounds")
	assertEqual(MapRegistry:isBlocked("Plains2v2", node.Position.X, node.Position.Z), false, "mineral node collision")
end

local projected = MapRenderer.projectToMinimap(plains, 0, 0)
assertEqual(projected.X, 64, "minimap centered X projection")
assertEqual(projected.Y, 64, "minimap centered Y projection")

local mapCount = #MapRegistry:list()
if mapCount < 3 then error("map registry did not retain the Stage 5 registered maps") end
assertEqual(MapRegistry:isBlocked("Plains2v2", 0, 80), false, "adding a map does not alter combat collision contract")

return true
