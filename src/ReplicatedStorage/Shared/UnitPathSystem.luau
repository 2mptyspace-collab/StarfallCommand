local UnitPathSystem = {}

UnitPathSystem.GRID_SIZE = 6

local function key(x: number, z: number)
	return tostring(x) .. ":" .. tostring(z)
end

local function findNearestWalkable(mapRegistry, mapId: string, x: number, z: number, movementType: string)
	if movementType == "Aircraft" then return Vector3.new(x, 6, z) end
	if not mapRegistry:isBlocked(mapId, x, z) then return Vector3.new(x, 0, z) end
	for radius = 6, 36, 6 do
		for angle = 0, 315, 45 do
			local radians = math.rad(angle)
			local candidateX = x + math.cos(radians) * radius
			local candidateZ = z + math.sin(radians) * radius
			if mapRegistry:isInsideBounds(mapId, candidateX, candidateZ)
				and not mapRegistry:isBlocked(mapId, candidateX, candidateZ) then
				return Vector3.new(candidateX, 0, candidateZ)
			end
		end
	end
	return nil
end

function UnitPathSystem.findNearestWalkable(mapRegistry, mapId: string, position: Vector3, movementType: string)
	return findNearestWalkable(mapRegistry, mapId, position.X, position.Z, movementType)
end

function UnitPathSystem.findPath(mapRegistry, mapId: string, startPosition: Vector3, destination: Vector3, movementType: string)
	if movementType == "Aircraft" then
		return {Vector3.new(destination.X, 6, destination.Z)}, true
	end
	local bounds = mapRegistry:getBounds(mapId)
	local grid = UnitPathSystem.GRID_SIZE
	local function snap(value: number)
		return math.floor((value + 0.5 * grid) / grid) * grid
	end
	local start = findNearestWalkable(mapRegistry, mapId, snap(startPosition.X), snap(startPosition.Z), "Ground")
	local goal = findNearestWalkable(mapRegistry, mapId, snap(destination.X), snap(destination.Z), "Ground")
	if not start or not goal then return {}, false end

	local startX, startZ = snap(start.X), snap(start.Z)
	local goalX, goalZ = snap(goal.X), snap(goal.Z)
	local halfX = bounds.Width * 0.5 - grid
	local halfZ = bounds.Length * 0.5 - grid
	local queue = {{x = startX, z = startZ}}
	local head = 1
	local cameFrom = {}
	cameFrom[key(startX, startZ)] = false

	while head <= #queue do
		local current = queue[head]
		head += 1
		if current.x == goalX and current.z == goalZ then
			local path = {}
			local cursor = {x = goalX, z = goalZ}
			while cursor do
				table.insert(path, 1, Vector3.new(cursor.x, 0, cursor.z))
				local previous = cameFrom[key(cursor.x, cursor.z)]
				cursor = previous
			end
			return path, true
		end
		for _, step in {Vector3.new(6, 0, 0), Vector3.new(-6, 0, 0), Vector3.new(0, 0, 6), Vector3.new(0, 0, -6)} do
			local nextX = current.x + step.X
			local nextZ = current.z + step.Z
			local nextKey = key(nextX, nextZ)
			if math.abs(nextX) <= halfX and math.abs(nextZ) <= halfZ
				and not mapRegistry:isBlocked(mapId, nextX, nextZ)
				and cameFrom[nextKey] == nil then
				cameFrom[nextKey] = current
				table.insert(queue, {x = nextX, z = nextZ})
			end
		end
	end
	return {}, false
end

function UnitPathSystem.formationOffsets(count: number, index: number)
	local columns = math.ceil(math.sqrt(math.max(1, count)))
	local row = math.floor((index - 1) / columns)
	local column = (index - 1) % columns
	return Vector3.new((column - (columns - 1) * 0.5) * 5, 0, row * 5)
end

function UnitPathSystem.isBlockedDestination(mapRegistry, mapId: string, position: Vector3, movementType: string)
	if movementType == "Aircraft" then
		return not mapRegistry:isInsideBounds(mapId, position.X, position.Z)
	end
	return mapRegistry:isBlocked(mapId, position.X, position.Z)
		or not mapRegistry:isInsideBounds(mapId, position.X, position.Z)
end

return table.freeze(UnitPathSystem)
