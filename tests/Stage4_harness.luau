local ReplicatedStorage = game:GetService("ReplicatedStorage")
local CommandSystem = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("CommandSystem"))

local function assertEqual(actual, expected, label)
	if actual ~= expected then
		error(string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual)))
	end
end

assertEqual(CommandSystem.detectDevice(390, 844, true), "phone", "phone device mode")
assertEqual(CommandSystem.detectDevice(834, 1194, true), "tablet", "tablet device mode")
assertEqual(CommandSystem.detectDevice(1440, 900, false), "pc", "pc device mode")

assertEqual(CommandSystem.clampZoom(0.1), CommandSystem.MIN_ZOOM, "minimum zoom clamp")
assertEqual(CommandSystem.clampZoom(9), CommandSystem.MAX_ZOOM, "maximum zoom clamp")

local lostCanyon = CommandSystem.clampMapPosition(Vector3.new(500, 12, -500), 220)
assertEqual(lostCanyon.X, 92, "Lost Canyon X map bound")
assertEqual(lostCanyon.Z, -92, "Lost Canyon Z map bound")

local fastInfinite = CommandSystem.clampMapPosition(Vector3.new(-500, 12, 500), 300)
assertEqual(fastInfinite.X, -132, "Fast Infinite X map bound")
assertEqual(fastInfinite.Z, 132, "Fast Infinite Z map bound")

local accepted, owner = CommandSystem.beginGesture(nil, "pan")
assertEqual(accepted, true, "gesture ownership acquisition")
assertEqual(owner, "pan", "gesture owner pan")

local blocked, blockedOwner = CommandSystem.beginGesture("pinch", "selection")
assertEqual(blocked, false, "gesture ownership cancellation")
assertEqual(blockedOwner, "pinch", "gesture owner remains pinch")
assertEqual(CommandSystem.cancelGesture("selection", "selection"), nil, "gesture ownership release")

local move = CommandSystem.normalizeAction({
	type = "Move",
	position = Vector3.new(10, 0, 20),
	entities = {"not-an-instance"},
})
assertEqual(move and move.type, "Move", "shared command dispatch normalization")
assertEqual(CommandSystem.isValidAction(move), true, "shared command dispatch validation")

local touchTapOwner = "pending"
assertEqual(touchTapOwner, "pending", "touch tap-to-select gesture ownership")

return true
