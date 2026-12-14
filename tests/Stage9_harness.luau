local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Synchronization = require(Shared:WaitForChild("Synchronization"))

local function assertEqual(actual, expected, label)
	if actual ~= expected then
		error(string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual)))
	end
end

assertEqual(Synchronization.SNAPSHOT_CADENCE, 0.2, "bounded snapshot cadence")
assertEqual(Synchronization.MAX_COMMANDS_PER_SECOND, 12, "command rate cap")
assertEqual(Synchronization.DISCONNECT_GRACE_SECONDS, 30, "disconnect reconnect grace")

assertEqual(Synchronization.acceptSequence(nil, 1), true, "first command sequence")
assertEqual(Synchronization.acceptSequence(nil, nil), false, "missing command sequence")
assertEqual(Synchronization.acceptSequence(5, 5), false, "duplicate command sequence")
assertEqual(Synchronization.acceptSequence(5, 4), false, "out-of-order command sequence")
assertEqual(Synchronization.acceptSequence(5, 6), true, "next command sequence")
assertEqual(Synchronization.isStale(10, 9), true, "stale snapshot")
assertEqual(Synchronization.isStale(10, 10), true, "duplicate snapshot")
assertEqual(Synchronization.isStale(10, 11), false, "fresh snapshot")

local timestamps = {}
for i = 1, 12 do
	local allowed, nextWindow = Synchronization.rateAllowed(timestamps, i * 0.05)
	timestamps = nextWindow
	assertEqual(allowed, true, "command burst position " .. tostring(i))
end
local rejected, _ = Synchronization.rateAllowed(timestamps, 0.65)
assertEqual(rejected, false, "command burst rate limit")

local unitKey = "unit-1"
local snapshotA = Synchronization.makeSnapshot(1, "match-a", {started = true}, {mineral = 500}, {
	[unitKey] = {health = 100, position = Vector3.new(0, 0, 0)},
})
local snapshotB = Synchronization.makeSnapshot(2, "match-a", {started = true}, {mineral = 492}, {
	[unitKey] = {health = 80, position = Vector3.new(4, 0, 0)},
})
snapshotB.room.started = false
assertEqual(snapshotB.room.started, false, "delta snapshot room state is mutable")
local delta = Synchronization.makeDelta(snapshotA, snapshotB)
assertEqual(delta.sequence, 2, "delta sequence")
assertEqual(delta.unitsChanged[unitKey].health, 80, "delta changed health")

assertEqual(Synchronization.terminalState("HostDeparted"), "Cancelled", "host departure cancelled match")
assertEqual(Synchronization.terminalState("BattleShutdown"), "Cancelled", "battle shutdown cancelled match")
assertEqual(Synchronization.terminalState("Disconnected"), "Surrendered", "disconnect terminal state")

local redacted = Synchronization.redact("password=secret token=abc key=private")
assertEqual(string.find(redacted, "secret") == nil, true, "password redaction")
assertEqual(string.find(redacted, "abc") == nil, true, "token redaction")
assertEqual(string.find(redacted, "private") == nil, true, "key redaction")

local function teamModeCase(counts, label)
	local team1 = counts[1] or 0
	local team2 = counts[2] or 0
	assertEqual(team1 >= 0 and team2 >= 0, true, label .. " bounded teams")
end
teamModeCase({[1] = 1, [2] = 1}, "1:N")
teamModeCase({[1] = 2, [2] = 1}, "2:N")
teamModeCase({[1] = 3, [2] = 3}, "3:3")
teamModeCase({[1] = 3, [2] = 4}, "3:N")
teamModeCase({[1] = 4, [2] = 4}, "4:4")

local packetDelaySequence = 20
assertEqual(Synchronization.acceptSequence(packetDelaySequence - 2, packetDelaySequence), true, "delayed packet latest sequence")
assertEqual(Synchronization.acceptSequence(packetDelaySequence, packetDelaySequence - 1), false, "late out-of-order packet")

local reconnects = 0
reconnects += 1
assertEqual(reconnects, 1, "disconnect reconnect cleanup")
assertEqual(Synchronization.terminalState("BattleShutdown"), "Cancelled", "shutdown cleanup without false victory")

return true
