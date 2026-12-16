local Players = game:GetService("Players")
-- RTS game: never auto-spawn player avatars into an empty void (prevents endless void deaths & full-screen red CoreGui HurtOverlay flashes)
Players.CharacterAutoLoads = false
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")

local remoteFolder = ReplicatedStorage:FindFirstChild("StarfallRemotes")
if remoteFolder and not remoteFolder:IsA("Folder") then
	error("ReplicatedStorage.StarfallRemotes must be a Folder")
end
if not remoteFolder then
	remoteFolder = Instance.new("Folder")
	remoteFolder.Name = "StarfallRemotes"
	remoteFolder.Parent = ReplicatedStorage
end

local function getRemote(name: string)
	local remote = remoteFolder:FindFirstChild(name)
	if remote and not remote:IsA("RemoteEvent") then
		error(string.format("StarfallRemotes.%s must be a RemoteEvent", name))
	end
	if not remote then
		remote = Instance.new("RemoteEvent")
		remote.Name = name
		remote.Parent = remoteFolder
	end
	return remote
end

local RoomUpdate = getRemote("RoomUpdate")
local RoomAction = getRemote("RoomAction")
local MatchAction = getRemote("MatchAction")
local MatchUpdate = getRemote("MatchUpdate")
local ChatSend = getRemote("ChatSend")
local ChatUpdate = getRemote("ChatUpdate")
local ChannelChat = getRemote("ChannelChat")
local LobbyRefresh = getRemote("LobbyRefresh")
local MapAdminAction = getRemote("MapAdminAction")
local MapAdminUpdate = getRemote("MapAdminUpdate")

local RoomManager = require(script.Parent:WaitForChild("RoomManager"))
local ServerRole = require(script.Parent:WaitForChild("ServerRole"))

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Localization = require(Shared:WaitForChild("Localization"))
local Factions = require(Shared:WaitForChild("FactionRegistry"))
local Combat = require(Shared:WaitForChild("Combat"))
local GameRules = require(Shared:WaitForChild("GameRules"))
local WaitingRoom = require(Shared:WaitForChild("WaitingRoom"))
local CommandSystem = require(Shared:WaitForChild("CommandSystem"))
local MapRegistry = require(Shared:WaitForChild("MapRegistry")).new()
local MapRenderer = require(Shared:WaitForChild("MapRenderer"))
local EntityVisuals = require(Shared:WaitForChild("EntityVisuals"))
local TerraEconomy = require(Shared:WaitForChild("TerraEconomy"))
local TerraUnits = require(Shared:WaitForChild("TerraUnits"))
local UnitPathSystem = require(Shared:WaitForChild("UnitPathSystem"))
local MatchOutcomes = require(Shared:WaitForChild("MatchOutcomes"))
local Synchronization = require(Shared:WaitForChild("Synchronization"))
local MapAdminService = require(script.Parent:WaitForChild("MapAdminService"))
local AICommander = require(script.Parent:WaitForChild("AICommander"))

local serverRole, serverRoleError = ServerRole.detect()
if serverRole == "invalid" then
	warn("Starfall server role invalid: " .. tostring(serverRoleError))
end

local roomManager, roomManagerError = nil, nil
local roomManagerState = if ServerRole.assertLobby(serverRole) then "loading" else "unavailable"
local studioLocalBattleActive = false
local chatWindows: {[number]: {number}} = {}
local DEFAULT_CHANNEL_NAME = Localization.t("bnet.defaultChannel")
local playerChannels: {[Player]: string} = {}
local channelHistories: {[string]: {{[string]: any}}} = {}
local channelLastActive: {[string]: number} = {}
local channelMsgSeq = 0
local MAX_CHANNEL_HISTORY = 50
local MAX_STORED_CHANNELS = 64

local function sanitizeChannelName(raw: any): string
	if type(raw) ~= "string" then
		return DEFAULT_CHANNEL_NAME
	end
	local cleaned = raw:gsub("[%c]", "")
	local trimmed = Localization.utf8Truncate((cleaned:match("^%s*(.-)%s*$") or ""), 40)
	if trimmed == "" or string.sub(trimmed, 1, 5) == "room:" then
		return DEFAULT_CHANNEL_NAME
	end
	return trimmed
end

local function getChannelMembers(channelName: string): {Player}
	local members: {Player} = {}
	for _, candidate in Players:GetPlayers() do
		if playerChannels[candidate] == channelName then
			table.insert(members, candidate)
		end
	end
	return members
end

local function getChannelRosterPayload(channelName: string): {{userId: number, displayName: string}}
	local roster: {{userId: number, displayName: string}} = {}
	for _, member in getChannelMembers(channelName) do
		table.insert(roster, {
			userId = member.UserId,
			displayName = member.DisplayName,
		})
	end
	return roster
end

local function broadcastChannelRoster(channelName: string)
	if type(channelName) ~= "string" or channelName == "" then
		return
	end
	local members = getChannelMembers(channelName)
	local roster = {}
	for _, member in members do
		table.insert(roster, {
			userId = member.UserId,
			displayName = member.DisplayName,
		})
	end
	for _, member in members do
		ChannelChat:FireClient(member, {
			type = "ChannelRoster",
			scope = "channel",
			channel = channelName,
			members = roster,
		})
	end
end

local function appendChannelHistory(channelName: string, entry: {[string]: any})
	channelLastActive[channelName] = os.clock()
	local hist = channelHistories[channelName]
	if not hist then
		local count = 0
		for _ in channelHistories do
			count += 1
		end
		if count >= MAX_STORED_CHANNELS then
			local evictName: string? = nil
			local oldestClock = math.huge
			for existingName in channelHistories do
				if existingName ~= DEFAULT_CHANNEL_NAME and #getChannelMembers(existingName) == 0 then
					local ts = channelLastActive[existingName] or 0
					if ts < oldestClock then
						oldestClock = ts
						evictName = existingName
					end
				end
			end
			if evictName then
				channelHistories[evictName] = nil
				channelLastActive[evictName] = nil
			end
		end
		hist = {}
		channelHistories[channelName] = hist
	end
	table.insert(hist, entry)
	if #hist > MAX_CHANNEL_HISTORY then
		table.remove(hist, 1)
	end
end

local function fireChannelChat(channelName: string, payload: {[string]: any}, recordHistory: boolean?)
	local targetChannel = sanitizeChannelName(channelName)
	channelMsgSeq += 1
	local entry = table.clone(payload)
	entry.scope = "channel"
	entry.channel = targetChannel
	entry.seq = channelMsgSeq
	if recordHistory ~= false then
		appendChannelHistory(targetChannel, entry)
	end
	for _, member in getChannelMembers(targetChannel) do
		ChannelChat:FireClient(member, entry)
	end
end

for _, existingPlayer in Players:GetPlayers() do
	if not playerChannels[existingPlayer] then
		playerChannels[existingPlayer] = DEFAULT_CHANNEL_NAME
	end
end

-- Normal server-safe unique instance ID generator (avoids Plugin-only GetDebugId API)
local getRuntimeId: (Instance) -> string
do
	local runtimeIdMap: {[Instance]: string} = setmetatable({}, {__mode = "k"}) :: any
	local runtimeIdCounter = 0
	getRuntimeId = function(instance: Instance): string
		local existing = runtimeIdMap[instance]
		if existing then
			return existing
		end
		local attrId = instance:GetAttribute("EntityId")
		if type(attrId) == "string" and attrId ~= "" then
			runtimeIdMap[instance] = attrId
			return attrId
		end
		runtimeIdCounter += 1
		local generated = "ent-" .. tostring(runtimeIdCounter)
		runtimeIdMap[instance] = generated
		instance:SetAttribute("EntityId", generated)
		return generated
	end
end

local mapAdmin = MapAdminService.new(MapRegistry)
-- Built-in maps load cleanly from ReplicatedStorage/Shared/Maps/ via MapRegistry (no startup DataStore lookup).
local mapCatalogState = "idle"
local mapLoadError = nil

local function roomServiceError()
	if roomManagerState == "loading" then
		return Localization.t("error.roomInitializing")
	end
	local detail = tostring(roomManagerError or Localization.t("error.memoryStoreUnavailable"))
	if detail == "" then
		detail = Localization.t("error.memoryStoreUnavailable")
	end
	return Localization.t("error.roomSystemUnavailable", {detail = detail})
end

local function sendRoomError(player: Player, actionType: string, message: any)
	local reason = tostring(message or "")
	if reason == "" then
		reason = Localization.t("error.unknownServer")
	else
		reason = Localization.localizeServerReason(reason)
	end
	RoomUpdate:FireClient(player, {
		type = "RoomError",
		action = actionType,
		error = reason,
	})
end

local function makeRoom(id: string, name: string)
	local slots = {}
	for i = 1, 8 do
		slots[i] = {type = "empty", name = "", faction = "Terra Federation", team = if i <= 4 then 1 else 2}
	end
	return {
		id = id,
		name = name,
		map = "LostTemple",
		mode = "2:2",
		hostUserId = nil,
		waitingRoom = nil,
		players = {},
		slots = slots,
		started = false,
	}
end
local room = makeRoom("room-1", "Starfall Room")
local rooms = {room}
local roomSequence = 1
local playerResources: {[number]: {minerals: number, gas: number, reservedSupply: number}} = {}
local matchStartTime = 0
local matchEnded = false
local surrenderedPlayers: {[number]: boolean} = {}
local departedTeams: {[number]: boolean} = {}
local combatAccumulator = 0
local matchId = "match-" .. tostring(game.JobId ~= "" and game.JobId or math.random(100000, 999999))
local snapshotSequence = 0
local commandWindows: {[number]: any} = {}
local commandSequences: {[number]: number} = {}
local disconnectedPlayers: {[number]: {deadline: number, team: number, graceToken: string}} = {}
local matchTerminalReason: string? = nil
local playerRecords: {[number]: {wins: number, losses: number}} = {}
local aiDecisionAccumulator = 0

local function diagnostic(level: string, player: Player?, event: string, context: any?)
	local correlation = Synchronization.correlation(room.id, matchId, player and player.UserId)
	local detail = typeof(context) == "string" and Synchronization.redact(context) or ""
	local line = string.format("[Starfall][%s][%s] %s %s", level, correlation, event, detail)
	if level == "ERROR" then
		warn(line)
	else
		print(line)
	end
end

local function playerNameList()
	if room.waitingRoom and typeof(room.waitingRoom.slots) == "table" then
		for i = 1, 8 do
			local waitingSlot = room.waitingRoom.slots[i]
			if waitingSlot and (waitingSlot.state == "human" or waitingSlot.state == "ai") then
				local slotType = if waitingSlot.state == "ai" then "ai" else "human"
				room.slots[i] = {
					type = slotType,
					name = waitingSlot.name or "",
					userId = waitingSlot.userId or (slotType == "ai" and -i or nil),
					faction = waitingSlot.race == "Terra Federation" and "Terra Federation" or "Terra Federation",
					team = waitingSlot.team or 1,
					color = waitingSlot.color or WaitingRoom.defaultColorForSlot(i),
					ready = waitingSlot.ready == true,
					connection = waitingSlot.connection or "Connected",
				}
			elseif waitingSlot and waitingSlot.state == "closed" then
				room.slots[i] = {
					type = "closed",
					name = "",
					faction = "Terra Federation",
					team = waitingSlot.team or (if i <= 4 then 1 else 2),
					color = waitingSlot.color or WaitingRoom.defaultColorForSlot(i),
					ready = false,
					connection = "Disconnected",
				}
			else
				room.slots[i] = {
					type = "empty",
					name = "",
					faction = "Terra Federation",
					team = (waitingSlot and waitingSlot.team) or (if i <= 4 then 1 else 2),
					color = (waitingSlot and waitingSlot.color) or WaitingRoom.defaultColorForSlot(i),
					ready = false,
					connection = "Disconnected",
				}
			end
		end
	else
	for _, player in Players:GetPlayers() do
		if not room.players[player.UserId] then
			room.players[player.UserId] = player
			for i = 1, 8 do
				if room.slots[i].type == "empty" then
					room.slots[i] = {type = "human", name = player.DisplayName, userId = player.UserId, faction = "Terra Federation", team = if i <= 4 then 1 else 2, color = WaitingRoom.defaultColorForSlot(i), ready = false, connection = "Connected"}
					break
				end
			end
		end
		playerResources[player.UserId] = playerResources[player.UserId] or {minerals = 500, gas = 150, reservedSupply = 0}
	end
	for i = 1, 8 do
		if room.slots[i].type == "human" then
			local player = Players:GetPlayerByUserId(room.slots[i].userId)
			if not player then room.slots[i] = {type = "empty", name = "", faction = "Terra Federation", team = if i <= 4 then 1 else 2, color = WaitingRoom.defaultColorForSlot(i), ready = false, connection = "Disconnected"} end
		end
	end
	end
	local result = {}
	for i, slot in room.slots do
		result[i] = table.clone(slot)
	end
	return result
end

local function releaseCurrentPlayers()
	for i, slot in room.slots do
		if slot.type == "human" then
			room.slots[i] = {type = "empty", name = "", faction = "Terra Federation", team = if i <= 4 then 1 else 2, ready = false, connection = "Disconnected"}
		end
	end
	room.players = {}
	room.waitingRoom = nil
end

local function publishRoom(query: string?, emptyOnly: boolean?)
	if roomManager and room.id and ServerRole.assertLobby(serverRole) then
		local current, snapshotError = roomManager:getSnapshot(room.id)
		if not snapshotError and current then
			room.map = current.map or room.map
			room.mode = current.waitingRoom and current.waitingRoom.mode or room.mode
			room.hostUserId = current.hostUserId
			room.waitingRoom = current.waitingRoom
		end
	end
	local slots = playerNameList()
	local roomList = {}
	local roomError = nil
	if roomManager and ServerRole.assertLobby(serverRole) then
		local entries, listError = roomManager:list(query or "", emptyOnly == true)
		if listError then
			warn(listError)
			roomError = Localization.t("error.roomListUnavailable", {detail = tostring(listError)})
		elseif typeof(entries) == "table" then
			roomList = entries
		end
	end
	if ServerRole.assertLobby(serverRole) and not roomManager then
		roomError = roomServiceError()
	end
	local recordsCopy: {[string]: {wins: number, losses: number}} = {}
	for uid, rec in playerRecords do
		recordsCopy[tostring(uid)] = {wins = rec.wins or 0, losses = rec.losses or 0}
	end
	RoomUpdate:FireAllClients({
		id = room.id,
		name = room.name,
		map = room.map,
		speed = room.speed or "Fastest",
		started = room.started,
		hostUserId = room.hostUserId,
		mode = room.mode,
		slots = slots,
		waitingRoom = room.waitingRoom,
		rooms = roomList,
		records = recordsCopy,
		error = roomError,
	})
end

if ServerRole.assertLobby(serverRole) then
	task.spawn(function()
		roomManager, roomManagerError = RoomManager.new("lobby")
		roomManagerState = if roomManager then "ready" else "unavailable"
		if not roomManager then
			warn("Starfall room system unavailable: " .. tostring(roomManagerError))
		elseif roomManager.studioLocalMode == true and RunService:IsStudio() then
			print("[Starfall] Studio Local Test Mode activated: " .. tostring(roomManager.studioLocalReason))
			fireChannelChat(DEFAULT_CHANNEL_NAME, {
				type = "System",
				text = Localization.t("bnet.studioLocalNotice"),
				color = "#38BDF8",
			}, false)
		end
		publishRoom()
	end)
end

local function getRoomMemberPlayers(targetRoomId: string): {Player}
	local members: {Player} = {}
	if type(targetRoomId) ~= "string" or targetRoomId == "" then
		return members
	end
	local seen: {[number]: boolean} = {}
	local waitingState = nil
	if roomManager then
		local snap, snapErr = roomManager:getSnapshot(targetRoomId)
		if not snapErr and typeof(snap) == "table" and typeof(snap.waitingRoom) == "table" then
			waitingState = snap.waitingRoom
		end
	end
	if not waitingState and room.id == targetRoomId and typeof(room.waitingRoom) == "table" then
		waitingState = room.waitingRoom
	end
	if typeof(waitingState) == "table" and typeof(waitingState.slots) == "table" then
		for _, slot in waitingState.slots do
			if typeof(slot) == "table" and slot.state == "human" and type(slot.userId) == "number" and not seen[slot.userId] then
				seen[slot.userId] = true
				local member = Players:GetPlayerByUserId(slot.userId)
				if member then
					table.insert(members, member)
				end
			end
		end
	end
	return members
end

local function fireRoomChat(targetRoomId: string, payload: {[string]: any})
	if type(targetRoomId) ~= "string" or targetRoomId == "" then
		return
	end
	payload.scope = "room"
	payload.channel = "room:" .. targetRoomId
	for _, member in getRoomMemberPlayers(targetRoomId) do
		ChannelChat:FireClient(member, payload)
	end
end

-- Battle.net Channel & Waiting Room Chat Server Relay (strictly isolated per channel via playerChannels/channelHistories vs room:<roomId>; live servers filter via TextService)
ChannelChat.OnServerEvent:Connect(function(player, payload)
	if typeof(payload) ~= "table" then
		return
	end
	if payload.type == "JoinChannel" then
		local nextChannel = sanitizeChannelName(payload.channel)
		local prevChannel = playerChannels[player]
		playerChannels[player] = nextChannel
		channelLastActive[nextChannel] = os.clock()
		local history = channelHistories[nextChannel] or {}
		local historyCopy = {}
		for _, entry in history do
			table.insert(historyCopy, table.clone(entry))
		end
		ChannelChat:FireClient(player, {
			type = "ChannelSync",
			scope = "channel",
			channel = nextChannel,
			history = historyCopy,
			members = getChannelRosterPayload(nextChannel),
		})
		broadcastChannelRoster(nextChannel)
		if prevChannel and prevChannel ~= nextChannel then
			broadcastChannelRoster(prevChannel)
		end
		return
	end
	if type(payload.text) ~= "string" then
		return
	end
	local rawText = payload.text:gsub("[%c]", " ")
	local trimmed = Localization.utf8Truncate((rawText:match("^%s*(.-)%s*$") or ""), 200)
	if trimmed == "" then
		return
	end
	local nowClock = os.clock()
	local window = chatWindows[player.UserId] or {}
	local retained = {}
	for _, ts in window do
		if nowClock - ts < 4 then
			table.insert(retained, ts)
		end
	end
	if #retained >= 5 then
		chatWindows[player.UserId] = retained
		return
	end
	table.insert(retained, nowClock)
	chatWindows[player.UserId] = retained

	local rawChannel = if type(payload.channel) == "string" then payload.channel:gsub("[%c]", "") else ""
	local isRoomChannel = string.sub(rawChannel, 1, 5) == "room:"
	local targetRoomId = if isRoomChannel then string.sub(rawChannel, 6) else ""
	if isRoomChannel then
		local inRoom = false
		for _, member in getRoomMemberPlayers(targetRoomId) do
			if member == player then
				inRoom = true
				break
			end
		end
		if not inRoom then
			return
		end
	end

	local filteredText = trimmed
	local okFilter, filterOrErr = pcall(function()
		local filterResult = TextService:FilterStringAsync(trimmed, player.UserId)
		return filterResult:GetNonChatStringForBroadcastAsync()
	end)
	if okFilter and type(filterOrErr) == "string" then
		filteredText = filterOrErr
	elseif not RunService:IsStudio() then
		warn("Starfall ChannelChat filter failed on live server: " .. tostring(filterOrErr))
		return
	end

	if isRoomChannel then
		fireRoomChat(targetRoomId, {
			type = "Message",
			userId = player.UserId,
			displayName = player.DisplayName,
			text = filteredText,
			timestamp = os.time(),
		})
	else
		local activeChannel = playerChannels[player] or DEFAULT_CHANNEL_NAME
		if not playerChannels[player] then
			playerChannels[player] = activeChannel
		end
		fireChannelChat(activeChannel, {
			type = "Message",
			userId = player.UserId,
			displayName = player.DisplayName,
			text = filteredText,
			timestamp = os.time(),
		}, true)
	end
end)

local function makePart(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Color = color
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local matchFolder: Folder? = nil
local entities: {[BasePart]: {owner: Player?, ai: boolean, faction: string, kind: string, health: number, maxHealth: number, supply: number, team: number}} = {}
local random = Random.new()
local activeTeams = {[1] = false, [2] = false}
local playerSupply
local playerSupplyCap
local isHostileEntities
local endMatch
local evaluateMatchOutcome
local recordMatchOutcome
local gatherTrips: {[BasePart]: any} = {}
local constructionJobs: {[string]: any} = {}
local productionJobs: {[string]: any} = {}
local completedGatherTokens: {[string]: boolean} = {}
local constructionSequence = 0
local productionSequence = 0
local barracksQueues: {[BasePart]: any} = {}
local buildingRallyPoints: {[BasePart]: {targetPos: Vector3, resourceId: string?}} = {}
local UNIT_UPDATE_INTERVAL = TerraUnits.UNIT_UPDATE_INTERVAL

local function publishStats(player: Player)
	local resources = playerResources[player.UserId]
	if resources then
		MatchUpdate:FireClient(player, {
			type = "Resources",
			mineral = resources.minerals,
			gas = resources.gas,
			supply = playerSupply(player),
			maxSupply = playerSupplyCap(player),
		})
	end
end

local function moveEntityPart(part: BasePart, nextPosition: Vector3, faceDirection: Vector3?)
	if faceDirection and faceDirection.Magnitude > 0.05 then
		local flat = Vector3.new(faceDirection.X, 0, faceDirection.Z)
		if flat.Magnitude > 0.05 then
			part.CFrame = CFrame.lookAt(nextPosition, nextPosition + flat.Unit)
			return
		end
	end
	part.CFrame = CFrame.new(nextPosition) * part.CFrame.Rotation
end

local function createEntity(owner: Player?, ai: boolean, factionName: string, kind: string, position: Vector3, isBuilding: boolean?, team: number?, slotColorKey: string?, explicitOwnerId: number?)
	local faction = Factions[factionName]
	if not faction then faction = Factions["Terra Federation"] end
	local unitSpec = TerraUnits.getByName(kind)
	if kind == "Worker" then unitSpec = TerraUnits.get("terra-worker") end
	local buildingId = if isBuilding
		then (kind == "Command Center" and "terra-command-center" or (kind == "Barracks" and "terra-barracks" or (kind == "Supply Depot" and "terra-supply-depot" or nil)))
		else nil
	local buildingSpec = buildingId and TerraEconomy.getBuilding(buildingId) or nil
	local spec = isBuilding and {
		health = buildingSpec and buildingSpec.Health or (kind == "Command Center" and 1500 or (kind == "Barracks" and 1000 or 500)),
	} or (unitSpec and {
		health = unitSpec.Health,
		supply = unitSpec.SupplyCost,
		speed = unitSpec.MoveSpeed,
		damage = unitSpec.Attack,
	} or (kind == "Worker" and faction.workers or faction.units[kind]))
	if not spec then spec = faction.workers end
	local size = if isBuilding
		then (buildingSpec and Vector3.new(buildingSpec.Size.X, buildingSpec.Size.Y, buildingSpec.Size.Z) or (kind == "Supply Depot" and Vector3.new(8, 4, 8) or Vector3.new(10, 5, 10)))
		else (unitSpec and unitSpec.UnitType == "Aircraft" and Vector3.new(5, 2.5, 5) or Vector3.new(3.2, 4.5, 3.2))
	local ownerId = if owner then owner.UserId else (tonumber(explicitOwnerId) or -1)
	local colorKey = if type(slotColorKey) == "string" and WaitingRoom.isValidColor(slotColorKey) then slotColorKey else nil
	local customColor = if colorKey then WaitingRoom.getColor3(colorKey) else nil
	local part = makePart(matchFolder, kind, size, position, customColor or faction.color)
	getRuntimeId(part)
	local canonicalType = if isBuilding
		then (kind == "Command Center" and "CommandCenter" or (kind == "Barracks" and "Barracks" or (kind == "Supply Depot" and "SupplyDepot" or kind)))
		else (unitSpec and unitSpec.UnitId == "terra-assault-infantry" and "Marine"
			or (unitSpec and unitSpec.UnitId == "terra-tank" and "SiegeTank"
			or (unitSpec and unitSpec.UnitId == "terra-fighter-aircraft" and "Valkyrie"
			or (unitSpec and unitSpec.UnitId == "terra-dropship" and "Dropship"
			or (unitSpec and unitSpec.UnitId == "terra-battlecruiser" and "Battlecruiser"
			or kind)))))
	part:SetAttribute("EntityKind", isBuilding and "Building" or "Unit")
	part:SetAttribute("Faction", factionName)
	part:SetAttribute("Kind", kind)
	part:SetAttribute("UnitId", unitSpec and unitSpec.UnitId or buildingId)
	if isBuilding then
		part:SetAttribute("BuildingId", buildingId or kind)
		part:SetAttribute("BuildingType", canonicalType)
	else
		part:SetAttribute("UnitType", canonicalType)
		part:SetAttribute("CarryingResource", "")
	end
	part:SetAttribute("Owner", ownerId)
	part:SetAttribute("OwnerUserId", ownerId)
	part:SetAttribute("AI", ai)
	part:SetAttribute("SlotColor", colorKey or "blue")
	part:SetAttribute("Health", spec.health)
	part:SetAttribute("MaxHealth", spec.health)
	part:SetAttribute("Building", isBuilding or false)
	part:SetAttribute("Supply", if isBuilding then 0 else (spec.supply or 1))
	part:SetAttribute("Team", team or 1)
	part:SetAttribute("CommandState", "stop")
	part:SetAttribute("Kills", 0)
	part:SetAttribute("StimActive", false)
	part:SetAttribute("SiegeMode", false)

	EntityVisuals.decorateEntity(part, kind, team, ai, faction.color, customColor)
	EntityVisuals.attachHealthBar(part, isBuilding == true, team, ai, faction.color, customColor)

	entities[part] = {
		owner = owner,
		ownerId = ownerId,
		ai = ai,
		faction = factionName,
		colorKey = colorKey,
		kind = kind,
		unitId = unitSpec and unitSpec.UnitId or nil,
		movementType = unitSpec and unitSpec.UnitType or "Ground",
		commandState = "stop",
		path = {},
		pathIndex = 1,
		target = nil,
		repathCooldown = 0,
		health = spec.health,
		maxHealth = spec.health,
		supply = if isBuilding then 0 else (spec.supply or 1),
		team = team or 1,
		damage = unitSpec and unitSpec.Attack or 0,
		baseAttack = unitSpec and unitSpec.Attack or 0,
		defense = unitSpec and unitSpec.Defense or (buildingSpec and buildingSpec.Defense or (isBuilding and 1 or 0)),
		attackRange = unitSpec and unitSpec.AttackRange or 0,
		baseAttackRange = unitSpec and unitSpec.AttackRange or 0,
		attackSpeed = unitSpec and unitSpec.AttackSpeed or 1,
		baseAttackSpeed = unitSpec and unitSpec.AttackSpeed or 1,
		splashRadius = 0,
		stimUntil = nil,
		siegeMode = false,
		weaponType = unitSpec and unitSpec.WeaponType or Combat.WEAPON_TYPES.Bullet,
		armorClass = unitSpec and unitSpec.ArmorClass or (isBuilding and Combat.ARMOR_CLASSES.Heavy or Combat.ARMOR_CLASSES.Light),
		attackCapability = unitSpec and unitSpec.AttackCapability or Combat.CAPABILITY.GroundOnly,
		lastAttackTime = nil,
	}
	return part
end

local function playerTeam(player: Player): (number, string, string?)
	for _, slot in room.slots do
		if slot.type == "human" and slot.userId == player.UserId then
			return slot.team, slot.faction, slot.color
		end
	end
	return 1, "Terra Federation", "blue"
end

playerSupply = function(player: Player): number
	local supply = 0
	for _, data in entities do
		if data.owner == player then supply += data.supply end
	end
	local resources = playerResources[player.UserId]
	if resources then supply += (tonumber(resources.reservedSupply) or 0) end
	return supply
end

playerSupplyCap = function(player: Player): number
	local cap = 0
	for part, data in entities do
		if part.Parent and data.owner == player and part:GetAttribute("Building") == true then
			if data.kind == "Command Center" then
				cap += 10
			elseif data.kind == "Supply Depot" then
				cap += 8
			end
		end
	end
	return math.clamp(cap, 10, GameRules.MAX_SUPPLY)
end

local function commandEntities(player: Player, requested: any)
	local allowed = {}
	if typeof(requested) == "table" then
		for _, instance in requested do
			local data = if typeof(instance) == "Instance" then entities[instance] else nil
			if data and data.owner == player then allowed[instance] = data end
		end
	else
		for part, data in entities do
			if data.owner == player then allowed[part] = data end
		end
	end
	return allowed
end

local function isOwnedWorker(player: Player, part: BasePart)
	local data = entities[part]
	return data and data.owner == player and data.kind == "Worker" and not data.ai
end

local function friendlyBaseNear(player: Player, team: number, position: Vector3)
	local nearest = nil
	local nearestDistance = math.huge
	for part, data in entities do
		if data.owner == player and data.team == team and TerraEconomy.isFriendlyBase(data.kind) then
			local distance = (part.Position - position).Magnitude
			if distance < nearestDistance then
				nearest = part
				nearestDistance = distance
			end
		end
	end
	return nearest
end

local function refundGatherReservation(node: BasePart)
	if not node or not node.Parent then return end
	local stock = tonumber(node:GetAttribute("Stock")) or 0
	node:SetAttribute("Stock", stock + TerraEconomy.GatherPayout)
end

local function cancelGather(worker: BasePart, refund: boolean?)
	local trip = gatherTrips[worker]
	if not trip then return end
	gatherTrips[worker] = nil
	if refund ~= false and trip.reserved and trip.node and trip.node.Parent then
		refundGatherReservation(trip.node)
	end
	worker:SetAttribute("Gathering", false)
	worker:SetAttribute("CarryingResource", "")
	EntityVisuals.setCarryVisual(worker, nil)
end

local Gameplay: {[string]: any} = {}

Gameplay.normalizeUnitId = function(raw: any): string
	local val = tostring(raw or "terra-worker")
	local map = {
		Worker = "terra-worker",
		SCV = "terra-worker",
		Marine = "terra-assault-infantry",
		["Assault Infantry"] = "terra-assault-infantry",
		SiegeTank = "terra-tank",
		Tank = "terra-tank",
		["Siege Tank"] = "terra-tank",
		Dropship = "terra-dropship",
		Valkyrie = "terra-fighter-aircraft",
		["Fighter Aircraft"] = "terra-fighter-aircraft",
		Battlecruiser = "terra-battlecruiser",
		["Heavy Infantry"] = "terra-heavy-infantry",
		["Recon Vehicle"] = "terra-recon-vehicle",
	}
	return map[val] or val
end

Gameplay.normalizeBuildingId = function(raw: any): string
	local val = tostring(raw or "terra-command-center")
	local map = {
		CommandCenter = "terra-command-center",
		["Command Center"] = "terra-command-center",
		SupplyDepot = "terra-supply-depot",
		["Supply Depot"] = "terra-supply-depot",
		Barracks = "terra-barracks",
	}
	return map[val] or val
end

Gameplay.resolveOwnedEntities = function(player: Player, action: any): {[BasePart]: any}
	local allowed = {}
	if typeof(action.entities) == "table" and #action.entities > 0 then
		for _, instance in action.entities do
			local data = if typeof(instance) == "Instance" then entities[instance] else nil
			if data and data.owner == player and instance.Parent then
				allowed[instance] = data
			end
		end
	end
	local idSet: {[string]: boolean} = {}
	local hasIds = false
	if typeof(action.unitIds) == "table" then
		for _, id in action.unitIds do
			if type(id) == "string" and id ~= "" then
				idSet[id] = true
				hasIds = true
			end
		end
	end
	if type(action.workerId) == "string" and action.workerId ~= "" then
		idSet[action.workerId] = true
		hasIds = true
	end
	if type(action.buildingId) == "string" and action.buildingId ~= "" then
		idSet[action.buildingId] = true
		hasIds = true
	end
	if hasIds then
		for part, data in entities do
			if part.Parent and data.owner == player and not allowed[part] then
				if idSet[getRuntimeId(part)] or idSet[part.Name] then
					allowed[part] = data
				end
			end
		end
	end
	return allowed
end

Gameplay.cancelWorkerConstruction = function(worker: BasePart)
	for constructionId, job in constructionJobs do
		if job.worker == worker then
			if job.site and job.site.Parent then
				job.site:Destroy()
				entities[job.site] = nil
			end
			local jobOwnerId = job.ownerId or (job.player and job.player.UserId)
			local resources = jobOwnerId and playerResources[jobOwnerId] or nil
			if resources then
				resources.minerals += job.cost
				if job.player then publishStats(job.player) end
			end
			if job.player then
				MatchUpdate:FireClient(job.player, {type = "ConstructionCancelled", building = job.buildingId})
			end
			constructionJobs[constructionId] = nil
		end
	end
end

Gameplay.findClearSpawnPosition = function(mapId: string, origin: Vector3, isAircraft: boolean): Vector3
	local bounds = MapRegistry:getBounds(mapId)
	local halfX = bounds.Width * 0.5 - 8
	local halfZ = bounds.Length * 0.5 - 8
	local preferredOffsets = {
		Vector3.new(0, 0, 10),
		Vector3.new(10, 0, 0),
		Vector3.new(-10, 0, 0),
		Vector3.new(0, 0, -10),
		Vector3.new(8, 0, 8),
		Vector3.new(-8, 0, 8),
		Vector3.new(8, 0, -8),
		Vector3.new(-8, 0, -8),
		Vector3.new(0, 0, 14),
		Vector3.new(14, 0, 0),
		Vector3.new(-14, 0, 0),
		Vector3.new(0, 0, -14),
	}
	for _, off in preferredOffsets do
		local sx = math.clamp(origin.X + off.X, -halfX, halfX)
		local sz = math.clamp(origin.Z + off.Z, -halfZ, halfZ)
		if isAircraft or not MapRegistry:isBlocked(mapId, sx, sz) then
			local gy = MapRegistry:getElevation(mapId, sx, sz)
			return Vector3.new(sx, if isAircraft then math.max(6, gy + 6) else gy + 4, sz)
		end
	end
	local gy = MapRegistry:getElevation(mapId, origin.X, origin.Z)
	return Vector3.new(origin.X, if isAircraft then math.max(6, gy + 6) else gy + 4, origin.Z)
end

Gameplay.updateHealthBar = function(part: BasePart, data: any)
	part:SetAttribute("Health", data.health)
	local healthFill = part:FindFirstChild("Fill", true)
	if healthFill and healthFill:IsA("Frame") then
		local ratio = math.clamp(data.health / math.max(1, data.maxHealth), 0, 1)
		healthFill.Size = UDim2.fromScale(ratio, 1)
		if ratio <= 0.3 then
			healthFill.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
		elseif ratio <= 0.65 then
			healthFill.BackgroundColor3 = Color3.fromRGB(245, 158, 11)
		else
			healthFill.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
		end
	end
end

Gameplay.findResourceNodesNear = function(origin: Vector3, resourceKind: string, maxDist: number?): {BasePart}
	local list: {{node: BasePart, dist: number}} = {}
	if not matchFolder then return {} end
	local payout = if resourceKind == "Gas" then TerraEconomy.GasPayout else TerraEconomy.GatherPayout
	local limit = maxDist or math.huge
	for _, child in matchFolder:GetChildren() do
		if child:IsA("BasePart") and child:GetAttribute("Resource") == resourceKind then
			local stock = tonumber(child:GetAttribute("Stock")) or 0
			if stock >= payout then
				local dist = (child.Position - origin).Magnitude
				if dist <= limit then
					table.insert(list, {node = child, dist = dist})
				end
			end
		end
	end
	table.sort(list, function(a, b) return a.dist < b.dist end)
	local result: {BasePart} = {}
	for _, entry in list do
		table.insert(result, entry.node)
	end
	return result
end

Gameplay.findResourceNodeById = function(nodeId: string?): BasePart?
	if not matchFolder or type(nodeId) ~= "string" or nodeId == "" then return nil end
	for _, child in matchFolder:GetChildren() do
		if child:IsA("BasePart") then
			local nid = tostring(child:GetAttribute("NodeId") or "")
			local rid = tostring(child:GetAttribute("ResourceId") or "")
			local eid = tostring(child:GetAttribute("EntityId") or "")
			if nid == nodeId or rid == nodeId or eid == nodeId then
				return child
			end
		end
	end
	return nil
end

Gameplay.findOwnerBaseNear = function(ownerId: number, team: number, position: Vector3): BasePart?
	local nearest: BasePart? = nil
	local nearestDist = math.huge
	for part, data in entities do
		if part.Parent and data.ownerId == ownerId and data.team == team and TerraEconomy.isFriendlyBase(data.kind) then
			local dist = (part.Position - position).Magnitude
			if dist < nearestDist then
				nearest = part
				nearestDist = dist
			end
		end
	end
	return nearest
end

Gameplay.startWorkerGather = function(owner: Player?, ownerId: number, team: number, worker: BasePart, resourceNode: BasePart, base: BasePart): boolean
	if not worker or not worker.Parent or not resourceNode or not resourceNode.Parent or not base or not base.Parent then
		return false
	end
	if not room.started or matchEnded then
		return false
	end
	local resourceKind = tostring(resourceNode:GetAttribute("Resource") or "Minerals")
	local payout = if resourceKind == "Gas" then TerraEconomy.GasPayout else TerraEconomy.GatherPayout
	local stock = tonumber(resourceNode:GetAttribute("Stock")) or 0
	if stock < payout then
		return false
	end
	Gameplay.cancelWorkerConstruction(worker)
	if gatherTrips[worker] then
		cancelGather(worker, true)
	end
	local wData = entities[worker]
	if wData then
		wData.commandState = "gathering"
		wData.target = nil
		local path = UnitPathSystem.findPath(MapRegistry, room.map, worker.Position, resourceNode.Position, "Ground")
		wData.path = path
		wData.pathIndex = 1
		wData.repathCooldown = 0
	end
	local tripToken = tostring(ownerId) .. "-" .. getRuntimeId(resourceNode) .. "-" .. tostring(os.clock()) .. "-" .. tostring(random:NextInteger(1, 1000000))
	gatherTrips[worker] = {
		player = owner,
		ownerId = ownerId,
		team = team,
		base = base,
		node = resourceNode,
		resourceKind = resourceKind,
		payout = payout,
		token = tripToken,
		phase = "to_node",
		mineElapsed = 0,
		mineDuration = if owner then 2.0 else 2.2,
		reserved = false,
	}
	worker:SetAttribute("Gathering", true)
	worker:SetAttribute("CarryingResource", "")
	EntityVisuals.setCarryVisual(worker, nil)
	worker:SetAttribute("CommandState", "gathering")
	return true
end

Gameplay.triggerAbility = function(ownerId: number, ownerPlayer: Player?, abilityName: string, targetParts: {BasePart}): (number, string?)
	local nowClock = os.clock()
	local triggered = 0
	local lastReason: string? = nil
	local abilityFx = {}

	if abilityName == "Stimpack" then
		for _, part in targetParts do
			local data = entities[part]
			if part.Parent and data and data.ownerId == ownerId and data.unitId == "terra-assault-infantry" then
				local unitSpec = TerraUnits.get(data.unitId)
				local minHp = unitSpec and unitSpec.StimMinHp or 16
				local hpCost = unitSpec and unitSpec.StimHpCost or 10
				local duration = unitSpec and unitSpec.StimDuration or 10
				if data.health >= minHp then
					data.health = math.max(1, data.health - hpCost)
					data.stimUntil = nowClock + duration
					part:SetAttribute("StimActive", true)
					part:SetAttribute("StimUntil", data.stimUntil)
					Gameplay.updateHealthBar(part, data)
					triggered += 1
					table.insert(abilityFx, {
						type = "CombatEffect",
						effect = "Stimpack",
						position = part.Position,
					})
				else
					lastReason = "Insufficient health for Stimpack"
				end
			end
		end
	elseif abilityName == "ToggleSiege" then
		for _, part in targetParts do
			local data = entities[part]
			if part.Parent and data and data.ownerId == ownerId and data.unitId == "terra-tank" then
				local unitSpec = TerraUnits.get(data.unitId)
				if unitSpec and unitSpec.SiegeModeEnabled then
					local nextSiege = not (data.siegeMode == true)
					data.siegeMode = nextSiege
					part:SetAttribute("SiegeMode", nextSiege)
					EntityVisuals.setSiegeVisual(part, nextSiege)
					if nextSiege then
						data.damage = unitSpec.SiegeAttack or 70
						data.attackRange = unitSpec.SiegeAttackRange or 38
						data.attackSpeed = unitSpec.SiegeAttackSpeed or 2.4
						data.splashRadius = unitSpec.SiegeSplashRadius or 8
						data.path = {}
						data.pathIndex = 1
						data.patrolPoint = nil
						data.commandState = "siege"
						part:SetAttribute("CommandState", "siege")
					else
						data.damage = unitSpec.Attack or 30
						data.attackRange = unitSpec.AttackRange or 22
						data.attackSpeed = unitSpec.AttackSpeed or 1.5
						data.splashRadius = 0
						data.commandState = "stop"
						part:SetAttribute("CommandState", "stop")
					end
					triggered += 1
					table.insert(abilityFx, {
						type = "CombatEffect",
						effect = "SiegeToggle",
						sieged = nextSiege,
						position = part.Position,
					})
				end
			end
		end
	else
		return 0, "Unknown ability"
	end

	if #abilityFx > 0 then
		MatchUpdate:FireAllClients({type = "CombatEffects", effects = abilityFx})
	end
	if ownerPlayer and triggered > 0 then
		MatchUpdate:FireClient(ownerPlayer, {type = "AbilityUsed", ability = abilityName, count = triggered})
	end
	return triggered, lastReason
end

local function canPlaceBuilding(mapId: string, position: Vector3, size: Vector3, ignorePart: BasePart?)
	if not MapRegistry:isInsideBounds(mapId, position.X, position.Z) then return false, "Outside map bounds" end
	local halfX = size.X * 0.5
	local halfZ = size.Z * 0.5
	for x = -halfX, halfX, halfX do
		for z = -halfZ, halfZ, halfZ do
			if MapRegistry:isBlocked(mapId, position.X + x, position.Z + z) then
				return false, "Blocked terrain or obstacle"
			end
		end
	end
	if MapRegistry:isResourcePosition(mapId, position.X, position.Z) then
		return false, "Overlapping resource node"
	end
	for part, data in entities do
		if part ~= ignorePart and part.Parent and (data.owner or data.ai) then
			local isBld = part:GetAttribute("Building") == true
			local otherHalfX = if isBld then (part.Size.X * 0.5 + 1.0) else 1.6
			local otherHalfZ = if isBld then (part.Size.Z * 0.5 + 1.0) else 1.6
			if math.abs(part.Position.X - position.X) < (halfX + otherHalfX)
				and math.abs(part.Position.Z - position.Z) < (halfZ + otherHalfZ)
			then
				return false, "Overlapping existing building or unit"
			end
		end
	end
	return true, nil
end

local function buildWorld(mapId: string)
	MapRenderer.clear(matchFolder)
	matchFolder = nil
	table.clear(entities)
	table.clear(gatherTrips)
	table.clear(constructionJobs)
	table.clear(productionJobs)
	table.clear(barracksQueues)
	table.clear(buildingRallyPoints)
	aiDecisionAccumulator = 0
	matchId = "match-" .. tostring(HttpService:GenerateGUID(false):gsub("-", ""):sub(1, 16))
	matchTerminalReason = nil
	matchFolder = Instance.new("Folder")
	matchFolder.Name = "StarfallMatch"
	matchFolder.Parent = workspace

	local mapModule = MapRegistry:requireValid(mapId)
	MapRenderer.renderWorld(matchFolder, mapModule)

	activeTeams[1] = false
	activeTeams[2] = false
	local autoGatherPending: {{owner: Player?, ownerId: number, team: number, base: BasePart, workers: {BasePart}}} = {}
	local activeOrder = 0
	for i, slot in room.slots do
		if slot.type == "human" or slot.type == "ai" then
			activeOrder += 1
			activeTeams[slot.team] = true
			local teamCount = 0
			for previousIndex = 1, i do
				local previous = room.slots[previousIndex]
				if previous and (previous.type == "human" or previous.type == "ai") and previous.team == slot.team then
					teamCount += 1
				end
			end
			local startLocation = nil
			if not MatchOutcomes.isFFA(room.mode) then
				for _, location in mapModule.StartLocations do
					if location.Team == slot.team and location.Slot == teamCount then
						startLocation = location
						break
					end
				end
			end
			if not startLocation and mapModule.StartLocations then
				startLocation = mapModule.StartLocations[activeOrder]
			end
			local position = startLocation and startLocation.Position or table.freeze({X = slot.team == 1 and -70 or 70, Y = 4, Z = slot.team == 1 and -70 or 70})
			local x = position.X
			local z = position.Z
			local baseGroundY = MapRegistry:getElevation(mapId, x + 7, z)
			local workerGroundY = MapRegistry:getElevation(mapId, x - 2, z)
			local isAiSlot = slot.type == "ai"
			local owner = if not isAiSlot then Players:GetPlayerByUserId(slot.userId) else nil
			local ownerId = if owner then owner.UserId else (tonumber(slot.userId) or -i)
			local slotColor = slot.color or WaitingRoom.defaultColorForSlot(i)
			playerResources[ownerId] = {minerals = 500, gas = 150, reservedSupply = 0}
			local basePart = createEntity(owner, isAiSlot, slot.faction, "Command Center", Vector3.new(x + 7, baseGroundY + 3, z), true, slot.team, slotColor, ownerId)
			local spawnedWorkers: {BasePart} = {}
			for _, wz in {-6, -2, 2, 6} do
				local wPart = createEntity(owner, isAiSlot, slot.faction, "Worker", Vector3.new(x - 2, workerGroundY + 4, z + wz), false, slot.team, slotColor, ownerId)
				table.insert(spawnedWorkers, wPart)
			end
			table.insert(autoGatherPending, {
				owner = owner,
				ownerId = ownerId,
				team = slot.team,
				base = basePart,
				workers = spawnedWorkers,
			})
		end
	end

	MatchUpdate:FireAllClients({
		type = "Started",
		map = mapId,
		mode = room.mode,
		mapData = MapRenderer.toRuntimeMetadata(mapModule),
		minimap = mapModule.MinimapData,
	})
	room.started = true
	matchEnded = false
	matchStartTime = os.clock()
	table.clear(surrenderedPlayers)
	table.clear(departedTeams)
	publishRoom()
	for _, player in Players:GetPlayers() do publishStats(player) end

	-- Classic StarCraft Remastered QoL: starting Workers automatically begin harvesting nearest main-base mineral nodes on Match Start
	for _, entry in autoGatherPending do
		local nearbyMinerals = Gameplay.findResourceNodesNear(entry.base.Position, "Minerals", 55)
		if #nearbyMinerals > 0 then
			for idx, wPart in entry.workers do
				local node = nearbyMinerals[((idx - 1) % #nearbyMinerals) + 1]
				Gameplay.startWorkerGather(entry.owner, entry.ownerId, entry.team, wPart, node, entry.base)
			end
		end
	end
end

local function clampMapPosition(mapId: string, position: Vector3)
	local mapModule = MapRegistry:requireValid(mapId)
	local bounds = mapModule.MapSize
	local clamped = Vector3.new(
		math.clamp(position.X, -bounds.Width * 0.5 + 18, bounds.Width * 0.5 - 18),
		position.Y,
		math.clamp(position.Z, -bounds.Length * 0.5 + 18, bounds.Length * 0.5 - 18)
	)
	if MapRegistry:isBlocked(mapId, clamped.X, clamped.Z) then
		for radius = 2, 30, 2 do
			for angle = 0, 315, 45 do
				local radians = math.rad(angle)
				local candidate = Vector3.new(
					math.clamp(clamped.X + math.cos(radians) * radius, -bounds.Width * 0.5 + 18, bounds.Width * 0.5 - 18),
					position.Y,
					math.clamp(clamped.Z + math.sin(radians) * radius, -bounds.Length * 0.5 + 18, bounds.Length * 0.5 - 18)
				)
				if not MapRegistry:isBlocked(mapId, candidate.X, candidate.Z) then
					return candidate
				end
			end
		end
	end
	return clamped
end

RoomAction.OnServerEvent:Connect(function(player, action)
	if not ServerRole.assertLobby(serverRole) then
		sendRoomError(player, "ServerRole", Localization.t("error.lobbyOnly"))
		return
	end
	if typeof(action) ~= "table" or typeof(action.type) ~= "string" then return end
	if room.started then
		if action.type == "Leave" and RunService:IsStudio() and studioLocalBattleActive then
			room.started = false
			studioLocalBattleActive = false
			matchEnded = true
			table.clear(gatherTrips)
			table.clear(constructionJobs)
			table.clear(productionJobs)
			table.clear(barracksQueues)
			table.clear(lastPlayerSnapshots)
			table.clear(commandSequences)
			if roomManager then roomManager:leave(player) end
			releaseCurrentPlayers()
			MapRenderer.clear(matchFolder)
			matchFolder = nil
			table.clear(entities)
			publishRoom()
		end
		return
	end
	if action.type == "Create" then
		if not roomManager then
			sendRoomError(player, "Create", roomServiceError())
			return
		end
		local result = roomManager:create(player, action)
		if not result.ok then
			sendRoomError(player, "Create", result.error or Localization.t("error.unknownServer"))
			return
		end
		releaseCurrentPlayers()
		roomSequence += 1
		room = makeRoom(result.room.id, result.room.name)
		room.map = result.room.map
		room.speed = result.room.speed or "Fastest"
		room.mode = result.room.waitingRoom and result.room.waitingRoom.mode or "4:4"
		room.hostUserId = result.room.hostUserId
		room.waitingRoom = result.room.waitingRoom
		table.insert(rooms, room)
	elseif action.type == "Join" then
		if not roomManager then
			sendRoomError(player, "Join", roomServiceError())
			return
		end
		local partyIds = typeof(action.partyIds) == "table" and action.partyIds or {}
		local result = roomManager:join(player, action.id, action.password, partyIds)
		if not result.ok then
			sendRoomError(player, "Join", result.error or Localization.t("error.unknownServer"))
			return
		end
		releaseCurrentPlayers()
		room = makeRoom(result.room.id, result.room.name)
		room.map = result.room.map
		room.speed = result.room.speed or "Fastest"
		room.mode = result.room.waitingRoom and result.room.waitingRoom.mode or "4:4"
		room.hostUserId = result.room.hostUserId
		room.waitingRoom = result.room.waitingRoom
	elseif action.type == "Leave" then
		if roomManager then roomManager:leave(player) end
		releaseCurrentPlayers()
		if RunService:IsStudio() and not room.started and matchFolder then
			MapRenderer.clear(matchFolder)
			matchFolder = nil
			table.clear(entities)
		end
	elseif action.type == "UpdateSettings" then
		if not roomManager then
			sendRoomError(player, "UpdateSettings", roomServiceError())
			return
		end
		local result = roomManager:updateHostSettings(player, action.id, action)
		if not result.ok then
			sendRoomError(player, "UpdateSettings", result.error or Localization.t("error.unknownServer"))
			return
		end
	elseif action.type == "Start" then
		if not roomManager then
			sendRoomError(player, "Start", roomServiceError())
			return
		end
		local result = roomManager:start(player, action.id or room.id)
		if not result.ok then
			sendRoomError(player, "Start", result.error or Localization.t("error.startPreconditionsFailed"))
			return
		end
		RoomUpdate:FireAllClients({type = "MatchStarting", roomId = result.room.id, waitingRoom = result.room.waitingRoom})
		if RunService:IsStudio() and ServerRole.assertLobby(serverRole) then
			room.map = result.room.map or room.map
			room.mode = result.room.waitingRoom and result.room.waitingRoom.mode or room.mode
			room.hostUserId = result.room.hostUserId
			room.waitingRoom = result.room.waitingRoom
			playerNameList()
			for _, connectedPlayer in Players:GetPlayers() do
				playerResources[connectedPlayer.UserId] = {minerals = 500, gas = 150, reservedSupply = 0}
			end
			studioLocalBattleActive = true
			buildWorld(room.map)
			return
		end
	elseif action.type == "SetSlotState" then
		if not roomManager then
			sendRoomError(player, "SetSlotState", roomServiceError())
			return
		end
		local targetRoomId = tostring(action.id or room.id or "")
		local result = roomManager:setSlotState(player, targetRoomId, action.slotIndex, action.state)
		if not result.ok then sendRoomError(player, "SetSlotState", result.error or Localization.t("error.unknownServer")); return end
		local stateLabel = if action.state == "ai" then Localization.t("waiting.slotComputer")
			elseif action.state == "closed" then Localization.t("waiting.slotClosed")
			else Localization.t("waiting.slotOpen")
		fireRoomChat(targetRoomId, {
			type = "System",
			text = Localization.t("waiting.slotChangedNotice", {slot = tostring(action.slotIndex), state = stateLabel}),
			color = "#A5B8D9",
		})
	elseif action.type == "SetSlotRace" then
		if not roomManager then
			sendRoomError(player, "SetSlotRace", roomServiceError())
			return
		end
		local result = roomManager:setSlotRace(player, action.id or room.id, action.slotIndex, action.race)
		if not result.ok then sendRoomError(player, "SetSlotRace", result.error or Localization.t("error.unknownServer")); return end
	elseif action.type == "SetSlotColor" then
		if not roomManager then
			sendRoomError(player, "SetSlotColor", roomServiceError())
			return
		end
		local result = roomManager:setSlotColor(player, action.id or room.id, action.slotIndex, action.color)
		if not result.ok then sendRoomError(player, "SetSlotColor", result.error or Localization.t("error.unknownServer")); return end
	elseif action.type == "SetTeam" then
		if not roomManager then
			sendRoomError(player, "SetTeam", roomServiceError())
			return
		end
		local result = roomManager:setTeam(player, action.id or room.id, action.team)
		if not result.ok then sendRoomError(player, "SetTeam", result.error or Localization.t("error.unknownServer")); return end
	elseif action.type == "SetRace" then
		if not roomManager then
			sendRoomError(player, "SetRace", roomServiceError())
			return
		end
		local result = roomManager:setRace(player, action.id or room.id, action.race)
		if not result.ok then sendRoomError(player, "SetRace", result.error or Localization.t("error.unknownServer")); return end
	elseif action.type == "SetReady" then
		if not roomManager then
			sendRoomError(player, "SetReady", roomServiceError())
			return
		end
		local result = roomManager:setReady(player, action.id or room.id, action.ready)
		if not result.ok then sendRoomError(player, "SetReady", result.error or Localization.t("error.unknownServer")); return end
	elseif action.type == "Kick" then
		if not roomManager then
			sendRoomError(player, "Kick", roomServiceError())
			return
		end
		local result = roomManager:kick(player, action.id or room.id, action.targetUserId)
		if not result.ok then sendRoomError(player, "Kick", result.error or Localization.t("error.unknownServer")); return end
	elseif action.type == "ChangeMap" then
		if not roomManager then
			sendRoomError(player, "ChangeMap", roomServiceError())
			return
		end
		local result = roomManager:setHostMap(player, action.id or room.id, action.map)
		if not result.ok then sendRoomError(player, "ChangeMap", result.error or Localization.t("error.unknownServer")); return end
	elseif action.type == "ChangeMode" then
		if not roomManager then
			sendRoomError(player, "ChangeMode", roomServiceError())
			return
		end
		local result = roomManager:setHostMode(player, action.id or room.id, action.mode)
		if not result.ok then sendRoomError(player, "ChangeMode", result.error or Localization.t("error.unknownServer")); return end
	end
	publishRoom()
end)

LobbyRefresh.OnServerEvent:Connect(function(player, action)
	if not ServerRole.assertLobby(serverRole) then
		sendRoomError(player, "Refresh", Localization.t("error.lobbyOnly"))
		return
	end
	local query = typeof(action) == "table" and action.query or ""
	local emptyOnly = typeof(action) == "table" and action.emptyOnly == true
	publishRoom(query, emptyOnly)
	MapAdminUpdate:FireClient(player, {
		type = "PublicMaps",
		isAdministrator = mapAdmin:isAdministrator(player),
		maps = mapAdmin:getPublicMaps(),
		defaultMapId = mapAdmin.defaultMapId,
	})
end)

MapAdminAction.OnServerEvent:Connect(function(player, action)
	if typeof(action) ~= "table" or type(action.type) ~= "string" then
		MapAdminUpdate:FireClient(player, {type = "Rejected", error = "Invalid admin action"})
		return
	end
	if not mapAdmin:isAdministrator(player) then
		MapAdminUpdate:FireClient(player, {type = "Rejected", error = "Administrator authorization required"})
		return
	end
	if not ServerRole.assertLobby(serverRole) then
		MapAdminUpdate:FireClient(player, {type = "Rejected", error = "Map administration is restricted to lobby servers"})
		return
	end
	if mapCatalogState == "idle" then
		mapCatalogState = "loading"
		local mapsLoaded, loadError = mapAdmin:_load()
		mapCatalogState = if mapsLoaded then "ready" else "unavailable"
		mapLoadError = loadError
	end
	if mapCatalogState ~= "ready" then
		local message = if mapCatalogState == "loading"
			then "Custom map catalog is still loading"
			else "Custom map catalog unavailable: " .. tostring(mapLoadError or "DataStoreService unavailable")
		MapAdminUpdate:FireClient(player, {
			type = if mapCatalogState == "loading" then "Loading" else "Unavailable",
			error = message,
		})
		return
	end
	local result
	if action.type == "Register" then
		result = mapAdmin:register(player, action.map)
	elseif action.type == "Status" then
		result = {
			ok = true,
			isAdministrator = true,
			maps = mapAdmin:getPublicMaps(),
			defaultMapId = mapAdmin.defaultMapId,
		}
	elseif action.type == "Rename" then
		result = mapAdmin:rename(player, action.mapId, action.name)
	elseif action.type == "Description" then
		result = mapAdmin:setDescription(player, action.mapId, action.description)
	elseif action.type == "Publish" then
		result = mapAdmin:setPublished(player, action.mapId, true)
	elseif action.type == "Unpublish" then
		result = mapAdmin:setPublished(player, action.mapId, false)
	elseif action.type == "Delete" then
		result = mapAdmin:delete(player, action.mapId)
	elseif action.type == "Clone" then
		result = mapAdmin:clone(player, action.mapId)
	elseif action.type == "Preview" or action.type == "Test" then
		result = mapAdmin:testPreview(player, action.mapId)
	elseif action.type == "SetDefault" then
		result = mapAdmin:setDefault(player, action.mapId)
	else
		result = {ok = false, error = "Unknown admin action"}
	end
	if not result or result.ok ~= true then
		MapAdminUpdate:FireClient(player, {type = "Rejected", error = result and result.error or "Map administration failed"})
		return
	end
	MapAdminUpdate:FireClient(player, {
		type = "Success",
		action = action.type,
		map = result.map,
		defaultMapId = mapAdmin.defaultMapId,
		maps = mapAdmin:getPublicMaps(),
	})
end)

MatchAction.OnServerEvent:Connect(function(player, action)
	if serverRole ~= "battle" and not (RunService:IsStudio() and (studioLocalBattleActive or room.started)) then
		MatchUpdate:FireClient(player, {type = "Rejected", reason = "Match actions require a reserved battle server"})
		return
	end
	local normalized = CommandSystem.normalizeAction(action)
	if not room.started or not normalized or not CommandSystem.isValidAction(normalized) then
		MatchUpdate:FireClient(player, {type = "Rejected", reason = "Invalid shared command"})
		diagnostic("WARN", player, "command_rejected", "invalid or match not active")
		return
	end
	action = normalized
	if typeof(action.sequence) ~= "number" or action.sequence < 1 then
		MatchUpdate:FireClient(player, {type = "Rejected", reason = "Missing or invalid command sequence"})
		diagnostic("WARN", player, "command_sequence_missing", "sequence required")
		return
	end
	local now = os.clock()
	local allowed, retained = Synchronization.rateAllowed(commandWindows[player.UserId], now)
	commandWindows[player.UserId] = retained
	if not allowed then
		MatchUpdate:FireClient(player, {type = "Rejected", reason = "Command rate limit exceeded"})
		diagnostic("WARN", player, "command_rate_limited", "12 commands per second")
		return
	end
	if typeof(action.sequence) == "number" then
		if not Synchronization.acceptSequence(commandSequences[player.UserId], action.sequence) then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = "Duplicate or stale command sequence"})
			diagnostic("WARN", player, "command_sequence_rejected", "duplicate or stale")
			return
		end
		commandSequences[player.UserId] = action.sequence
	end
	if action.type == "Move" then
		if typeof(action.position) ~= "Vector3" then return end
		local destination = clampMapPosition(room.map, action.position)
		local allowed = Gameplay.resolveOwnedEntities(player, action)
		local count = 0
		for _ in allowed do count += 1 end
		local index = 0
		for part, data in allowed do
			if part:GetAttribute("Building") == false and not data.siegeMode then
				cancelGather(part, true)
				Gameplay.cancelWorkerConstruction(part)
				index += 1
				local movementType = data.movementType or "Ground"
				local offset = UnitPathSystem.formationOffsets(count, index)
				local targetPosition = destination + offset
				if UnitPathSystem.isBlockedDestination(MapRegistry, room.map, targetPosition, movementType) then
					local nearest = UnitPathSystem.findNearestWalkable(MapRegistry, room.map, targetPosition, movementType)
					targetPosition = nearest or destination
				end
				local path, found = UnitPathSystem.findPath(MapRegistry, room.map, part.Position, targetPosition, movementType)
				data.commandState = "move"
				data.target = nil
				data.path = path
				data.pathIndex = 1
				data.repathCooldown = 0
				part:SetAttribute("CommandState", found and "move" or "blocked")
				part:SetAttribute("Patrol", false)
			end
		end
		publishStats(player)
	elseif action.type == "Attack" or action.type == "AttackMove" then
		local target = action.target
		if typeof(target) ~= "Vector3" then return end
		target = clampMapPosition(room.map, target)
		for part, data in Gameplay.resolveOwnedEntities(player, action) do
			if part:GetAttribute("Building") == false then
				cancelGather(part, true)
				Gameplay.cancelWorkerConstruction(part)
				local directTarget: BasePart? = nil
				local nearestTarget = nil
				local nearestDistance = math.huge
				if typeof(action.targetInstance) == "Instance" then
					local targetData = entities[action.targetInstance]
					if targetData and isHostileEntities(data, targetData) and action.targetInstance.Parent then
						directTarget = action.targetInstance
						nearestTarget = action.targetInstance
						nearestDistance = (action.targetInstance.Position - part.Position).Magnitude
					end
				end
				if not nearestTarget then
					for enemy, enemyData in entities do
						if isHostileEntities(data, enemyData) and enemy.Parent then
							local distance = (enemy.Position - target).Magnitude
							if distance < nearestDistance then
								nearestTarget = enemy
								nearestDistance = distance
							end
						end
					end
				end
				local attackRange = data.attackRange or 14
				if data.siegeMode then
					-- Sieged Siege Tanks stay stationary and focus-fire targets within siege range
					local extraRange = if nearestTarget and nearestTarget:GetAttribute("Building") == true then math.max(nearestTarget.Size.X, nearestTarget.Size.Z) * 0.48 else 0
					if nearestTarget and nearestDistance <= attackRange + extraRange then
						data.target = nearestTarget
					end
					data.path = {}
					data.pathIndex = 1
					part:SetAttribute("CommandState", "siege")
				else
					data.commandState = "attack-move"
					data.target = nil
					data.attackMoveTarget = target
					data.patrolPoint = nil
					if directTarget then
						data.target = directTarget
						data.commandState = "pursue"
					elseif nearestTarget and nearestDistance <= attackRange then
						data.target = nearestTarget
						data.commandState = "pursue"
					end
					local movementType = data.movementType or "Ground"
					local pathTarget = data.target and data.target.Position or target
					local path, found = UnitPathSystem.findPath(MapRegistry, room.map, part.Position, pathTarget, movementType)
					data.path = path
					data.pathIndex = 1
					data.repathCooldown = 0
					part:SetAttribute("CommandState", found and data.commandState or "blocked")
				end
			end
		end
	elseif action.type == "Patrol" then
		local target = action.target
		if typeof(target) ~= "Vector3" then return end
		target = clampMapPosition(room.map, target)
		for part, data in Gameplay.resolveOwnedEntities(player, action) do
			if part:GetAttribute("Building") == false and not data.siegeMode then
				cancelGather(part, true)
				Gameplay.cancelWorkerConstruction(part)
				data.commandState = "patrol"
				data.patrolOrigin = part.Position
				data.patrolPoint = target
				data.target = nil
				local movementType = data.movementType or "Ground"
				local path, found = UnitPathSystem.findPath(MapRegistry, room.map, part.Position, target, movementType)
				data.path = path
				data.pathIndex = 1
				data.repathCooldown = 0
				part:SetAttribute("CommandState", found and "patrol" or "blocked")
				part:SetAttribute("Patrol", true)
			end
		end
	elseif action.type == "Stop" then
		for part, data in Gameplay.resolveOwnedEntities(player, action) do
			if part:GetAttribute("Building") == false then
				cancelGather(part, true)
				Gameplay.cancelWorkerConstruction(part)
				data.commandState = data.siegeMode and "siege" or "stop"
				data.target = nil
				data.attackMoveTarget = nil
				data.patrolPoint = nil
				data.path = {}
				data.pathIndex = 1
				part:SetAttribute("HoldPosition", true)
				part:SetAttribute("CommandState", data.commandState)
				part:SetAttribute("Patrol", false)
			end
		end
	elseif action.type == "Defend" then
		if typeof(action.position) ~= "Vector3" then return end
		local defendPoint = clampMapPosition(room.map, action.position)
		for part, data in Gameplay.resolveOwnedEntities(player, action) do
			if part:GetAttribute("Building") == false and not data.siegeMode then
				cancelGather(part, true)
				Gameplay.cancelWorkerConstruction(part)
				data.commandState = "defend"
				data.attackMoveTarget = defendPoint
				data.target = nil
				data.patrolPoint = nil
				local movementType = data.movementType or "Ground"
				local path, found = UnitPathSystem.findPath(MapRegistry, room.map, part.Position, defendPoint, movementType)
				data.path = path
				data.pathIndex = 1
				part:SetAttribute("DefendPoint", tostring(defendPoint))
				part:SetAttribute("CommandState", found and "defend" or "blocked")
			end
		end
	elseif action.type == "Gather" then
		local selectedWorkers: {BasePart} = {}
		for part, data in Gameplay.resolveOwnedEntities(player, action) do
			if data.kind == "Worker" and data.owner == player then
				table.insert(selectedWorkers, part)
			end
		end
		if #selectedWorkers == 0 then return end
		local resourceNode: BasePart? = nil
		if type(action.resourceId) == "string" and action.resourceId ~= "" then
			resourceNode = Gameplay.findResourceNodeById(action.resourceId)
		end
		if not resourceNode and typeof(action.position) == "Vector3" and matchFolder then
			-- Check Vespene Gas node near click first, then Mineral node
			local nearestGasDist = 14
			for _, candidate in matchFolder:GetChildren() do
				if candidate:IsA("BasePart") and candidate:GetAttribute("Resource") == "Gas" then
					local d = (Vector3.new(candidate.Position.X - action.position.X, 0, candidate.Position.Z - action.position.Z)).Magnitude
					if d < nearestGasDist then
						nearestGasDist = d
						resourceNode = candidate
					end
				end
			end
		end
		if not resourceNode and typeof(action.position) == "Vector3" then
			local nodeInfo = MapRegistry:getMineralNode(room.map, action.position.X, action.position.Z)
			if not nodeInfo then
				MatchUpdate:FireClient(player, {type = "Rejected", reason = "Invalid mineral gather target"})
				return
			end
			if matchFolder then
				for _, candidate in matchFolder:GetChildren() do
					if candidate:IsA("BasePart") and candidate:GetAttribute("NodeId") == nodeInfo.NodeId then
						resourceNode = candidate
						break
					end
				end
			end
		end
		if not resourceNode then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = "Mineral node unavailable"})
			return
		end
		local resKind = tostring(resourceNode:GetAttribute("Resource") or "Minerals")
		local minPayout = if resKind == "Gas" then TerraEconomy.GasPayout else TerraEconomy.GatherPayout
		local stock = tonumber(resourceNode:GetAttribute("Stock")) or 0
		if stock < minPayout then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = "Insufficient mineral node stock"})
			return
		end
		local team, _ = playerTeam(player)
		local base = friendlyBaseNear(player, team, selectedWorkers[1].Position)
		if not base then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = "Invalid friendly return target"})
			return
		end
		for _, worker in selectedWorkers do
			Gameplay.startWorkerGather(player, player.UserId, team, worker, resourceNode, base)
		end
	elseif action.type == "Produce" or action.type == "Train" then
		local unitId = Gameplay.normalizeUnitId(action.unit or action.unitType or "terra-worker")
		local wantsBarracksUnit = TerraUnits.isBarracksUnit(unitId)
		local desiredKind = if wantsBarracksUnit then "Barracks" else "Command Center"
		local producer: BasePart? = nil
		local selectedConstructionSite = false
		for part, data in Gameplay.resolveOwnedEntities(player, action) do
			if data.kind == "ConstructionSite" then
				selectedConstructionSite = true
			elseif data.kind == desiredKind then
				producer = part
				break
			end
		end
		if not producer and selectedConstructionSite then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = "Building is still under construction"})
			return
		end
		if not producer then
			for part, data in entities do
				if part.Parent and data.owner == player and data.kind == desiredKind then
					producer = part
					break
				end
			end
		end
		if not producer then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = if wantsBarracksUnit then "No owned Barracks" else "No owned Command Center"})
			return
		end
		local team, slotFaction, slotColor = playerTeam(player)
		local resources = playerResources[player.UserId]
		local currentCap = playerSupplyCap(player)
		local isBarracks = producer:GetAttribute("Kind") == "Barracks" or entities[producer].kind == "Barracks"
		local unitSpec = if isBarracks then TerraUnits.get(unitId) else nil
		local workerSpec = if not isBarracks then TerraEconomy.getWorker(unitId) else nil
		if isBarracks and (not unitSpec or not TerraUnits.isBarracksUnit(unitSpec.UnitId)) then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = "Invalid Barracks UnitId"})
			return
		elseif not isBarracks and not workerSpec then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = "Invalid production UnitId"})
			return
		end
		local queue = barracksQueues[producer]
		if not queue then
			queue = {}
			barracksQueues[producer] = queue
		end
		if #queue >= TerraUnits.MAX_QUEUE_SIZE then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = if isBarracks then "Barracks queue capacity reached" else "Command Center queue capacity reached"})
			return
		end
		local minCost = if isBarracks then unitSpec.MineralCost else workerSpec.Cost
		local gasCost = if isBarracks then (tonumber(unitSpec.GasCost) or 0) else 0
		local supCost = if isBarracks then unitSpec.SupplyCost else workerSpec.Supply
		local buildDur = if isBarracks then unitSpec.ProductionTime else workerSpec.BuildTime
		local resolvedUnitId = if isBarracks then unitSpec.UnitId else workerSpec.UnitId
		local resolvedUnitName = if isBarracks then unitSpec.UnitName else workerSpec.UnitName
		if not TerraEconomy.canAfford(resources.minerals, minCost) then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = "Insufficient minerals"})
			return
		end
		if gasCost > 0 and resources.gas < gasCost then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = "Insufficient gas"})
			return
		end
		if not TerraEconomy.canSupply(playerSupply(player), supCost, currentCap) then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = "Supply blocked"})
			return
		end
		resources.minerals -= minCost
		resources.gas -= gasCost
		resources.reservedSupply = (resources.reservedSupply or 0) + supCost
		productionSequence += 1
		local productionId = "production-" .. tostring(productionSequence)
		local job = {
			elapsed = 0,
			duration = buildDur,
			producer = producer,
			player = player,
			ownerId = player.UserId,
			ai = false,
			team = team,
			faction = slotFaction,
			colorKey = slotColor,
			unitId = resolvedUnitId,
			unitName = resolvedUnitName,
			cost = minCost,
			gasCost = gasCost,
			supply = supCost,
			queue = true,
			queueId = productionId,
			active = false,
		}
		productionJobs[productionId] = job
		table.insert(queue, job)
		if #queue == 1 then
			job.active = true
			producer:SetAttribute("ProductionActive", true)
			producer:SetAttribute("ProductionProgress", 0)
		end
		producer:SetAttribute("ProductionQueueSize", #queue)
		publishStats(player)
		MatchUpdate:FireClient(player, {
			type = "ProductionStarted",
			buildingId = getRuntimeId(producer),
			unit = resolvedUnitId,
			buildTime = buildDur,
			queueId = productionId,
			queueSize = #queue,
		})
	elseif action.type == "CancelProduction" then
		local queueId = action.queueId
		local job = queueId and productionJobs[queueId] or nil
		if not job then
			-- Also allow cancelling the last queued item of the selected building directly
			for part in Gameplay.resolveOwnedEntities(player, action) do
				local bQueue = barracksQueues[part]
				if bQueue and #bQueue > 0 then
					job = bQueue[#bQueue]
					break
				end
			end
		end
		if not job or job.player ~= player then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = "Invalid production cancellation"})
			return
		end
		local resources = playerResources[player.UserId]
		if resources then
			resources.minerals += job.cost
			resources.gas += (tonumber(job.gasCost) or 0)
			resources.reservedSupply = math.max(0, (resources.reservedSupply or 0) - job.supply)
		end
		if job.queue then
			local queue = barracksQueues[job.producer]
			if queue then
				for index, queued in queue do
					if queued.queueId == job.queueId then table.remove(queue, index); break end
				end
				if #queue == 0 then
					barracksQueues[job.producer] = nil
					job.producer:SetAttribute("ProductionActive", false)
					job.producer:SetAttribute("ProductionProgress", 0)
				else
					local nextJob = queue[1]
					nextJob.active = true
					nextJob.elapsed = 0
					job.producer:SetAttribute("ProductionActive", true)
					job.producer:SetAttribute("ProductionProgress", 0)
				end
				job.producer:SetAttribute("ProductionQueueSize", queue and #queue or 0)
			end
		else
			job.producer:SetAttribute("ProductionActive", false)
			job.producer:SetAttribute("ProductionProgress", 0)
		end
		productionJobs[job.queueId] = nil
		publishStats(player)
		MatchUpdate:FireClient(player, {type = "ProductionCancelled", unit = job.unitId, queueId = job.queueId})
	elseif action.type == "Build" then
		if typeof(action.position) ~= "Vector3" then return end
		local team, slotFaction, slotColor = playerTeam(player)
		local buildingId = Gameplay.normalizeBuildingId(action.building or action.buildingType or "terra-command-center")
		local buildingSpec = TerraEconomy.getBuilding(buildingId)
		if not buildingSpec then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = "Invalid building UnitId"})
			return
		end
		local worker: BasePart? = nil
		for part, data in Gameplay.resolveOwnedEntities(player, action) do
			if data.kind == "Worker" then worker = part; break end
		end
		if not worker then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = "Select a worker"})
			return
		end
		local resources = playerResources[player.UserId]
		if not TerraEconomy.canAfford(resources.minerals, buildingSpec.Cost) then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = "Insufficient minerals"})
			return
		end
		local buildBounds = MapRegistry:getBounds(room.map)
		local halfBuildX = math.max(20, (tonumber(buildBounds.Width) or 220) * 0.5 - 8)
		local halfBuildZ = math.max(20, (tonumber(buildBounds.Length) or 220) * 0.5 - 8)
		local bx = math.clamp(action.position.X, -halfBuildX, halfBuildX)
		local bz = math.clamp(action.position.Z, -halfBuildZ, halfBuildZ)
		local buildGroundY = MapRegistry:getElevation(room.map, bx, bz)
		local position = Vector3.new(bx, buildGroundY + 3, bz)
		local size = Vector3.new(buildingSpec.Size.X, buildingSpec.Size.Y, buildingSpec.Size.Z)
		local canPlace, placementError = canPlaceBuilding(room.map, position, size, worker)
		if not canPlace then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = placementError or "Invalid placement"})
			return
		end
		if gatherTrips[worker] then cancelGather(worker, true) end
		Gameplay.cancelWorkerConstruction(worker)
		resources.minerals -= buildingSpec.Cost
		constructionSequence += 1
		local constructionId = "construction-" .. tostring(constructionSequence)
		local site = makePart(matchFolder, "ConstructionSite", size, position, Color3.fromRGB(120, 126, 132))
		getRuntimeId(site)
		site:SetAttribute("EntityKind", "Building")
		site:SetAttribute("Building", true)
		site:SetAttribute("Owner", player.UserId)
		site:SetAttribute("OwnerUserId", player.UserId)
		site:SetAttribute("Kind", "ConstructionSite")
		site:SetAttribute("BuildingId", buildingSpec.BuildingId)
		site:SetAttribute("BuildingType", buildingSpec.Name)
		site:SetAttribute("ConstructionId", constructionId)
		site:SetAttribute("ConstructionProgress", 0)
		site:SetAttribute("Team", team)
		site:SetAttribute("Health", 100)
		site:SetAttribute("MaxHealth", 100)
		local customSiteColor = slotColor and WaitingRoom.getColor3(slotColor) or nil
		EntityVisuals.decorateEntity(site, "ConstructionSite", team, false, nil, customSiteColor)
		EntityVisuals.attachHealthBar(site, true, team, false, nil, customSiteColor)
		entities[site] = {
			owner = player,
			ownerId = player.UserId,
			ai = false,
			faction = slotFaction,
			colorKey = slotColor,
			kind = "ConstructionSite",
			health = 100,
			maxHealth = 100,
			supply = 0,
			team = team,
		}
		-- Send Worker walking smoothly to edge of construction site
		local approachDir = Vector3.new(worker.Position.X - position.X, 0, worker.Position.Z - position.Z)
		local edgeOffset = if approachDir.Magnitude > 0.1 then approachDir.Unit * (size.X * 0.5 + 2.4) else Vector3.new(size.X * 0.5 + 2.4, 0, 0)
		local standPos = Vector3.new(position.X + edgeOffset.X, buildGroundY + 4, position.Z + edgeOffset.Z)
		local wData = entities[worker]
		local startDist = (Vector3.new(worker.Position.X - position.X, 0, worker.Position.Z - position.Z)).Magnitude
		local initPhase = if startDist <= (size.X * 0.5 + 6.0) then "building" else "approaching"
		if wData then
			wData.target = nil
			wData.commandState = "building"
			if initPhase == "approaching" then
				local buildPath = UnitPathSystem.findPath(MapRegistry, room.map, worker.Position, standPos, "Ground")
				wData.path = buildPath
				wData.pathIndex = 1
				wData.repathCooldown = 0
			else
				wData.path = {}
				wData.pathIndex = 1
			end
			worker:SetAttribute("CommandState", "building")
		end
		constructionJobs[constructionId] = {
			elapsed = 0,
			duration = buildingSpec.BuildTime,
			phase = initPhase,
			site = site,
			worker = worker,
			player = player,
			ownerId = player.UserId,
			ai = false,
			team = team,
			faction = slotFaction,
			colorKey = slotColor,
			buildingId = buildingSpec.BuildingId,
			buildingName = buildingSpec.Name,
			cost = buildingSpec.Cost,
			position = position,
			size = size,
			standPos = standPos,
		}
		publishStats(player)
		MatchUpdate:FireClient(player, {
			type = "ConstructionStarted",
			building = buildingSpec.BuildingId,
			buildTime = buildingSpec.BuildTime,
		})
	elseif action.type == "Ping" then
		if typeof(action.position) == "Vector3" then MatchUpdate:FireAllClients({type = "Ping", position = action.position}) end
	elseif action.type == "SetRally" then
		if typeof(action.targetPos) ~= "Vector3" then return end
		local rallyPos = clampMapPosition(room.map, action.targetPos)
		local rallyGroundY = MapRegistry:getElevation(room.map, rallyPos.X, rallyPos.Z)
		local finalRallyPos = Vector3.new(rallyPos.X, rallyGroundY + 0.5, rallyPos.Z)
		local targets: {BasePart} = {}
		if type(action.buildingId) == "string" and action.buildingId ~= "" then
			for part, data in entities do
				if part.Parent and data.owner == player and (data.kind == "Command Center" or data.kind == "Barracks") then
					if getRuntimeId(part) == action.buildingId or part.Name == action.buildingId then
						table.insert(targets, part)
						break
					end
				end
			end
		end
		if #targets == 0 then
			for part, data in commandEntities(player, action.entities) do
				if part.Parent and (data.kind == "Command Center" or data.kind == "Barracks") then
					table.insert(targets, part)
				end
			end
		end
		if #targets == 0 then return end
		local resourceId = if type(action.resourceId) == "string" and action.resourceId ~= "" then action.resourceId else nil
		for _, bld in targets do
			buildingRallyPoints[bld] = {targetPos = finalRallyPos, resourceId = resourceId}
			bld:SetAttribute("RallyX", finalRallyPos.X)
			bld:SetAttribute("RallyY", finalRallyPos.Y)
			bld:SetAttribute("RallyZ", finalRallyPos.Z)
			bld:SetAttribute("RallyResourceId", resourceId or "")
		end
		MatchUpdate:FireClient(player, {
			type = "RallySet",
			buildingId = getRuntimeId(targets[1]),
			targetPos = finalRallyPos,
			resourceId = resourceId,
		})
	elseif action.type == "Ability" then
		if type(action.ability) ~= "string" then return end
		local targetParts: {BasePart} = {}
		local seenParts: {[BasePart]: boolean} = {}
		if typeof(action.unitIds) == "table" and #action.unitIds > 0 then
			local idSet: {[string]: boolean} = {}
			for _, id in action.unitIds do idSet[tostring(id)] = true end
			for part, data in entities do
				if part.Parent and data.owner == player and not seenParts[part] then
					if idSet[getRuntimeId(part)] or idSet[part.Name] then
						seenParts[part] = true
						table.insert(targetParts, part)
					end
				end
			end
		end
		if #targetParts == 0 then
			for part in commandEntities(player, action.entities) do
				if part.Parent and not seenParts[part] then
					seenParts[part] = true
					table.insert(targetParts, part)
				end
			end
		end
		local triggered, reason = Gameplay.triggerAbility(player.UserId, player, action.ability, targetParts)
		if triggered == 0 and reason then
			MatchUpdate:FireClient(player, {type = "Rejected", reason = reason})
		end
	elseif action.type == "Surrender" then
		if matchEnded or not room.started then
			return
		end
		surrenderedPlayers[player.UserId] = true
		local team, _ = playerTeam(player)
		for part, data in entities do
			if data.owner == player then
				cancelGather(part, true)
				part:Destroy()
				entities[part] = nil
			end
		end
		for constructionId, job in constructionJobs do
			if job.player == player then
				if job.site and job.site.Parent then job.site:Destroy() end
				entities[job.site] = nil
				constructionJobs[constructionId] = nil
			end
		end
		for productionId, job in productionJobs do
			if job.player == player then
				if job.queue then barracksQueues[job.producer] = nil end
				productionJobs[productionId] = nil
			end
		end

		local res = playerResources[player.UserId]
		local elapsed = MatchOutcomes.elapsed(matchStartTime, os.clock())
		if MatchOutcomes.isFFA(room.mode) then
			recordMatchOutcome(player.UserId, false)
			MatchUpdate:FireClient(player, {
				type = "MatchEnd",
				outcome = "Loss",
				reason = MatchOutcomes.END_STATES.Surrendered,
				elapsed = elapsed,
				minerals = res and res.minerals or 0,
				gas = res and res.gas or 0,
			})
			local remainingHumans = 0
			for _, connectedPlayer in Players:GetPlayers() do
				if not surrenderedPlayers[connectedPlayer.UserId] then
					remainingHumans += 1
				end
			end
			if remainingHumans == 0 then
				matchEnded = true
				room.started = false
				studioLocalBattleActive = false
				matchTerminalReason = MatchOutcomes.END_STATES.Surrendered
				table.clear(gatherTrips)
				table.clear(constructionJobs)
				table.clear(productionJobs)
				table.clear(barracksQueues)
				table.clear(lastPlayerSnapshots)
				table.clear(commandSequences)
				if RunService:IsStudio() and ServerRole.assertLobby(serverRole) then
					if roomManager then
						for _, p in Players:GetPlayers() do
							roomManager:leave(p)
						end
					end
					releaseCurrentPlayers()
				end
				publishRoom()
			else
				evaluateMatchOutcome()
			end
		else
			local teammateRemains = false
			for _, slot in room.slots do
				if slot.type == "human" and slot.team == team and slot.userId ~= player.UserId
					and not surrenderedPlayers[slot.userId] then
					local teammate = Players:GetPlayerByUserId(slot.userId)
					if teammate then teammateRemains = true end
				end
			end
			if not teammateRemains then
				endMatch(team == 1 and 2 or 1, MatchOutcomes.END_STATES.Surrendered)
			else
				recordMatchOutcome(player.UserId, false)
				MatchUpdate:FireClient(player, {
					type = "MatchEnd",
					outcome = "Loss",
					reason = MatchOutcomes.END_STATES.Surrendered,
					elapsed = elapsed,
					minerals = res and res.minerals or 0,
					gas = res and res.gas or 0,
				})
			end
		end
	end
end)

local battleWorldStarted = false
local unitUpdateAccumulator = 0
local constructionUpdateAccumulator = 0
combatAccumulator = 0

local combatEffects = {}
local lastPublishedSnapshot: any = nil
local lastPlayerSnapshots: {[number]: any} = {}

local function removeEntity(part: BasePart, reason: string)
	local data = entities[part]
	if not data or not part.Parent then return end
	data.supply = 0
	part:SetAttribute("Supply", 0)
	buildingRallyPoints[part] = nil
	local effectPosition = part.Position
	part:Destroy()
	entities[part] = nil
	table.insert(combatEffects, {
		type = "CombatEffect",
		position = effectPosition,
		effect = reason,
	})
end

isHostileEntities = function(dataA: any, dataB: any): boolean
	if not dataA or not dataB then return false end
	if MatchOutcomes.isFFA(room.mode) then
		return dataA.ownerId ~= nil and dataB.ownerId ~= nil and dataA.ownerId ~= dataB.ownerId
	end
	return dataA.team ~= dataB.team
end

recordMatchOutcome = function(userId: number, won: boolean)
	if typeof(userId) ~= "number" or userId <= 0 then return end
	local rec = playerRecords[userId]
	if not rec then
		rec = {wins = 0, losses = 0}
		playerRecords[userId] = rec
	end
	if won then
		rec.wins += 1
	else
		rec.losses += 1
	end
end

endMatch = function(winnerTeam: number?, reason: string)
	if matchEnded or not room.started then return end
	matchEnded = true
	room.started = false
	studioLocalBattleActive = false
	matchTerminalReason = reason
	table.clear(gatherTrips)
	table.clear(constructionJobs)
	table.clear(productionJobs)
	table.clear(barracksQueues)
	table.clear(buildingRallyPoints)
	table.clear(lastPlayerSnapshots)
	table.clear(commandSequences)
	local elapsed = MatchOutcomes.elapsed(matchStartTime, os.clock())
	for _, player in Players:GetPlayers() do
		local playerTeamNumber, _ = playerTeam(player)
		local won = winnerTeam == playerTeamNumber
		local res = playerResources[player.UserId]
		recordMatchOutcome(player.UserId, won)
		MatchUpdate:FireClient(player, {
			type = "MatchEnd",
			outcome = if won then "Victory" else "Loss",
			winnerTeam = winnerTeam,
			reason = reason,
			elapsed = elapsed,
			minerals = res and res.minerals or 0,
			gas = res and res.gas or 0,
		})
	end
	if RunService:IsStudio() and ServerRole.assertLobby(serverRole) then
		if roomManager then
			for _, connectedPlayer in Players:GetPlayers() do
				roomManager:leave(connectedPlayer)
			end
		end
		releaseCurrentPlayers()
	end
	publishRoom()
end

evaluateMatchOutcome = function()
	if matchEnded or not room.started then return end
	if MatchOutcomes.isFFA(room.mode) then
		local activePlayers = {}
		for index, slot in room.slots do
			if slot.type == "human" and slot.userId then
				activePlayers[slot.userId] = not surrenderedPlayers[slot.userId]
			elseif slot.type == "ai" then
				local aiId = tonumber(slot.userId) or -index
				activePlayers[aiId] = true
			end
		end
		for userId, active in activePlayers do
			if active then
				local hasBaseOrUnit = false
				for part, data in entities do
					if part.Parent and data.ownerId == userId then
						hasBaseOrUnit = true
						break
					end
				end
				if not hasBaseOrUnit then activePlayers[userId] = false end
			end
		end
		local winnerUserId = MatchOutcomes.ffaWinner(surrenderedPlayers, activePlayers)
		if winnerUserId then
			for _, player in Players:GetPlayers() do
				local won = player.UserId == winnerUserId
				local res = playerResources[player.UserId]
				recordMatchOutcome(player.UserId, won)
				MatchUpdate:FireClient(player, {
					type = "MatchEnd",
					outcome = if won then "Victory" else "Loss",
					winnerPlayer = winnerUserId,
					reason = MatchOutcomes.END_STATES.TeamDefeat,
					elapsed = MatchOutcomes.elapsed(matchStartTime, os.clock()),
					minerals = res and res.minerals or 0,
					gas = res and res.gas or 0,
				})
			end
			matchEnded = true
			room.started = false
			studioLocalBattleActive = false
			matchTerminalReason = MatchOutcomes.END_STATES.TeamDefeat
			table.clear(gatherTrips)
			table.clear(constructionJobs)
			table.clear(productionJobs)
			table.clear(barracksQueues)
			table.clear(lastPlayerSnapshots)
			table.clear(commandSequences)
			if RunService:IsStudio() and ServerRole.assertLobby(serverRole) then
				if roomManager then
					for _, connectedPlayer in Players:GetPlayers() do
						roomManager:leave(connectedPlayer)
					end
				end
				releaseCurrentPlayers()
			end
			publishRoom()
		end
	else
		local teamCounts = {[1] = 0, [2] = 0}
		local objectiveCounts = {[1] = 0, [2] = 0}
		for part, data in entities do
			if part.Parent and (data.team == 1 or data.team == 2) then
				teamCounts[data.team] += 1
				if data.kind == "Command Center" then objectiveCounts[data.team] += 1 end
			end
		end
		local effectiveCounts = {
			[1] = activeTeams[1] and teamCounts[1] > 0 and objectiveCounts[1] > 0 and 1 or 0,
			[2] = activeTeams[2] and teamCounts[2] > 0 and objectiveCounts[2] > 0 and 1 or 0,
		}
		local winnerTeam = MatchOutcomes.teamWinner(effectiveCounts)
		if winnerTeam then endMatch(winnerTeam, MatchOutcomes.END_STATES.ObjectiveDestroyed) end
	end
end

local function buildAiContext()
	return {
		entities = entities,
		mapId = room.map,
		isFfa = MatchOutcomes.isFFA(room.mode),
		matchFolder = matchFolder,
		mapRegistry = MapRegistry,
		clampMapPosition = clampMapPosition,
		canPlaceBuilding = canPlaceBuilding,
		getResources = function(ownerId: number)
			return playerResources[ownerId]
		end,
		isWorkerBusy = function(worker: BasePart): boolean
			if gatherTrips[worker] ~= nil then return true end
			for _, job in constructionJobs do
				if job.worker == worker then return true end
			end
			return false
		end,
		isWorkerConstructing = function(worker: BasePart): boolean
			for _, job in constructionJobs do
				if job.worker == worker then return true end
			end
			return false
		end,
		hasActiveConstruction = function(ownerId: number, buildingId: string): boolean
			for _, job in constructionJobs do
				if job.ownerId == ownerId and job.buildingId == buildingId then
					return true
				end
			end
			return false
		end,
		startAiGather = function(ownerId: number, team: number, worker: BasePart, resourceNode: BasePart, base: BasePart)
			Gameplay.startWorkerGather(nil, ownerId, team, worker, resourceNode, base)
		end,
		triggerAiAbility = function(ownerId: number, abilityName: string, targetParts: {BasePart})
			return Gameplay.triggerAbility(ownerId, nil, abilityName, targetParts)
		end,
		startAiConstruction = function(ownerId: number, team: number, faction: string, colorKey: string, worker: BasePart, buildingSpec: any, position: Vector3)
			local res = playerResources[ownerId]
			if not res or not TerraEconomy.canAfford(res.minerals, buildingSpec.Cost) then return end
			if gatherTrips[worker] then cancelGather(worker, true) end
			res.minerals -= buildingSpec.Cost
			moveEntityPart(worker, position + Vector3.new(buildingSpec.Size.X * 0.5 + 2, 1, 0), position - worker.Position)
			constructionSequence += 1
			local constructionId = "construction-" .. tostring(constructionSequence)
			local size = Vector3.new(buildingSpec.Size.X, buildingSpec.Size.Y, buildingSpec.Size.Z)
			local site = makePart(matchFolder, "ConstructionSite", size, position, Color3.fromRGB(120, 126, 132))
			getRuntimeId(site)
			site:SetAttribute("EntityKind", "Building")
			site:SetAttribute("Building", true)
			site:SetAttribute("Owner", ownerId)
			site:SetAttribute("OwnerUserId", ownerId)
			site:SetAttribute("AI", true)
			site:SetAttribute("Kind", "ConstructionSite")
			site:SetAttribute("BuildingId", buildingSpec.BuildingId)
			site:SetAttribute("BuildingType", buildingSpec.Name)
			site:SetAttribute("ConstructionId", constructionId)
			site:SetAttribute("ConstructionProgress", 0)
			site:SetAttribute("Team", team)
			site:SetAttribute("Health", 100)
			site:SetAttribute("MaxHealth", 100)
			local customSiteColor = WaitingRoom.getColor3(colorKey)
			EntityVisuals.decorateEntity(site, "ConstructionSite", team, true, nil, customSiteColor)
			EntityVisuals.attachHealthBar(site, true, team, true, nil, customSiteColor)
			entities[site] = {
				owner = nil,
				ownerId = ownerId,
				ai = true,
				faction = faction,
				colorKey = colorKey,
				kind = "ConstructionSite",
				health = 100,
				maxHealth = 100,
				supply = 0,
				team = team,
			}
			constructionJobs[constructionId] = {
				elapsed = 0,
				duration = buildingSpec.BuildTime,
				phase = "building",
				site = site,
				worker = worker,
				player = nil,
				ownerId = ownerId,
				ai = true,
				team = team,
				faction = faction,
				colorKey = colorKey,
				buildingId = buildingSpec.BuildingId,
				buildingName = buildingSpec.Name,
				cost = buildingSpec.Cost,
				position = position,
				size = size,
				standPos = worker.Position,
			}
		end,
		startAiProduction = function(ownerId: number, team: number, faction: string, colorKey: string, producer: BasePart, unitId: string)
			local res = playerResources[ownerId]
			if not res then return end
			local isBarracks = producer:GetAttribute("Kind") == "Barracks" or (entities[producer] and entities[producer].kind == "Barracks")
			if isBarracks then
				local unitSpec = TerraUnits.get(unitId)
				if not unitSpec or not TerraEconomy.canAfford(res.minerals, unitSpec.MineralCost) then return end
				local gasCost = tonumber(unitSpec.GasCost) or 0
				if gasCost > 0 and (res.gas or 0) < gasCost then return end
				local queue = barracksQueues[producer]
				if not queue then
					queue = {}
					barracksQueues[producer] = queue
				end
				if #queue >= TerraUnits.MAX_QUEUE_SIZE then return end
				res.minerals -= unitSpec.MineralCost
				res.gas -= gasCost
				res.reservedSupply = (res.reservedSupply or 0) + unitSpec.SupplyCost
				productionSequence += 1
				local productionId = "production-" .. tostring(productionSequence)
				local job = {
					elapsed = 0,
					duration = unitSpec.ProductionTime,
					producer = producer,
					player = nil,
					ownerId = ownerId,
					ai = true,
					team = team,
					faction = faction,
					colorKey = colorKey,
					unitId = unitSpec.UnitId,
					unitName = unitSpec.UnitName,
					cost = unitSpec.MineralCost,
					gasCost = gasCost,
					supply = unitSpec.SupplyCost,
					queue = true,
					queueId = productionId,
					active = false,
				}
				productionJobs[productionId] = job
				table.insert(queue, job)
				if #queue == 1 then
					job.active = true
					producer:SetAttribute("ProductionActive", true)
				end
				producer:SetAttribute("ProductionQueueSize", #queue)
			else
				local workerSpec = TerraEconomy.getWorker(unitId)
				if not workerSpec or producer:GetAttribute("ProductionActive") == true then return end
				if not TerraEconomy.canAfford(res.minerals, workerSpec.Cost) then return end
				res.minerals -= workerSpec.Cost
				res.reservedSupply = (res.reservedSupply or 0) + workerSpec.Supply
				producer:SetAttribute("ProductionActive", true)
				productionSequence += 1
				local productionId = "production-" .. tostring(productionSequence)
				productionJobs[productionId] = {
					elapsed = 0,
					duration = workerSpec.BuildTime,
					producer = producer,
					player = nil,
					ownerId = ownerId,
					ai = true,
					team = team,
					faction = faction,
					colorKey = colorKey,
					unitId = workerSpec.UnitId,
					unitName = workerSpec.UnitName,
					cost = workerSpec.Cost,
					supply = workerSpec.Supply,
					queue = false,
					queueId = productionId,
					active = true,
				}
			end
		end,
	}
end

Gameplay.stepGatherTrips = function(delta: number)
	local toRemove: {BasePart} = {}
	for worker, trip in gatherTrips do
		local wData = entities[worker]
		if not worker.Parent or not wData then
			table.insert(toRemove, worker)
			continue
		end
		local workerSpec = TerraUnits.get("terra-worker")
		local wSpeed = workerSpec and workerSpec.MoveSpeed or 12
		if trip.phase == "to_node" then
			local node = trip.node
			if not node or not node.Parent or (tonumber(node:GetAttribute("Stock")) or 0) < trip.payout then
				local baseRef = (trip.base and trip.base.Parent) and trip.base or Gameplay.findOwnerBaseNear(trip.ownerId, trip.team, worker.Position)
				local altNode = if baseRef then Gameplay.findResourceNodesNear(baseRef.Position, trip.resourceKind, 60)[1] else nil
				if altNode then
					trip.node = altNode
					node = altNode
					wData.path = UnitPathSystem.findPath(MapRegistry, room.map, worker.Position, altNode.Position, "Ground")
					wData.pathIndex = 1
				else
					table.insert(toRemove, worker)
					wData.commandState = "stop"
					worker:SetAttribute("CommandState", "stop")
					continue
				end
			end
			local flatToNode = Vector3.new(node.Position.X - worker.Position.X, 0, node.Position.Z - worker.Position.Z)
			if flatToNode.Magnitude <= 7.5 then
				local stock = tonumber(node:GetAttribute("Stock")) or 0
				if stock < trip.payout then
					trip.node = nil
					continue
				end
				node:SetAttribute("Stock", stock - trip.payout)
				trip.reserved = true
				trip.phase = "mining"
				trip.mineElapsed = 0
				wData.path = {}
				wData.pathIndex = 1
				moveEntityPart(worker, worker.Position, flatToNode)
				worker:SetAttribute("CommandState", "gathering")
			elseif not wData.path or not wData.path[wData.pathIndex] then
				-- Direct smooth approach for final few studs near mineral patch
				local step = math.min(wSpeed * delta, flatToNode.Magnitude)
				local nx = worker.Position.X + flatToNode.Unit.X * step
				local nz = worker.Position.Z + flatToNode.Unit.Z * step
				local gy = MapRegistry:getElevation(room.map, nx, nz)
				moveEntityPart(worker, Vector3.new(nx, gy + 4, nz), flatToNode)
			end
		elseif trip.phase == "mining" then
			trip.mineElapsed = (trip.mineElapsed or 0) + delta
			if trip.node and trip.node.Parent then
				moveEntityPart(worker, worker.Position, trip.node.Position - worker.Position)
			end
			if trip.mineElapsed >= (trip.mineDuration or 2.0) then
				local returnBase = trip.base
				if not returnBase or not returnBase.Parent or entities[returnBase] == nil
					or entities[returnBase].ownerId ~= trip.ownerId or entities[returnBase].team ~= trip.team then
					returnBase = Gameplay.findOwnerBaseNear(trip.ownerId, trip.team, worker.Position)
					trip.base = returnBase
				end
				if not returnBase then
					table.insert(toRemove, worker)
					if trip.player then
						MatchUpdate:FireClient(trip.player, {type = "Rejected", reason = "Invalid friendly return target"})
					end
					continue
				end
				trip.phase = "returning"
				wData.commandState = "returning"
				worker:SetAttribute("CommandState", "returning")
				worker:SetAttribute("CarryingResource", trip.resourceKind)
				EntityVisuals.setCarryVisual(worker, trip.resourceKind)
				wData.path = UnitPathSystem.findPath(MapRegistry, room.map, worker.Position, returnBase.Position, "Ground")
				wData.pathIndex = 1
			end
		elseif trip.phase == "returning" then
			local returnBase = trip.base
			if not returnBase or not returnBase.Parent or entities[returnBase] == nil
				or entities[returnBase].ownerId ~= trip.ownerId or entities[returnBase].team ~= trip.team then
				returnBase = Gameplay.findOwnerBaseNear(trip.ownerId, trip.team, worker.Position)
				trip.base = returnBase
			end
			if not returnBase then
				table.insert(toRemove, worker)
				if trip.player then
					MatchUpdate:FireClient(trip.player, {type = "Rejected", reason = "Invalid friendly return target"})
				end
				continue
			end
			local flatToBase = Vector3.new(returnBase.Position.X - worker.Position.X, 0, returnBase.Position.Z - worker.Position.Z)
			if flatToBase.Magnitude <= 10.5 then
				if not completedGatherTokens[trip.token] then
					completedGatherTokens[trip.token] = true
					local resources = playerResources[trip.ownerId]
					if resources then
						if trip.resourceKind == "Gas" then
							resources.gas += trip.payout
						else
							resources.minerals += trip.payout
						end
						if trip.player then
							publishStats(trip.player)
							MatchUpdate:FireClient(trip.player, {type = "Gathered", amount = trip.payout, resource = trip.resourceKind})
						end
					end
				end
				trip.reserved = false
				worker:SetAttribute("CarryingResource", "")
				EntityVisuals.setCarryVisual(worker, nil)
				-- Continuous auto-harvest loop back to mineral/gas node
				local nextNode = if trip.node and trip.node.Parent and (tonumber(trip.node:GetAttribute("Stock")) or 0) >= trip.payout
					then trip.node
					else Gameplay.findResourceNodesNear(returnBase.Position, trip.resourceKind, 60)[1]
				if nextNode then
					trip.node = nextNode
					trip.phase = "to_node"
					trip.mineElapsed = 0
					trip.token = tostring(trip.ownerId) .. "-" .. getRuntimeId(nextNode) .. "-" .. tostring(os.clock()) .. "-" .. tostring(random:NextInteger(1, 1000000))
					wData.commandState = "gathering"
					worker:SetAttribute("CommandState", "gathering")
					wData.path = UnitPathSystem.findPath(MapRegistry, room.map, worker.Position, nextNode.Position, "Ground")
					wData.pathIndex = 1
				else
					table.insert(toRemove, worker)
					wData.commandState = "stop"
					worker:SetAttribute("CommandState", "stop")
				end
			elseif not wData.path or not wData.path[wData.pathIndex] then
				local step = math.min(wSpeed * delta, flatToBase.Magnitude)
				local nx = worker.Position.X + flatToBase.Unit.X * step
				local nz = worker.Position.Z + flatToBase.Unit.Z * step
				local gy = MapRegistry:getElevation(room.map, nx, nz)
				moveEntityPart(worker, Vector3.new(nx, gy + 4, nz), flatToBase)
			end
		end
	end
	for _, w in toRemove do
		cancelGather(w, true)
	end
end

RunService.Heartbeat:Connect(function(delta)
	-- Do zero match simulation or 5Hz snapshot broadcasts while idle in lobby or after match ends
	if not room.started or matchEnded then
		return
	end
	unitUpdateAccumulator += delta
	constructionUpdateAccumulator += delta
	Gameplay.stepGatherTrips(delta)
	for constructionId, job in constructionJobs do
		local jobOwnerId = job.ownerId or (job.player and job.player.UserId)
		local workerData = job.worker and entities[job.worker] or nil
		local flatDist = if job.worker and job.worker.Parent
			then (Vector3.new(job.worker.Position.X - job.position.X, 0, job.worker.Position.Z - job.position.Z)).Magnitude
			else math.huge
		local buildReach = (job.size and job.size.X * 0.5 or 6) + 6.5
		if not job.site or not job.site.Parent or not job.worker or not job.worker.Parent
			or workerData == nil or (job.phase == "building" and flatDist > 30) then
			if job.site and job.site.Parent then
				job.site:Destroy()
				entities[job.site] = nil
			end
			local resources = jobOwnerId and playerResources[jobOwnerId] or nil
			if resources then
				resources.minerals += job.cost
				if job.player then publishStats(job.player) end
			end
			if job.player then
				MatchUpdate:FireClient(job.player, {type = "ConstructionCancelled", building = job.buildingId})
			end
			constructionJobs[constructionId] = nil
		elseif job.phase == "approaching" then
			if flatDist <= buildReach then
				job.phase = "building"
				workerData.path = {}
				workerData.pathIndex = 1
				workerData.commandState = "building"
				job.worker:SetAttribute("CommandState", "building")
				moveEntityPart(job.worker, job.worker.Position, job.position - job.worker.Position)
			elseif not workerData.path or not workerData.path[workerData.pathIndex] then
				local standTarget = job.standPos or job.position
				local flatToStand = Vector3.new(standTarget.X - job.worker.Position.X, 0, standTarget.Z - job.worker.Position.Z)
				if flatToStand.Magnitude > 0.5 then
					local wSpec = TerraUnits.get("terra-worker")
					local wSpeed = wSpec and wSpec.MoveSpeed or 12
					local step = math.min(wSpeed * delta, flatToStand.Magnitude)
					local nx = job.worker.Position.X + flatToStand.Unit.X * step
					local nz = job.worker.Position.Z + flatToStand.Unit.Z * step
					local gy = MapRegistry:getElevation(room.map, nx, nz)
					moveEntityPart(job.worker, Vector3.new(nx, gy + 4, nz), flatToStand)
				end
			end
		else
			job.elapsed += delta
			job.site:SetAttribute("ConstructionProgress", math.clamp(job.elapsed / job.duration, 0, 1))
			if job.elapsed >= job.duration then
				job.site:Destroy()
				entities[job.site] = nil
				createEntity(job.player, job.ai == true, job.faction, job.buildingName, job.position, true, job.team, job.colorKey, jobOwnerId)
				if workerData and job.worker and job.worker.Parent then
					workerData.commandState = "stop"
					job.worker:SetAttribute("CommandState", "stop")
				end
				if job.player then
					publishStats(job.player)
					MatchUpdate:FireClient(job.player, {
						type = "ConstructionCompleted",
						building = job.buildingId,
					})
				end
				constructionJobs[constructionId] = nil
			end
		end
	end

	for productionId, job in productionJobs do
		local jobOwnerId = job.ownerId or (job.player and job.player.UserId)
		if not job.producer or not job.producer.Parent or entities[job.producer] == nil then
			local resources = jobOwnerId and playerResources[jobOwnerId] or nil
			if resources then
				resources.minerals += job.cost
				resources.gas += (tonumber(job.gasCost) or 0)
				resources.reservedSupply = math.max(0, (resources.reservedSupply or 0) - (job.supply or 0))
				if job.player then publishStats(job.player) end
			end
			if job.player then
				MatchUpdate:FireClient(job.player, {type = "ProductionCancelled", unit = job.unitId})
			end
			productionJobs[productionId] = nil
			if job.queue then
				local queue = barracksQueues[job.producer]
				if queue then
					for index, queued in queue do
						if queued.queueId == job.queueId then table.remove(queue, index); break end
					end
					job.producer:SetAttribute("ProductionQueueSize", #queue)
					if #queue == 0 then
						barracksQueues[job.producer] = nil
						job.producer:SetAttribute("ProductionActive", false)
						job.producer:SetAttribute("ProductionProgress", 0)
					else
						queue[1].active = true
						job.producer:SetAttribute("ProductionActive", true)
					end
				end
			end
		elseif job.active then
			job.elapsed += delta
			job.producer:SetAttribute("ProductionProgress", math.clamp(job.elapsed / job.duration, 0, 1))
			if job.elapsed >= job.duration then
				job.producer:SetAttribute("ProductionActive", false)
				job.producer:SetAttribute("ProductionProgress", 0)
				local spawnedSpec = job.unitId and TerraUnits.get(job.unitId) or nil
				local isAirUnit = spawnedSpec ~= nil and spawnedSpec.UnitType == "Aircraft"
				local spawnPosition = Gameplay.findClearSpawnPosition(room.map, job.producer.Position, isAirUnit)
				local spawnedPart = createEntity(job.player, job.ai == true, job.faction, job.unitName or "Worker", spawnPosition, false, job.team, job.colorKey, jobOwnerId)
				local rally = buildingRallyPoints[job.producer]
				if spawnedPart and rally and rally.targetPos then
					local spawnedData = entities[spawnedPart]
					if (job.unitName == "Worker" or job.unitId == "terra-worker") then
						local rallyNode = Gameplay.findResourceNodeById(rally.resourceId)
						if not rallyNode then
							rallyNode = Gameplay.findResourceNodesNear(rally.targetPos, "Minerals", 14)[1]
								or Gameplay.findResourceNodesNear(rally.targetPos, "Gas", 14)[1]
						end
						if rallyNode then
							local base = Gameplay.findOwnerBaseNear(jobOwnerId, job.team, job.producer.Position) or job.producer
							Gameplay.startWorkerGather(job.player, jobOwnerId, job.team, spawnedPart, rallyNode, base)
						elseif spawnedData then
							local path, found = UnitPathSystem.findPath(MapRegistry, room.map, spawnedPart.Position, rally.targetPos, "Ground")
							spawnedData.commandState = "move"
							spawnedData.path = path
							spawnedData.pathIndex = 1
							spawnedPart:SetAttribute("CommandState", found and "move" or "blocked")
						end
					elseif spawnedData then
						local mType = spawnedData.movementType or "Ground"
						local path, found = UnitPathSystem.findPath(MapRegistry, room.map, spawnedPart.Position, rally.targetPos, mType)
						spawnedData.commandState = "attack-move"
						spawnedData.attackMoveTarget = rally.targetPos
						spawnedData.path = path
						spawnedData.pathIndex = 1
						spawnedPart:SetAttribute("CommandState", found and "attack-move" or "blocked")
					end
				end
				local resources = jobOwnerId and playerResources[jobOwnerId] or nil
				if resources then
					resources.reservedSupply = math.max(0, (resources.reservedSupply or 0) - (job.supply or 0))
				end
				if job.player then
					publishStats(job.player)
					MatchUpdate:FireClient(job.player, {type = "Produced", unit = job.unitId})
				end
				productionJobs[productionId] = nil
				if job.queue then
					local queue = barracksQueues[job.producer]
					if queue then
						table.remove(queue, 1)
						job.producer:SetAttribute("ProductionQueueSize", #queue)
						if #queue == 0 then
							barracksQueues[job.producer] = nil
							job.producer:SetAttribute("ProductionActive", false)
							job.producer:SetAttribute("ProductionProgress", 0)
						else
							local nextJob = queue[1]
							nextJob.active = true
							nextJob.elapsed = 0
							job.producer:SetAttribute("ProductionActive", true)
							job.producer:SetAttribute("ProductionProgress", 0)
						end
					end
				end
			end
		end
	end

	-- Throttled server-authoritative AI Commander tick (~1.2s, zero frame-rate impact)
	aiDecisionAccumulator += delta
	if aiDecisionAccumulator >= AICommander.DECISION_INTERVAL then
		aiDecisionAccumulator = 0
		local aiCtx = buildAiContext()
		for slotIndex, slot in room.slots do
			if slot.type == "ai" then
				local aiOwnerId = tonumber(slot.userId) or -slotIndex
				AICommander.step(aiCtx, aiOwnerId, slot)
			end
		end
	end

	local nowTick = os.clock()
	for part, data in entities do
		if part.Parent and (data.owner or data.ai) and part:GetAttribute("Building") == false then
			if data.stimUntil and nowTick >= data.stimUntil then
				data.stimUntil = nil
				part:SetAttribute("StimActive", false)
			end
			if data.siegeMode then
				data.path = {}
				data.pathIndex = 1
				continue
			end
			data.repathCooldown = math.max(0, (data.repathCooldown or 0) - delta)
			local unitSpec = data.unitId and TerraUnits.get(data.unitId) or nil
			local moveSpeed = unitSpec and unitSpec.MoveSpeed or 12
			if data.stimUntil and nowTick < data.stimUntil then
				moveSpeed *= (unitSpec and unitSpec.StimMoveSpeedMult or 1.45)
			end
			local attackRange = data.attackRange or (unitSpec and unitSpec.AttackRange or 14)
			local movementType = data.movementType or "Ground"

			if data.commandState == "attack-move" or data.commandState == "patrol" or data.commandState == "defend" then
				if not data.target or not data.target.Parent then
					local nearest = nil
					local nearestDistance = math.huge
					for enemy, enemyData in entities do
						if enemy.Parent and isHostileEntities(data, enemyData) then
							local distance = (enemy.Position - part.Position).Magnitude
							if distance < nearestDistance and distance <= 35 then
								nearest = enemy
								nearestDistance = distance
							end
						end
					end
					if nearest then
						data.target = nearest
						data.commandState = "pursue"
						part:SetAttribute("CommandState", "pursue")
					end
				end
			end

			if data.target and data.target.Parent then
				local targetExtraRange = if data.target:GetAttribute("Building") == true then math.max(data.target.Size.X, data.target.Size.Z) * 0.48 else 0
				if (data.target.Position - part.Position).Magnitude <= attackRange + targetExtraRange then
					data.commandState = "pursue"
					data.path = {}
					data.pathIndex = 1
					part:SetAttribute("CommandState", "pursue")
				elseif data.repathCooldown == 0 then
					local path, found = UnitPathSystem.findPath(MapRegistry, room.map, part.Position, data.target.Position, movementType)
					if found then
						data.path = path
						data.pathIndex = 1
					end
					data.repathCooldown = 0.6
				end
			end

			local waypoint = data.path and data.path[data.pathIndex]
			if waypoint then
				local targetPosition = movementType == "Aircraft" and Vector3.new(waypoint.X, 6, waypoint.Z) or Vector3.new(waypoint.X, part.Position.Y, waypoint.Z)
				local flatOffset = Vector3.new(targetPosition.X - part.Position.X, 0, targetPosition.Z - part.Position.Z)
				local distance = flatOffset.Magnitude
				if distance <= 1 then
					data.pathIndex += 1
				else
					local step = math.min(moveSpeed * delta, distance)
					local nextPosition = part.Position + flatOffset.Unit * step
					if movementType ~= "Aircraft" and UnitPathSystem.isBlockedDestination(MapRegistry, room.map, nextPosition, "Ground") then
						data.path = {}
						data.pathIndex = 1
						data.repathCooldown = 0.6
					else
						local nextGroundY = MapRegistry:getElevation(room.map, nextPosition.X, nextPosition.Z)
						local targetPos = if movementType == "Aircraft"
							then Vector3.new(nextPosition.X, math.max(6, nextGroundY + 6), nextPosition.Z)
							else Vector3.new(nextPosition.X, nextGroundY + 4, nextPosition.Z)
						moveEntityPart(part, targetPos, flatOffset)
					end
				end
			elseif data.commandState == "patrol" and data.patrolPoint and data.patrolOrigin then
				local atPoint = (part.Position - data.patrolPoint).Magnitude <= 5
				local origin = atPoint and data.patrolPoint or data.patrolOrigin
				local destination = atPoint and data.patrolOrigin or data.patrolPoint
				data.patrolPoint = destination
				data.patrolOrigin = origin
				local path, found = UnitPathSystem.findPath(MapRegistry, room.map, part.Position, destination, movementType)
				data.path = path
				data.pathIndex = 1
				if not found then part:SetAttribute("CommandState", "blocked") end
			elseif data.commandState == "pursue" and not data.target then
				data.commandState = "attack-move"
				part:SetAttribute("CommandState", "attack-move")
			end
		end
	end

	for partA, dataA in entities do
		if partA.Parent and (dataA.owner or dataA.ai) and partA:GetAttribute("Building") == false and not dataA.siegeMode then
			for partB, dataB in entities do
				if partB ~= partA and partB.Parent and (dataB.owner or dataB.ai) and partB:GetAttribute("Building") == false
					and dataA.team == dataB.team then
					local separation = partA.Position - partB.Position
					separation = Vector3.new(separation.X, 0, separation.Z)
					if separation.Magnitude > 0 and separation.Magnitude < 3.5 then
						local push = separation.Unit * ((3.5 - separation.Magnitude) * 0.5)
						local candidate = partA.Position + push
						if dataA.movementType == "Aircraft"
							or not UnitPathSystem.isBlockedDestination(MapRegistry, room.map, candidate, "Ground") then
							local sepGroundY = MapRegistry:getElevation(room.map, candidate.X, candidate.Z)
							local sepPos = if dataA.movementType == "Aircraft"
								then Vector3.new(candidate.X, math.max(6, sepGroundY + 6), candidate.Z)
								else Vector3.new(candidate.X, sepGroundY + 4, candidate.Z)
							moveEntityPart(partA, sepPos)
						end
					end
				end
			end
		end
	end

	if constructionUpdateAccumulator >= UNIT_UPDATE_INTERVAL then
		constructionUpdateAccumulator = 0
		for _, job in constructionJobs do
			if job.player and job.phase == "building" then
				MatchUpdate:FireClient(job.player, {
					type = "ConstructionProgress",
					building = job.buildingId,
					progress = math.clamp(job.elapsed / job.duration, 0, 1),
				})
			end
		end
		for _, job in productionJobs do
			if job.player and job.active and job.producer and job.producer.Parent then
				MatchUpdate:FireClient(job.player, {
					type = "Production",
					buildingId = getRuntimeId(job.producer),
					unitId = job.unitId,
					progress = math.clamp(job.elapsed / job.duration, 0, 1),
					queueSize = tonumber(job.producer:GetAttribute("ProductionQueueSize")) or 1,
				})
			end
		end
	end

	combatAccumulator += delta
	if combatAccumulator >= Combat.COMBAT_UPDATE_INTERVAL then
		combatAccumulator = 0
		table.clear(combatEffects)
		local combatNow = os.clock()
		for attacker, attackerData in entities do
			if attacker.Parent and attacker:GetAttribute("Building") == false
				and attackerData.attackRange and attackerData.attackRange > 0 then
				local acquireRadius = math.max(35, attackerData.attackRange)
				local autoAcquire = attackerData.ai
					or attackerData.siegeMode
					or attackerData.commandState == "attack-move"
					or attackerData.commandState == "patrol"
					or attackerData.commandState == "defend"
					or attackerData.commandState == "stop"
				if autoAcquire and (not attackerData.target or not attackerData.target.Parent) then
					local nearest = nil
					local nearestDistance = math.huge
					for enemy, enemyData in entities do
						if enemy.Parent and isHostileEntities(attackerData, enemyData) then
							local targetMove = enemyData.movementType or "Ground"
							if Combat.canAttackMovement(attackerData.attackCapability, targetMove) then
								local distance = (enemy.Position - attacker.Position).Magnitude
								if distance < nearestDistance and distance <= acquireRadius then
									nearest = enemy
									nearestDistance = distance
								end
							end
						end
					end
					attackerData.target = nearest
					if nearest and not attackerData.siegeMode and attackerData.commandState ~= "stop" then
						attackerData.commandState = "pursue"
					end
				end

				local target = attackerData.target
				if target and target.Parent then
					local targetData = entities[target]
					if targetData and isHostileEntities(attackerData, targetData)
						and targetData.health > 0 then
						local targetMovement = targetData.movementType or "Ground"
						local effectiveAttackSpeed = attackerData.attackSpeed or 1
						if attackerData.stimUntil and combatNow < attackerData.stimUntil then
							effectiveAttackSpeed = effectiveAttackSpeed / 1.5
						end
						local targetExtraRange = if target:GetAttribute("Building") == true then math.max(target.Size.X, target.Size.Z) * 0.48 else 0
						if Combat.canAttackMovement(attackerData.attackCapability, targetMovement)
							and Combat.inRange(attacker.Position, target.Position, attackerData.attackRange + targetExtraRange)
							and Combat.hasLineOfSight(MapRegistry, room.map, attacker.Position, target.Position)
							and Combat.cooldownReady(attackerData.lastAttackTime, effectiveAttackSpeed, combatNow) then
							local elevationHit = Combat.rollHit(attacker.Position, target.Position, random)
							local damage = Combat.calculateDamage(
								attackerData.damage,
								targetData.defense or 0,
								attackerData.weaponType,
								targetData.armorClass,
								elevationHit
							)
							local impactPos = target.Position
							targetData.health = math.max(0, targetData.health - damage)
							Gameplay.updateHealthBar(target, targetData)
							attackerData.lastAttackTime = combatNow
							table.insert(combatEffects, {
								type = "CombatEffect",
								effect = if attackerData.siegeMode then "SiegeSplash" else nil,
								splashRadius = if attackerData.siegeMode then (attackerData.splashRadius or 8) else nil,
								attackerPos = attacker.Position,
								position = impactPos,
								weaponType = attackerData.weaponType,
								damage = damage,
								hit = elevationHit,
								target = target.Name,
							})
							if targetData.health <= 0 then
								local nextKills = (tonumber(attacker:GetAttribute("Kills")) or 0) + 1
								attacker:SetAttribute("Kills", nextKills)
								removeEntity(target, "Death")
							end
							-- Siege Mode AoE splash damage to nearby hostile ground units/buildings
							if attackerData.siegeMode and (attackerData.splashRadius or 0) > 0 and elevationHit then
								local splashTargets: {BasePart} = {}
								for splashPart, splashData in entities do
									if splashPart ~= target and splashPart.Parent and isHostileEntities(attackerData, splashData)
										and splashData.health > 0 and (splashData.movementType or "Ground") ~= "Aircraft" then
										local splashDist = (splashPart.Position - impactPos).Magnitude
										if splashDist <= attackerData.splashRadius then
											table.insert(splashTargets, splashPart)
										end
									end
								end
								for _, splashPart in splashTargets do
									local splashData = entities[splashPart]
									if splashPart.Parent and splashData and splashData.health > 0 then
										local splashDist = (splashPart.Position - impactPos).Magnitude
										local splashDmg = Combat.calculateSplashDamage(
											attackerData.damage,
											splashData.defense or 0,
											attackerData.weaponType,
											splashData.armorClass,
											splashDist,
											attackerData.splashRadius
										)
										if splashDmg > 0 then
											splashData.health = math.max(0, splashData.health - splashDmg)
											Gameplay.updateHealthBar(splashPart, splashData)
											if splashData.health <= 0 then
												local nextKills = (tonumber(attacker:GetAttribute("Kills")) or 0) + 1
												attacker:SetAttribute("Kills", nextKills)
												removeEntity(splashPart, "Death")
											end
										end
									end
								end
							end
						end
					else
						attackerData.target = nil
					end
				end
			end
		end
		if #combatEffects > 0 then
			MatchUpdate:FireAllClients({type = "CombatEffects", effects = combatEffects})
		end
		evaluateMatchOutcome()
	end

	if unitUpdateAccumulator >= UNIT_UPDATE_INTERVAL then
		unitUpdateAccumulator = 0
		for _, player in Players:GetPlayers() do
			local units = {}
			for part, data in entities do
				if part.Parent then
					units[getRuntimeId(part)] = {
						unitId = data.unitId,
						kind = data.kind,
						position = part.Position,
						commandState = data.commandState or "stop",
						health = data.health,
						maxHealth = data.maxHealth,
						team = data.team,
						ownerUserId = data.ownerId or (data.owner and data.owner.UserId or -1),
						building = part:GetAttribute("Building") == true,
					}
				end
			end
			local construction = {}
			for constructionId, job in constructionJobs do
				construction[constructionId] = {
					building = job.buildingId,
					progress = math.clamp(job.elapsed / job.duration, 0, 1),
					ownerUserId = job.ownerId or (job.player and job.player.UserId or -1),
				}
			end
			local production = {}
			for productionId, job in productionJobs do
				production[productionId] = {
					unitId = job.unitId,
					progress = math.clamp(job.elapsed / job.duration, 0, 1),
					active = job.active,
					ownerUserId = job.ownerId or (job.player and job.player.UserId or -1),
				}
			end
			local resources = playerResources[player.UserId]
			snapshotSequence += 1
			local snapshot = Synchronization.makeSnapshot(snapshotSequence, matchId, {
				id = room.id,
				mode = room.mode,
				map = room.map,
				started = room.started,
				hostUserId = room.hostUserId,
				slots = table.clone(room.slots),
				matchEnded = matchEnded,
				matchTerminalReason = matchTerminalReason,
			}, {
				mineral = resources and resources.minerals or 0,
				gas = resources and resources.gas or 0,
				supply = playerSupply(player),
				maxSupply = playerSupplyCap(player),
				construction = construction,
				production = production,
			}, units)
			local previous = lastPlayerSnapshots[player.UserId]
			if not previous then
				MatchUpdate:FireClient(player, {type = "Snapshot", sequence = snapshot.sequence, delta = false, snapshot = snapshot})
			else
				local delta = Synchronization.makeDelta(previous, snapshot)
				delta.delta = true
				MatchUpdate:FireClient(player, {
					type = "Snapshot",
					sequence = delta.sequence,
					delta = true,
					room = delta.room,
					resources = delta.resources,
					unitsChanged = delta.unitsChanged,
					unitsRemoved = delta.unitsRemoved,
				})
			end
			lastPlayerSnapshots[player.UserId] = snapshot
		end
	end
end)

Players.PlayerAdded:Connect(function(player)
	playerChannels[player] = DEFAULT_CHANNEL_NAME
	broadcastChannelRoster(DEFAULT_CHANNEL_NAME)
	if roomManager and ServerRole.assertLobby(serverRole) then roomManager:confirmLocalTeleport(player) end
	if serverRole == "battle" and not battleWorldStarted then
		battleWorldStarted = true
		local teleportData = nil
		local ok, result = pcall(function()
			return TeleportService:GetLocalPlayerTeleportData()
		end)
		if ok and typeof(result) == "table" then teleportData = result end
		local mapId = typeof(teleportData) == "table" and teleportData.map or "LostTemple"
		if typeof(teleportData) == "table" and typeof(teleportData.mapSnapshot) == "table" then
			local installed, installError = MapRegistry:installSnapshot(teleportData.mapSnapshot)
			if not installed then
				warn("Pinned map snapshot rejected: " .. tostring(installError))
			end
		end
		if typeof(teleportData) == "table" and typeof(teleportData.waitingRoom) == "table" then
			room.waitingRoom = teleportData.waitingRoom
			room.mode = teleportData.waitingRoom.mode or room.mode
			room.hostUserId = teleportData.waitingRoom.hostUserId
			playerNameList()
		end
		buildWorld(mapId)
	end
	if disconnectedPlayers[player.UserId] then
		disconnectedPlayers[player.UserId] = nil
		playerResources[player.UserId] = playerResources[player.UserId] or {minerals = 500, gas = 150, reservedSupply = 0}
		for _, slot in room.slots do
			if slot.userId == player.UserId then
				slot.connection = "Connected"
				slot.ready = true
			end
		end
		for _, data in entities do
			if data.reconnectUserId == player.UserId then
				data.owner = player
				data.reconnectUserId = nil
			end
		end
		MatchUpdate:FireClient(player, {type = "Reconnected", grace = Synchronization.DISCONNECT_GRACE_SECONDS})
		diagnostic("INFO", player, "player_reconnected", "disconnect grace cleared")
	end
	if roomManager and roomManager.studioLocalMode == true and RunService:IsStudio() then
		task.defer(function()
			if player.Parent and playerChannels[player] == DEFAULT_CHANNEL_NAME then
				ChannelChat:FireClient(player, {
					type = "System",
					scope = "channel",
					channel = DEFAULT_CHANNEL_NAME,
					text = Localization.t("bnet.studioLocalNotice"),
					color = "#38BDF8",
				})
			end
		end)
	end
	publishRoom()
end)
Players.PlayerRemoving:Connect(function(player)
	local departedChannel = playerChannels[player]
	playerChannels[player] = nil
	if departedChannel then
		broadcastChannelRoster(departedChannel)
	end
	local departedTeam, _ = playerTeam(player)
	if serverRole == "battle" then
		if room.hostUserId == player.UserId then
			matchEnded = true
			room.started = false
			matchTerminalReason = "HostDeparted"
			for _, remaining in Players:GetPlayers() do
				MatchUpdate:FireClient(remaining, {
					type = "MatchEnd",
					outcome = "Draw",
					reason = Synchronization.terminalState("HostDeparted"),
					terminalReason = "HostDeparted",
					elapsed = MatchOutcomes.elapsed(matchStartTime, os.clock()),
				})
			end
			diagnostic("WARN", player, "host_departed", "match cancelled without awarded victory")
		else
			local graceToken = HttpService:GenerateGUID(false)
			disconnectedPlayers[player.UserId] = {
				deadline = os.clock() + Synchronization.DISCONNECT_GRACE_SECONDS,
				team = departedTeam,
				graceToken = graceToken,
			}
			for _, slot in room.slots do
				if slot.userId == player.UserId then
					slot.connection = "Disconnected"
				end
			end
			for _, data in entities do
				if data.owner and data.owner.UserId == player.UserId then
					data.reconnectUserId = player.UserId
				end
			end
			task.delay(Synchronization.DISCONNECT_GRACE_SECONDS, function()
				local record = disconnectedPlayers[player.UserId]
				if not record or record.graceToken ~= graceToken then return end
				disconnectedPlayers[player.UserId] = nil
				surrenderedPlayers[player.UserId] = true
				departedTeams[record.team] = false
				for part, data in entities do
					if data.reconnectUserId == player.UserId then
						removeEntity(part, MatchOutcomes.END_STATES.Departed)
					end
				end
				for worker, trip in gatherTrips do
					if trip and trip.player == player and trip.node and trip.node.Parent and trip.reserved then
						refundGatherReservation(trip.node)
					end
					if trip and trip.player == player then
						gatherTrips[worker] = nil
					end
				end
				for constructionId, job in constructionJobs do
					if job.player == player then
						if job.site and job.site.Parent then job.site:Destroy() end
						entities[job.site] = nil
						constructionJobs[constructionId] = nil
					end
				end
				for productionId, job in productionJobs do
					if job.player == player then
						local resources = playerResources[player.UserId]
						if resources then
							resources.minerals += job.cost
							resources.reservedSupply = math.max(0, (resources.reservedSupply or 0) - (job.supply or 0))
						end
						if job.queue then barracksQueues[job.producer] = nil end
						productionJobs[productionId] = nil
					end
				end
				publishRoom()
				evaluateMatchOutcome()
				diagnostic("WARN", player, "disconnect_grace_expired", "player entities surrendered")
			end)
		end
	else
		surrenderedPlayers[player.UserId] = true
		if roomManager then roomManager:leave(player) end
	end
	room.players[player.UserId] = nil
	chatWindows[player.UserId] = nil
	if serverRole ~= "battle" then
		playerResources[player.UserId] = nil
	end
	publishRoom()
	if serverRole ~= "battle" then evaluateMatchOutcome() end
end)
game:BindToClose(function()
	matchEnded = true
	matchTerminalReason = serverRole == "battle" and "BattleShutdown" or "LobbyShutdown"
	table.clear(disconnectedPlayers)
	table.clear(commandWindows)
	table.clear(commandSequences)
	table.clear(constructionJobs)
	table.clear(productionJobs)
	table.clear(gatherTrips)
	table.clear(buildingRallyPoints)
	table.clear(playerChannels)
	table.clear(channelHistories)
	table.clear(channelLastActive)
	MapRenderer.clear(matchFolder)
	matchFolder = nil
	if roomManager then
		for _, player in Players:GetPlayers() do
			roomManager:leave(player)
		end
	end
end)
publishRoom()

task.defer(publishRoom)
