local WaitingRoom = {}

WaitingRoom.RACES = table.freeze({
	["Terra Federation"] = true,
	["Arca Civilization"] = false,
	["Nekra Legion"] = false,
})

local MODE_MINIMUM = {
	["1:1"] = 2,
	["2:2"] = 4,
	["3:3"] = 6,
	["4:4"] = 8,
	FFA = 2,
}

local function copySlot(slot)
	return {
		index = slot.index,
		state = slot.state,
		userId = slot.userId,
		name = slot.name,
		connection = slot.connection,
		race = slot.race,
		team = slot.team,
		ready = slot.ready == true,
	}
end

function WaitingRoom.normalizedMode(mode)
	if MODE_MINIMUM[tostring(mode or "")] then return tostring(mode) end
	return nil
end

function WaitingRoom.create(roomId, hostUserId, hostName, mapId, mode)
	local slots = {}
	for index = 1, 8 do
		slots[index] = {
			index = index,
			state = "empty",
			connection = "Disconnected",
			race = "None",
			team = nil,
			ready = false,
		}
	end
	slots[1] = {
		index = 1,
		state = "human",
		userId = hostUserId,
		name = hostName,
		connection = "Connected",
		race = "Terra Federation",
		team = 1,
		ready = false,
	}
	return {
		roomId = roomId,
		hostUserId = hostUserId,
		map = mapId,
		mode = WaitingRoom.normalizedMode(mode) or "4:4",
		status = "waiting",
		slots = slots,
		updatedAt = os.time(),
	}
end

function WaitingRoom.findSlot(state, userId)
	for _, slot in state.slots do
		if slot.state ~= "empty" and slot.userId == userId then
			return slot
		end
	end
	return nil
end

function WaitingRoom.findEmptySlot(state)
	for _, slot in state.slots do
		if slot.state == "empty" then return slot end
	end
	return nil
end

function WaitingRoom.addMember(state, userId, displayName)
	if not WaitingRoom.findEmptySlot(state) then return false, "Room is full" end
	if WaitingRoom.findSlot(state, userId) then return false, "Player is already in a slot" end
	local slot = WaitingRoom.findEmptySlot(state)
	slot.state = "human"
	slot.userId = userId
	slot.name = displayName
	slot.connection = "Connected"
	slot.race = "Terra Federation"
	slot.team = 1
	slot.ready = false
	state.updatedAt = os.time()
	return true, nil
end

function WaitingRoom.removeMember(state, userId)
	local slot = WaitingRoom.findSlot(state, userId)
	if not slot then return false, "Player is not in this room" end
	slot.state = "empty"
	slot.userId = nil
	slot.name = nil
	slot.connection = "Disconnected"
	slot.race = "None"
	slot.team = nil
	slot.ready = false
	state.updatedAt = os.time()
	return true, nil
end

function WaitingRoom.setTeam(state, userId, team)
	local slot = WaitingRoom.findSlot(state, userId)
	if not slot then return false, "Player is not in this room" end
	if state.mode ~= "FFA" then
		if team ~= 1 and team ~= 2 then return false, "Invalid team" end
		local minimum = MODE_MINIMUM[state.mode]
		if minimum then
			local occupied = WaitingRoom.occupiedCount(state)
			local teamSize = minimum / 2
			local targetCount = WaitingRoom.teamCount(state, team)
			if targetCount >= teamSize and slot.team ~= team then
				return false, "Team is at capacity"
			end
		end
	else
		if typeof(team) ~= "number" or team < 1 or team > 8 or team % 1 ~= 0 then
			return false, "Invalid team"
		end
	end
	slot.team = team
	slot.ready = false
	state.updatedAt = os.time()
	return true, nil
end

function WaitingRoom.setRace(state, userId, race)
	local slot = WaitingRoom.findSlot(state, userId)
	if not slot then return false, "Player is not in this room" end
	if WaitingRoom.RACES[race] ~= true then
		return false, WaitingRoom.RACES[race] == false and "Race is locked" or "Invalid race"
	end
	slot.race = race
	slot.ready = false
	state.updatedAt = os.time()
	return true, nil
end

function WaitingRoom.setReady(state, userId, ready)
	local slot = WaitingRoom.findSlot(state, userId)
	if not slot then return false, "Player is not in this room" end
	slot.ready = ready == true
	state.updatedAt = os.time()
	return true, nil
end

function WaitingRoom.occupiedCount(state)
	local count = 0
	for _, slot in state.slots do
		if slot.state ~= "empty" then count += 1 end
	end
	return count
end

function WaitingRoom.teamCount(state, team)
	local count = 0
	for _, slot in state.slots do
		if slot.state ~= "empty" and slot.team == team then count += 1 end
	end
	return count
end

function WaitingRoom.validateTeamAssignment(state)
	if state.mode == "FFA" then
		for _, slot in state.slots do
			if slot.state ~= "empty" and slot.team ~= nil then
				-- Free-for-all intentionally uses independent team/player assignments.
				if slot.team < 1 or slot.team > 8 then return false end
			end
		end
		return true
	end
	local minimum = MODE_MINIMUM[state.mode]
	if not minimum then return false end
	local teamSize = minimum / 2
	return WaitingRoom.teamCount(state, 1) <= teamSize
		and WaitingRoom.teamCount(state, 2) <= teamSize
		and WaitingRoom.teamCount(state, 1) + WaitingRoom.teamCount(state, 2) <= minimum
end

function WaitingRoom.validateMapCapacity(state, mapModule)
	if typeof(mapModule) ~= "table" then return false, "Invalid map contract" end
	if typeof(mapModule.MapId) ~= "string" or typeof(mapModule.MapName) ~= "string"
		or typeof(mapModule.MapSize) ~= "table" or typeof(mapModule.GameModes) ~= "table"
		or typeof(mapModule.MinimapData) ~= "table" then
		return false, "Map contract is missing required Stage 5 fields"
	end
	local count = WaitingRoom.occupiedCount(state)
	local minimum = tonumber(mapModule.minPlayers)
	local maximum = tonumber(mapModule.MaxPlayers)
	if not minimum or not maximum then
		return false, "Map capacity contract is incomplete"
	end
	if count < minimum or count > maximum then
		return false, "Map capacity does not match the room"
	end
	if typeof(mapModule.GameModes) == "table" then
		local allowed = false
		for _, mode in mapModule.GameModes do
			if mode == state.mode then allowed = true; break end
		end
		if not allowed then return false, "Map does not support this mode" end
	end
	local modeMinimum = MODE_MINIMUM[state.mode]
	if not modeMinimum or count < modeMinimum then
		return false, "Minimum player count is not met"
	end
	return true, nil
end

function WaitingRoom.canStart(state, mapModule)
	if state.status ~= "waiting" then return false, "Room is not waiting" end
	local mapOk, mapError = WaitingRoom.validateMapCapacity(state, mapModule)
	if not mapOk then return false, mapError end
	if not WaitingRoom.validateTeamAssignment(state) then
		return false, "Invalid team assignment"
	end
	for _, slot in state.slots do
		if slot.state ~= "empty" then
			if slot.ready ~= true then return false, "All players must be ready" end
			if WaitingRoom.RACES[slot.race] ~= true then
				return false, "Every player must select an unlocked race"
			end
		end
	end
	return true, nil
end

function WaitingRoom.start(state, mapModule)
	local ok, errorMessage = WaitingRoom.canStart(state, mapModule)
	if not ok then return false, errorMessage end
	state.status = "starting"
	state.updatedAt = os.time()
	return true, nil
end

function WaitingRoom.snapshot(state)
	local snapshot = {
		roomId = state.roomId,
		hostUserId = state.hostUserId,
		map = state.map,
		mode = state.mode,
		status = state.status,
		slots = {},
		updatedAt = state.updatedAt,
	}
	for index, slot in state.slots do
		snapshot.slots[index] = copySlot(slot)
	end
	return snapshot
end

return table.freeze(WaitingRoom)
