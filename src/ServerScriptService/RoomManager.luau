local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local MessagingService = game:GetService("MessagingService")
local TeleportService = game:GetService("TeleportService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local WaitingRoom = require(Shared:WaitForChild("WaitingRoom"))
local Localization = require(Shared:WaitForChild("Localization"))
local MapRegistry = require(Shared:WaitForChild("MapRegistry")).new()
local PasswordCrypto = require(script.Parent:WaitForChild("PasswordCrypto"))

local RoomManager = {}
RoomManager.__index = RoomManager

local ROOM_TTL = 60 * 60 * 12
local RESERVATION_TTL = 90
local ROOM_TOPIC = "StarfallRoomInvalidation"
local ROOM_MAP = "StarfallRoomRecords"
local PUBLIC_ROOMS = "StarfallPublicRooms"
local MIN_PASSWORD_LENGTH = 4
local MAX_PASSWORD_LENGTH = 32
local PASSWORD_COOLDOWN_RESET = 120

local function now() return os.time() end

local function safeJobId()
	return game.JobId ~= "" and game.JobId or ("local-" .. tostring(math.random(100000, 999999)))
end

local function trimString(value: any): string
	if type(value) ~= "string" then
		return ""
	end
	return (value:match("^%s*(.-)%s*$") or "")
end

local function formatServiceError(prefix, rawError)
	local detail = tostring(rawError or "Unknown error")
	local lower = detail:lower()
	if lower:find("publish", 1, true)
		or lower:find("studio", 1, true)
		or lower:find("api", 1, true)
		or lower:find("403", 1, true)
		or lower:find("forbidden", 1, true)
		or lower:find("not allowed", 1, true)
		or lower:find("not enabled", 1, true)
	then
		return prefix .. ": " .. detail .. " " .. Localization.t("error.studioApiHint")
	end
	return prefix .. ": " .. detail
end

local function copySafeRecord(record)
	local hasPassword = record.hasPassword == true or record.passwordPresent == true
	return {
		id = record.id,
		name = record.name,
		hostUserId = record.hostUserId,
		hostDisplayName = record.hostDisplayName,
		visibility = record.visibility,
		hasPassword = hasPassword,
		passwordPresent = hasPassword,
		maxPlayers = record.maxPlayers,
		occupied = record.occupied,
		reserved = record.reserved,
		map = record.map,
		mode = record.mode,
		speed = record.speed or "Fastest",
		status = record.status,
		waitingRoom = record.waitingRoom,
		mapVersion = record.mapVersion,
	}
end

local function publishedMapSnapshot(mapId)
	local mapModule, err = MapRegistry:getPublished(mapId)
	if not mapModule then return nil, err end
	local snapshot, snapshotError = MapRegistry:immutableSnapshot(mapId)
	if not snapshot then return nil, snapshotError end
	return snapshot, nil
end

local function deepCopy(value: any): any
	if typeof(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in pairs(value) do
		copy[k] = deepCopy(v)
	end
	return copy
end

-- Studio-only local mock store implementing the exact Roblox MemoryStoreHashMap/SortedMap contracts.
-- NEVER activated on published live servers (strictly gated on RunService:IsStudio()).
local function createStudioMockHashMap()
	local store: {[string]: any} = {}
	local mock = {}
	function mock:GetAsync(key: string)
		return deepCopy(store[tostring(key)])
	end
	function mock:SetAsync(key: string, value: any, _expiration: number?)
		store[tostring(key)] = deepCopy(value)
		return true
	end
	function mock:UpdateAsync(key: string, transformFunction: (any) -> any, _expiration: number?)
		local k = tostring(key)
		local current = deepCopy(store[k])
		local updated = transformFunction(current)
		if updated == nil then
			store[k] = nil
			return nil
		end
		store[k] = deepCopy(updated)
		return deepCopy(updated)
	end
	function mock:RemoveAsync(key: string)
		store[tostring(key)] = nil
		return true
	end
	return mock
end

local function createStudioMockSortedMap()
	local store: {[string]: {value: any, sortKey: number}} = {}
	local mock = {}
	function mock:SetAsync(key: string, value: any, _expiration: number?, sortKey: number?)
		store[tostring(key)] = {
			value = deepCopy(value),
			sortKey = tonumber(sortKey) or now(),
		}
		return true
	end
	function mock:RemoveAsync(key: string)
		store[tostring(key)] = nil
		return true
	end
	function mock:GetRangeAsync(direction: Enum.SortDirection?, count: number?)
		local items = {}
		for k, entry in pairs(store) do
			table.insert(items, {
				key = k,
				value = deepCopy(entry.value),
				sortKey = entry.sortKey,
			})
		end
		local descending = direction == Enum.SortDirection.Descending
		table.sort(items, function(a, b)
			if descending then
				return a.sortKey > b.sortKey
			end
			return a.sortKey < b.sortKey
		end)
		local limit = math.max(1, tonumber(count) or 100)
		local result = {}
		for i = 1, math.min(#items, limit) do
			table.insert(result, {
				key = items[i].key,
				value = items[i].value,
			})
		end
		return result
	end
	return mock
end

local function fillStudioAiSlots(waitingRoomState: any)
	if typeof(waitingRoomState) ~= "table" or typeof(waitingRoomState.slots) ~= "table" then
		return
	end
	local isFfa = waitingRoomState.mode == "FFA"
	local occupied = WaitingRoom.occupiedCount(waitingRoomState)
	if occupied >= 2 then
		if isFfa then
			return
		end
		if WaitingRoom.teamCount(waitingRoomState, 1) >= 1 and WaitingRoom.teamCount(waitingRoomState, 2) >= 1 then
			return
		end
	end
	-- Add one opposing AI commander only when the host has not manually populated an opponent yet
	local maxSlots = WaitingRoom.modeMaxSlots(waitingRoomState.mode)
	local neededTeam = if isFfa then nil elseif WaitingRoom.teamCount(waitingRoomState, 2) == 0 then 2 else 1
	for idx = 1, maxSlots do
		local slot = waitingRoomState.slots[idx]
		if slot and slot.state == "empty" and (neededTeam == nil or slot.team == neededTeam) then
			WaitingRoom.setSlotState(waitingRoomState, idx, "ai", Localization.t("waiting.aiCommander"))
			return
		end
	end
	for idx = 1, maxSlots do
		local slot = waitingRoomState.slots[idx]
		if slot and slot.state == "closed" and (neededTeam == nil or slot.team == neededTeam) then
			WaitingRoom.setSlotState(waitingRoomState, idx, "ai", Localization.t("waiting.aiCommander"))
			return
		end
	end
end

function RoomManager.new(role)
	local self = setmetatable({}, RoomManager)
	if role ~= "lobby" then
		return nil, Localization.t("error.lobbyOnly")
	end
	self.jobId = safeJobId()
	self.serverRooms = {}
	self.passwordAttempts = {}
	self.publicMap = nil
	self.recordMap = nil
	self.studioLocalMode = false
	self.studioLocalReason = nil

	local function activateStudioFallback(reason: any)
		self.studioLocalMode = true
		self.studioLocalReason = tostring(reason or "Studio local mode")
		self.publicMap = createStudioMockSortedMap()
		self.recordMap = createStudioMockHashMap()
		return self
	end

	local okPublic, publicMap = pcall(function()
		return MemoryStoreService:GetSortedMap(PUBLIC_ROOMS)
	end)
	if not okPublic or not publicMap then
		if RunService:IsStudio() then
			return activateStudioFallback(publicMap or "GetSortedMap returned nil")
		end
		return nil, formatServiceError(Localization.t("error.memoryStoreUnavailable"), publicMap or "GetSortedMap returned nil")
	end
	self.publicMap = publicMap

	local okRecords, recordMap = pcall(function()
		return MemoryStoreService:GetHashMap(ROOM_MAP)
	end)
	if not okRecords or not recordMap then
		if RunService:IsStudio() then
			return activateStudioFallback(recordMap or "GetHashMap returned nil")
		end
		return nil, formatServiceError(Localization.t("error.memoryStoreUnavailable"), recordMap or "GetHashMap returned nil")
	end
	self.recordMap = recordMap

	-- Probe MemoryStore access in Studio so unpublished local .rbxlx files fail over cleanly up-front.
	if RunService:IsStudio() then
		local okProbe, probeErr = pcall(function()
			return self.publicMap:GetRangeAsync(Enum.SortDirection.Descending, 1)
		end)
		if not okProbe then
			return activateStudioFallback(probeErr)
		end
	end

	local okSubscribe, subscribeResult = pcall(function()
		return MessagingService:SubscribeAsync(ROOM_TOPIC, function(message)
			-- Invalidations are intentionally handled by callers refreshing their room list.
			if typeof(message) == "table" then
				self.lastInvalidation = message
			end
		end)
	end)
	if not okSubscribe then
		if RunService:IsStudio() then
			return activateStudioFallback(subscribeResult)
		end
		return nil, formatServiceError(Localization.t("error.messagingUnavailable"), subscribeResult)
	end

	return self
end

function RoomManager:_publishInvalidation(roomId)
	if self.studioLocalMode == true and RunService:IsStudio() then
		return true
	end
	local lastError = nil
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			MessagingService:PublishAsync(ROOM_TOPIC, {
				roomId = roomId,
				jobId = self.jobId,
				updatedAt = now(),
				attempt = attempt,
			})
		end)
		if ok then
			return true
		end
		lastError = err
		task.wait(0.25 * attempt)
	end
	warn("MessagingService invalidation failed after 3 attempts: " .. tostring(lastError))
	return false, formatServiceError(Localization.t("error.messagingUnavailable"), lastError)
end

function RoomManager:_getRoom(roomId)
	local ok, record = pcall(function()
		return self.recordMap:GetAsync(roomId)
	end)
	if not ok then
		return nil, formatServiceError("MemoryStore read failed", record)
	end
	if typeof(record) ~= "table" then return nil, nil end
	record.members = record.members or {}
	record.reservations = record.reservations or {}
	return record, nil
end

function RoomManager:getSnapshot(roomId)
	local record, err = self:_getRoom(roomId)
	if err then return nil, err end
	if not record then return nil, Localization.t("error.roomNotFound") end
	return copySafeRecord(record), nil
end

function RoomManager:_updateRoom(roomId, transform)
	local ok, record = pcall(function()
		return self.recordMap:UpdateAsync(roomId, function(old)
			return transform(old)
		end, ROOM_TTL)
	end)
	if not ok then
		return nil, formatServiceError("MemoryStore update failed", record)
	end
	return record, nil
end

function RoomManager:_setPublic(record)
	if record.visibility ~= "public" then
		local ok, err = pcall(function()
			self.publicMap:RemoveAsync(record.id)
		end)
		if not ok then return false, formatServiceError("MemoryStore public-room removal failed", err) end
		return true
	end
	local ok, err = pcall(function()
		self.publicMap:SetAsync(record.id, copySafeRecord(record), ROOM_TTL, now())
	end)
	if not ok then return false, formatServiceError("MemoryStore public-room index failed", err) end
	return true
end

function RoomManager:_removeRoom(record)
	pcall(function()
		self.recordMap:RemoveAsync(record.id)
	end)
	pcall(function()
		self.publicMap:RemoveAsync(record.id)
	end)
	self.serverRooms[record.id] = nil
end

function RoomManager:create(player, args, options)
	if typeof(args) ~= "table" then return {ok = false, error = Localization.t("error.invalidRoomConfig")} end

	local name = Localization.utf8Truncate(trimString(tostring(args.name or ""):gsub("[%c<>]", "")), 32)
	if name == "" then
		return {ok = false, error = Localization.t("error.roomNameRequired")}
	end
	local visibility = args.visibility == "private" and "private" or "public"

	local hasPassword = false
	local passwordSalt: string? = nil
	local passwordHash: string? = nil
	local passwordIterations: number? = nil

	if visibility == "private" then
		if args.password ~= nil and type(args.password) ~= "string" then
			return {ok = false, error = Localization.t("error.invalidPassword")}
		end
		local trimmedPassword = trimString(args.password)
		if trimmedPassword == "" then
			return {ok = false, error = Localization.t("error.privatePasswordRequired")}
		end
		if #trimmedPassword < MIN_PASSWORD_LENGTH or #trimmedPassword > MAX_PASSWORD_LENGTH then
			return {
				ok = false,
				error = Localization.t("error.passwordLengthRange", {
					min = MIN_PASSWORD_LENGTH,
					max = MAX_PASSWORD_LENGTH,
				}),
			}
		end
		local injectedSalt = typeof(options) == "table" and type(options.salt) == "string" and options.salt ~= "" and options.salt or nil
		passwordSalt = injectedSalt or HttpService:GenerateGUID(false)
		passwordIterations = PasswordCrypto.DEFAULT_ITERATIONS
		passwordHash = PasswordCrypto.hashPassword(trimmedPassword, passwordSalt :: string, passwordIterations)
		hasPassword = true
	else
		-- Public rooms ignore any stray password text so public room creation always succeeds cleanly.
		hasPassword = false
	end

	local maxPlayers = tonumber(args.maxPlayers) or 8
	maxPlayers = math.floor(math.clamp(maxPlayers, 2, 8))
	local map = tostring(args.map or "")
	if map == "" then map = "LostTemple" end
	local mapModule, mapError = MapRegistry:getPublished(map)
	if not mapModule then return {ok = false, error = Localization.localizeServerReason(mapError)} end
	local mapSnapshot, snapshotError = publishedMapSnapshot(map)
	if not mapSnapshot then return {ok = false, error = Localization.localizeServerReason(snapshotError)} end
	maxPlayers = math.min(maxPlayers, mapModule.MaxPlayers)
	local mode = args.mode == "Skirmish" and "Skirmish" or "Standard"
	local speed = if args.speed == "Normal" or args.speed == "Fast" or args.speed == "Fastest" then args.speed else "Fastest"

	local placeId = game.PlaceId
	local okReserve, code, key = pcall(function()
		return TeleportService:ReserveServerAsync(placeId)
	end)
	if not okReserve then
		if RunService:IsStudio() and (self.studioLocalMode == true or placeId == 0) then
			self.studioLocalMode = true
			code = "studio-local-code-" .. HttpService:GenerateGUID(false)
			key = "studio-local-key-" .. HttpService:GenerateGUID(false)
		else
			return {ok = false, error = Localization.t("error.reservedServerFailed", {detail = tostring(code)})}
		end
	end
	if type(code) ~= "string" or type(key) ~= "string" then
		return {ok = false, error = Localization.t("error.reservedServerInvalid")}
	end

	local roomId = "room-" .. tostring(HttpService:GenerateGUID(false):gsub("-", ""):sub(1, 12))
	local waitingMode = args.waitingMode
	if WaitingRoom.normalizedMode(waitingMode) == nil then
		waitingMode = if maxPlayers == 2 then "1:1"
			elseif maxPlayers == 4 then "2:2"
			elseif maxPlayers == 6 then "3:3"
			elseif maxPlayers == 8 then "4:4"
			else "FFA"
	end
	if map == "Plains2v2" then waitingMode = "2:2" end
	if not WaitingRoom.normalizedMode(waitingMode) then waitingMode = "4:4" end
	local modeMinimum = if waitingMode == "1:1" then 2
		elseif waitingMode == "2:2" then 4
		elseif waitingMode == "3:3" then 6
		elseif waitingMode == "4:4" then 8
		else 2
	local mapSupportsMode = false
	for _, supportedMode in mapModule.GameModes do
		if supportedMode == waitingMode then mapSupportsMode = true; break end
	end
	if not mapSupportsMode then
		return {ok = false, error = Localization.t("error.mapModeUnsupported")}
	end
	if waitingMode ~= "FFA" and (maxPlayers ~= modeMinimum or mapModule.MaxPlayers < modeMinimum) then
		return {ok = false, error = Localization.t("error.capacityMismatch")}
	end
	if waitingMode == "FFA" and maxPlayers < 2 then
		return {ok = false, error = Localization.t("error.ffaMinimum")}
	end
	local waitingRoom = WaitingRoom.create(roomId, player.UserId, player.DisplayName, map, waitingMode, {
		roomName = name,
		gameType = mode,
		gameSpeed = speed,
		hasPassword = hasPassword,
	})
	-- Server-only MemoryStore record: stores salted PBKDF2 hash only, never plaintext passwords.
	local record = {
		id = roomId,
		name = name,
		hostUserId = player.UserId,
		hostDisplayName = player.DisplayName,
		visibility = visibility,
		hasPassword = hasPassword,
		passwordPresent = hasPassword,
		passwordSalt = passwordSalt,
		passwordHash = passwordHash,
		passwordIterations = passwordIterations,
		maxPlayers = maxPlayers,
		occupied = 1,
		reserved = 0,
		map = map,
		mapVersion = tonumber(mapSnapshot.MapVersion) or 1,
		mapSnapshot = mapSnapshot,
		mode = mode,
		speed = speed,
		status = "waiting",
		members = {[tostring(player.UserId)] = {
			userId = player.UserId,
			displayName = player.DisplayName,
			jobId = self.jobId,
		}},
		reservations = {},
		waitingRoom = waitingRoom,
		reservedServerCode = code,
		reservedServerKey = key,
		hostJobId = self.jobId,
		createdAt = now(),
		updatedAt = now(),
	}

	local okSet, setErr = pcall(function()
		self.recordMap:SetAsync(roomId, record, ROOM_TTL)
	end)
	if not okSet then
		return {ok = false, error = formatServiceError(Localization.t("error.memoryStoreUnavailable"), setErr)}
	end
	local publicOk, publicError = self:_setPublic(record)
	if not publicOk then
		self:_removeRoom(record)
		return {ok = false, error = publicError}
	end
	self.serverRooms[roomId] = record

	local notifyOk, notifyError = self:_publishInvalidation(roomId)
	if not notifyOk then
		return {ok = false, error = notifyError}
	end
	return {ok = true, room = copySafeRecord(record)}
end

function RoomManager:_checkPassword(player, record, supplied)
	local requiresPassword = record.hasPassword == true or record.passwordPresent == true
	if not requiresPassword then
		return true, nil
	end

	local userId = player and player.UserId or 0
	local currentTime = now()
	self.passwordAttempts = self.passwordAttempts or {}
	local attemptState = self.passwordAttempts[userId]
	if attemptState and attemptState.lastAttempt and (currentTime - attemptState.lastAttempt) >= PASSWORD_COOLDOWN_RESET then
		attemptState = nil
		self.passwordAttempts[userId] = nil
	end
	if attemptState and attemptState.cooldownUntil and currentTime < attemptState.cooldownUntil then
		local remaining = math.max(1, attemptState.cooldownUntil - currentTime)
		return false, Localization.t("error.passwordCooldown", {seconds = remaining})
	end

	if type(supplied) ~= "string" then
		return false, Localization.t("error.passwordRequired")
	end
	local trimmed = trimString(supplied)
	if trimmed == "" then
		return false, Localization.t("error.passwordRequired")
	end
	if #trimmed < MIN_PASSWORD_LENGTH or #trimmed > MAX_PASSWORD_LENGTH then
		return false, Localization.t("error.passwordLengthRange", {
			min = MIN_PASSWORD_LENGTH,
			max = MAX_PASSWORD_LENGTH,
		})
	end

	if type(record.passwordSalt) ~= "string" or record.passwordSalt == ""
		or type(record.passwordHash) ~= "string" or record.passwordHash == ""
	then
		return false, Localization.t("error.passwordRecordCorrupt")
	end

	local matched = PasswordCrypto.verifyPassword(trimmed, record.passwordSalt, record.passwordHash, record.passwordIterations)
	if matched then
		self.passwordAttempts[userId] = nil
		return true, nil
	end

	local failures = (attemptState and attemptState.failures or 0) + 1
	local cooldownSeconds = if failures >= 7 then 10
		elseif failures >= 5 then 5
		elseif failures >= 3 then 2
		else 0
	self.passwordAttempts[userId] = {
		failures = failures,
		lastAttempt = currentTime,
		cooldownUntil = currentTime + cooldownSeconds,
	}
	if cooldownSeconds > 0 then
		return false, Localization.t("error.passwordCooldown", {seconds = cooldownSeconds})
	end
	return false, Localization.t("error.passwordIncorrect")
end

function RoomManager:join(player, roomId, password, partyIds)
	if type(roomId) ~= "string" then return {ok = false, error = Localization.t("error.invalidRoomId")} end
	local record, getErr = self:_getRoom(roomId)
	if getErr then return {ok = false, error = getErr} end
	if not record then return {ok = false, error = Localization.t("error.roomNotFound")} end
	if record.members[tostring(player.UserId)] then
		return {ok = true, room = copySafeRecord(record), alreadyMember = true}
	end
	if record.reservations[tostring(player.UserId)] then
		return {ok = false, error = Localization.t("error.alreadyReserved")}
	end
	if (record.occupied or 0) + (record.reserved or 0) >= record.maxPlayers then
		return {ok = false, error = Localization.t("error.roomFull")}
	end

	local passwordOk, passwordError = self:_checkPassword(player, record, type(password) == "string" and password or "")
	if not passwordOk then return {ok = false, error = passwordError} end

	local partyPlayers = {player}
	if typeof(partyIds) == "table" then
		local seen = {[player.UserId] = true}
		for _, userId in partyIds do
			if typeof(userId) == "number" and not seen[userId] then
				local partyPlayer = Players:GetPlayerByUserId(userId)
				if partyPlayer and partyPlayer ~= player then
					table.insert(partyPlayers, partyPlayer)
					seen[userId] = true
				end
			end
		end
	end

	local expectedSlots = #partyPlayers
	if record.occupied + record.reserved + expectedSlots > record.maxPlayers then
		return {ok = false, error = Localization.t("error.partyNoCapacity")}
	end

	local reservationAccepted = false
	record, getErr = self:_updateRoom(roomId, function(old)
		if typeof(old) ~= "table" then return nil end
		old.members = old.members or {}
		old.reservations = old.reservations or {}
		for _, partyPlayer in partyPlayers do
			local id = tostring(partyPlayer.UserId)
			if old.members[id] or old.reservations[id] then return old end
		end
		if (old.occupied or 0) + (old.reserved or 0) + #partyPlayers > old.maxPlayers then
			return old
		end
		for _, partyPlayer in partyPlayers do
			local id = tostring(partyPlayer.UserId)
			old.reservations[id] = {
				userId = partyPlayer.UserId,
				displayName = partyPlayer.DisplayName,
				reservedAt = now(),
				jobId = self.jobId,
			}
		end
		old.reserved = (old.reserved or 0) + #partyPlayers
		old.updatedAt = now()
		old.status = "reserved"
		reservationAccepted = true
		return old
	end)
	if getErr then return {ok = false, error = getErr} end
	if not record or not reservationAccepted then
		return {ok = false, error = Localization.t("error.roomFullOrReserved")}
	end

	local transport = record.reservedServerCode and record.reservedServerKey
	if not transport then
		return {ok = false, error = Localization.t("error.transportMissing")}
	end

	if self.studioLocalMode == true and RunService:IsStudio() then
		for _, partyPlayer in partyPlayers do
			self:confirmArrival(roomId, partyPlayer)
		end
		local updatedRecord = self:_getRoom(roomId) or record
		return {ok = true, room = copySafeRecord(updatedRecord), studioLocal = true}
	end

	local teleportOptions = Instance.new("TeleportOptions")
	teleportOptions:SetTeleportData({
		roomId = roomId,
		map = record.map,
		mapVersion = record.mapVersion,
		mapSnapshot = record.mapSnapshot,
		waitingRoom = record.waitingRoom and WaitingRoom.snapshot(record.waitingRoom) or nil,
		reservedAt = now(),
	})
	local okTeleport, teleportErr = pcall(function()
		TeleportService:TeleportToPrivateServerAsync(
			game.PlaceId,
			record.reservedServerCode,
			record.reservedServerKey,
			partyPlayers,
			teleportOptions
		)
	end)
	if not okTeleport then
		local released, releaseError = self:_releaseReservations(roomId, partyPlayers)
		if not released then
			warn("Teleport failed: " .. tostring(teleportErr) .. "; reservation recovery failed: " .. tostring(releaseError))
			return {
				ok = false,
				error = Localization.t("error.teleportRecoveryFailed", {
					detail = tostring(teleportErr),
					recovery = tostring(releaseError),
				}),
			}
		end
		return {ok = false, error = Localization.t("error.teleportFailed", {detail = tostring(teleportErr)})}
	end

	local notifyOk, notifyError = self:_publishInvalidation(roomId)
	if not notifyOk then
		return {ok = false, error = notifyError}
	end
	self.serverRooms[roomId] = record
	task.delay(RESERVATION_TTL, function()
		self:_reconcileReservations(roomId)
	end)
	return {ok = true, room = copySafeRecord(record), reserved = true}
end

function RoomManager:_releaseReservations(roomId, partyPlayers)
	local record, err = self:_updateRoom(roomId, function(old)
		if typeof(old) ~= "table" then return nil end
		old.reservations = old.reservations or {}
		local released = 0
		for _, partyPlayer in partyPlayers do
			if old.reservations[tostring(partyPlayer.UserId)] then
				old.reservations[tostring(partyPlayer.UserId)] = nil
				released += 1
			end
		end
		old.reserved = math.max(0, (old.reserved or 0) - released)
		old.status = old.reserved > 0 and "reserved" or (old.occupied > 0 and "waiting" or "waiting")
		old.updatedAt = now()
		return old
	end)
	if err then return false, err end
	if not record then
		self:_removeRoom({id = roomId})
	else
		local publicOk, publicError = self:_setPublic(record)
		if not publicOk then return false, publicError end
	end
	local notifyOk, notifyError = self:_publishInvalidation(roomId)
	if not notifyOk then return false, notifyError end
	return true
end

function RoomManager:confirmArrival(roomId, player)
	if type(roomId) ~= "string" or not player then return false end
	local record, err = self:_updateRoom(roomId, function(old)
		if typeof(old) ~= "table" then return nil end
		old.members = old.members or {}
		old.reservations = old.reservations or {}
		local id = tostring(player.UserId)
		if old.reservations[id] then
			old.reservations[id] = nil
			old.reserved = math.max(0, (old.reserved or 0) - 1)
		end
		if not old.members[id] then
			old.members[id] = {
				userId = player.UserId,
				displayName = player.DisplayName,
				jobId = self.jobId,
			}
			old.occupied = math.min(old.maxPlayers, (old.occupied or 0) + 1)
		end
		old.waitingRoom = old.waitingRoom or WaitingRoom.create(old.id, old.hostUserId, old.hostDisplayName, old.map, "4:4")
		WaitingRoom.addMember(old.waitingRoom, player.UserId, player.DisplayName)
		old.status = old.occupied > 1 and "active" or "waiting"
		old.updatedAt = now()
		return old
	end)
	if err or not record then return false end
	local publicOk, publicError = self:_setPublic(record)
	if not publicOk then
		warn(publicError)
		return false
	end
	self:_publishInvalidation(roomId)
	self.serverRooms[roomId] = record
	return true
end

function RoomManager:_reconcileReservations(roomId)
	local record, err = self:_updateRoom(roomId, function(old)
		if typeof(old) ~= "table" then return nil end
		old.reservations = old.reservations or {}
		local released = 0
		for id, reservation in old.reservations do
			if now() - (reservation.reservedAt or 0) >= RESERVATION_TTL then
				old.reservations[id] = nil
				released += 1
			end
		end
		old.reserved = math.max(0, (old.reserved or 0) - released)
		if old.reserved == 0 then
			old.status = old.occupied > 1 and "active" or "waiting"
		end
		old.updatedAt = now()
		return old
	end)
	if not err and record then
		local publicOk, publicError = self:_setPublic(record)
		if not publicOk then warn(publicError) end
		self:_publishInvalidation(roomId)
	end
end

function RoomManager:leave(player)
	local left = false
	for roomId, _ in pairs(self.serverRooms) do
		if self:_leaveFromRoom(roomId, player) then left = true end
	end

	local ok, listErr = pcall(function()
		return self.recordMap and self.publicMap
	end)
	if not ok then return false end
	return left
end

function RoomManager:_leaveFromRoom(roomId, player)
	local record, err = self:_updateRoom(roomId, function(old)
		if typeof(old) ~= "table" then return nil end
		old.members = old.members or {}
		old.reservations = old.reservations or {}
		local id = tostring(player.UserId)
		local changed = false
		if old.members[id] then
			old.members[id] = nil
			old.occupied = math.max(0, (old.occupied or 0) - 1)
			changed = true
		end
		old.waitingRoom = old.waitingRoom or WaitingRoom.create(old.id, old.hostUserId, old.hostDisplayName, old.map, "4:4")
		if WaitingRoom.findSlot(old.waitingRoom, player.UserId) then
			WaitingRoom.removeMember(old.waitingRoom, player.UserId)
		end
		if old.reservations[id] then
			old.reservations[id] = nil
			old.reserved = math.max(0, (old.reserved or 0) - 1)
			changed = true
		end
		if (old.occupied or 0) + (old.reserved or 0) == 0 then
			return nil
		end
		if not changed then return old end

		if old.hostUserId == player.UserId then
			local nextHost = nil
			for _, member in pairs(old.members) do
				nextHost = member
				break
			end
			if not nextHost then
				for _, reservation in pairs(old.reservations) do
					nextHost = reservation
					break
				end
			end
			if nextHost then
				old.hostUserId = nextHost.userId
				old.hostDisplayName = nextHost.displayName
				old.waitingRoom = old.waitingRoom or WaitingRoom.create(old.id, nextHost.userId, nextHost.displayName, old.map, "4:4")
				old.waitingRoom.hostUserId = nextHost.userId
				old.hostJobId = nextHost.jobId
			end
		end
		old.status = old.occupied > 1 and "active" or (old.reserved > 0 and "reserved" or "waiting")
		old.updatedAt = now()
		return old
	end)
	if err then return false end
	if not record then
		self:_removeRoom({id = roomId})
		self:_publishInvalidation(roomId)
		return true
	end
	local publicOk, publicError = self:_setPublic(record)
	if not publicOk then warn(publicError) end
	self:_publishInvalidation(roomId)
	return true
end

function RoomManager:updateHostSettings(player, roomId, args)
	local record, err = self:_getRoom(roomId)
	if err or not record then return {ok = false, error = Localization.t("error.roomNotFound")} end
	if record.hostUserId ~= player.UserId then return {ok = false, error = Localization.t("error.hostOnlySettings")} end
	if typeof(args) == "table" then
		local proposedMap = record.map
		if typeof(args.map) == "string" and MapRegistry:getPublished(args.map) then
			proposedMap = args.map
		end
		local proposedMode = WaitingRoom.normalizedMode(args.waitingMode)
		if proposedMode then
			local proposed = record.waitingRoom or WaitingRoom.create(record.id, record.hostUserId, record.hostDisplayName, proposedMap, proposedMode)
			proposed = {
				roomId = proposed.roomId,
				hostUserId = proposed.hostUserId,
				map = proposedMap,
				mode = proposedMode,
				status = proposed.status,
				slots = proposed.slots,
				updatedAt = proposed.updatedAt,
			}
			local mapModule = MapRegistry:getPublished(proposedMap)
			local ok, modeError = WaitingRoom.validateMapCapacity(proposed, mapModule)
			if not ok then return {ok = false, error = Localization.localizeServerReason(modeError)} end
		end
	end
	local updated = false
	record, err = self:_updateRoom(roomId, function(old)
		if typeof(old) ~= "table" then return nil end
		if old.hostUserId ~= player.UserId then return old end
		if typeof(args) == "table" then
			if typeof(args.map) == "string" and MapRegistry:getPublished(args.map) then
				local snapshot = publishedMapSnapshot(args.map)
				if not snapshot then return old end
				old.map = args.map
				old.mapVersion = tonumber(snapshot.MapVersion) or 1
				old.mapSnapshot = snapshot
				old.waitingRoom = old.waitingRoom or WaitingRoom.create(old.id, old.hostUserId, old.hostDisplayName, old.map, "2:2")
				old.waitingRoom.map = args.map
				local targetMap = MapRegistry:getPublished(args.map)
				if targetMap then
					local supported = false
					for _, supportedMode in targetMap.GameModes do
						if supportedMode == old.waitingRoom.mode then
							supported = true
							break
						end
					end
					if not supported then
						local fallbackMode = if table.find(targetMap.GameModes, "2:2") then "2:2" else (targetMap.GameModes[1] or "1:1")
						WaitingRoom.applyModeLayout(old.waitingRoom, fallbackMode, targetMap.MaxPlayers)
					end
					old.maxPlayers = math.min(tonumber(old.maxPlayers) or targetMap.MaxPlayers, targetMap.MaxPlayers)
				end
				updated = true
			end
			if args.mode == "Standard" or args.mode == "Skirmish" then
				old.mode = args.mode
				updated = true
			end
			local waitingMode = WaitingRoom.normalizedMode(args.waitingMode)
			if waitingMode then
				old.waitingRoom = old.waitingRoom or WaitingRoom.create(old.id, old.hostUserId, old.hostDisplayName, old.map, waitingMode)
				old.waitingRoom.mode = waitingMode
				local mapModule = MapRegistry:getPublished(old.map)
				local ok, modeError = WaitingRoom.validateMapCapacity(old.waitingRoom, mapModule)
				if not ok then
					old.waitingRoom.mode = "4:4"
					return old
				end
				updated = true
			end
		end
		old.updatedAt = now()
		return old
	end)
	if err then return {ok = false, error = err} end
	if not record or not updated then return {ok = false, error = Localization.t("error.noSettingsChanged")} end
	local publicOk, publicError = self:_setPublic(record)
	if not publicOk then return {ok = false, error = publicError} end
	local notifyOk, notifyError = self:_publishInvalidation(roomId)
	if not notifyOk then return {ok = false, error = notifyError} end
	return {ok = true, room = copySafeRecord(record)}
end

function RoomManager:setTeam(player, roomId, team)
	local actionError = nil
	local record, err = self:_updateRoom(roomId, function(old)
		if typeof(old) ~= "table" then return nil end
		if old.status == "starting" then return old end
		old.waitingRoom = old.waitingRoom or WaitingRoom.create(old.id, old.hostUserId, old.hostDisplayName, old.map, "4:4")
		local ok, actionMessage = WaitingRoom.setTeam(old.waitingRoom, player.UserId, team)
		if ok then
			old.updatedAt = now()
		else
			actionError = actionMessage
		end
		return old
	end)
	if err then return {ok = false, error = err} end
	if not record or not record.waitingRoom then return {ok = false, error = Localization.t("error.roomNotFound")} end
	if actionError then return {ok = false, error = Localization.localizeServerReason(actionError)} end
	local publicOk, publicError = self:_setPublic(record)
	if not publicOk then return {ok = false, error = publicError} end
	local notifyOk, notifyError = self:_publishInvalidation(roomId)
	if not notifyOk then return {ok = false, error = notifyError} end
	return {ok = true, room = copySafeRecord(record)}
end

function RoomManager:setRace(player, roomId, race)
	local actionError = nil
	local record, err = self:_updateRoom(roomId, function(old)
		if typeof(old) ~= "table" then return nil end
		if old.status == "starting" then return old end
		old.waitingRoom = old.waitingRoom or WaitingRoom.create(old.id, old.hostUserId, old.hostDisplayName, old.map, "4:4")
		local ok, actionMessage = WaitingRoom.setRace(old.waitingRoom, player.UserId, race)
		if ok then
			old.updatedAt = now()
		else
			actionError = actionMessage
		end
		return old
	end)
	if err then return {ok = false, error = err} end
	if not record then return {ok = false, error = Localization.t("error.roomNotFound")} end
	if actionError then return {ok = false, error = Localization.localizeServerReason(actionError)} end
	local publicOk, publicError = self:_setPublic(record)
	if not publicOk then return {ok = false, error = publicError} end
	local notifyOk, notifyError = self:_publishInvalidation(roomId)
	if not notifyOk then return {ok = false, error = notifyError} end
	return {ok = true, room = copySafeRecord(record)}
end

function RoomManager:setReady(player, roomId, ready)
	local record, err = self:_updateRoom(roomId, function(old)
		if typeof(old) ~= "table" then return nil end
		if old.status == "starting" then return old end
		old.waitingRoom = old.waitingRoom or WaitingRoom.create(old.id, old.hostUserId, old.hostDisplayName, old.map, "4:4")
		WaitingRoom.setReady(old.waitingRoom, player.UserId, ready)
		old.updatedAt = now()
		return old
	end)
	if err then return {ok = false, error = err} end
	if not record then return {ok = false, error = Localization.t("error.roomNotFound")} end
	local publicOk, publicError = self:_setPublic(record)
	if not publicOk then return {ok = false, error = publicError} end
	local notifyOk, notifyError = self:_publishInvalidation(roomId)
	if not notifyOk then return {ok = false, error = notifyError} end
	return {ok = true, room = copySafeRecord(record)}
end

function RoomManager:setSlotState(player, roomId, slotIndex, newState)
	local record, err = self:_getRoom(roomId)
	if err or not record then return {ok = false, error = Localization.t("error.roomNotFound")} end
	if record.hostUserId ~= player.UserId then
		return {ok = false, error = Localization.localizeServerReason("Only the host can change waiting room slots")}
	end
	local actionError = nil
	record, err = self:_updateRoom(roomId, function(old)
		if typeof(old) ~= "table" or old.status == "starting" then return old end
		if old.hostUserId ~= player.UserId then
			actionError = "Only the host can change waiting room slots"
			return old
		end
		old.waitingRoom = old.waitingRoom or WaitingRoom.create(old.id, old.hostUserId, old.hostDisplayName, old.map, "4:4")
		local ok, msg = WaitingRoom.setSlotState(old.waitingRoom, slotIndex, newState, Localization.t("waiting.aiCommander"))
		if ok then
			old.updatedAt = now()
		else
			actionError = msg
		end
		return old
	end)
	if err then return {ok = false, error = err} end
	if not record then return {ok = false, error = Localization.t("error.roomNotFound")} end
	if actionError then return {ok = false, error = Localization.localizeServerReason(actionError)} end
	local publicOk, publicError = self:_setPublic(record)
	if not publicOk then return {ok = false, error = publicError} end
	local notifyOk, notifyError = self:_publishInvalidation(roomId)
	if not notifyOk then return {ok = false, error = notifyError} end
	return {ok = true, room = copySafeRecord(record)}
end

function RoomManager:setSlotRace(player, roomId, slotIndex, race)
	local actionError = nil
	local record, err = self:_updateRoom(roomId, function(old)
		if typeof(old) ~= "table" or old.status == "starting" then return old end
		old.waitingRoom = old.waitingRoom or WaitingRoom.create(old.id, old.hostUserId, old.hostDisplayName, old.map, "4:4")
		local idx = tonumber(slotIndex)
		local targetSlot = idx and old.waitingRoom.slots and old.waitingRoom.slots[idx] or nil
		if not targetSlot then
			actionError = "Invalid slot index"
			return old
		end
		local canEdit = (targetSlot.state == "human" and targetSlot.userId == player.UserId)
			or (targetSlot.state == "ai" and old.hostUserId == player.UserId)
		if not canEdit then
			actionError = "Cannot modify another player's slot"
			return old
		end
		local ok, msg = WaitingRoom.setSlotRace(old.waitingRoom, idx, race)
		if ok then
			old.updatedAt = now()
		else
			actionError = msg
		end
		return old
	end)
	if err then return {ok = false, error = err} end
	if not record then return {ok = false, error = Localization.t("error.roomNotFound")} end
	if actionError then return {ok = false, error = Localization.localizeServerReason(actionError)} end
	local publicOk, publicError = self:_setPublic(record)
	if not publicOk then return {ok = false, error = publicError} end
	local notifyOk, notifyError = self:_publishInvalidation(roomId)
	if not notifyOk then return {ok = false, error = notifyError} end
	return {ok = true, room = copySafeRecord(record)}
end

function RoomManager:setSlotColor(player, roomId, slotIndex, colorKey)
	local actionError = nil
	local record, err = self:_updateRoom(roomId, function(old)
		if typeof(old) ~= "table" or old.status == "starting" then return old end
		old.waitingRoom = old.waitingRoom or WaitingRoom.create(old.id, old.hostUserId, old.hostDisplayName, old.map, "4:4")
		local idx = tonumber(slotIndex)
		local targetSlot = idx and old.waitingRoom.slots and old.waitingRoom.slots[idx] or nil
		if not targetSlot then
			actionError = "Invalid slot index"
			return old
		end
		local canEdit = (targetSlot.state == "human" and targetSlot.userId == player.UserId)
			or (targetSlot.state == "ai" and old.hostUserId == player.UserId)
		if not canEdit then
			actionError = "Cannot modify another player's slot"
			return old
		end
		local ok, msg = WaitingRoom.setSlotColor(old.waitingRoom, idx, colorKey)
		if ok then
			old.updatedAt = now()
		else
			actionError = msg
		end
		return old
	end)
	if err then return {ok = false, error = err} end
	if not record then return {ok = false, error = Localization.t("error.roomNotFound")} end
	if actionError then return {ok = false, error = Localization.localizeServerReason(actionError)} end
	local publicOk, publicError = self:_setPublic(record)
	if not publicOk then return {ok = false, error = publicError} end
	local notifyOk, notifyError = self:_publishInvalidation(roomId)
	if not notifyOk then return {ok = false, error = notifyError} end
	return {ok = true, room = copySafeRecord(record)}
end

function RoomManager:kick(player, roomId, targetUserId)
	local record, err = self:_getRoom(roomId)
	if err or not record then return {ok = false, error = Localization.t("error.roomNotFound")} end
	if record.hostUserId ~= player.UserId then return {ok = false, error = Localization.t("error.hostOnlyKick")} end
	if type(targetUserId) ~= "number" or targetUserId == player.UserId then
		return {ok = false, error = Localization.t("error.invalidKickTarget")}
	end
	record, err = self:_updateRoom(roomId, function(old)
		if typeof(old) ~= "table" or old.status == "starting" then return old end
		if old.hostUserId ~= player.UserId then return old end
		old.waitingRoom = old.waitingRoom or WaitingRoom.create(old.id, old.hostUserId, old.hostDisplayName, old.map, "4:4")
		local ok = WaitingRoom.removeMember(old.waitingRoom, targetUserId)
		if ok then
			old.members[tostring(targetUserId)] = nil
			old.occupied = math.max(0, (old.occupied or 0) - 1)
			old.updatedAt = now()
		end
		return old
	end)
	if err then return {ok = false, error = err} end
	if not record then return {ok = false, error = Localization.t("error.roomNotFound")} end
	local publicOk, publicError = self:_setPublic(record)
	if not publicOk then return {ok = false, error = publicError} end
	local notifyOk, notifyError = self:_publishInvalidation(roomId)
	if not notifyOk then return {ok = false, error = notifyError} end
	return {ok = true, room = copySafeRecord(record)}
end

function RoomManager:setHostMap(player, roomId, mapId)
	local record, err = self:_getRoom(roomId)
	if err or not record then return {ok = false, error = Localization.t("error.roomNotFound")} end
	if record.hostUserId ~= player.UserId then return {ok = false, error = Localization.t("error.hostOnlyMap")} end
	local mapModule, mapError = MapRegistry:getPublished(mapId)
	if not mapModule then return {ok = false, error = Localization.localizeServerReason(mapError)} end
	local mapSnapshot, snapshotError = publishedMapSnapshot(mapId)
	if not mapSnapshot then return {ok = false, error = Localization.localizeServerReason(snapshotError)} end
	record, err = self:_updateRoom(roomId, function(old)
		if typeof(old) ~= "table" or old.status == "starting" then return old end
		if old.hostUserId ~= player.UserId then return old end
		old.waitingRoom = old.waitingRoom or WaitingRoom.create(old.id, old.hostUserId, old.hostDisplayName, mapId, "2:2")
		old.waitingRoom.map = mapId
		local modeSupported = false
		for _, supportedMode in mapModule.GameModes do
			if supportedMode == old.waitingRoom.mode then
				modeSupported = true
				break
			end
		end
		if not modeSupported then
			local fallbackMode = if table.find(mapModule.GameModes, "2:2") then "2:2" else (mapModule.GameModes[1] or "1:1")
			WaitingRoom.applyModeLayout(old.waitingRoom, fallbackMode, mapModule.MaxPlayers)
		end
		old.maxPlayers = math.min(WaitingRoom.modeMaxSlots(old.waitingRoom.mode), mapModule.MaxPlayers)
		old.map = mapId
		old.mapVersion = tonumber(mapSnapshot.MapVersion) or 1
		old.mapSnapshot = mapSnapshot
		old.updatedAt = now()
		return old
	end)
	if err then return {ok = false, error = err} end
	local publicOk, publicError = self:_setPublic(record)
	if not publicOk then return {ok = false, error = publicError} end
	local notifyOk, notifyError = self:_publishInvalidation(roomId)
	if not notifyOk then return {ok = false, error = notifyError} end
	return {ok = true, room = copySafeRecord(record)}
end

function RoomManager:setHostMode(player, roomId, mode)
	local record, err = self:_getRoom(roomId)
	if err or not record then return {ok = false, error = Localization.t("error.roomNotFound")} end
	if record.hostUserId ~= player.UserId then return {ok = false, error = Localization.t("error.hostOnlyMode")} end
	local normalized = WaitingRoom.normalizedMode(mode)
	if not normalized then return {ok = false, error = Localization.t("error.invalidMode")} end
	local mapModule = MapRegistry:getPublished(record.map)
	if not mapModule then return {ok = false, error = Localization.t("error.pinnedMapUnavailable")} end
	local supported = false
	for _, m in mapModule.GameModes do
		if m == normalized then supported = true; break end
	end
	if not supported then
		return {ok = false, error = Localization.localizeServerReason("Map does not support this mode")}
	end
	local layoutError = nil
	record, err = self:_updateRoom(roomId, function(old)
		if typeof(old) ~= "table" or old.status == "starting" then return old end
		if old.hostUserId ~= player.UserId then return old end
		old.waitingRoom = old.waitingRoom or WaitingRoom.create(old.id, old.hostUserId, old.hostDisplayName, old.map, normalized)
		local ok, msg = WaitingRoom.applyModeLayout(old.waitingRoom, normalized, mapModule.MaxPlayers)
		if ok then
			old.maxPlayers = math.min(WaitingRoom.modeMaxSlots(normalized), mapModule.MaxPlayers)
			old.updatedAt = now()
		else
			layoutError = msg
		end
		return old
	end)
	if err then return {ok = false, error = err} end
	if layoutError then return {ok = false, error = Localization.localizeServerReason(layoutError)} end
	local publicOk, publicError = self:_setPublic(record)
	if not publicOk then return {ok = false, error = publicError} end
	local notifyOk, notifyError = self:_publishInvalidation(roomId)
	if not notifyOk then return {ok = false, error = notifyError} end
	return {ok = true, room = copySafeRecord(record)}
end

function RoomManager:start(player, roomId)
	local record, err = self:_getRoom(roomId)
	if err or not record then return {ok = false, error = Localization.t("error.roomNotFound")} end
	if record.hostUserId ~= player.UserId then return {ok = false, error = Localization.t("error.hostOnlyStart")} end
	record, err = self:_updateRoom(roomId, function(old)
		if typeof(old) ~= "table" then return nil end
		if old.hostUserId ~= player.UserId then return old end
		if old.status == "starting" then return old end
		old.waitingRoom = old.waitingRoom or WaitingRoom.create(old.id, old.hostUserId, old.hostDisplayName, old.map, "4:4")
		local mapModule = old.mapSnapshot or MapRegistry:getPublished(old.map)
		if not mapModule then
			old.waitingRoom.startError = Localization.t("error.pinnedMapUnavailable")
		else
			-- Host counts as ready on Start so solo/mixed skirmishes start smoothly
			WaitingRoom.setReady(old.waitingRoom, player.UserId, true)
			if self.studioLocalMode == true and RunService:IsStudio() then
				fillStudioAiSlots(old.waitingRoom)
			end
			local ok, startError = WaitingRoom.start(old.waitingRoom, mapModule)
			if ok then
				old.status = "starting"
				old.waitingRoom.status = "starting"
				old.updatedAt = now()
			else
				old.waitingRoom.startError = Localization.localizeServerReason(startError)
			end
		end
		return old
	end)
	if err then return {ok = false, error = err} end
	if not record then return {ok = false, error = Localization.t("error.roomNotFound")} end
	if record.status ~= "starting" then
		return {ok = false, error = record.waitingRoom and record.waitingRoom.startError or Localization.t("error.startPreconditionsFailed")}
	end
	self:_setPublic(record)
	self:_publishInvalidation(roomId)
	return {ok = true, room = copySafeRecord(record)}
end

function RoomManager:list(query, emptyOnly)
	local ok, entries = pcall(function()
		return self.publicMap:GetRangeAsync(Enum.SortDirection.Descending, 100)
	end)
	if not ok then
		return nil, formatServiceError(Localization.t("error.memoryStoreUnavailable"), entries)
	end
	local result = {}
	local needle = type(query) == "string" and query:lower() or ""
	for _, entry in entries do
		local record = if typeof(entry) == "table" then (if entry.value ~= nil then entry.value else entry.Value) else nil
		if typeof(record) == "table" and record.visibility == "public" then
			if needle == "" or tostring(record.name):lower():find(needle, 1, true) then
				if not emptyOnly or (record.occupied or 0) == 0 then
					table.insert(result, copySafeRecord(record))
				end
			end
		end
	end
	return result, nil
end

function RoomManager:confirmLocalTeleport(player)
	local teleportData = nil
	local ok, data = pcall(function()
		return TeleportService:GetLocalPlayerTeleportData()
	end)
	if ok and typeof(data) == "table" and type(data.roomId) == "string" then
		teleportData = data.roomId
	end
	if teleportData then
		return self:confirmArrival(teleportData, player)
	end
	return false
end

return RoomManager
