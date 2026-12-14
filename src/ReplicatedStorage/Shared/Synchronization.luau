local Synchronization = {}

Synchronization.SNAPSHOT_CADENCE = 0.2
Synchronization.COMMAND_WINDOW_SECONDS = 1
Synchronization.MAX_COMMANDS_PER_SECOND = 12
Synchronization.DISCONNECT_GRACE_SECONDS = 30
Synchronization.SNAPSHOT_MAX_AGE_SECONDS = 2

function Synchronization.correlation(roomId: any, matchId: any, playerId: any)
	return table.concat({
		"room=" .. tostring(roomId or "unknown"),
		"match=" .. tostring(matchId or "none"),
		"player=" .. tostring(playerId or "none"),
	}, "|")
end

function Synchronization.redact(text: any)
	local value = tostring(text or "")
	value = value:gsub("(password%s*[=:]%s*)[^%s,;]+", "%1[REDACTED]")
	value = value:gsub("(token%s*[=:]%s*)[^%s,;]+", "%1[REDACTED]")
	value = value:gsub("(key%s*[=:]%s*)[^%s,;]+", "%1[REDACTED]")
	return value
end

function Synchronization.acceptSequence(lastSequence: number?, nextSequence: number?)
	if typeof(nextSequence) ~= "number" then
		return false
	end
	if not lastSequence then
		return true
	end
	return nextSequence > lastSequence
end

function Synchronization.rateAllowed(window: any, now: number, limit: number?)
	local allowed = tonumber(limit) or Synchronization.MAX_COMMANDS_PER_SECOND
	local timestamps = typeof(window) == "table" and window or {}
	local cutoff = now - Synchronization.COMMAND_WINDOW_SECONDS
	local retained = {}
	for _, timestamp in timestamps do
		if timestamp > cutoff then
			table.insert(retained, timestamp)
		end
	end
	if #retained >= allowed then
		window = retained
		return false, retained
	end
	table.insert(retained, now)
	return true, retained
end

function Synchronization.makeSnapshot(sequence: number, matchId: string, room: any, resources: any, units: any)
	return {
		sequence = sequence,
		matchId = matchId,
		room = room,
		resources = resources,
		units = units,
		capturedAt = os.clock(),
	}
end

function Synchronization.makeDelta(previous: any, snapshot: any)
	local previousUnits = typeof(previous) == "table" and previous.units or {}
	local nextUnits = typeof(snapshot) == "table" and snapshot.units or {}
	local changed = {}
	local removed = {}
	local seen = {}
	for key, unit in nextUnits do
		seen[key] = true
		local prior = previousUnits[key]
		local differs = typeof(prior) ~= "table"
		if typeof(prior) == "table" then
			for field, value in unit do
				if prior[field] ~= value then
					differs = true
					break
				end
			end
			if not differs then
				for field in prior do
					if unit[field] == nil then
						differs = true
						break
					end
				end
			end
		end
		if differs then
			changed[key] = unit
		end
	end
	for key in previousUnits do
		if not seen[key] then
			table.insert(removed, key)
		end
	end
	return {
		sequence = snapshot.sequence,
		matchId = snapshot.matchId,
		room = snapshot.room,
		resources = snapshot.resources,
		unitsChanged = changed,
		unitsRemoved = removed,
		capturedAt = snapshot.capturedAt,
	}
end

function Synchronization.isStale(lastSequence: number?, nextSequence: number?)
	if typeof(nextSequence) ~= "number" then
		return true
	end
	return typeof(lastSequence) == "number" and nextSequence <= lastSequence
end

function Synchronization.terminalState(reason: string)
	if reason == "LobbyShutdown" or reason == "BattleShutdown" or reason == "HostDeparted" then
		return "Cancelled"
	end
	if reason == "Disconnected" then
		return "Surrendered"
	end
	return "Resolved"
end

return table.freeze(Synchronization)
