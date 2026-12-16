local CommandSystem = {}

CommandSystem.MIN_ZOOM = 0.55
CommandSystem.MAX_ZOOM = 1.8
CommandSystem.MAX_SELECTION = 12

function CommandSystem.detectDevice(viewportX: number, viewportY: number, touchEnabled: boolean)
	if touchEnabled and viewportX < 700 then
		return "phone"
	end
	if touchEnabled and viewportX < 1100 then
		return "tablet"
	end
	if touchEnabled then
		return "tablet"
	end
	return "pc"
end

function CommandSystem.clampZoom(zoom: number)
	local value = tonumber(zoom) or 1
	return math.clamp(value, CommandSystem.MIN_ZOOM, CommandSystem.MAX_ZOOM)
end

function CommandSystem.clampMapPosition(position: Vector3, mapSize: number)
	local half = math.max(20, (tonumber(mapSize) or 220) * 0.5 - 18)
	return Vector3.new(
		math.clamp(position.X, -half, half),
		position.Y,
		math.clamp(position.Z, -half, half)
	)
end

function CommandSystem.beginGesture(currentOwner: string?, requestedOwner: string)
	if currentOwner == nil then
		return true, requestedOwner
	end
	if currentOwner == requestedOwner then
		return true, currentOwner
	end
	return false, currentOwner
end

function CommandSystem.cancelGesture(currentOwner: string?, requestedOwner: string)
	if currentOwner == requestedOwner then
		return nil
	end
	return currentOwner
end

function CommandSystem.normalizeEntities(requested: any)
	if typeof(requested) ~= "table" then
		return {}
	end
	local result = {}
	local seen = {}
	for _, instance in requested do
		if typeof(instance) == "Instance" and instance:IsA("BasePart") and not seen[instance] then
			seen[instance] = true
			table.insert(result, instance)
			if #result >= CommandSystem.MAX_SELECTION then
				break
			end
		end
	end
	return result
end

function CommandSystem.normalizeAction(action: any)
	if typeof(action) ~= "table" or typeof(action.type) ~= "string" then
		return nil
	end
	local normalized = {
		type = action.type,
		entities = CommandSystem.normalizeEntities(action.entities),
	}
	if typeof(action.sequence) == "number" then
		normalized.sequence = math.floor(action.sequence)
	end
	if typeof(action.unitIds) == "table" then
		local cleanIds = {}
		for _, id in action.unitIds do
			if type(id) == "string" and id ~= "" then
				table.insert(cleanIds, id)
				if #cleanIds >= CommandSystem.MAX_SELECTION then break end
			end
		end
		normalized.unitIds = cleanIds
	end
	if action.type == "Move" or action.type == "Attack" or action.type == "AttackMove" or action.type == "Patrol" or action.type == "Gather" or action.type == "Build" or action.type == "Ping" or action.type == "Defend" then
		if action.type == "Attack" or action.type == "AttackMove" or action.type == "Patrol" then
			normalized.target = typeof(action.target) == "Vector3" and action.target or nil
			if typeof(action.targetInstance) == "Instance" then
				normalized.targetInstance = action.targetInstance
			end
		elseif action.type == "Move" or action.type == "Gather" or action.type == "Build" or action.type == "Ping" or action.type == "Defend" then
			normalized.position = typeof(action.position) == "Vector3" and action.position or nil
		end
	end
	if action.type == "Gather" then
		normalized.resourceId = typeof(action.resourceId) == "string" and action.resourceId ~= "" and action.resourceId or nil
	end
	if action.type == "Produce" or action.type == "Train" then
		normalized.unit = typeof(action.unit) == "string" and action.unit or nil
		normalized.unitType = typeof(action.unitType) == "string" and action.unitType or nil
		normalized.buildingId = typeof(action.buildingId) == "string" and action.buildingId ~= "" and action.buildingId or nil
	end
	if action.type == "Build" then
		normalized.building = typeof(action.building) == "string" and action.building or nil
		normalized.buildingType = typeof(action.buildingType) == "string" and action.buildingType or nil
		normalized.workerId = typeof(action.workerId) == "string" and action.workerId ~= "" and action.workerId or nil
	end
	if action.type == "Produce" or action.type == "Train" or action.type == "CancelProduction" then
		normalized.queueId = typeof(action.queueId) == "string" and action.queueId or nil
		if typeof(action.buildingId) == "string" and action.buildingId ~= "" then
			normalized.buildingId = action.buildingId
		end
	end
	if action.type == "SetRally" then
		normalized.buildingId = typeof(action.buildingId) == "string" and action.buildingId or nil
		normalized.targetPos = typeof(action.targetPos) == "Vector3" and action.targetPos
			or (typeof(action.position) == "Vector3" and action.position or nil)
		normalized.resourceId = typeof(action.resourceId) == "string" and action.resourceId or nil
	end
	if action.type == "Ability" then
		normalized.ability = typeof(action.ability) == "string" and action.ability or nil
	end
	return normalized
end

function CommandSystem.isValidAction(action: any)
	local normalized = CommandSystem.normalizeAction(action)
	if not normalized then
		return false
	end
	if normalized.type == "Gather" then
		return normalized.position ~= nil or normalized.resourceId ~= nil
	end
	if normalized.type == "Move" or normalized.type == "Build" or normalized.type == "Ping" or normalized.type == "Defend" then
		return normalized.position ~= nil
	end
	if normalized.type == "Attack" or normalized.type == "AttackMove" or normalized.type == "Patrol" then
		return normalized.target ~= nil
	end
	if normalized.type == "SetRally" then
		return normalized.targetPos ~= nil
	end
	if normalized.type == "Ability" then
		return normalized.ability ~= nil
	end
	if normalized.type == "Produce" or normalized.type == "Train" or normalized.type == "CancelProduction" or normalized.type == "Stop" or normalized.type == "Defend" then
		return true
	end
	if normalized.type == "Surrender" then
		return true
	end
	return false
end

return table.freeze(CommandSystem)
