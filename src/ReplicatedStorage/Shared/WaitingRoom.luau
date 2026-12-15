local WaitingRoom = {}

WaitingRoom.RACES = table.freeze({
	["Terra Federation"] = true,
	["Arca Civilization"] = false,
	["Nekra Legion"] = false,
})

WaitingRoom.COLOR_ORDER = table.freeze({
	"blue",
	"red",
	"yellow",
	"green",
	"purple",
	"cyan",
	"orange",
	"white",
})

WaitingRoom.COLORS = table.freeze({
	blue = table.freeze({key = "blue", hex = "#3B82F6", r = 59, g = 130, b = 246}),
	red = table.freeze({key = "red", hex = "#EF4444", r = 239, g = 68, b = 68}),
	yellow = table.freeze({key = "yellow", hex = "#FACC15", r = 250, g = 204, b = 21}),
	green = table.freeze({key = "green", hex = "#22C55E", r = 34, g = 197, b = 94}),
	purple = table.freeze({key = "purple", hex = "#A855F7", r = 168, g = 85, b = 247}),
	cyan = table.freeze({key = "cyan", hex = "#06B6D4", r = 6, g = 182, b = 212}),
	orange = table.freeze({key = "orange", hex = "#F97316", r = 249, g = 115, b = 22}),
	white = table.freeze({key = "white", hex = "#F3F4F6", r = 243, g = 244, b = 246}),
})

local MODE_MINIMUM = {
	["1:1"] = 2,
	["2:2"] = 4,
	["3:3"] = 6,
	["4:4"] = 8,
	FFA = 2,
}

local MODE_MAX_SLOTS = {
	["1:1"] = 2,
	["2:2"] = 4,
	["3:3"] = 6,
	["4:4"] = 8,
	FFA = 8,
}

local function isActiveState(slotState)
	return slotState == "human" or slotState == "ai"
end

function WaitingRoom.defaultColorForSlot(index)
	local idx = ((math.max(1, tonumber(index) or 1) - 1) % #WaitingRoom.COLOR_ORDER) + 1
	return WaitingRoom.COLOR_ORDER[idx]
end

function WaitingRoom.isValidColor(colorKey)
	return type(colorKey) == "string" and WaitingRoom.COLORS[colorKey] ~= nil
end

function WaitingRoom.getColor3(colorKey)
	local spec = WaitingRoom.COLORS[tostring(colorKey or "blue")] or WaitingRoom.COLORS.blue
	return Color3.fromRGB(spec.r, spec.g, spec.b)
end

function WaitingRoom.nextColor(currentColor)
	for i, key in WaitingRoom.COLOR_ORDER do
		if key == currentColor then
			return WaitingRoom.COLOR_ORDER[i + 1] or WaitingRoom.COLOR_ORDER[1]
		end
	end
	return WaitingRoom.COLOR_ORDER[1]
end

function WaitingRoom.modeMaxSlots(mode)
	return MODE_MAX_SLOTS[tostring(mode or "4:4")] or 8
end

function WaitingRoom.slotTeamForIndex(mode, index)
	local m = tostring(mode or "4:4")
	if m == "FFA" then
		return math.clamp(tonumber(index) or 1, 1, 8)
	end
	local maxSlots = MODE_MAX_SLOTS[m] or 8
	local teamSize = math.floor(maxSlots / 2)
	if (tonumber(index) or 1) <= teamSize then
		return 1
	end
	return 2
end

local function copySlot(slot)
	return {
		index = slot.index,
		state = slot.state,
		userId = slot.userId,
		name = slot.name,
		connection = slot.connection,
		race = slot.race,
		team = slot.team,
		color = slot.color or WaitingRoom.defaultColorForSlot(slot.index),
		ready = slot.ready == true,
	}
end

function WaitingRoom.normalizedMode(mode)
	if MODE_MINIMUM[tostring(mode or "")] then return tostring(mode) end
	return nil
end

function WaitingRoom.create(roomId, hostUserId, hostName, mapId, mode, meta)
	local normalized = WaitingRoom.normalizedMode(mode) or "4:4"
	local maxSlots = WaitingRoom.modeMaxSlots(normalized)
	local slots = {}
	for index = 1, 8 do
		local isOpenForMode = index <= maxSlots
		slots[index] = {
			index = index,
			state = isOpenForMode and "empty" or "closed",
			connection = "Disconnected",
			race = "None",
			team = WaitingRoom.slotTeamForIndex(normalized, index),
			color = WaitingRoom.defaultColorForSlot(index),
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
		color = WaitingRoom.defaultColorForSlot(1),
		ready = false,
	}
	local metaTable = typeof(meta) == "table" and meta or {}
	return {
		roomId = roomId,
		roomName = metaTable.roomName or roomId,
		gameType = metaTable.gameType or "Standard",
		gameSpeed = metaTable.gameSpeed or "Fastest",
		hasPassword = metaTable.hasPassword == true,
		hostUserId = hostUserId,
		map = mapId,
		mode = normalized,
		status = "waiting",
		slots = slots,
		updatedAt = os.time(),
	}
end

function WaitingRoom.findSlot(state, userId)
	for _, slot in state.slots do
		if isActiveState(slot.state) and slot.userId == userId then
			return slot
		end
	end
	return nil
end

function WaitingRoom.findEmptySlot(state, preferredTeam)
	if preferredTeam ~= nil then
		for _, slot in state.slots do
			if slot.state == "empty" and slot.team == preferredTeam then
				return slot
			end
		end
	end
	for _, slot in state.slots do
		if slot.state == "empty" then return slot end
	end
	return nil
end

function WaitingRoom.addMember(state, userId, displayName)
	if WaitingRoom.findSlot(state, userId) then return false, "Player is already in a slot" end
	local preferredTeam = nil
	if state.mode ~= "FFA" then
		local t1 = WaitingRoom.teamCount(state, 1)
		local t2 = WaitingRoom.teamCount(state, 2)
		preferredTeam = if t1 <= t2 then 1 else 2
	end
	local slot = WaitingRoom.findEmptySlot(state, preferredTeam)
	if not slot then return false, "Room is full" end
	slot.state = "human"
	slot.userId = userId
	slot.name = displayName
	slot.connection = "Connected"
	slot.race = "Terra Federation"
	slot.team = slot.team or WaitingRoom.slotTeamForIndex(state.mode, slot.index)
	slot.color = slot.color or WaitingRoom.defaultColorForSlot(slot.index)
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
	slot.team = WaitingRoom.slotTeamForIndex(state.mode, slot.index)
	slot.ready = false
	state.updatedAt = os.time()
	return true, nil
end

function WaitingRoom.setSlotState(state, slotIndex, newState, aiLabel)
	local idx = tonumber(slotIndex)
	if not idx or idx < 1 or idx > 8 or idx % 1 ~= 0 then
		return false, "Invalid slot index"
	end
	local maxSlots = WaitingRoom.modeMaxSlots(state.mode)
	if idx > maxSlots then
		return false, "Slot is outside mode capacity"
	end
	local slot = state.slots[idx]
	if not slot then return false, "Invalid slot index" end
	if slot.state == "human" then
		return false, "Cannot overwrite occupied human slot"
	end
	if newState ~= "empty" and newState ~= "ai" and newState ~= "closed" then
		return false, "Invalid slot state"
	end
	local assignedTeam = WaitingRoom.slotTeamForIndex(state.mode, idx)
	if newState == "ai" then
		local baseLabel = (type(aiLabel) == "string" and aiLabel ~= "") and aiLabel or "AI Commander"
		slot.state = "ai"
		slot.userId = -idx
		slot.name = baseLabel .. " " .. tostring(idx)
		slot.connection = "Connected"
		slot.race = "Terra Federation"
		slot.team = assignedTeam
		slot.color = slot.color or WaitingRoom.defaultColorForSlot(idx)
		slot.ready = true
	else
		slot.state = newState
		slot.userId = nil
		slot.name = nil
		slot.connection = "Disconnected"
		slot.race = "None"
		slot.team = assignedTeam
		slot.ready = false
	end
	state.updatedAt = os.time()
	return true, nil
end

function WaitingRoom.setSlotRace(state, slotIndex, race)
	local idx = tonumber(slotIndex)
	local slot = idx and state.slots[idx] or nil
	if not slot or not isActiveState(slot.state) then
		return false, "Slot is not active"
	end
	if WaitingRoom.RACES[race] ~= true then
		return false, WaitingRoom.RACES[race] == false and "Race is locked" or "Invalid race"
	end
	slot.race = race
	if slot.state == "human" then
		slot.ready = false
	end
	state.updatedAt = os.time()
	return true, nil
end

function WaitingRoom.setSlotColor(state, slotIndex, colorKey)
	local idx = tonumber(slotIndex)
	local slot = idx and state.slots[idx] or nil
	if not slot or not isActiveState(slot.state) then
		return false, "Slot is not active"
	end
	if not WaitingRoom.isValidColor(colorKey) then
		return false, "Invalid color"
	end
	slot.color = colorKey
	state.updatedAt = os.time()
	return true, nil
end

function WaitingRoom.applyModeLayout(state, mode, mapMaxPlayers)
	local normalized = WaitingRoom.normalizedMode(mode)
	if not normalized then return false, "Invalid mode" end
	local maxSlots = math.min(WaitingRoom.modeMaxSlots(normalized), tonumber(mapMaxPlayers) or 8)
	local occupants = {}
	for _, slot in state.slots do
		if isActiveState(slot.state) then
			table.insert(occupants, copySlot(slot))
		end
	end
	if #occupants > maxSlots then
		return false, "Too many active slots for selected mode"
	end
	state.mode = normalized
	for index = 1, 8 do
		state.slots[index] = {
			index = index,
			state = index <= maxSlots and "empty" or "closed",
			connection = "Disconnected",
			race = "None",
			team = WaitingRoom.slotTeamForIndex(normalized, index),
			color = WaitingRoom.defaultColorForSlot(index),
			ready = false,
		}
	end
	for _, occ in occupants do
		local placed = nil
		if normalized ~= "FFA" then
			placed = WaitingRoom.findEmptySlot(state, occ.team == 2 and 2 or 1)
		end
		if not placed then
			placed = WaitingRoom.findEmptySlot(state, nil)
		end
		if placed then
			placed.state = occ.state
			placed.userId = occ.state == "ai" and -placed.index or occ.userId
			placed.name = occ.name
			placed.connection = occ.connection
			placed.race = occ.race
			placed.color = occ.color or WaitingRoom.defaultColorForSlot(placed.index)
			placed.ready = occ.state == "ai" or occ.ready == true
		end
	end
	state.updatedAt = os.time()
	return true, nil
end

function WaitingRoom.setTeam(state, userId, team)
	local slot = WaitingRoom.findSlot(state, userId)
	if not slot then return false, "Player is not in this room" end
	if state.mode ~= "FFA" then
		if team ~= 1 and team ~= 2 then return false, "Invalid team" end
		if slot.team == team then return true, nil end
		local maxSlots = WaitingRoom.modeMaxSlots(state.mode)
		local teamSize = math.floor(maxSlots / 2)
		local targetCount = WaitingRoom.teamCount(state, team)
		if targetCount >= teamSize then
			return false, "Team is at capacity"
		end
		local targetSlot = WaitingRoom.findEmptySlot(state, team)
		if targetSlot then
			local moved = copySlot(slot)
			slot.state = "empty"
			slot.userId = nil
			slot.name = nil
			slot.connection = "Disconnected"
			slot.race = "None"
			slot.ready = false
			targetSlot.state = moved.state
			targetSlot.userId = moved.userId
			targetSlot.name = moved.name
			targetSlot.connection = moved.connection
			targetSlot.race = moved.race
			targetSlot.team = team
			targetSlot.color = moved.color
			targetSlot.ready = false
		else
			slot.team = team
			slot.ready = false
		end
	else
		if typeof(team) ~= "number" or team < 1 or team > 8 or team % 1 ~= 0 then
			return false, "Invalid team"
		end
		slot.team = team
		slot.ready = false
	end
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
		if isActiveState(slot.state) then count += 1 end
	end
	return count
end

function WaitingRoom.humanCount(state)
	local count = 0
	for _, slot in state.slots do
		if slot.state == "human" then count += 1 end
	end
	return count
end

function WaitingRoom.teamCount(state, team)
	local count = 0
	for _, slot in state.slots do
		if isActiveState(slot.state) and slot.team == team then count += 1 end
	end
	return count
end

function WaitingRoom.validateTeamAssignment(state)
	if state.mode == "FFA" then
		local active = 0
		for _, slot in state.slots do
			if isActiveState(slot.state) then
				active += 1
				if slot.team ~= nil and (slot.team < 1 or slot.team > 8) then return false end
			end
		end
		return active >= 2
	end
	local maxSlots = MODE_MAX_SLOTS[state.mode]
	if not maxSlots then return false end
	local teamSize = math.floor(maxSlots / 2)
	local t1 = WaitingRoom.teamCount(state, 1)
	local t2 = WaitingRoom.teamCount(state, 2)
	return t1 >= 1
		and t2 >= 1
		and t1 <= teamSize
		and t2 <= teamSize
		and t1 + t2 <= maxSlots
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
	if typeof(mapModule.GameModes) == "table" then
		local allowed = false
		for _, mode in mapModule.GameModes do
			if mode == state.mode then allowed = true; break end
		end
		if not allowed then return false, "Map does not support this mode" end
	end
	local modeMax = MODE_MAX_SLOTS[state.mode]
	if not modeMax then
		return false, "Invalid mode"
	end
	local effectiveMax = math.min(maximum, modeMax)
	if count > effectiveMax then
		return false, "Map capacity does not match the room"
	end
	if count < 2 then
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
		if isActiveState(slot.state) then
			if slot.state == "human" and slot.ready ~= true then
				return false, "All players must be ready"
			end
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
		roomName = state.roomName,
		gameType = state.gameType,
		gameSpeed = state.gameSpeed,
		hasPassword = state.hasPassword == true,
		hostUserId = state.hostUserId,
		map = state.map,
		mode = state.mode,
		status = state.status,
		updatedAt = state.updatedAt,
		slots = {},
	}
	for index, slot in state.slots do
		snapshot.slots[index] = copySlot(slot)
	end
	return snapshot
end

return table.freeze(WaitingRoom)
