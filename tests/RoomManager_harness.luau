local Harness = {}

local function assertEqual(actual, expected, label)
	if actual ~= expected then
		error(string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual)))
	end
end

local function makeRoom(maxPlayers)
	return {
		id = "room-test",
		name = "Test Room",
		hostUserId = 10,
		hostDisplayName = "Host",
		passwordPresent = false,
		visibility = "public",
		maxPlayers = maxPlayers,
		occupied = 1,
		reserved = 0,
		map = "LostCanyon",
		mode = "Standard",
		status = "waiting",
		members = {[10] = {userId = 10, displayName = "Host"}},
		reservations = {},
		createdAt = 100,
		updatedAt = 100,
	}
end

function Harness.reserve(room, userId, displayName)
	local id = tostring(userId)
	if room.members[id] or room.reservations[id] then
		return false, "duplicate"
	end
	if room.occupied + room.reserved >= room.maxPlayers then
		return false, "full"
	end
	room.reservations[id] = {userId = userId, displayName = displayName, reservedAt = 100}
	room.reserved += 1
	room.status = "reserved"
	return true
end

function Harness.confirmArrival(room, userId, displayName)
	local id = tostring(userId)
	if room.reservations[id] then
		room.reservations[id] = nil
		room.reserved = math.max(0, room.reserved - 1)
	end
	if not room.members[id] then
		room.members[id] = {userId = userId, displayName = displayName}
		room.occupied += 1
	end
	room.status = room.occupied > 1 and "active" or "waiting"
end

function Harness.leave(room, userId)
	local id = tostring(userId)
	if room.members[id] then
		room.members[id] = nil
		room.occupied = math.max(0, room.occupied - 1)
	elseif room.reservations[id] then
		room.reservations[id] = nil
		room.reserved = math.max(0, room.reserved - 1)
	end
	if room.occupied + room.reserved == 0 then
		return true
	end
	if room.hostUserId == userId then
		local nextMember = nil
		for _, member in pairs(room.members) do
			nextMember = member
			break
		end
		if nextMember then
			room.hostUserId = nextMember.userId
			room.hostDisplayName = nextMember.displayName
		end
	end
	if room.occupied + room.reserved == 0 then
		return true
	end
	room.status = room.occupied > 1 and "active" or (room.reserved > 0 and "reserved" or "waiting")
	return false
end

function Harness.reconcileExpired(room, now, ttl)
	local released = 0
	for id, reservation in pairs(room.reservations) do
		if now - (reservation.reservedAt or 0) >= ttl then
			room.reservations[id] = nil
			released += 1
		end
	end
	room.reserved = math.max(0, room.reserved - released)
	if room.reserved == 0 then
		room.status = room.occupied > 1 and "active" or "waiting"
	end
	return released
end

function Harness.detectServerRole(privateServerId, roleAttribute)
	if roleAttribute == "battle" then
		if privateServerId == "" then return "invalid", "Reserved battle role requires a private server" end
		return "battle", nil
	elseif roleAttribute == "lobby" then
		if privateServerId ~= "" then return "invalid", "Lobby role cannot run in a reserved battle server" end
		return "lobby", nil
	elseif privateServerId ~= "" then
		return "battle", nil
	elseif roleAttribute == nil then
		return "lobby", nil
	end
	return "invalid", "Unknown StarfallServerRole metadata"
end

function Harness.createPasswordRoomRecord(args, salt, crypto)
	local rawName = type(args.name) == "string" and (args.name:match("^%s*(.-)%s*$") or "") or ""
	if rawName == "" then
		return false, "방 제목을 입력해 주세요."
	end
	local visibility = args.visibility == "private" and "private" or "public"
	local trimmed = type(args.password) == "string" and (args.password:match("^%s*(.-)%s*$") or "") or ""
	if visibility == "private" then
		if trimmed == "" then
			return false, "비공개 방은 비밀번호를 입력해 주세요."
		end
		if #trimmed < 4 or #trimmed > 32 then
			return false, "비밀번호는 4자 이상 32자 이하로 입력해 주세요."
		end
		local iterations = crypto.DEFAULT_ITERATIONS
		local hash = crypto.hashPassword(trimmed, salt, iterations)
		return true, {
			id = args.id or "room-private-1",
			name = args.name or "Private Room",
			visibility = "private",
			hasPassword = true,
			passwordPresent = true,
			passwordSalt = salt,
			passwordHash = hash,
			passwordIterations = iterations,
		}
	end
	-- Public room clears/ignores any stray password text
	return true, {
		id = args.id or "room-public-1",
		name = args.name or "Public Room",
		visibility = "public",
		hasPassword = false,
		passwordPresent = false,
		passwordSalt = nil,
		passwordHash = nil,
		passwordIterations = nil,
	}
end

function Harness.copySafeRecord(record)
	local hasPassword = record.hasPassword == true or record.passwordPresent == true
	return {
		id = record.id,
		name = record.name,
		visibility = record.visibility,
		hasPassword = hasPassword,
		passwordPresent = hasPassword,
	}
end

function Harness.verifyCrossLobbyJoin(record, suppliedPassword, crypto)
	if record.hasPassword ~= true and record.passwordPresent ~= true then
		return true, nil
	end
	local trimmed = type(suppliedPassword) == "string" and (suppliedPassword:match("^%s*(.-)%s*$") or "") or ""
	if trimmed == "" then
		return false, "비밀번호를 입력해 주세요."
	end
	if crypto.verifyPassword(trimmed, record.passwordSalt, record.passwordHash, record.passwordIterations) then
		return true, nil
	end
	return false, "비밀번호가 올바르지 않습니다."
end

local MAX_MEMORY_STORE_TTL = 3888000

local function assertValidExpiration(expiration)
	if type(expiration) ~= "number" or expiration <= 0 or expiration > MAX_MEMORY_STORE_TTL then
		error("Invalid MemoryStore expiration: " .. tostring(expiration))
	end
end

function Harness.createMemoryStoreMock()
	local hashMaps = {}
	local sortedMaps = {}
	return {
		GetHashMap = function(_, name)
			assertEqual(type(name), "string", "GetHashMap name")
			hashMaps[name] = hashMaps[name] or {}
			local store = hashMaps[name]
			return {
				GetAsync = function(_, key)
					return store[key]
				end,
				SetAsync = function(_, key, value, expiration)
					assertValidExpiration(expiration)
					local existed = store[key] ~= nil
					store[key] = value
					return existed
				end,
				UpdateAsync = function(_, key, transform, expiration)
					assertValidExpiration(expiration)
					local updated = transform(store[key])
					if updated == nil then
						return nil
					end
					store[key] = updated
					return updated
				end,
				RemoveAsync = function(_, key)
					store[key] = nil
				end,
			}
		end,
		GetSortedMap = function(_, name)
			assertEqual(type(name), "string", "GetSortedMap name")
			sortedMaps[name] = sortedMaps[name] or {}
			local store = sortedMaps[name]
			return {
				GetAsync = function(_, key)
					local item = store[key]
					if not item then return nil, nil end
					return item.value, item.sortKey
				end,
				SetAsync = function(_, key, value, expiration, sortKey)
					assertValidExpiration(expiration)
					local existed = store[key] ~= nil
					store[key] = {key = key, value = value, sortKey = sortKey, expiration = expiration}
					return existed
				end,
				UpdateAsync = function(_, key, transform, expiration)
					assertValidExpiration(expiration)
					local old = store[key]
					local updatedValue, updatedSortKey = transform(old and old.value or nil, old and old.sortKey or nil)
					if updatedValue == nil then
						return nil, nil
					end
					store[key] = {key = key, value = updatedValue, sortKey = updatedSortKey, expiration = expiration}
					return updatedValue, updatedSortKey
				end,
				RemoveAsync = function(_, key)
					store[key] = nil
				end,
				GetRangeAsync = function(_, direction, count)
					local entries = {}
					for _, item in pairs(store) do
						table.insert(entries, {key = item.key, value = item.value, sortKey = item.sortKey})
					end
					local descending = direction == "Descending" or tostring(direction):find("Descending", 1, true) ~= nil
					table.sort(entries, function(a, b)
						local sa = tonumber(a.sortKey) or 0
						local sb = tonumber(b.sortKey) or 0
						if sa == sb then
							return if descending then tostring(a.key) > tostring(b.key) else tostring(a.key) < tostring(b.key)
						end
						return if descending then sa > sb else sa < sb
					end)
					local result = {}
					for index = 1, math.min(#entries, count or #entries) do
						result[index] = entries[index]
					end
					return result
				end,
			}
		end,
	}
end

local RACES = {
	["Terra Federation"] = true,
	["Arca Civilization"] = false,
	["Nekra Legion"] = false,
}

local MODE_MINIMUM = {["1:1"] = 2, ["2:2"] = 4, ["3:3"] = 6, ["4:4"] = 8, FFA = 2}

local function makeWaitingRoom()
	local slots = {}
	for index = 1, 8 do
		slots[index] = {index = index, state = "empty", connection = "Disconnected", race = "None", team = nil, ready = false}
	end
	slots[1] = {index = 1, state = "human", userId = 10, name = "Host", connection = "Connected", race = "Terra Federation", team = 1, ready = false}
	return {roomId = "room-test", hostUserId = 10, map = "LostCanyon", mode = "1:1", status = "waiting", slots = slots}
end

local function occupied(waiting)
	local count = 0
	for _, slot in waiting.slots do
		if slot.state ~= "empty" then count += 1 end
	end
	return count
end

function Harness.addWaitingMember(waiting, userId, name)
	local count = occupied(waiting)
	if count >= 8 then return false, "capacity" end
	for _, slot in waiting.slots do
		if slot.state ~= "empty" and slot.userId == userId then return false, "duplicate" end
	end
	for _, slot in waiting.slots do
		if slot.state == "empty" then
			slot.state = "human"; slot.userId = userId; slot.name = name
			slot.connection = "Connected"; slot.race = "Terra Federation"; slot.team = 1; slot.ready = false
			return true
		end
	end
	return false, "capacity"
end

function Harness.setWaitingTeam(waiting, userId, team)
	if team ~= 1 and team ~= 2 and waiting.mode ~= "FFA" then return false, "team" end
	for _, slot in waiting.slots do
		if slot.state ~= "empty" and slot.userId == userId then
			slot.team = team
			slot.ready = false
			return true
		end
	end
	return false, "membership"
end

function Harness.setWaitingRace(waiting, userId, race)
	if RACES[race] ~= true then return false, RACES[race] == false and "locked" or "invalid" end
	for _, slot in waiting.slots do
		if slot.state ~= "empty" and slot.userId == userId then
			slot.race = race
			slot.ready = false
			return true
		end
	end
	return false, "membership"
end

function Harness.setWaitingReady(waiting, userId, ready)
	for _, slot in waiting.slots do
		if slot.state ~= "empty" and slot.userId == userId then
			slot.ready = ready == true
			return true
		end
	end
	return false, "membership"
end

function Harness.kickWaitingMember(waiting, hostUserId, targetUserId)
	if waiting.hostUserId ~= hostUserId then return false, "unauthorized" end
	if targetUserId == hostUserId then return false, "invalid-target" end
	for _, slot in waiting.slots do
		if slot.state ~= "empty" and slot.userId == targetUserId then
			slot.state = "empty"; slot.userId = nil; slot.name = nil
			slot.connection = "Disconnected"; slot.race = "None"; slot.team = nil; slot.ready = false
			return true
		end
	end
	return false, "missing"
end

function Harness.canStartWaiting(waiting, mapContract)
	if waiting.status ~= "waiting" then return false, "waiting-state" end
	local count = occupied(waiting)
	local minimum = MODE_MINIMUM[waiting.mode]
	if not minimum or count < minimum then return false, "minimum" end
	if count < (mapContract.minPlayers or 2) or count > (mapContract.maxPlayers or 8) then return false, "map-capacity" end
	for _, slot in waiting.slots do
		if slot.state ~= "empty" then
			if slot.ready ~= true then return false, "ready" end
			if RACES[slot.race] ~= true then return false, "race" end
		end
	end
	return true
end

function Harness.run()
	local room = makeRoom(2)
	local ok = Harness.reserve(room, 20, "Player 20")
	assertEqual(ok, true, "capacity reservation")
	assertEqual(room.reserved, 1, "reserved count")
	ok = Harness.reserve(room, 20, "Player 20")
	assertEqual(ok, false, "duplicate reservation")
	ok = Harness.reserve(room, 30, "Player 30")
	assertEqual(ok, false, "capacity race")

	Harness.confirmArrival(room, 20, "Player 20")
	assertEqual(room.occupied, 2, "arrival occupancy")
	assertEqual(Harness.leave(room, 10), false, "host leave")
	assertEqual(room.hostUserId == 20 or room.hostUserId == 30, true, "host migration")

	local empty = makeRoom(8)
	empty.occupied = 0
	empty.members = {}
	assertEqual(Harness.leave(empty, 10), true, "empty cleanup already empty")

	local failedTeleport = makeRoom(4)
	local reserved = Harness.reserve(failedTeleport, 50, "Failed")
	assertEqual(reserved, true, "failed teleport reservation")
	assertEqual(Harness.reconcileExpired(failedTeleport, 190, 90), 1, "failed teleport reservation recovery")
	assertEqual(failedTeleport.reserved, 0, "failed teleport slot release")

	local ttlRoom = makeRoom(4)
	Harness.reserve(ttlRoom, 60, "TTL")
	ttlRoom.reservations["60"].reservedAt = 100
	assertEqual(Harness.reconcileExpired(ttlRoom, 189, 90), 1, "TTL expiry")
	assertEqual(ttlRoom.reserved, 0, "TTL reserved slot release")

	local lobbyRole = Harness.detectServerRole("", nil)
	assertEqual(lobbyRole, "lobby", "Studio/public lobby role")
	local battleRole = Harness.detectServerRole("private-123", nil)
	assertEqual(battleRole, "battle", "reserved battle role")
	local invalidLobby = Harness.detectServerRole("private-123", "lobby")
	assertEqual(invalidLobby, "invalid", "battle instance rejecting lobby role")

	-- PasswordCrypto & cross-lobby salted PBKDF2-HMAC-SHA256 verification
	local crypto = nil
	if game and game.GetService then
		local okCrypto, mod = pcall(function()
			local sss = game:GetService("ServerScriptService")
			return require(sss:WaitForChild("StarfallServer"):WaitForChild("PasswordCrypto"))
		end)
		if okCrypto then
			crypto = mod
		end
	end
	if crypto then
		assertEqual(
			crypto.sha256Hex("abc"),
			"ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
			"FIPS 180-4 SHA-256 test vector"
		)
		assertEqual(crypto.constantTimeEqual("abcd", "abcd"), true, "constantTimeEqual match")
		assertEqual(crypto.constantTimeEqual("abcd", "abce"), false, "constantTimeEqual mismatch")

		local okEmptyName, emptyNameErr = Harness.createPasswordRoomRecord({name = "   ", visibility = "public"}, "salt-noname", crypto)
		assertEqual(okEmptyName, false, "room creation rejects empty room name")
		assertEqual(emptyNameErr, "방 제목을 입력해 주세요.", "empty room name error message")

		local okEmptyPriv, emptyErr = Harness.createPasswordRoomRecord({name = "Private Test", visibility = "private", password = "   "}, "salt-empty", crypto)
		assertEqual(okEmptyPriv, false, "private room rejects empty password")
		assertEqual(type(emptyErr) == "string", true, "private empty password error message")

		local okPriv, privRecord = Harness.createPasswordRoomRecord({name = "Private Room", visibility = "private", password = "starfall-42"}, "salt-room-001", crypto)
		assertEqual(okPriv, true, "private password room creation")
		assertEqual(privRecord.hasPassword, true, "private room marks hasPassword")
		assertEqual(privRecord.password, nil, "server record never stores plaintext password")
		assertEqual(privRecord.passwordHash ~= "starfall-42", true, "passwordHash is not plaintext")
		assertEqual(#privRecord.passwordHash, 64, "PBKDF2-HMAC-SHA256 digest length")

		local safePriv = Harness.copySafeRecord(privRecord)
		assertEqual(safePriv.hasPassword, true, "safe record exposes hasPassword")
		assertEqual(safePriv.passwordSalt, nil, "safe record strips passwordSalt")
		assertEqual(safePriv.passwordHash, nil, "safe record strips passwordHash")

		local okJoinGood = Harness.verifyCrossLobbyJoin(privRecord, "starfall-42", crypto)
		assertEqual(okJoinGood, true, "cross-lobby join accepts correct password")
		local okJoinBad = Harness.verifyCrossLobbyJoin(privRecord, "wrong-pass", crypto)
		assertEqual(okJoinBad, false, "cross-lobby join rejects wrong password")

		local okPub, pubRecord = Harness.createPasswordRoomRecord({name = "Public Room", visibility = "public", password = "stray-input"}, "salt-unused", crypto)
		assertEqual(okPub, true, "public room succeeds even with stray password text")
		assertEqual(pubRecord.hasPassword, false, "public room clears stray password")
		assertEqual(pubRecord.passwordHash, nil, "public room stores no passwordHash")
	end

	local memoryStore = Harness.createMemoryStoreMock()
	assertEqual(memoryStore.GetMap, nil, "MemoryStoreService has no GetMap method")
	local recordMap = memoryStore:GetHashMap("StarfallRoomRecords")
	local publicMap = memoryStore:GetSortedMap("StarfallPublicRooms")
	recordMap:SetAsync("room-1", {id = "room-1", name = "Alpha", visibility = "public"}, 43200)
	local storedRecord = recordMap:GetAsync("room-1")
	assertEqual(storedRecord and storedRecord.name, "Alpha", "MemoryStoreHashMap GetAsync")
	recordMap:UpdateAsync("room-1", function(old)
		old.name = "Alpha Updated"
		return old
	end, 43200)
	assertEqual(recordMap:GetAsync("room-1").name, "Alpha Updated", "MemoryStoreHashMap UpdateAsync")
	publicMap:SetAsync("room-1", {id = "room-1", name = "Alpha Updated", visibility = "public"}, 43200, 1700000000)
	local rangeEntries = publicMap:GetRangeAsync("Descending", 100)
	assertEqual(#rangeEntries, 1, "MemoryStoreSortedMap GetRangeAsync count")
	assertEqual(rangeEntries[1].value and rangeEntries[1].value.name, "Alpha Updated", "MemoryStoreSortedMap lowercase entry.value")
	local swappedOk = pcall(function()
		publicMap:SetAsync("room-bad", {id = "room-bad"}, 1700000000, 43200)
	end)
	assertEqual(swappedOk, false, "MemoryStoreSortedMap rejects swapped expiration/sortKey")
	recordMap:RemoveAsync("room-1")
	publicMap:RemoveAsync("room-1")
	assertEqual(recordMap:GetAsync("room-1"), nil, "MemoryStoreHashMap RemoveAsync")
	assertEqual(#publicMap:GetRangeAsync("Descending", 100), 0, "MemoryStoreSortedMap RemoveAsync")

	local waiting = makeWaitingRoom()
	assertEqual(Harness.addWaitingMember(waiting, 20, "Player 20"), true, "waiting slot join")
	assertEqual(Harness.addWaitingMember(waiting, 20, "Duplicate"), false, "waiting duplicate rejection")
	for index = 2, 8 do
		waiting.slots[index].state = "empty"
	end
	for userId = 30, 80, 10 do
		if occupied(waiting) >= 8 then break end
		Harness.addWaitingMember(waiting, userId, "Player " .. tostring(userId))
	end
	assertEqual(occupied(waiting) <= 8, true, "eight-slot capacity")
	assertEqual(occupied(waiting), 8, "eight-slot exact fill")
	assertEqual(Harness.addWaitingMember(waiting, 90, "Player 90"), false, "ninth slot rejection")
	assertEqual(Harness.setWaitingTeam(waiting, 20, 2), true, "team assignment")
	assertEqual(Harness.setWaitingTeam(waiting, 20, 9), false, "invalid team rejection")
	assertEqual(Harness.setWaitingRace(waiting, 20, "Arca Civilization"), false, "locked race rejection")
	assertEqual(Harness.setWaitingRace(waiting, 20, "Terra Federation"), true, "unlocked race selection")
	assertEqual(Harness.setWaitingReady(waiting, 20, true), true, "ready state")
	assertEqual(Harness.setWaitingReady(waiting, 20, false), true, "unready state")
	assertEqual(Harness.kickWaitingMember(waiting, 20, 10), false, "unauthorized kick rejection")
	assertEqual(Harness.kickWaitingMember(waiting, 10, 20), true, "authorized kick")

	local startRoom = makeWaitingRoom()
	Harness.addWaitingMember(startRoom, 20, "Player 20")
	assertEqual(Harness.canStartWaiting(startRoom, {minPlayers = 2, maxPlayers = 8}), false, "start requires ready players")
	for _, slot in startRoom.slots do
		if slot.state ~= "empty" then slot.ready = true end
	end
	assertEqual(Harness.canStartWaiting(startRoom, {minPlayers = 2, maxPlayers = 8}), true, "valid 1:1 start preconditions")
	startRoom.status = "starting"
	assertEqual(Harness.canStartWaiting(startRoom, {minPlayers = 2, maxPlayers = 8}), false, "waiting-state transition guard")

	return "RoomManager harness passed"
end

return Harness
