local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapRegistry = {}
MapRegistry.__index = MapRegistry
MapRegistry.DEFAULT_MAP_ID = "LostTemple"

local function listMapModules()
	return {
		"LostTemple",
		"LostCanyon",
		"FastInfinite",
		"Plains2v2",
	}
end

local function pointInBounds(point, bounds)
	if typeof(point) ~= "table" or typeof(bounds) ~= "table" then return false end
	local x, y, z = tonumber(point.X), tonumber(point.Y), tonumber(point.Z)
	local halfX = (tonumber(bounds.Width) or 0) * 0.5
	local halfZ = (tonumber(bounds.Length) or 0) * 0.5
	return x ~= nil and y ~= nil and z ~= nil
		and math.abs(x) <= halfX
		and math.abs(z) <= halfZ
end

local function rectHitsPoint(rect, point)
	if typeof(rect) ~= "table" or typeof(point) ~= "table" then return false end
	local x = tonumber(point.X)
	local z = tonumber(point.Z)
	if not x or not z then return false end
	return x >= (tonumber(rect.XMin) or -math.huge)
		and x <= (tonumber(rect.XMax) or math.huge)
		and z >= (tonumber(rect.ZMin) or -math.huge)
		and z <= (tonumber(rect.ZMax) or math.huge)
end

local function validateMap(mapModule)
	local errors = {}
	local function requireTable(field)
		if typeof(mapModule[field]) ~= "table" then table.insert(errors, "Missing or invalid " .. field) end
	end
	local function requireString(field)
		if typeof(mapModule[field]) ~= "string" or mapModule[field] == "" then table.insert(errors, "Missing or invalid " .. field) end
	end

	requireString("MapId")
	if type(mapModule.MapVersion) ~= "number" and type(mapModule.Version) ~= "string" then
		table.insert(errors, "Missing or invalid MapVersion")
	end
	requireString("MapName")
	requireString("Description")
	requireString("Terrain")
	requireTable("MapSize")
	requireTable("Height")
	requireTable("WalkableAreas")
	requireTable("ImpassableAreas")
	requireTable("Obstacles")
	requireTable("MineralNodes")
	requireTable("GasNodes")
	requireTable("StartLocations")
	requireTable("NeutralAreas")
	requireTable("GameModes")
	requireTable("MinimapData")

	if type(mapModule.MapName) == "string" and #mapModule.MapName > 80 then
		table.insert(errors, "MapName exceeds length limit")
	end
	if type(mapModule.Description) == "string" and #mapModule.Description > 400 then
		table.insert(errors, "Description exceeds length limit")
	end
	if type(mapModule.Terrain) == "string" and #mapModule.Terrain > 64 then
		table.insert(errors, "Terrain exceeds length limit")
	end

	if typeof(mapModule.MapSize) == "table" then
		local width = tonumber(mapModule.MapSize.Width)
		local length = tonumber(mapModule.MapSize.Length)
		if not width or not length or width < 16 or length < 16 or width > 1024 or length > 1024 then
			table.insert(errors, "MapSize must contain Width and Length within 16 through 1024")
		end
	end
	if typeof(mapModule.MaxPlayers) ~= "number" or mapModule.MaxPlayers < 2 then
		table.insert(errors, "Missing or invalid MaxPlayers")
	end
	if typeof(mapModule.MaxPlayers) == "number" and (mapModule.MaxPlayers > 8 or mapModule.MaxPlayers ~= math.floor(mapModule.MaxPlayers)) then
		table.insert(errors, "MaxPlayers must be an integer from 2 through 8")
	end
	if type(mapModule.GameMode) ~= "string" and typeof(mapModule.GameModes) ~= "table" then
		table.insert(errors, "Missing or invalid GameMode")
	elseif type(mapModule.GameMode) == "string" and not table.find({"1:1", "2:2", "3:3", "4:4", "FFA"}, mapModule.GameMode) then
		table.insert(errors, "Invalid GameMode")
	elseif typeof(mapModule.GameModes) == "table" and #mapModule.GameModes > 0
		and not table.find({"1:1", "2:2", "3:3", "4:4", "FFA"}, mapModule.GameModes[1]) then
		table.insert(errors, "Invalid GameModes")
	end
	local supportedModes = type(mapModule.GameMode) == "string" and {mapModule.GameMode}
		or (typeof(mapModule.GameModes) == "table" and mapModule.GameModes or {})
	for _, mode in supportedModes do
		if mode ~= "FFA" then
			local teamA, teamB = tostring(mode):match("^(%d+):(%d+)$")
			local requiredPlayers = teamA and teamB and (tonumber(teamA) + tonumber(teamB)) or nil
			if requiredPlayers and typeof(mapModule.MaxPlayers) == "number" and requiredPlayers > mapModule.MaxPlayers then
				table.insert(errors, "GameMode exceeds MaxPlayers")
			end
		end
	end
	local spawnField = mapModule.SpawnPoints or mapModule.StartLocations
	local resourceField = mapModule.ResourceNodes or mapModule.MineralNodes
	if typeof(spawnField) ~= "table" or #spawnField < 1 or #spawnField > 200 then
		table.insert(errors, "Missing or invalid SpawnPoints")
	end
	if typeof(resourceField) ~= "table" or #resourceField < 1 or #resourceField > 200 then
		table.insert(errors, "Missing or invalid ResourceNodes")
	end
	for _, field in {"Obstacles", "MineralNodes", "GasNodes", "StartLocations", "ResourceNodes", "SpawnPoints"} do
		if typeof(mapModule[field]) == "table" and #mapModule[field] > 200 then
			table.insert(errors, field .. " exceeds node count limit")
		end
	end
	for _, field in {"Obstacles", "MineralNodes", "GasNodes", "StartLocations", "ResourceNodes", "SpawnPoints"} do
		if typeof(mapModule[field]) == "table" then
			for _, item in mapModule[field] do
				if typeof(item) ~= "table" then
					table.insert(errors, "Invalid " .. field .. " entry")
					break
				end
			end
		end
	end
	if typeof(mapModule.Obstacles) == "table" then
		for _, obstacle in mapModule.Obstacles do
			if typeof(obstacle) == "table" then
				local position = typeof(obstacle.Position) == "table" and obstacle.Position or nil
				local size = typeof(obstacle.Size) == "table" and obstacle.Size or nil
				if not position or not tonumber(position.X) or not tonumber(position.Y) or not tonumber(position.Z)
					or not size or not tonumber(size.X) or not tonumber(size.Y) or not tonumber(size.Z)
					or tonumber(size.X) <= 0 or tonumber(size.Y) <= 0 or tonumber(size.Z) <= 0 then
					table.insert(errors, "Invalid obstacle position or size")
					break
				end
			end
		end
	end

	if typeof(mapModule.MapSize) == "table" then
		local allCoordinates = {}
		for _, field in {"Obstacles", "MineralNodes", "GasNodes", "StartLocations"} do
			if typeof(mapModule[field]) == "table" then
				for _, item in mapModule[field] do
					if field == "Obstacles" then
						if typeof(item.Position) == "table" then table.insert(allCoordinates, item.Position) end
					elseif typeof(item.Position) == "table" then
						table.insert(allCoordinates, item.Position)
					end
				end
			end
		end
		for _, point in allCoordinates do
			if not pointInBounds(point, mapModule.MapSize) then
				table.insert(errors, "Coordinate outside map bounds")
				break
			end
		end
	end

	if typeof(mapModule.Obstacles) == "table" and typeof(mapModule.MineralNodes) == "table" then
		for _, node in mapModule.MineralNodes do
			for _, obstacle in mapModule.Obstacles do
				local position = typeof(obstacle) == "table" and obstacle.Position or nil
				local size = typeof(obstacle) == "table" and obstacle.Size or nil
				local obstacleX = typeof(position) == "table" and tonumber(position.X) or nil
				local obstacleZ = typeof(position) == "table" and tonumber(position.Z) or nil
				local sizeX = typeof(size) == "table" and tonumber(size.X) or 0
				local sizeZ = typeof(size) == "table" and tonumber(size.Z) or 0
				local rect = obstacleX and obstacleZ and {
					XMin = obstacleX - sizeX * 0.5,
					XMax = obstacleX + sizeX * 0.5,
					ZMin = obstacleZ - sizeZ * 0.5,
					ZMax = obstacleZ + sizeZ * 0.5,
				} or nil
				if rectHitsPoint(rect, typeof(node) == "table" and node.Position or nil) then
					table.insert(errors, "MineralNode overlaps obstacle")
					break
				end
			end
		end
	end

	if typeof(mapModule.StartLocations) == "table" then
		for _, location in mapModule.StartLocations do
			if typeof(location.Position) ~= "table" or typeof(location.Team) ~= "number" then
				table.insert(errors, "Invalid StartLocation")
			end
		end
	end

	local minimap = mapModule.MinimapData
	if typeof(minimap) == "table" then
		if tonumber(minimap.Width) == nil or tonumber(minimap.Height) == nil
			or minimap.Width <= 0 or minimap.Height <= 0 then
			table.insert(errors, "Invalid MinimapData dimensions")
		end
	end
	return #errors == 0, errors
end

function MapRegistry.new()
	local self = setmetatable({}, MapRegistry)
	self.maps = {}
	local mapsFolder = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Maps")
	for _, moduleName in listMapModules() do
		local moduleInstance = mapsFolder:FindFirstChild(moduleName)
		if not moduleInstance then
			error("Map registry missing module: " .. moduleName)
		end
		local mapModule = require(moduleInstance)
		local ok, errors = validateMap(mapModule)
		if not ok then
			error("Invalid map data " .. tostring(mapModule.MapId or moduleName) .. ": " .. table.concat(errors, "; "))
		end
		if self.maps[mapModule.MapId] then
			error("Duplicate MapId: " .. mapModule.MapId)
		end
		local normalized = table.clone(mapModule)
		normalized.Version = mapModule.Version or tostring(mapModule.MapVersion or 1)
		normalized.MapVersion = tonumber(mapModule.MapVersion) or tonumber((tostring(mapModule.Version or "1")):match("%d+")) or 1
		normalized.IsPublished = mapModule.IsPublished ~= false
		self.maps[normalized.MapId] = table.freeze(normalized)
	end
	return self
end

function MapRegistry:validate(mapModule)
	return validateMap(mapModule)
end

function MapRegistry:get(mapId)
	local mapModule = self.maps[tostring(mapId or "")]
	if not mapModule then
		return nil, "Unknown or unregistered map: " .. tostring(mapId)
	end
	return mapModule, nil
end

function MapRegistry:requireValid(mapId)
	local mapModule, err = self:get(mapId)
	if not mapModule then error(err) end
	return mapModule
end

function MapRegistry:register(mapModule)
	local ok, errors = validateMap(mapModule)
	if not ok then return false, table.concat(errors, "; ") end
	if type(mapModule.MapId) ~= "string" or mapModule.MapId == "" then
		return false, "Missing MapId"
	end
	local normalized = table.clone(mapModule)
	normalized.Version = tostring(mapModule.MapVersion or mapModule.Version or 1)
	normalized.MapVersion = tonumber(mapModule.MapVersion) or tonumber((tostring(mapModule.Version or "1"):match("%d+"))) or 1
	normalized.IsPublished = mapModule.IsPublished == true
	self.maps[normalized.MapId] = table.freeze(normalized)
	return true
end

function MapRegistry:unregister(mapId)
	if type(mapId) ~= "string" then return false end
	self.maps[mapId] = nil
	return true
end

function MapRegistry:getPublished(mapId)
	local mapModule = self.maps[tostring(mapId or "")]
	if not mapModule or mapModule.IsPublished ~= true then
		return nil, "Unknown, unpublished, or unvalidated map"
	end
	return mapModule, nil
end

function MapRegistry:getVersion(mapId)
	local mapModule = self:get(mapId)
	if not mapModule then return nil end
	return tonumber(mapModule.MapVersion) or 1
end

function MapRegistry:immutableSnapshot(mapId)
	local mapModule = self:getPublished(mapId)
	if not mapModule then return nil, "Map is not published" end
	local snapshot = table.clone(mapModule)
	snapshot.StartLocations = table.clone(mapModule.StartLocations)
	snapshot.Obstacles = table.clone(mapModule.Obstacles)
	snapshot.MineralNodes = table.clone(mapModule.MineralNodes)
	snapshot.GasNodes = table.clone(mapModule.GasNodes)
	snapshot.ResourceNodes = table.clone(mapModule.ResourceNodes or mapModule.MineralNodes)
	snapshot.SpawnPoints = table.clone(mapModule.SpawnPoints or mapModule.StartLocations)
	snapshot.ImpassableAreas = table.clone(mapModule.ImpassableAreas)
	snapshot.NeutralAreas = table.clone(mapModule.NeutralAreas)
	if typeof(mapModule.HighGroundAreas) == "table" then
		snapshot.HighGroundAreas = table.clone(mapModule.HighGroundAreas)
	end
	if typeof(mapModule.Ramps) == "table" then
		snapshot.Ramps = table.clone(mapModule.Ramps)
	end
	if typeof(mapModule.TerrainGrid) == "table" then
		snapshot.TerrainGrid = table.clone(mapModule.TerrainGrid)
	end
	snapshot.MapVersion = tonumber(mapModule.MapVersion) or 1
	return snapshot, nil
end

function MapRegistry:installSnapshot(snapshot)
	if typeof(snapshot) ~= "table" or type(snapshot.MapId) ~= "string" then
		return false, "Invalid map snapshot"
	end
	local ok, errors = validateMap(snapshot)
	if not ok then return false, table.concat(errors, "; ") end
	local immutable = table.freeze(table.clone(snapshot))
	self.maps[snapshot.MapId] = immutable
	return true
end

function MapRegistry:publicMetadata(mapId)
	local mapModule = self:get(mapId)
	if not mapModule then return nil end
	return {
		MapId = mapModule.MapId,
		MapName = mapModule.MapName,
		MapVersion = tonumber(mapModule.MapVersion) or 1,
		MapSize = table.clone(mapModule.MapSize),
		MaxPlayers = mapModule.MaxPlayers,
		GameMode = mapModule.GameMode or (mapModule.GameModes and mapModule.GameModes[1]),
		Terrain = mapModule.Terrain,
		IsPublished = mapModule.IsPublished == true,
	}
end

function MapRegistry:list()
	local result = {}
	for mapId, mapModule in self.maps do
		table.insert(result, {
			MapId = mapId,
			MapName = mapModule.MapName,
			MaxPlayers = mapModule.MaxPlayers,
			GameModes = mapModule.GameModes,
		})
	end
	table.sort(result, function(a, b) return a.MapId < b.MapId end)
	return result
end

function MapRegistry:listPublished()
	local result = {}
	for mapId, mapModule in self.maps do
		if mapModule.IsPublished == true then
			table.insert(result, {
				MapId = mapId,
				MapName = mapModule.MapName,
				MapVersion = tonumber(mapModule.MapVersion) or 1,
				MapSize = table.clone(mapModule.MapSize),
				MaxPlayers = mapModule.MaxPlayers,
				GameMode = mapModule.GameMode or (mapModule.GameModes and mapModule.GameModes[1]),
				Terrain = mapModule.Terrain,
				IsPublished = true,
			})
		end
	end
	table.sort(result, function(a, b) return a.MapId < b.MapId end)
	return result
end

function MapRegistry:getBounds(mapId)
	local mapModule = self:requireValid(mapId)
	return table.clone(mapModule.MapSize)
end

local function resolveXZ(x, z)
	if z == nil and typeof(x) == "Vector3" then
		return x.X, x.Z
	end
	return tonumber(x), tonumber(z)
end

function MapRegistry:isInsideBounds(mapId, x, z)
	local bounds = self:getBounds(mapId)
	local px, pz = resolveXZ(x, z)
	return math.abs(px or math.huge) <= bounds.Width * 0.5
		and math.abs(pz or math.huge) <= bounds.Length * 0.5
end

function MapRegistry:isBlocked(mapId, x, z)
	local mapModule = self:requireValid(mapId)
	local px, pz = resolveXZ(x, z)
	if not px or not pz then return true end
	if not self:isInsideBounds(mapId, px, pz) then return true end
	for _, area in mapModule.ImpassableAreas do
		if px >= area.XMin and px <= area.XMax and pz >= area.ZMin and pz <= area.ZMax then return true end
	end
	for _, obstacle in mapModule.Obstacles do
		if obstacle.Passable == true then continue end
		local size = obstacle.Size or {X = 0, Z = 0}
		local pos = obstacle.Position
		if math.abs(px - pos.X) <= size.X * 0.5 and math.abs(pz - pos.Z) <= size.Z * 0.5 then
			return true
		end
	end
	if typeof(mapModule.WalkableAreas) == "table" and #mapModule.WalkableAreas > 0 then
		local insideWalkableArea = false
		for _, area in mapModule.WalkableAreas do
			if px >= area.XMin and px <= area.XMax and pz >= area.ZMin and pz <= area.ZMax then
				insideWalkableArea = true
				break
			end
		end
		if not insideWalkableArea then return true end
	end
	return false
end

function MapRegistry:isOnRamp(mapId, x, z)
	local mapModule = self:get(mapId)
	if not mapModule or typeof(mapModule.Ramps) ~= "table" then return false end
	local px, pz = resolveXZ(x, z)
	if not px or not pz then return false end
	for _, ramp in mapModule.Ramps do
		local xMin = tonumber(ramp.XMin)
		local xMax = tonumber(ramp.XMax)
		local zMin = tonumber(ramp.ZMin)
		local zMax = tonumber(ramp.ZMax)
		if xMin and xMax and zMin and zMax and px >= xMin and px <= xMax and pz >= zMin and pz <= zMax then
			return true
		end
	end
	return false
end

function MapRegistry:getMineralNode(mapId, x, z)
	local mapModule = self:requireValid(mapId)
	for index, node in mapModule.MineralNodes do
		local position = node.Position
		local distance = ((tonumber(x) or math.huge) - position.X) ^ 2
			+ ((tonumber(z) or math.huge) - position.Z) ^ 2
		if distance <= 14 ^ 2 then
			return table.freeze({
				NodeId = "mineral-" .. tostring(index),
				Position = position,
				Amount = node.Amount,
			})
		end
	end
	return nil
end

function MapRegistry:getElevation(mapId, x, z)
	local mapModule = self:get(mapId)
	if not mapModule then return 0 end
	local px = tonumber(x)
	local pz = tonumber(z)
	local ground = tonumber(mapModule.Height and mapModule.Height.Ground) or 0
	if not px or not pz then return ground end

	if typeof(mapModule.Ramps) == "table" then
		for _, ramp in mapModule.Ramps do
			local xMin = tonumber(ramp.XMin)
			local xMax = tonumber(ramp.XMax)
			local zMin = tonumber(ramp.ZMin)
			local zMax = tonumber(ramp.ZMax)
			if xMin and xMax and zMin and zMax and px >= xMin and px <= xMax and pz >= zMin and pz <= zMax then
				local lowH = tonumber(ramp.LowHeight) or ground
				local highH = tonumber(ramp.HighHeight) or (tonumber(mapModule.Height and mapModule.Height.Base) or 8)
				local axis = tostring(ramp.Axis or "Z")
				local highSide = tonumber(ramp.HighSide) or 1
				local t = 0
				if axis == "X" then
					local span = math.max(0.001, xMax - xMin)
					t = math.clamp((px - xMin) / span, 0, 1)
				else
					local span = math.max(0.001, zMax - zMin)
					t = math.clamp((pz - zMin) / span, 0, 1)
				end
				if highSide < 0 then
					return highH + (lowH - highH) * t
				end
				return lowH + (highH - lowH) * t
			end
		end
	end

	if typeof(mapModule.HighGroundAreas) == "table" then
		for _, area in mapModule.HighGroundAreas do
			local xMin = tonumber(area.XMin)
			local xMax = tonumber(area.XMax)
			local zMin = tonumber(area.ZMin)
			local zMax = tonumber(area.ZMax)
			if xMin and xMax and zMin and zMax and px >= xMin and px <= xMax and pz >= zMin and pz <= zMax then
				return tonumber(area.Height) or (tonumber(mapModule.Height and mapModule.Height.Base) or 8)
			end
		end
	end

	return ground
end

function MapRegistry:isResourcePosition(mapId, x, z)
	local mapModule = self:requireValid(mapId)
	local px, pz = resolveXZ(x, z)
	if not px or not pz then return false end
	for _, field in {"MineralNodes", "GasNodes"} do
		for _, node in mapModule[field] do
			local position = node.Position
			local distance = (px - position.X) ^ 2 + (pz - position.Z) ^ 2
			if distance <= 10 ^ 2 then return true end
		end
	end
	return false
end

-- Shared canonical building footprint validation used identically by Client BuildGhost and Server Build.
-- Returns (true, "Valid") or (false, "OutOfBounds" | "TerrainBlocked" | "Occupied").
function MapRegistry:validateBuildFootprint(mapId, x, z, sizeX, sizeZ)
	local mapModule = self:get(mapId)
	if not mapModule then
		return false, "OutOfBounds"
	end
	local px = tonumber(x)
	local pz = tonumber(z)
	if not px or not pz then
		return false, "OutOfBounds"
	end
	local halfX = math.max(1, (tonumber(sizeX) or 8) * 0.5)
	local halfZ = math.max(1, (tonumber(sizeZ) or 8) * 0.5)

	if not self:isInsideBounds(mapId, px - halfX, pz - halfZ)
		or not self:isInsideBounds(mapId, px + halfX, pz - halfZ)
		or not self:isInsideBounds(mapId, px - halfX, pz + halfZ)
		or not self:isInsideBounds(mapId, px + halfX, pz + halfZ)
	then
		return false, "OutOfBounds"
	end

	local baseY = self:getElevation(mapId, px, pz)
	for ix = -1, 1 do
		local sx = px + ix * halfX
		for iz = -1, 1 do
			local sz = pz + iz * halfZ
			if self:isBlocked(mapId, sx, sz) or self:isOnRamp(mapId, sx, sz) then
				return false, "TerrainBlocked"
			end
			if math.abs(self:getElevation(mapId, sx, sz) - baseY) > 0.5 then
				return false, "TerrainBlocked"
			end
		end
	end

	local resourceHalf = 3.5
	for _, field in {"MineralNodes", "GasNodes"} do
		local nodes = mapModule[field]
		if typeof(nodes) == "table" then
			for _, node in nodes do
				local np = node.Position
				if np and math.abs(px - np.X) < (halfX + resourceHalf) and math.abs(pz - np.Z) < (halfZ + resourceHalf) then
					return false, "Occupied"
				end
			end
		end
	end

	return true, "Valid"
end

return table.freeze(MapRegistry)
