local HttpService = game:GetService("HttpService")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MapRegistry = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MapRegistry"))
local AdminAllowlist = require(script.Parent:WaitForChild("AdminAllowlist"))

local CATALOG_KEY = "StarfallCustomMapsCatalogV1"
local MAP_KEY_PREFIX = "StarfallCustomMapV1:"
local MAX_BYTES = 102400
local MAX_NAME = 80
local MAX_DESCRIPTION = 400
local MAX_NODES = 200
local MAX_OBSTACLES = 200
local MAX_WIDTH = 1024
local MAX_COORDINATE = 5000

local MapAdminService = {}
MapAdminService.__index = MapAdminService

local function isInteger(value)
	return type(value) == "number" and value == math.floor(value)
end

local function safeString(value, maxLength)
	if type(value) ~= "string" then return nil end
	local result = value:gsub("[%z\1-\8\11-\12\14-\31]", "")
	result = result:sub(1, maxLength)
	if result == "" then return nil end
	return result
end

local function copyPoint(point)
	if typeof(point) ~= "table" then return nil end
	local x, y, z = tonumber(point.X), tonumber(point.Y), tonumber(point.Z)
	if not x or not y or not z or x ~= x or y ~= y or z ~= z then return nil end
	if math.abs(x) > MAX_COORDINATE or math.abs(y) > MAX_COORDINATE or math.abs(z) > MAX_COORDINATE then return nil end
	return {X = x, Y = y, Z = z}
end

local function copyNodes(nodes, fieldName)
	if typeof(nodes) ~= "table" or #nodes < 1 or #nodes > MAX_NODES then return nil, fieldName .. " count is invalid" end
	local result = {}
	for _, node in nodes do
		if typeof(node) ~= "table" then return nil, "Invalid " .. fieldName end
		local point = copyPoint(node.Position)
		if not point then return nil, "Invalid " .. fieldName .. " coordinate" end
		local amount = tonumber(node.Amount) or 1000
		if not isInteger(amount) or amount < 1 or amount > 100000 then return nil, "Invalid " .. fieldName .. " amount" end
		table.insert(result, {Position = point, Amount = math.floor(amount), NodeId = safeString(node.NodeId, 64)})
	end
	return result
end

local function normalizePayload(payload)
	if typeof(payload) ~= "table" then return nil, "Map payload must be a table" end
	local name = safeString(payload.MapName or payload.name, MAX_NAME)
	local description = safeString(payload.Description or payload.description or "", MAX_DESCRIPTION) or ""
	local terrain = safeString(payload.Terrain or payload.terrain, 64)
	if not name or not terrain then return nil, "MapName and Terrain are required" end

	local size = payload.MapSize
	if typeof(size) ~= "table" then return nil, "MapSize is required" end
	local width, length = tonumber(size.Width), tonumber(size.Length)
	if not width or not length or not isInteger(width) or not isInteger(length)
		or width < 16 or length < 16 or width > MAX_WIDTH or length > MAX_WIDTH then
		return nil, "MapSize dimensions are out of bounds"
	end
	local maxPlayers = tonumber(payload.MaxPlayers)
	if not maxPlayers or not isInteger(maxPlayers) or maxPlayers < 2 or maxPlayers > 8 then
		return nil, "MaxPlayers must be an integer from 2 through 8"
	end
	local gameMode = payload.GameMode
	if type(gameMode) ~= "string" then
		gameMode = payload.GameModes and typeof(payload.GameModes) == "table" and payload.GameModes[1] or nil
	end
	if type(gameMode) ~= "string" or not table.find({"1:1", "2:2", "3:3", "4:4", "FFA"}, gameMode) then
		return nil, "Invalid GameMode"
	end
	local requiredSpawnCount = maxPlayers
	local teamMode = gameMode:match("^(%d+):(%d+)$")
	if teamMode then
		local teamA, teamB = gameMode:match("^(%d+):(%d+)$")
		requiredSpawnCount = tonumber(teamA) + tonumber(teamB)
	end
	if requiredSpawnCount > maxPlayers then
		return nil, "GameMode requires more players than MaxPlayers"
	end

	local spawnPoints, spawnError = copyNodes(payload.SpawnPoints or payload.StartLocations, "SpawnPoints")
	if not spawnPoints then return nil, spawnError or "SpawnPoints are required" end
	if #spawnPoints < requiredSpawnCount then
		return nil, "SpawnPoints do not match GameMode capacity"
	end
	local resourceNodes, resourceError = copyNodes(payload.ResourceNodes or payload.MineralNodes, "ResourceNodes")
	if not resourceNodes then return nil, resourceError or "ResourceNodes are required" end
	for _, resourceNode in resourceNodes do
		local point = resourceNode.Position
		if math.abs(point.X) > width * 0.5 or math.abs(point.Z) > length * 0.5 then
			return nil, "ResourceNode outside MapSize"
		end
	end
	local obstacles = payload.Obstacles
	if typeof(obstacles) ~= "table" or #obstacles > MAX_OBSTACLES then return nil, "Invalid Obstacles" end
	local normalizedObstacles = {}
	for _, obstacle in obstacles do
		if typeof(obstacle) ~= "table" then return nil, "Invalid obstacle" end
		local point = copyPoint(obstacle.Position)
		if not point then return nil, "Invalid obstacle coordinate" end
		local obstacleSize = obstacle.Size
		if typeof(obstacleSize) ~= "table" then return nil, "Invalid obstacle size" end
		local sx, sy, sz = tonumber(obstacleSize.X), tonumber(obstacleSize.Y), tonumber(obstacleSize.Z)
		if not sx or not sy or not sz or sx <= 0 or sy <= 0 or sz <= 0
			or sx > width or sy > 256 or sz > length then return nil, "Invalid obstacle size" end
		if math.abs(point.X) + sx * 0.5 > width * 0.5
			or math.abs(point.Z) + sz * 0.5 > length * 0.5 then
			return nil, "Obstacle outside MapSize"
		end
		table.insert(normalizedObstacles, {
			Name = safeString(obstacle.Name, 64) or "Obstacle",
			Position = point,
			Size = {X = sx, Y = sy, Z = sz},
			Passable = false,
		})
	end

	local map = {
		MapName = name,
		Description = description,
		MapSize = {Width = math.floor(width), Length = math.floor(length)},
		MaxPlayers = math.floor(maxPlayers),
		GameMode = gameMode,
		GameModes = {gameMode},
		SpawnPoints = spawnPoints,
		ResourceNodes = resourceNodes,
		Obstacles = normalizedObstacles,
		Terrain = terrain,
		Height = {Ground = 0, Base = 0, Ridge = 12},
		WalkableAreas = {{XMin = -width * 0.5, XMax = width * 0.5, ZMin = -length * 0.5, ZMax = length * 0.5, Height = 0}},
		ImpassableAreas = {},
		MineralNodes = table.clone(resourceNodes),
		GasNodes = {},
		StartLocations = {},
		NeutralAreas = {},
		MinimapData = {Width = 128, Height = 128, Projection = "centered-bounds"},
		IsPublished = payload.IsPublished == true,
	}
	for index, spawn in spawnPoints do
		table.insert(map.StartLocations, {
			Team = if index <= (math.ceil(#spawnPoints / 2)) then 1 else 2,
			Slot = ((index - 1) % 4) + 1,
			Position = table.clone(spawn.Position),
		})
	end
	for _, spawn in map.StartLocations do
		local half = map.MapSize.Width * 0.5
		if math.abs(spawn.Position.X) > half or math.abs(spawn.Position.Z) > half then
			return nil, "SpawnPoint outside MapSize"
		end
	end
	local okEncode, encoded = pcall(function() return HttpService:JSONEncode(map) end)
	if not okEncode or #encoded > MAX_BYTES then return nil, "Serialized map exceeds byte limit" end
	return map
end

local function mapId()
	return "custom-" .. string.gsub(HttpService:GenerateGUID(false):sub(1, 18), "-", "")
end

function MapAdminService.new(registry)
	local self = setmetatable({}, MapAdminService)
	self.registry = registry or MapRegistry.new()
	self.catalogStore = nil
	self.defaultMapId = nil
	self.customMaps = {}
	local okStore, store = pcall(function() return DataStoreService:GetDataStore("StarfallCustomMapsV1") end)
	if okStore then
		self.catalogStore = store
	else
		self.storeError = tostring(store)
	end
	return self
end

function MapAdminService:isAdministrator(player)
	if typeof(player) ~= "Instance" or not player:IsA("Player") then return false end
	return AdminAllowlist[player.UserId] == true
end

function MapAdminService:_load()
	if not self.catalogStore then return false, "DataStore unavailable: " .. tostring(self.storeError or "unknown error") end
	local okCatalog, catalog = pcall(function() return self.catalogStore:GetAsync(CATALOG_KEY) end)
	if not okCatalog then return false, "DataStore catalog read failed: " .. tostring(catalog) end
	catalog = typeof(catalog) == "table" and catalog or {MapIds = {}, DefaultMapId = nil}
	self.defaultMapId = type(catalog.DefaultMapId) == "string" and catalog.DefaultMapId or nil
	for _, mapIdValue in catalog.MapIds or {} do
		if type(mapIdValue) == "string" then
			local okMap, mapRecord = pcall(function() return self.catalogStore:GetAsync(MAP_KEY_PREFIX .. mapIdValue) end)
			if not okMap then return false, "DataStore map read failed: " .. tostring(mapRecord) end
			if typeof(mapRecord) == "table" and mapRecord.Data then
				if mapRecord.Deleted == true then
					continue
				end
				local okData, mapData = pcall(function() return HttpService:JSONDecode(mapRecord.Data) end)
				if not okData then return false, "DataStore map decode failed: " .. tostring(mapData) end
				mapData.MapId = mapIdValue
				mapData.MapVersion = tonumber(mapRecord.MapVersion) or 1
				mapData.IsPublished = mapRecord.IsPublished == true
				local valid, validationErrors = self.registry:validate(mapData)
				if not valid then
					return false, "Invalid persisted custom map " .. mapIdValue .. ": " .. table.concat(validationErrors, "; ")
				end
				self.registry:register(mapData)
				self.customMaps[mapIdValue] = mapData
			end
		end
	end
	if self.defaultMapId then
		local defaultMap = self.registry:getPublished(self.defaultMapId)
		if not defaultMap then self.defaultMapId = nil end
	end
	return true
end

function MapAdminService:_writeCatalog(mapIds, removedId)
	if not self.catalogStore then return false, "DataStore unavailable" end
	local ok, result = pcall(function()
		return self.catalogStore:UpdateAsync(CATALOG_KEY, function(old)
			local catalog = typeof(old) == "table" and old or {MapIds = {}, DefaultMapId = nil}
			local merged = {}
			local seen = {}
			if type(removedId) == "string" then
				for _, existingId in catalog.MapIds or {} do
					if type(existingId) == "string" and existingId ~= removedId then
						seen[existingId] = true
						table.insert(merged, existingId)
					end
				end
			else
				for _, existingId in catalog.MapIds or {} do
					if type(existingId) == "string" then
						seen[existingId] = true
						table.insert(merged, existingId)
					end
				end
			end
			for _, mapIdValue in mapIds or {} do
				if type(mapIdValue) == "string" and mapIdValue ~= removedId and not seen[mapIdValue] then
					seen[mapIdValue] = true
					table.insert(merged, mapIdValue)
				end
			end
			catalog.MapIds = merged
			catalog.DefaultMapId = self.defaultMapId
			catalog.UpdatedAt = os.time()
			return catalog
		end)
	end)
	if not ok then return false, "DataStore catalog UpdateAsync failed: " .. tostring(result) end
	return true
end

function MapAdminService:_saveMap(mapIdValue, mapData)
	if not self.catalogStore then return false, "DataStore unavailable" end
	local okEncode, encoded = pcall(function() return HttpService:JSONEncode(mapData) end)
	if not okEncode then return false, "DataStore serialization failed: " .. tostring(encoded) end
	if #encoded > MAX_BYTES then return false, "Serialized map exceeds byte limit" end
	local ok, result = pcall(function()
		return self.catalogStore:UpdateAsync(MAP_KEY_PREFIX .. mapIdValue, function(old)
			local oldVersion = typeof(old) == "table" and tonumber(old.MapVersion) or 0
			local version = math.max(mapData.MapVersion, oldVersion + 1)
			mapData.MapVersion = version
			local okEncode, encoded = pcall(function() return HttpService:JSONEncode(mapData) end)
			if not okEncode then
				return nil
			end
			return {
				MapVersion = version,
				IsPublished = mapData.IsPublished == true,
				Data = encoded,
				UpdatedAt = os.time(),
			}
		end)
	end)
	if not ok then return false, "DataStore map UpdateAsync failed: " .. tostring(result) end
	return true
end

function MapAdminService:_requireAdmin(player)
	if not self:isAdministrator(player) then return false, "Administrator authorization required" end
	return true
end

function MapAdminService:register(player, payload)
	local authorized, authError = self:_requireAdmin(player)
	if not authorized then return {ok = false, error = authError} end
	local mapData, normalizeError = normalizePayload(payload)
	if not mapData then return {ok = false, error = normalizeError} end
	local mapIdValue = mapId()
	mapData.MapId = mapIdValue
	mapData.MapVersion = 1
	mapData.IsPublished = false
	local valid, validationErrors = self.registry:validate(mapData)
	if not valid then return {ok = false, error = table.concat(validationErrors, "; ")} end
	local saved, saveError = self:_saveMap(mapIdValue, mapData)
	if not saved then return {ok = false, error = saveError} end
	local mapIds = {}
	for id in self.customMaps do table.insert(mapIds, id) end
	table.insert(mapIds, mapIdValue)
	local catalogSaved, catalogError = self:_writeCatalog(mapIds)
	if not catalogSaved then return {ok = false, error = catalogError} end
	self.registry:register(mapData)
	self.customMaps[mapIdValue] = table.clone(mapData)
	return {ok = true, map = self.registry:publicMetadata(mapIdValue)}
end

function MapAdminService:_edit(player, mapIdValue, mutator)
	local authorized, authError = self:_requireAdmin(player)
	if not authorized then return {ok = false, error = authError} end
	if not self.customMaps[mapIdValue] then return {ok = false, error = "Custom map not found"} end
	local mapData = table.clone(self.customMaps[mapIdValue])
	local changed, changeError = mutator(mapData)
	if not changed then return {ok = false, error = changeError or "Invalid map edit"} end
	mapData.MapVersion = (tonumber(mapData.MapVersion) or 1) + 1
	local valid, validationErrors = self.registry:validate(mapData)
	if not valid then return {ok = false, error = table.concat(validationErrors, "; ")} end
	local saved, saveError = self:_saveMap(mapIdValue, mapData)
	if not saved then return {ok = false, error = saveError} end
	self.registry:register(mapData)
	self.customMaps[mapIdValue] = table.clone(mapData)
	return {ok = true, map = self.registry:publicMetadata(mapIdValue)}
end

function MapAdminService:rename(player, mapIdValue, name)
	return self:_edit(player, mapIdValue, function(mapData)
		local value = safeString(name, MAX_NAME)
		if not value then return false, "Invalid MapName" end
		mapData.MapName = value
		return true
	end)
end

function MapAdminService:setDescription(player, mapIdValue, description)
	return self:_edit(player, mapIdValue, function(mapData)
		local value = safeString(description, MAX_DESCRIPTION)
		if description ~= nil and type(description) ~= "string" then return false, "Invalid description" end
		mapData.Description = value or ""
		return true
	end)
end

function MapAdminService:setPublished(player, mapIdValue, published)
	return self:_edit(player, mapIdValue, function(mapData)
		if type(published) ~= "boolean" then return false, "Published must be boolean" end
		if published then
			local valid, validationErrors = self.registry:validate(mapData)
			if not valid then return false, table.concat(validationErrors, "; ") end
		end
		mapData.IsPublished = published
		return true
	end)
end

function MapAdminService:delete(player, mapIdValue)
	local authorized, authError = self:_requireAdmin(player)
	if not authorized then return {ok = false, error = authError} end
	if not self.customMaps[mapIdValue] then return {ok = false, error = "Custom map not found"} end
	if self.defaultMapId == mapIdValue then
		return {ok = false, error = "Choose a different default map before deleting this map"}
	end
	local tombstoneOk, tombstoneError = pcall(function()
		return self.catalogStore:UpdateAsync(MAP_KEY_PREFIX .. mapIdValue, function(old)
			local record = typeof(old) == "table" and old or {}
			record.IsPublished = false
			record.Deleted = true
			record.UpdatedAt = os.time()
			return record
		end)
	end)
	if not tombstoneOk then return {ok = false, error = "DataStore delete tombstone failed: " .. tostring(tombstoneError)} end
	self.registry:unregister(mapIdValue)
	self.customMaps[mapIdValue] = nil
	local mapIds = {}
	for id in self.customMaps do table.insert(mapIds, id) end
	local catalogSaved, catalogError = self:_writeCatalog(mapIds, mapIdValue)
	if not catalogSaved then return {ok = false, error = catalogError} end
	return {ok = true}
end

function MapAdminService:clone(player, mapIdValue)
	local authorized, authError = self:_requireAdmin(player)
	if not authorized then return {ok = false, error = authError} end
	local source = self.customMaps[mapIdValue]
	if not source then
		local mapModule = self.registry:get(mapIdValue)
		if not mapModule then return {ok = false, error = "Map not found"} end
		source = mapModule
	end
	local cloneData = table.clone(source)
	cloneData.MapId = mapId()
	cloneData.MapName = safeString(source.MapName .. " Clone", MAX_NAME) or "Map Clone"
	cloneData.MapVersion = 1
	cloneData.IsPublished = false
	local valid, validationErrors = self.registry:validate(cloneData)
	if not valid then return {ok = false, error = table.concat(validationErrors, "; ")} end
	local saved, saveError = self:_saveMap(cloneData.MapId, cloneData)
	if not saved then return {ok = false, error = saveError} end
	local mapIds = {}
	for id in self.customMaps do table.insert(mapIds, id) end
	table.insert(mapIds, cloneData.MapId)
	local catalogSaved, catalogError = self:_writeCatalog(mapIds)
	if not catalogSaved then return {ok = false, error = catalogError} end
	self.registry:register(cloneData)
	self.customMaps[cloneData.MapId] = table.clone(cloneData)
	return {ok = true, map = self.registry:publicMetadata(cloneData.MapId)}
end

function MapAdminService:setDefault(player, mapIdValue)
	local authorized, authError = self:_requireAdmin(player)
	if not authorized then return {ok = false, error = authError} end
	local mapModule = self.registry:getPublished(mapIdValue)
	if not mapModule then return {ok = false, error = "Default map must be published and validated"} end
	self.defaultMapId = mapIdValue
	local mapIds = {}
	for id in self.customMaps do table.insert(mapIds, id) end
	local saved, saveError = self:_writeCatalog(mapIds)
	if not saved then return {ok = false, error = saveError} end
	return {ok = true, defaultMapId = mapIdValue}
end

function MapAdminService:testPreview(player, mapIdValue)
	local authorized, authError = self:_requireAdmin(player)
	if not authorized then return {ok = false, error = authError} end
	local mapModule = self.registry:get(mapIdValue)
	if not mapModule then return {ok = false, error = "Map not found"} end
	return {ok = true, preview = true, map = self.registry:publicMetadata(mapIdValue), published = mapModule.IsPublished == true}
end

function MapAdminService:getPublicMaps()
	return self.registry:listPublished()
end

return table.freeze(MapAdminService)
