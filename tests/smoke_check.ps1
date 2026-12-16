$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
$required = @(
    "default.project.json",
    "build-place.ps1",
    "AGENTS.md",
    "DEVLOG.md",
    "README.md",
    "2D_ASSET_REQUEST_LIST.md",
    "src\ReplicatedStorage\Shared\AssetCatalog.luau",
    "src\ReplicatedStorage\Shared\AssetRegistry.luau",
    "src\ReplicatedStorage\Shared\EntityVisuals.luau",
    "src\ReplicatedStorage\Shared\Localization.luau",
    "src\ReplicatedStorage\Shared\FactionRegistry.luau",
    "src\ReplicatedStorage\Shared\Combat.luau",
    "src\ReplicatedStorage\Shared\GameRules.luau",
    "src\ReplicatedStorage\Shared\WaitingRoom.luau",
    "src\ReplicatedStorage\Shared\CommandSystem.luau",
    "src\ReplicatedStorage\Shared\MapRegistry.luau",
    "src\ReplicatedStorage\Shared\MapRenderer.luau",
    "src\ReplicatedStorage\Shared\Maps\LostTemple.luau",
    "src\ReplicatedStorage\Shared\Maps\LostCanyon.luau",
    "src\ReplicatedStorage\Shared\Maps\FastInfinite.luau",
    "src\ReplicatedStorage\Shared\Maps\Plains2v2.luau",
    "src\ServerScriptService\Main.server.luau",
    "src\ServerScriptService\PasswordCrypto.luau",
    "src\ServerScriptService\RoomManager.luau",
    "src\ServerScriptService\ServerRole.luau",
    "tests\RoomManager_harness.luau",
    "tests\Stage4_harness.luau",
    "tests\Stage5_harness.luau",
    "tests\Stage6_harness.luau",
    "src\ReplicatedStorage\Shared\TerraEconomy.luau",
    "src\ReplicatedStorage\Shared\TerraUnits.luau",
    "src\ReplicatedStorage\Shared\UnitPathSystem.luau",
    "src\StarterPlayerScripts\UITheme.luau",
    "src\StarterPlayerScripts\Main.client.luau",
    "tests\Stage7_harness.luau",
    "src\ReplicatedStorage\Shared\MatchOutcomes.luau",
    "tests\Stage8_harness.luau",
    "src\ReplicatedStorage\Shared\Synchronization.luau",
    "tests\Stage9_harness.luau",
    "src\ServerScriptService\AdminAllowlist.luau",
    "src\ServerScriptService\MapAdminService.luau",
    "src\ServerScriptService\AICommander.luau",
    "tests\Stage10_harness.luau"
)

foreach ($relative in $required) {
    if (-not (Test-Path (Join-Path $root $relative))) {
        throw "Missing required file: $relative"
    }
}

$place = Join-Path $root "StarfallCommand.rbxlx"
if (-not (Test-Path $place)) {
    throw "Place file missing"
}

$text = Get-Content $place -Raw -Encoding UTF8
if (-not $text.StartsWith("<roblox")) {
    throw "Place output is not Roblox XML"
}
$null = [xml]$text
foreach ($packagedName in @("AssetCatalog", "AssetRegistry", "EntityVisuals", "Localization", "PasswordCrypto", "AICommander", "UITheme", "GameRules", "LostTemple", "LostCanyon", "FastInfinite", "Plains2v2", "MapRegistry", "MapRenderer", "TerraEconomy", "TerraUnits", "UnitPathSystem", "Synchronization")) {
    if (-not $text.Contains($packagedName)) {
        throw "Place XML is missing packaged source: $packagedName"
    }
}
if (([regex]::Matches($text, '<string name="Name">Main</string>')).Count -lt 2) {
    throw "Place XML is missing the server and client scripts"
}

$server = Get-Content (Join-Path $root "src\ServerScriptService\Main.server.luau") -Raw -Encoding UTF8
$client = Get-Content (Join-Path $root "src\StarterPlayerScripts\Main.client.luau") -Raw -Encoding UTF8
$roomManager = Get-Content (Join-Path $root "src\ServerScriptService\RoomManager.luau") -Raw -Encoding UTF8
$passwordCrypto = Get-Content (Join-Path $root "src\ServerScriptService\PasswordCrypto.luau") -Raw -Encoding UTF8
$localization = Get-Content (Join-Path $root "src\ReplicatedStorage\Shared\Localization.luau") -Raw -Encoding UTF8
$serverRole = Get-Content (Join-Path $root "src\ServerScriptService\ServerRole.luau") -Raw -Encoding UTF8
$roomHarness = Get-Content (Join-Path $root "tests\RoomManager_harness.luau") -Raw -Encoding UTF8
$rules = Get-Content (Join-Path $root "src\ReplicatedStorage\Shared\GameRules.luau") -Raw -Encoding UTF8
$waitingRoom = Get-Content (Join-Path $root "src\ReplicatedStorage\Shared\WaitingRoom.luau") -Raw -Encoding UTF8
$commandSystem = Get-Content (Join-Path $root "src\ReplicatedStorage\Shared\CommandSystem.luau") -Raw -Encoding UTF8
$stage4Harness = Get-Content (Join-Path $root "tests\Stage4_harness.luau") -Raw -Encoding UTF8
$mapRegistry = Get-Content (Join-Path $root "src\ReplicatedStorage\Shared\MapRegistry.luau") -Raw -Encoding UTF8
$mapRenderer = Get-Content (Join-Path $root "src\ReplicatedStorage\Shared\MapRenderer.luau") -Raw -Encoding UTF8
$lostTemple = Get-Content (Join-Path $root "src\ReplicatedStorage\Shared\Maps\LostTemple.luau") -Raw -Encoding UTF8
$plains = Get-Content (Join-Path $root "src\ReplicatedStorage\Shared\Maps\Plains2v2.luau") -Raw -Encoding UTF8
$stage5Harness = Get-Content (Join-Path $root "tests\Stage5_harness.luau") -Raw -Encoding UTF8
$terraEconomy = Get-Content (Join-Path $root "src\ReplicatedStorage\Shared\TerraEconomy.luau") -Raw -Encoding UTF8
$stage6Harness = Get-Content (Join-Path $root "tests\Stage6_harness.luau") -Raw -Encoding UTF8
$terraUnits = Get-Content (Join-Path $root "src\ReplicatedStorage\Shared\TerraUnits.luau") -Raw -Encoding UTF8
$unitPathSystem = Get-Content (Join-Path $root "src\ReplicatedStorage\Shared\UnitPathSystem.luau") -Raw -Encoding UTF8
$stage7Harness = Get-Content (Join-Path $root "tests\Stage7_harness.luau") -Raw -Encoding UTF8
$combat = Get-Content (Join-Path $root "src\ReplicatedStorage\Shared\Combat.luau") -Raw -Encoding UTF8
$matchOutcomes = Get-Content (Join-Path $root "src\ReplicatedStorage\Shared\MatchOutcomes.luau") -Raw -Encoding UTF8
$stage8Harness = Get-Content (Join-Path $root "tests\Stage8_harness.luau") -Raw -Encoding UTF8
$synchronization = Get-Content (Join-Path $root "src\ReplicatedStorage\Shared\Synchronization.luau") -Raw -Encoding UTF8
$stage9Harness = Get-Content (Join-Path $root "tests\Stage9_harness.luau") -Raw -Encoding UTF8
$adminAllowlist = Get-Content (Join-Path $root "src\ServerScriptService\AdminAllowlist.luau") -Raw -Encoding UTF8
$mapAdminService = Get-Content (Join-Path $root "src\ServerScriptService\MapAdminService.luau") -Raw -Encoding UTF8
$stage10Harness = Get-Content (Join-Path $root "tests\Stage10_harness.luau") -Raw -Encoding UTF8
$assetCatalog = Get-Content (Join-Path $root "src\ReplicatedStorage\Shared\AssetCatalog.luau") -Raw -Encoding UTF8
$uiTheme = Get-Content (Join-Path $root "src\StarterPlayerScripts\UITheme.luau") -Raw -Encoding UTF8
$entityVisuals = Get-Content (Join-Path $root "src\ReplicatedStorage\Shared\EntityVisuals.luau") -Raw -Encoding UTF8
$aiCommander = Get-Content (Join-Path $root "src\ServerScriptService\AICommander.luau") -Raw -Encoding UTF8
$projectJson = Get-Content (Join-Path $root "default.project.json") -Raw -Encoding UTF8
$assetRequestDoc = Get-Content (Join-Path $root "2D_ASSET_REQUEST_LIST.md") -Raw -Encoding UTF8
$checks = @(
    @{Source = $client; Needle = "TextChatService"; Name = "TextChatService non-blocking lobby chat listener"},
    @{Source = $client; Needle = "ChannelChat:FireServer"; Name = "immediate ChannelChat server-relay send"},
    @{Source = $client; Needle = "ChannelChat.OnClientEvent"; Name = "immediate ChannelChat client receive"},
    @{Source = $server; Needle = 'local ChannelChat = getRemote("ChannelChat")'; Name = "server ChannelChat RemoteEvent bootstrap"},
    @{Source = $server; Needle = "ChannelChat.OnServerEvent"; Name = "server ChannelChat relay handler"},
    @{Source = $server; Needle = "TextService:FilterStringAsync"; Name = "live-server TextService chat filtering"},
    @{Source = $roomManager; Needle = "createStudioMockHashMap"; Name = "Studio local mock HashMap fallback"},
    @{Source = $roomManager; Needle = "createStudioMockSortedMap"; Name = "Studio local mock SortedMap fallback"},
    @{Source = $roomManager; Needle = "studioLocalMode"; Name = "Studio local room fallback mode"},
    @{Source = $localization; Needle = "bnet.studioLocalNotice"; Name = "Korean Studio local test mode chat notice"},
    @{Source = $client; Needle = "LobbyRefresh"; Name = "lobby refresh control"},
    @{Source = $client; Needle = 't("lobby.roomsHeader")'; Name = "game room lobby section"},
    @{Source = $client; Needle = 't("lobby.socialHeader")'; Name = "friends and players section"},
    @{Source = $client; Needle = "LobbyChat"; Name = "lobby chat section"},
    @{Source = $client; Needle = "ViewportSize"; Name = "responsive viewport layout"},
    @{Source = $client; Needle = 't("create.title")'; Name = "create-room UI callback"},
    @{Source = $client; Needle = 't("lobby.joinRoom")'; Name = "join-room UI callback"},
    @{Source = $client; Needle = 't("password.title")'; Name = "password prompt"},
    @{Source = $client; Needle = 't("lobby.emptyOnly")'; Name = "empty-room filter"},
    @{Source = $roomManager; Needle = "MemoryStoreService"; Name = "MemoryStore room authority"},
    @{Source = $roomManager; Needle = "MemoryStoreService:GetSortedMap("; Name = "valid MemoryStoreSortedMap API"},
    @{Source = $roomManager; Needle = "MemoryStoreService:GetHashMap("; Name = "valid MemoryStoreHashMap API"},
    @{Source = $roomManager; Needle = "self.publicMap:SetAsync(record.id, copySafeRecord(record), ROOM_TTL, now())"; Name = "MemoryStoreSortedMap expiration before sortKey"},
    @{Source = $roomManager; Needle = "entry.value"; Name = "MemoryStoreSortedMap lowercase entry.value"},
    @{Source = $roomHarness; Needle = "GetHashMap"; Name = "MemoryStoreHashMap harness mock"},
    @{Source = $roomHarness; Needle = "GetSortedMap"; Name = "MemoryStoreSortedMap harness mock"},
    @{Source = $roomHarness; Needle = "MemoryStoreService has no GetMap method"; Name = "MemoryStoreService GetMap regression harness"},
    @{Source = $server; Needle = "sendRoomError"; Name = "structured server room error delivery"},
    @{Source = $server; Needle = 'type = "RoomError"'; Name = "RoomError remote payload type"},
    @{Source = $client; Needle = "Enum.ZIndexBehavior.Sibling"; Name = "Sibling ZIndexBehavior for modal overlays"},
    @{Source = $client; Needle = "RoomErrorOverlay"; Name = "dedicated room error popup"},
    @{Source = $client; Needle = "RoomErrorMessage"; Name = "readable room error popup body"},
    @{Source = $client; Needle = "CloseRoomError"; Name = "room error popup close control"},
    @{Source = $client; Needle = "showRoomError"; Name = "client room error display helper"},
    @{Source = $client; Needle = "roomErrorOverlay.Visible = false"; Name = "room error popup dismiss handler"},
    @{Source = $passwordCrypto; Needle = "function PasswordCrypto.sha256Hex"; Name = "PasswordCrypto SHA-256 export"},
    @{Source = $passwordCrypto; Needle = "function PasswordCrypto.hmacSha256Raw"; Name = "PasswordCrypto HMAC-SHA256 export"},
    @{Source = $passwordCrypto; Needle = "function PasswordCrypto.constantTimeEqual"; Name = "PasswordCrypto constant-time compare"},
    @{Source = $passwordCrypto; Needle = "function PasswordCrypto.hashPassword"; Name = "PasswordCrypto PBKDF2 hashPassword export"},
    @{Source = $passwordCrypto; Needle = "function PasswordCrypto.verifyPassword"; Name = "PasswordCrypto PBKDF2 verifyPassword export"},
    @{Source = $passwordCrypto; Needle = "PasswordCrypto.DEFAULT_ITERATIONS = 1000"; Name = "PasswordCrypto PBKDF2 default iterations"},
    @{Source = $roomManager; Needle = "PasswordCrypto.hashPassword"; Name = "RoomManager salted PBKDF2 hashing on create"},
    @{Source = $roomManager; Needle = "PasswordCrypto.verifyPassword"; Name = "RoomManager cross-lobby PBKDF2 verification on join"},
    @{Source = $roomManager; Needle = "passwordSalt = passwordSalt"; Name = "RoomManager stores per-room salt in server record"},
    @{Source = $roomManager; Needle = "passwordHash = passwordHash"; Name = "RoomManager stores derived hash in server record"},
    @{Source = $roomManager; Needle = "self.passwordAttempts"; Name = "RoomManager per-player wrong-password throttling"},
    @{Source = $roomHarness; Needle = "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"; Name = "SHA-256 test vector in RoomManager harness"},
    @{Source = $roomHarness; Needle = "safe record strips passwordHash"; Name = "copySafeRecord strips passwordHash harness"},
    @{Source = $roomHarness; Needle = "public room clears stray password"; Name = "public room clears stray password harness"},
    @{Source = $localization; Needle = 'Localization.DEFAULT_LANGUAGE = "ko"'; Name = "Localization default Korean locale"},
    @{Source = $localization; Needle = 'en = {'; Name = "Localization English extensibility dictionary"},
    @{Source = $localization; Needle = 'function Localization.setLanguage'; Name = "Localization runtime language switching"},
    @{Source = $localization; Needle = '스타폴 커맨드'; Name = "Korean title localization"},
    @{Source = $localization; Needle = '활성 게임방 목록'; Name = "Korean lobby rooms localization"},
    @{Source = $localization; Needle = '방 만들기'; Name = "Korean create room localization"},
    @{Source = $localization; Needle = '출격 대기실'; Name = "Korean waiting room localization"},
    @{Source = $localization; Needle = '미네랄'; Name = "Korean minerals HUD localization"},
    @{Source = $localization; Needle = '커맨드 센터'; Name = "Korean Command Center localization"},
    @{Source = $localization; Needle = '배럭'; Name = "Korean Barracks localization"},
    @{Source = $localization; Needle = '시즈 탱크'; Name = "Korean Siege Tank localization"},
    @{Source = $localization; Needle = '비공개 방은 비밀번호를 입력해 주세요.'; Name = "Korean private room password validation"},
    @{Source = $localization; Needle = 'Arca Civilization'; Name = "locked Arca race entry"},
    @{Source = $localization; Needle = 'Nekra Legion'; Name = "locked Nekra race entry"},
    @{Source = $client; Needle = "LanguageToggle"; Name = "Settings language switcher button"},
    @{Source = $roomManager; Needle = "reservation recovery failed"; Name = "teleport reservation recovery diagnostic"},
    @{Source = $roomHarness; Needle = "empty cleanup"; Name = "empty room cleanup harness"},
    @{Source = $server; Needle = "Match actions require a reserved battle server"; Name = "battle match-action boundary"},
    @{Source = $server; Needle = "roomManager:start"; Name = "Stage 3 authoritative match-start path"},
    @{Source = $serverRole; Needle = 'privateServerId ~= ""'; Name = "private battle-server role detection"},
    @{Source = $serverRole; Needle = 'role ~= "lobby"'; Name = "server role boundary"},
    @{Source = $roomManager; Needle = "MessagingService"; Name = "Messaging invalidation service"},
    @{Source = $roomManager; Needle = "ReserveServerAsync"; Name = "reserved-server transport"},
    @{Source = $roomManager; Needle = "TeleportToPrivateServerAsync"; Name = "private-server teleport"},
    @{Source = $roomHarness; Needle = "failedTeleport"; Name = "failed teleport reservation test"},
    @{Source = $roomHarness; Needle = "TTL expiry"; Name = "TTL expiry test"},
    @{Source = $client; Needle = 't("settings.title")'; Name = "settings UI"},
    @{Source = $client; Needle = 't("waiting.title")'; Name = "waiting-room UI"},
    @{Source = $client; Needle = "Slot" ; Name = "waiting-room slot UI"},
    @{Source = $client; Needle = "Terra Federation"; Name = "unlocked race UI"},
    @{Source = $client; Needle = 't("waiting.startMatch")'; Name = "host start control"},
    @{Source = $roomManager; Needle = "setTeam(player"; Name = "authoritative team action"},
    @{Source = $roomManager; Needle = "setRace(player"; Name = "authoritative race action"},
    @{Source = $roomManager; Needle = "setReady(player"; Name = "authoritative ready action"},
    @{Source = $roomManager; Needle = "kick(player"; Name = "authoritative kick action"},
    @{Source = $roomManager; Needle = "setHostMap(player"; Name = "authoritative map action"},
    @{Source = $roomManager; Needle = "start(player"; Name = "authoritative match start"},
    @{Source = $waitingRoom; Needle = "for index = 1, 8"; Name = "eight-slot waiting room"},
    @{Source = $waitingRoom; Needle = "Player is already in a slot"; Name = "duplicate waiting-room rejection"},
    @{Source = $waitingRoom; Needle = "Race is locked"; Name = "locked-race rejection"},
    @{Source = $waitingRoom; Needle = "All players must be ready"; Name = "ready start precondition"},
    @{Source = $waitingRoom; Needle = "Room is not waiting"; Name = "waiting-state transition guard"},
    @{Source = $roomHarness; Needle = "unauthorized kick rejection"; Name = "unauthorized kick harness"},
    @{Source = $roomHarness; Needle = "valid 1:1 start preconditions"; Name = "start precondition harness"},
    @{Source = $roomHarness; Needle = "waiting-state transition guard"; Name = "start waiting-state harness"},
    @{Source = $commandSystem; Needle = "detectDevice"; Name = "device-aware camera input"},
    @{Source = $commandSystem; Needle = "clampZoom"; Name = "camera zoom clamp"},
    @{Source = $commandSystem; Needle = "clampMapPosition"; Name = "camera map-bound clamp"},
    @{Source = $commandSystem; Needle = "beginGesture"; Name = "gesture arbitration"},
    @{Source = $commandSystem; Needle = "normalizeAction"; Name = "shared command normalization"},
    @{Source = $client; Needle = "MouseButton1"; Name = "PC box and select input"},
    @{Source = $client; Needle = "MouseButton2"; Name = "PC right-click move input"},
    @{Source = $client; Needle = "Enum.UserInputType.Touch"; Name = "mobile touch input"},
    @{Source = $client; Needle = "LeftVirtualPad"; Name = "phone camera virtual pad"},
    @{Source = $client; Needle = "CommandMenu"; Name = "bottom command menu"},
    @{Source = $client; Needle = "CameraType = Enum.CameraType.Scriptable"; Name = "scriptable RTS camera"},
    @{Source = $client; Needle = "MatchAction:FireServer"; Name = "shared remote command dispatch"},
    @{Source = $server; Needle = "CommandSystem.normalizeAction"; Name = "server shared-command validation"},
    @{Source = $server; Needle = "GetLocalPlayerTeleportData"; Name = "reserved battle-server match-world start"},
    @{Source = $stage4Harness; Needle = "phone"; Name = "phone device harness"},
    @{Source = $stage4Harness; Needle = "tablet"; Name = "tablet device harness"},
    @{Source = $stage4Harness; Needle = "pc"; Name = "PC device harness"},
    @{Source = $stage4Harness; Needle = "gesture ownership"; Name = "gesture ownership harness"},
    @{Source = $stage4Harness; Needle = "shared command dispatch"; Name = "shared command dispatch harness"},
    @{Source = $mapRegistry; Needle = "Invalid map data"; Name = "visible map validation failure"},
    @{Source = $mapRegistry; Needle = "isBlocked"; Name = "reusable blocked-area collision API"},
    @{Source = $mapRegistry; Needle = "getBounds"; Name = "reusable map bounds API"},
    @{Source = $mapRenderer; Needle = "renderWorld"; Name = "separate map 3D renderer"},
    @{Source = $mapRenderer; Needle = "projectToMinimap"; Name = "deterministic minimap projection"},
    @{Source = $plains; Needle = "MapId = ""Plains2v2"""; Name = "Plains 2v2 stable map ID"},
    @{Source = $plains; Needle = "MaxPlayers = 4"; Name = "Plains 2v2 capacity"},
    @{Source = $plains; Needle = "GameModes = table.freeze({""2:2""})"; Name = "Plains 2v2 mode"},
    @{Source = $plains; Needle = "StartLocations"; Name = "deterministic Plains spawns"},
    @{Source = $stage5Harness; Needle = "spawn separation"; Name = "2v2 spawn separation test"},
    @{Source = $stage5Harness; Needle = "obstacle collision"; Name = "obstacle collision test"},
    @{Source = $stage5Harness; Needle = "minimap centered X projection"; Name = "minimap projection test"},
    @{Source = $stage5Harness; Needle = "does not alter combat"; Name = "map registration combat isolation test"}
    @{Source = $terraEconomy; Needle = "GatherPayout = 8"; Name = "Terra 8-unit gather payout"},
    @{Source = $terraEconomy; Needle = "terra-worker"; Name = "Terra worker UnitId"},
    @{Source = $terraEconomy; Needle = "terra-command-center"; Name = "Terra Command Center UnitId"},
    @{Source = $terraEconomy; Needle = "terra-barracks"; Name = "Terra Barracks UnitId"},
    @{Source = $terraEconomy; Needle = "Enabled = true"; Name = "Stage 7 Barracks production hook enabled"},
    @{Source = $stage6Harness; Needle = "duplicate gather payout"; Name = "duplicate gather payout harness"},
    @{Source = $stage6Harness; Needle = "invalid mineral gather target"; Name = "invalid gather target harness"},
    @{Source = $stage6Harness; Needle = "invalid friendly base return"; Name = "invalid return target harness"},
    @{Source = $stage6Harness; Needle = "insufficient minerals"; Name = "insufficient mineral harness"},
    @{Source = $stage6Harness; Needle = "worker ownership validation"; Name = "ownership harness"},
    @{Source = $stage6Harness; Needle = "placement obstacle rejection"; Name = "placement obstacle harness"},
    @{Source = $stage6Harness; Needle = "worker interruption cancels progress"; Name = "construction interruption harness"},
    @{Source = $stage6Harness; Needle = "construction does not duplicate building"; Name = "construction duplicate prevention harness"},
    @{Source = $stage6Harness; Needle = "worker production affordability"; Name = "worker production harness"},
    @{Source = $stage6Harness; Needle = "worker supply overflow"; Name = "worker supply harness"},
    @{Source = $server; Needle = "completedGatherTokens"; Name = "server duplicate gather guard"},
    @{Source = $server; Needle = "constructionJobs"; Name = "server construction tracking"},
    @{Source = $server; Needle = "productionJobs"; Name = "server worker production tracking"},
    @{Source = $server; Needle = "canPlaceBuilding"; Name = "server placement validation"},
    @{Source = $client; Needle = "BuildChoices"; Name = "responsive build choices UI"},
    @{Source = $client; Needle = "terra-worker"; Name = "client explicit worker production"},
    @{Source = $client; Needle = "terra-barracks"; Name = "client Barracks build choice"},
    @{Source = $client; Needle = "Gather"; Name = "client gather command"},
    @{Source = $terraUnits; Needle = "terra-assault-infantry"; Name = "Assault Infantry UnitId"},
    @{Source = $terraUnits; Needle = "terra-heavy-infantry"; Name = "Heavy Infantry UnitId"},
    @{Source = $terraUnits; Needle = "terra-recon-vehicle"; Name = "Recon Vehicle UnitId"},
    @{Source = $terraUnits; Needle = "terra-tank"; Name = "Tank UnitId"},
    @{Source = $terraUnits; Needle = "terra-fighter-aircraft"; Name = "Fighter Aircraft UnitId"},
    @{Source = $terraUnits; Needle = "UnitType = ""Aircraft"""; Name = "explicit aircraft movement type"},
    @{Source = $terraUnits; Needle = "MAX_QUEUE_SIZE = 5"; Name = "Barracks queue capacity"},
    @{Source = $unitPathSystem; Needle = "findPath"; Name = "grid pathfinding helper"},
    @{Source = $unitPathSystem; Needle = "Aircraft"; Name = "aircraft pathing bypass"},
    @{Source = $unitPathSystem; Needle = "formationOffsets"; Name = "group formation offsets"},
    @{Source = $server; Needle = "barracksQueues"; Name = "server Barracks queue authority"},
    @{Source = $server; Needle = "CancelProduction"; Name = "server production cancellation"},
    @{Source = $server; Needle = "reservedSupply"; Name = "server queue supply gate"},
    @{Source = $server; Needle = "UNIT_UPDATE_INTERVAL"; Name = "bounded unit update cadence"},
    @{Source = $server; Needle = "attack-move"; Name = "attack-move command state"},
    @{Source = $server; Needle = "patrol"; Name = "patrol command state"},
    @{Source = $server; Needle = "pursue"; Name = "target pursuit state"},
    @{Source = $server; Needle = "blocked"; Name = "blocked path recovery state"},
    @{Source = $client; Needle = "BarracksChoices"; Name = "Barracks production UI"},
    @{Source = $client; Needle = "Patrol"; Name = "patrol command UI"},
    @{Source = $stage7Harness; Needle = "blocked destination recovery"; Name = "blocked path harness"},
    @{Source = $stage7Harness; Needle = "patrol command state"; Name = "patrol harness"},
    @{Source = $stage7Harness; Needle = "bounded unit update cadence"; Name = "bounded update harness"}
    @{Source = $combat; Needle = "WeaponVsArmor"; Name = "data-driven weapon armor matchup"},
    @{Source = $combat; Needle = "hasLineOfSight"; Name = "server combat line-of-sight validation"},
    @{Source = $combat; Needle = "COMBAT_UPDATE_INTERVAL"; Name = "rate-limited combat evaluation"},
    @{Source = $combat; Needle = "hitChance"; Name = "server elevation hit chance"},
    @{Source = $server; Needle = "Combat.canAttackMovement"; Name = "server ground-air capability validation"},
    @{Source = $server; Needle = "Combat.cooldownReady"; Name = "server cooldown validation"},
    @{Source = $server; Needle = "Combat.calculateDamage"; Name = "server attack-defense damage"},
    @{Source = $server; Needle = "Surrender"; Name = "server surrender outcome"},
    @{Source = $server; Needle = "MatchEnd"; Name = "announced match end state"},
    @{Source = $server; Needle = "CombatEffect"; Name = "server-approved combat effects"},
    @{Source = $server; Needle = "evaluateMatchOutcome"; Name = "server mode outcome evaluation"},
    @{Source = $matchOutcomes; Needle = "isFFA"; Name = "mode-specific FFA handler"},
    @{Source = $matchOutcomes; Needle = "teamWinner"; Name = "team mode winner handler"},
    @{Source = $matchOutcomes; Needle = "elapsed"; Name = "elapsed match timer"},
    @{Source = $client; Needle = "Surrender"; Name = "client surrender control"},
    @{Source = $client; Needle = "CombatEffects"; Name = "approved combat effect rendering"},
    @{Source = $client; Needle = "targetInstance"; Name = "target attack dispatch"},
    @{Source = $stage8Harness; Needle = "uplhill miss"; Name = "uplhill elevation harness"},
    @{Source = $stage8Harness; Needle = "ground cannot hit aircraft"; Name = "ground-air capability harness"},
    @{Source = $stage8Harness; Needle = "death supply release"; Name = "death supply release harness"},
    @{Source = $stage8Harness; Needle = "FFA mode winner"; Name = "FFA mode outcome harness"},
    @{Source = $synchronization; Needle = "SNAPSHOT_CADENCE = 0.2"; Name = "bounded Stage 9 snapshot cadence"},
    @{Source = $synchronization; Needle = "MAX_COMMANDS_PER_SECOND = 12"; Name = "Stage 9 command rate limit"},
    @{Source = $synchronization; Needle = "DISCONNECT_GRACE_SECONDS = 30"; Name = "disconnect grace"},
    @{Source = $synchronization; Needle = "makeDelta"; Name = "snapshot delta support"},
    @{Source = $synchronization; Needle = "isStale"; Name = "stale snapshot rejection"},
    @{Source = $synchronization; Needle = "redact"; Name = "diagnostic redaction"},
    @{Source = $server; Needle = "command_rate_limited"; Name = "server command rate rejection"},
    @{Source = $server; Needle = "command_sequence_rejected"; Name = "duplicate/out-of-order command rejection"},
    @{Source = $server; Needle = "disconnect_grace_expired"; Name = "disconnect grace cleanup"},
    @{Source = $server; Needle = "host_departed"; Name = "host departure cancellation"},
    @{Source = $server; Needle = "BattleShutdown"; Name = "battle shutdown terminal state"},
    @{Source = $server; Needle = "player_reconnected"; Name = "reconnection cleanup"},
    @{Source = $client; Needle = "fireMatchAction"; Name = "sequenced client command dispatch"},
    @{Source = $client; Needle = "update.type == ""Snapshot"""; Name = "client snapshot acceptance"},
    @{Source = $roomManager; Needle = "after 3 attempts"; Name = "Messaging retry cleanup"},
    @{Source = $stage9Harness; Needle = "delayed packet latest sequence"; Name = "packet delay harness"},
    @{Source = $stage9Harness; Needle = "3:3"; Name = "3:3 harness"},
    @{Source = $stage9Harness; Needle = "4:4"; Name = "4:4 harness"},
    @{Source = $stage9Harness; Needle = "password redaction"; Name = "logging redaction harness"}
    @{Source = $adminAllowlist; Needle = "return table.freeze({"; Name = "server-only administrator allowlist"},
    @{Source = $mapAdminService; Needle = "Administrator authorization required"; Name = "server admin authorization boundary"},
    @{Source = $mapAdminService; Needle = "UpdateAsync"; Name = "atomic DataStore map writes"},
    @{Source = $mapAdminService; Needle = "MAX_BYTES"; Name = "serialized map byte limit"},
    @{Source = $mapAdminService; Needle = "MAX_WIDTH"; Name = "map dimension limit"},
    @{Source = $mapAdminService; Needle = "MAX_NODES"; Name = "map node count limit"},
    @{Source = $mapAdminService; Needle = "DataStore map UpdateAsync failed"; Name = "DataStore failure surface"},
    @{Source = $mapAdminService; Needle = "Default map must be published and validated"; Name = "default map validation"},
    @{Source = $mapAdminService; Needle = "Choose a different default map"; Name = "default map deletion guard"},
    @{Source = $mapAdminService; Needle = "IsPublished = false"; Name = "clone/unpublished behavior"},
    @{Source = $roomManager; Needle = "mapSnapshot = mapSnapshot"; Name = "pinned immutable room map snapshot"},
    @{Source = $roomManager; Needle = "mapVersion = tonumber(mapSnapshot.MapVersion)"; Name = "pinned room map version"},
    @{Source = $roomManager; Needle = "getPublished"; Name = "published room map selection"},
    @{Source = $server; Needle = "MapAdminAction.OnServerEvent"; Name = "server map admin remote handler"},
    @{Source = $server; Needle = "mapAdmin:isAdministrator(player)"; Name = "per-action server authorization"},
    @{Source = $server; Needle = "teleportData.mapSnapshot"; Name = "battle pinned snapshot handoff"},
    @{Source = $client; Needle = "MapAdminOverlay"; Name = "admin map management UI"},
    @{Source = $client; Needle = '"admin.preview"'; Name = "admin preview action"},
    @{Source = $client; Needle = '"admin.setDefault"'; Name = "admin default-map action"},
    @{Source = $mapRegistry; Needle = "listPublished"; Name = "published map public list"},
    @{Source = $mapRegistry; Needle = "immutableSnapshot"; Name = "immutable map snapshot support"},
    @{Source = $stage10Harness; Needle = "non-admin rejection"; Name = "Stage 10 non-admin harness"},
    @{Source = $stage10Harness; Needle = "empty allowlist behavior"; Name = "Stage 10 empty allowlist harness"},
    @{Source = $stage10Harness; Needle = "field/schema/size rejection"; Name = "Stage 10 map validation harness"},
    @{Source = $stage10Harness; Needle = "publish/unpublish visibility"; Name = "Stage 10 publish visibility harness"},
    @{Source = $stage10Harness; Needle = "rename/edit version increments"; Name = "Stage 10 version harness"},
    @{Source = $stage10Harness; Needle = "clone IDs"; Name = "Stage 10 clone harness"},
    @{Source = $stage10Harness; Needle = "default-map validation"; Name = "Stage 10 default-map harness"},
    @{Source = $stage10Harness; Needle = "deletion with pinned session snapshot"; Name = "Stage 10 deletion snapshot harness"},
    @{Source = $stage10Harness; Needle = "DataStore failure handling"; Name = "Stage 10 DataStore failure harness"}
    @{Source = $stage10Harness; Needle = "registration remains unpublished until explicit publish"; Name = "Stage 10 explicit publish harness"},
    @{Source = $stage10Harness; Needle = "tombstoned maps are excluded from catalog reload"; Name = "Stage 10 tombstone reload harness"},
    @{Source = $stage10Harness; Needle = "catalog writes merge concurrent additions"; Name = "Stage 10 catalog concurrency harness"},
    @{Source = $stage10Harness; Needle = "mode capacity and spawn counts are validated"; Name = "Stage 10 capacity/spawn harness"},
    @{Source = $mapAdminService; Needle = "mapData.IsPublished = false"; Name = "registration defaults unpublished"},
    @{Source = $mapAdminService; Needle = "mapRecord.Deleted == true"; Name = "deleted DataStore record exclusion"},
    @{Source = $mapAdminService; Needle = "SpawnPoints do not match GameMode capacity"; Name = "spawn capacity validation"},
    @{Source = $mapAdminService; Needle = 'type(removedId) == "string"'; Name = "concurrency-safe catalog tombstone merge"},
    @{Source = $server; Needle = "isAdministrator = mapAdmin:isAdministrator(player)"; Name = "admin UI authorization metadata"},
    @{Source = $client; Needle = "mapAdminToggle.Visible = false"; Name = "admin UI hidden by default"},
    @{Source = $assetCatalog; Needle = "AssetCatalog.applyOrFallback"; Name = "AssetCatalog optional 2D fallback helper"},
    @{Source = $assetCatalog; Needle = "TerranFederationEmblem = nil"; Name = "AssetCatalog unprovided emblem stays nil"},
    @{Source = $uiTheme; Needle = "UITheme.createPanel"; Name = "UITheme beveled metal panel builder"},
    @{Source = $uiTheme; Needle = "UITheme.createButton"; Name = "UITheme interactive tactical button builder"},
    @{Source = $uiTheme; Needle = "UITheme.createModal"; Name = "UITheme dimmed backdrop modal builder"},
    @{Source = $uiTheme; Needle = "backdrop.BackgroundTransparency = 0.35"; Name = "UITheme modal dimmed backdrop transparency"},
    @{Source = $uiTheme; Needle = "backdrop.Active = true"; Name = "UITheme modal click-through blocking"},
    @{Source = $uiTheme; Needle = "UITheme.renderMapPreview"; Name = "UITheme 2D procedural map preview renderer"},
    @{Source = $uiTheme; Needle = "UITheme.createAtmosphericBackdrop"; Name = "UITheme atmospheric lobby backdrop"},
    @{Source = $entityVisuals; Needle = "EntityVisuals.decorateEntity"; Name = "EntityVisuals 3D silhouette decorator"},
    @{Source = $entityVisuals; Needle = "WeldConstraint"; Name = "EntityVisuals welded multi-part assembly"},
    @{Source = $mapRenderer; Needle = "decorateMineralPatch"; Name = "MapRenderer upgraded mineral crystal cluster"},
    @{Source = $mapRenderer; Needle = "decorateGasVent"; Name = "MapRenderer upgraded gas geyser vent"},
    @{Source = $server; Needle = "EntityVisuals.decorateEntity"; Name = "Server 3D multi-part entity visual attachment"},
    @{Source = $client; Needle = "ui.IgnoreGuiInset = true"; Name = "Client IgnoreGuiInset enabled"},
    @{Source = $client; Needle = "RoomEmptyState"; Name = "Lobby empty state panel"},
    @{Source = $client; Needle = "ProfileOverlay"; Name = "Lobby profile modal"},
    @{Source = $client; Needle = "SettingsOverlay"; Name = "Lobby/Match settings modal"},
    @{Source = $client; Needle = "WaitingMapPreview"; Name = "Waiting room live 2D map preview"},
    @{Source = $client; Needle = "MatchInfoPill"; Name = "In-game top-left tactical match pill"},
    @{Source = $client; Needle = "BottomConsole"; Name = "In-game 3-part StarCraft console"},
    @{Source = $client; Needle = "SelectionPanel"; Name = "In-game center unit wireframe status panel"},
    @{Source = $client; Needle = "CommandCardDock"; Name = "In-game 3x3 command card dock"},
    @{Source = $client; Needle = "CommandCardTabs"; Name = "In-game 3x3 command card sub-grid tabs"},
    @{Source = $client; Needle = "MinimapCanvas"; Name = "In-game interactive tactical minimap"},
    @{Source = $client; Needle = "CameraViewportIndicator"; Name = "In-game minimap camera viewport box"},
    @{Source = $client; Needle = "SelectionRing_"; Name = "In-world glowing ground selection ring"},
    @{Source = $assetRequestDoc; Needle = "TerranFederationEmblem"; Name = "Korean 2D asset request list"},
    @{Source = $uiTheme; Needle = "UITheme.createArmorFrame"; Name = "Remastered industrial armor frame builder"},
    @{Source = $uiTheme; Needle = "UITheme.createHazardStripeBar"; Name = "Remastered hazard-stripe accent bar builder"},
    @{Source = $uiTheme; Needle = "UITheme.createCrimsonConsole"; Name = "Remastered 1px crimson console viewport builder"},
    @{Source = $uiTheme; Needle = "UITheme.createPingMeter"; Name = "Battle.net 5-bar glowing green ping meter builder"},
    @{Source = $uiTheme; Needle = "UITheme.createMobileMedallion"; Name = "Iron Marines circular mobile tactical medallion builder"},
    @{Source = $client; Needle = "ChannelLobbyScreen"; Name = "Screen A Battle.net Channel Lobby"},
    @{Source = $client; Needle = "ChannelSelectScreen"; Name = "Screen B Battle.net Channel Select"},
    @{Source = $client; Needle = "CustomGamesScreen"; Name = "Screen C Battle.net Custom Games"},
    @{Source = $client; Needle = "CreateGameScreen"; Name = "Screen D Battle.net Create Game"},
    @{Source = $client; Needle = "switchLobbyScreen(""channel"")"; Name = "Default first screen is Battle.net Channel Lobby"},
    @{Source = $client; Needle = "InlineJoinPassword"; Name = "Custom Games inline private password input"},
    @{Source = $client; Needle = "CreateMiniChat"; Name = "Create Game bottom-left mini channel chat"},
    @{Source = $client; Needle = "MobileTacticalHud"; Name = "Iron Marines full-screen mobile tactical HUD"},
    @{Source = $client; Needle = "MobileTopRibbon"; Name = "Iron Marines slim translucent top HUD ribbon"},
    @{Source = $client; Needle = "MobileMinimapDock"; Name = "Iron Marines upper-right docked mobile minimap"},
    @{Source = $client; Needle = "MobileLeftThumbZone"; Name = "Iron Marines bottom-left circular thumb zone"},
    @{Source = $client; Needle = "MobileActionDock"; Name = "Iron Marines bottom-right floating action dock"},
    @{Source = $localization; Needle = '사용자 지정 게임'; Name = "Korean Custom Games Remastered title"},
    @{Source = $localization; Needle = '테라 연합 배틀넷'; Name = "Korean Battle.net brand subtag"},
    @{Source = $localization; Needle = '게임 생성'; Name = "Korean Create Game Remastered title"},
    # Part 1 regression checks: Modal viewport clamping, no red-screen death overlay, lobby RenderStepped/Heartbeat gates
    @{Source = $uiTheme; Needle = "ModalSafePadding"; Name = "Modal topbar-safe padding"},
    @{Source = $uiTheme; Needle = "ModalSizeConstraint"; Name = "Modal responsive UISizeConstraint clamping"},
    @{Source = $uiTheme; Needle = "scrollableBody"; Name = "Modal scrollable body support for tall forms"},
    @{Source = $server; Needle = "Players.CharacterAutoLoads = false"; Name = "Server disables void-death avatar auto-loading"},
    @{Source = $projectJson; Needle = '"CharacterAutoLoads": false'; Name = "Place project disables CharacterAutoLoads"},
    @{Source = $client; Needle = "Enum.CoreGuiType.Health, false"; Name = "Client disables CoreGui Health red hurt overlay"},
    @{Source = $server; Needle = "if not room.started or matchEnded then"; Name = "Server Heartbeat idle lobby gate"},
    @{Source = $client; Needle = "if not matchUi.Visible then return end"; Name = "Client RenderStepped/Input lobby gate"},
    @{Source = $client; Needle = "minimapBlipPool"; Name = "Pooled minimap blips (zero per-frame Instance.new)"},
    # Part 2 regression checks: StarCraft Waiting Room 3-dropdown rows, player record chat, AI mixed skirmish & AICommander
    @{Source = $waitingRoom; Needle = "WaitingRoom.setSlotState"; Name = "WaitingRoom slot state Open/AI/Closed API"},
    @{Source = $waitingRoom; Needle = "WaitingRoom.setSlotColor"; Name = "WaitingRoom slot color selection API"},
    @{Source = $waitingRoom; Needle = "WaitingRoom.COLOR_ORDER"; Name = "WaitingRoom 8-color palette"},
    @{Source = $roomManager; Needle = "function RoomManager:setSlotState"; Name = "RoomManager authoritative slot state action"},
    @{Source = $roomManager; Needle = "function RoomManager:setSlotRace"; Name = "RoomManager authoritative slot race action"},
    @{Source = $roomManager; Needle = "function RoomManager:setSlotColor"; Name = "RoomManager authoritative slot color action"},
    @{Source = $client; Needle = "HomeTeamHeader"; Name = "Waiting Room Home Team header"},
    @{Source = $client; Needle = "AwayTeamHeader"; Name = "Waiting Room Away Team header"},
    @{Source = $client; Needle = "SlotPlayerBtn"; Name = "Waiting Room slot/player dropdown control"},
    @{Source = $client; Needle = "SlotFactionBtn"; Name = "Waiting Room faction dropdown control"},
    @{Source = $client; Needle = "SlotColorBtn"; Name = "Waiting Room color dropdown control"},
    @{Source = $client; Needle = 't("waiting.recordLine"'; Name = "Waiting Room player click win/loss record chat output"},
    @{Source = $localization; Needle = '홈 팀 (팀 1)'; Name = "Korean Home Team header"},
    @{Source = $localization; Needle = '어웨이 팀 (팀 2)'; Name = "Korean Away Team header"},
    @{Source = $localization; Needle = '컴퓨터 (AI)'; Name = "Korean Computer (AI) slot option"},
    @{Source = $terraEconomy; Needle = "terra-supply-depot"; Name = "Terra Supply Depot building spec"},
    @{Source = $aiCommander; Needle = "AICommander.DECISION_INTERVAL"; Name = "Throttled Server AI Commander decision cadence"},
    @{Source = $aiCommander; Needle = "function AICommander.step"; Name = "Server AI Commander decision loop"},
    @{Source = $server; Needle = "AICommander.step"; Name = "Main server invokes AI Commander loop"},
    # Korean IME chat truncation, Studio-compatible Surrender + ReturnToLobby, raised top-right HUD, StarCraft console/VFX & Terra 2D AssetCatalog
    @{Source = $localization; Needle = "function Localization.utf8Truncate"; Name = "UTF-8 safe truncation helper in Localization"},
    @{Source = $server; Needle = "Localization.utf8Truncate"; Name = "Server ChannelChat UTF-8 safe truncation"},
    @{Source = $roomManager; Needle = "Localization.utf8Truncate"; Name = "RoomManager UTF-8 safe room name truncation"},
    @{Source = $client; Needle = "Fn.trackImeChatBox"; Name = "Client Korean IME chat TextBox composition tracker"},
    @{Source = $client; Needle = "RunService.Heartbeat:Wait()"; Name = "Client IME defer wait before reading final syllable"},
    @{Source = $uiTheme; Needle = "box.ClipsDescendants = true"; Name = "UITheme TextBox ClipsDescendants guard"},
    @{Source = $uiTheme; Needle = "Enum.TextTruncate.None"; Name = "UITheme TextBox no trailing ellipsis clipping"},
    @{Source = $server; Needle = "local endMatch"; Name = "Forward-declared server endMatch so Surrender never calls nil"},
    @{Source = $server; Needle = "studioLocalBattleActive or room.started"; Name = "Studio local skirmish Surrender/MatchAction allowance"},
    @{Source = $client; Needle = "Fn.requestSurrender"; Name = "Unified client Surrender dispatcher (PC + Mobile + Menu)"},
    @{Source = $client; Needle = 't("match.defeatSurrendered")'; Name = "Surrender result modal defeated-by-surrender heading"},
    @{Source = $client; Needle = 't("match.returnToLobby")'; Name = "Match result modal Return to Lobby CTA"},
    @{Source = $client; Needle = "UI.resourcesPanel.Position = UDim2.new(1, -10, 0, 8)"; Name = "Raised PC top-right Resource/Surrender/Menu bar (Y=8px)"},
    @{Source = $client; Needle = "UI.mobileTopRibbon.Position = UDim2.fromOffset(topLeftSafe, 6)"; Name = "Raised compact Mobile top HUD ribbon clear of Roblox logo"},
    @{Source = $uiTheme; Needle = "function UITheme.createWireframe"; Name = "StarCraft green/yellow/red wireframe HUD builder"},
    @{Source = $uiTheme; Needle = "function UITheme.createPortrait"; Name = "StarCraft CRT comms portrait builder"},
    @{Source = $uiTheme; Needle = "function UITheme.createCommandSlot"; Name = "StarCraft 3x3 beveled command slot builder"},
    @{Source = $client; Needle = "OrderBeacon_"; Name = "Pooled ground Move/Attack/Gather order beacon VFX"},
    @{Source = $client; Needle = "CombatTracer_"; Name = "Pooled combat tracer bolt VFX"},
    @{Source = $client; Needle = "CombatFlash_"; Name = "Pooled combat hit/muzzle flash VFX"},
    @{Source = $client; Needle = "MinimapHome"; Name = "Minimap quick Home Base button"},
    @{Source = $client; Needle = "SupplyDepotChoice"; Name = "Terra Supply Depot build slot in 3x3 Command Card"},
    @{Source = $assetCatalog; Needle = "TerraUnits = {"; Name = "AssetCatalog 1st faction TerraUnits bucket"},
    @{Source = $assetCatalog; Needle = "TerraBuildings = {"; Name = "AssetCatalog 1st faction TerraBuildings bucket"},
    @{Source = $assetCatalog; Needle = "function AssetCatalog.getUnitWireframe"; Name = "AssetCatalog unit wireframe getter"},
    @{Source = $assetCatalog; Needle = "function AssetCatalog.getUnitPortrait"; Name = "AssetCatalog unit portrait getter"},
    @{Source = $assetCatalog; Needle = "function AssetCatalog.getCommandIcon"; Name = "AssetCatalog command icon getter"},
    @{Source = $assetCatalog; Needle = "Battlecruiser = {"; Name = "AssetCatalog Terra Battlecruiser 2D slot"},
    @{Source = $assetCatalog; Needle = "function AssetCatalog.getBackdrop"; Name = "AssetCatalog backdrop getter"},
    @{Source = $assetCatalog; Needle = "function AssetCatalog.getEmblem"; Name = "AssetCatalog emblem getter"},
    @{Source = $assetCatalog; Needle = "function AssetCatalog.getResourceIcon"; Name = "AssetCatalog resource icon getter"},
    @{Source = $uiTheme; Needle = 'scrim.Name = "BackdropScrim"'; Name = "UITheme LobbyBackdrop dark scrim for Battle.net console readability"},
    @{Source = $client; Needle = 'waitingEmblemHolder.Name = "WaitingTerranEmblem"'; Name = "Waiting Room header Terran Emblem"},
    @{Source = $client; Needle = 'factionEmblem.Name = "FactionEmblem"'; Name = "Waiting Room slot row Terran Emblem"},
    @{Source = $client; Needle = 'standbyBox.Name = "StandbyTerranEmblem"'; Name = "In-game empty-selection standby Terran Emblem"},
    @{Source = $assetRequestDoc; Needle = "TerraUnits.Battlecruiser.Wireframe"; Name = "2D asset request list aligned 1:1 with Terra AssetCatalog"},
    # Regression checks: ContentProvider:PreloadAsync, combat PanBanner below top HUD bar, full-bleed Crop art, no GetDebugId
    @{Source = $assetCatalog; Needle = "function AssetCatalog.getAllAssetIds"; Name = "AssetCatalog.getAllAssetIds preload list export"},
    @{Source = $client; Needle = 'game:GetService("ContentProvider")'; Name = "Client ContentProvider service for instant 2D preload"},
    @{Source = $client; Needle = "ContentProvider:PreloadAsync(allAssetIds)"; Name = "Client background ContentProvider:PreloadAsync for all 22 assets"},
    @{Source = $client; Needle = "UI.panBanner.Position = UDim2.new(0.5, 0, 0, 44)"; Name = "PC combat PanBanner positioned cleanly below Y=8px floating top-center timer"},
    @{Source = $client; Needle = "UI.panBanner.Position = UDim2.new(0.5, 0, 0, panY)"; Name = "Mobile combat PanBanner positioned safely below MobileTopRibbon"},
    @{Source = $client; Needle = 'panBannerConstraint.Name = "PanBannerConstraint"'; Name = "Combat PanBanner UISizeConstraint width clamping"},
    @{Source = $uiTheme; Needle = 'iconImg.ScaleType = Enum.ScaleType.Crop'; Name = "Full-bleed ScaleType.Crop on Command Card & Mobile Medallion slots"},
    @{Source = $uiTheme; Needle = 'name = "SlotCaption"'; Name = "Translucent bottom caption strip over full-bleed Command Card art"},
    @{Source = $uiTheme; Needle = 'scrim.BackgroundTransparency = 0.58'; Name = "Lightened LobbyBackdrop scrim transparency (0.58)"},
    @{Source = $server; Needle = "local getRuntimeId:"; Name = "Server normal Luau runtime ID helper replacing Plugin-only GetDebugId"},
    # Regression checks: All 8 Battle.net/Console/Rank 2D UI frame & button assets registered & wired cleanly without SliceCenter
    @{Source = $assetCatalog; Needle = "function AssetCatalog.getTitleLogo"; Name = "AssetCatalog.getTitleLogo getter"},
    @{Source = $assetCatalog; Needle = "function AssetCatalog.getTopBannerFrame"; Name = "AssetCatalog.getTopBannerFrame getter"},
    @{Source = $assetCatalog; Needle = "function AssetCatalog.getBattleNetFrame"; Name = "AssetCatalog.getBattleNetFrame getter"},
    @{Source = $assetCatalog; Needle = "function AssetCatalog.getConsolePanelFrame"; Name = "AssetCatalog.getConsolePanelFrame getter"},
    @{Source = $assetCatalog; Needle = "function AssetCatalog.getMetalButtonNormal"; Name = "AssetCatalog.getMetalButtonNormal getter"},
    @{Source = $assetCatalog; Needle = "function AssetCatalog.getMetalButtonHover"; Name = "AssetCatalog.getMetalButtonHover getter"},
    @{Source = $assetCatalog; Needle = "function AssetCatalog.getInGameConsoleFrame"; Name = "AssetCatalog.getInGameConsoleFrame getter"},
    @{Source = $assetCatalog; Needle = "function AssetCatalog.getRankBadge"; Name = "AssetCatalog.getRankBadge getter"},
    @{Source = $uiTheme; Needle = 'frameArt.Name = "ArmorFrameArt"'; Name = "UITheme.createArmorFrame sf_BattleNetFrame Stretch overlay"},
    @{Source = $uiTheme; Needle = 'contentPad.Name = "ConsolePadding"'; Name = "UITheme.createCrimsonConsole uniform 1px crimson border & clean UIPadding"},
    @{Source = $uiTheme; Needle = 'img.Name = "BgImage"'; Name = "UITheme.createButton sf_MetalButtonNormal BgImage child"},
    @{Source = $uiTheme; Needle = 'fgLabel.Name = "ButtonLabel"'; Name = "UITheme.createButton foreground ButtonLabel above BgImage"},
    @{Source = $uiTheme; Needle = 'btn:GetPropertyChangedSignal("Text")'; Name = "UITheme.createButton automatic Text property sync for ButtonLabel"},
    @{Source = $client; Needle = 'titleLogoImg.Name = "TitleLogo"'; Name = "Header sf_TitleLogo ImageLabel with ScaleType.Fit"},
    @{Source = $client; Needle = 'topBannerArt.Name = "TopBannerArt"'; Name = "Header marquee sf_TopBannerFrame ImageLabel"},
    @{Source = $client; Needle = 'rankBox.Name = "RankBadgeSlot"'; Name = "Battle.net Roster sf_RankBadge slot"},
    @{Source = $client; Needle = 'profileRankHolder.Name = "ProfileRankBadgeHolder"'; Name = "Profile card Terran Emblem slot"},
    # Regression checks: Zero red hover UIStroke, centered ButtonLabel, isolated channel/room chat, crisp 1px console borders, and 4-bay StarCraft PC HUD
    @{Source = $uiTheme; Needle = 'local METAL_COLOR_NORMAL = Color3.fromRGB(220, 222, 230)'; Name = "UITheme constant neutral metal normal tint"},
    @{Source = $uiTheme; Needle = 'local METAL_COLOR_HOVER = Color3.fromRGB(255, 255, 255)'; Name = "UITheme clean brightness-lift hover tint"},
    @{Source = $uiTheme; Needle = 'local METAL_COLOR_PRESS = Color3.fromRGB(180, 184, 194)'; Name = "UITheme pressed metal tint"},
    @{Source = $uiTheme; Needle = 'fgLabel.Size = UDim2.new(1, -16, 1, -6)'; Name = "UITheme centered ButtonLabel inset sizing"},
    @{Source = $uiTheme; Needle = 'btn.TextXAlignment = opts.xAlign or Enum.TextXAlignment.Center'; Name = "UITheme default centered ButtonLabel X alignment"},
    @{Source = $uiTheme; Needle = 'btn.TextYAlignment = opts.yAlign or Enum.TextYAlignment.Center'; Name = "UITheme default centered ButtonLabel Y alignment"},
    @{Source = $uiTheme; Needle = 'btn.AutomaticSize = Enum.AutomaticSize.None'; Name = "UITheme explicit AutomaticSize.None on buttons"},
    @{Source = $uiTheme; Needle = 'content.Name = "ArmorContent"'; Name = "UITheme.createArmorFrame safe inset ArmorContent container"},
    @{Source = $uiTheme; Needle = 'content.Name = "ConsoleContent"'; Name = "UITheme.createCrimsonConsole safe inset ConsoleContent container"},
    @{Source = $uiTheme; Needle = 'frameArt.Size = UDim2.fromScale(1.06, 1.06)'; Name = "UITheme frame art 1.06 centered overscan"},
    @{Source = $uiTheme; Needle = 'header.Parent = dialogContent'; Name = "UITheme.createModal header inside safe dialogContent"},
    @{Source = $uiTheme; Needle = 'footer.Parent = dialogContent'; Name = "UITheme.createModal footer inside safe dialogContent"},
    @{Source = $client; Needle = 'channelChatHistories = {}'; Name = "Client per-channel isolated Channel Lobby chat history map"},
    @{Source = $client; Needle = 'channelRosters = {}'; Name = "Client per-channel isolated member roster map"},
    @{Source = $client; Needle = 'Fn.appendChannelMessage = appendChannelMessage'; Name = "Client per-channel appendChannelMessage helper"},
    @{Source = $client; Needle = 'Fn.renderActiveChannelChat = renderActiveChannelChat'; Name = "Client per-channel renderActiveChannelChat helper"},
    @{Source = $client; Needle = 'Fn.switchChannel = switchChannel'; Name = "Client per-channel switchChannel helper"},
    @{Source = $client; Needle = 'type = "JoinChannel"'; Name = "Client JoinChannel remote sync request"},
    @{Source = $client; Needle = 'payload.type == "ChannelSync"'; Name = "Client ChannelSync history & roster handler"},
    @{Source = $client; Needle = 'payload.type == "ChannelRoster"'; Name = "Client ChannelRoster live update handler"},
    @{Source = $client; Needle = 'waitingChatHistory = {}'; Name = "Client dedicated Waiting Room chat history"},
    @{Source = $client; Needle = 'Fn.clearWaitingChat = function()'; Name = "Client Waiting Room chat reset on room enter/leave"},
    @{Source = $server; Needle = 'local playerChannels: {[Player]: string} = {}'; Name = "Server per-player channel tracking table"},
    @{Source = $server; Needle = 'local channelHistories:'; Name = "Server per-channel chat ring buffer table"},
    @{Source = $server; Needle = 'if payload.type == "JoinChannel" then'; Name = "Server JoinChannel action handler"},
    @{Source = $server; Needle = 'type = "ChannelSync"'; Name = "Server ChannelSync history & roster payload"},
    @{Source = $server; Needle = 'type = "ChannelRoster"'; Name = "Server ChannelRoster broadcast payload"},
    @{Source = $server; Needle = 'local function fireChannelChat('; Name = "Server channel-isolated chat broadcaster"},
    @{Source = $server; Needle = 'playerChannels[player] = nil'; Name = "Server PlayerRemoving channel cleanup"},
    @{Source = $server; Needle = 'local function fireRoomChat('; Name = "Server room-scoped chat broadcaster"},
    @{Source = $server; Needle = 'local function getRoomMemberPlayers('; Name = "Server room membership resolver for isolated room chat"},
    @{Source = $client; Needle = 'AssetCatalog.getCommandIcon("Cancel")'; Name = "BuildBack/TrainBack full-bleed Cancel icon slot"},
    @{Source = $client; Needle = 'name = "InGameMenuOverlay"'; Name = "PC In-Game Menu modal (Resume/Surrender/Settings/Exit)"},
    @{Source = $client; Needle = 'createSteelBay(bottomConsole, "PortraitBay"'; Name = "PC BottomConsole Bay 3 Menu + Square Portrait bay"},
    @{Source = $client; Needle = 'portraitBayBox.Name = "PortraitBayBox"'; Name = "PC Bay 3 recessed square Portrait container"},
    @{Source = $client; Needle = 'commandGridWell.Name = "CommandGridWell"'; Name = "PC Bay 4 strict 3x3 square Command Card grid well"},
    @{Source = $client; Needle = 'makeFloatingResourceItem("ResMinerals"'; Name = "PC floating top-right 3-resource bar (Minerals/Gas/Supply)"},
    # Authentic StarCraft 1 .scm-parsed Lost Temple (Jungle World, 128x128 -> 320x320) official default map regression checks
    @{Source = $lostTemple; Needle = 'MapId = "LostTemple"'; Name = "LostTemple stable MapId"},
    @{Source = $lostTemple; Needle = 'MapSize = table.freeze({Width = 320, Length = 320})'; Name = "LostTemple authentic 320x320 (2.5 studs/tile) MapSize"},
    @{Source = $lostTemple; Needle = 'Terrain = "JungleTemple"'; Name = "LostTemple authentic JungleTemple terrain"},
    @{Source = $lostTemple; Needle = 'TerrainType = "JungleTemple"'; Name = "LostTemple JungleTemple TerrainType"},
    @{Source = $lostTemple; Needle = 'SourceTileset = "Jungle"'; Name = "LostTemple authentic SC1 Jungle World source tileset"},
    @{Source = $lostTemple; Needle = 'SourceDimensions = table.freeze({Width = 128, Height = 128})'; Name = "LostTemple authentic 128x128 SC1 source dimensions"},
    @{Source = $lostTemple; Needle = 'TerrainGrid = terrainGrid'; Name = "LostTemple 64x64 .scm-parsed TerrainGrid metadata"},
    @{Source = $lostTemple; Needle = 'MaxPlayers = 4'; Name = "LostTemple 4-player capacity"},
    @{Source = $lostTemple; Needle = 'GameModes = table.freeze({"1:1", "2:2", "FFA"})'; Name = "LostTemple supported modes (1:1, 2:2, FFA)"},
    @{Source = $lostTemple; Needle = 'NorthMainPlateau'; Name = "LostTemple 12:00 North main base plateau"},
    @{Source = $lostTemple; Needle = 'EastMainPlateau'; Name = "LostTemple 2:00 East main base plateau"},
    @{Source = $lostTemple; Needle = 'SouthMainPlateau'; Name = "LostTemple 6:00 South main base plateau"},
    @{Source = $lostTemple; Needle = 'WestMainPlateau'; Name = "LostTemple 8:00 West main base plateau"},
    @{Source = $lostTemple; Needle = 'CentralTemplePlateau'; Name = "LostTemple central Xel'Naga temple sanctum plateau"},
    @{Source = $lostTemple; Needle = 'NWIslandPlateau'; Name = "LostTemple authentic NW water-isolated island plateau"},
    @{Source = $lostTemple; Needle = 'SEIslandPlateau'; Name = "LostTemple authentic SE water-isolated island plateau"},
    @{Source = $lostTemple; Needle = 'NorthMainRamp'; Name = "LostTemple 12:00 main base choke ramp"},
    @{Source = $lostTemple; Needle = 'EastMainRamp'; Name = "LostTemple 2:00 main base choke ramp"},
    @{Source = $lostTemple; Needle = 'SouthMainRamp'; Name = "LostTemple 6:00 main base choke ramp"},
    @{Source = $lostTemple; Needle = 'WestMainRamp'; Name = "LostTemple 8:00 main base choke ramp"},
    @{Source = $lostTemple; Needle = 'WestRidgeRamp'; Name = "LostTemple authentic West overlook ridge ramp"},
    @{Source = $lostTemple; Needle = 'TempleNorthRamp'; Name = "LostTemple central temple ramp"},
    @{Source = $lostTemple; Needle = '"Chasm"'; Name = "LostTemple impassable water channels isolating NW/SE islands"},
    @{Source = $mapRegistry; Needle = '"LostTemple"'; Name = "MapRegistry registers LostTemple official map"},
    @{Source = $mapRegistry; Needle = 'MapRegistry.DEFAULT_MAP_ID = "LostTemple"'; Name = "MapRegistry default map ID is LostTemple"},
    @{Source = $mapRegistry; Needle = 'function MapRegistry:getElevation'; Name = "MapRegistry data-driven elevation & ramp slope lookup"},
    @{Source = $mapRegistry; Needle = 'snapshot.TerrainGrid = table.clone(mapModule.TerrainGrid)'; Name = "MapRegistry immutableSnapshot preserves TerrainGrid"},
    @{Source = $roomManager; Needle = 'if map == "" then map = "LostTemple" end'; Name = "RoomManager defaults to LostTemple"},
    @{Source = $server; Needle = 'map = "LostTemple"'; Name = "Main.server initial room defaults to LostTemple"},
    @{Source = $server; Needle = 'MapRegistry:getElevation('; Name = "Main.server elevation-aware spawning/movement/building"},
    @{Source = $client; Needle = 'createMap = "LostTemple"'; Name = "Main.client Create Game defaults to LostTemple"},
    @{Source = $localization; Needle = '로스트 템플'; Name = "Localization Korean Lost Temple display name"},
    @{Source = $localization; Needle = 'function Localization.mapDescription'; Name = "Localization bilingual map description helper"},
    @{Source = $mapRenderer; Needle = 'plateausFolder.Name = "HighGroundPlateaus"'; Name = "MapRenderer 3D high-ground plateau slabs"},
    @{Source = $mapRenderer; Needle = 'rampFolder.Name = "TerrainRamps"'; Name = "MapRenderer 3D sloped WedgePart ramps"},
    @{Source = $mapRenderer; Needle = 'details.Name = "CentralTempleDetails"'; Name = "MapRenderer 3D central temple obelisks & glowing cyan ring"},
    @{Source = $mapRenderer; Needle = '"AbyssalWater"'; Name = "MapRenderer 3D chasm water support"},
    @{Source = $uiTheme; Needle = 'local isJungleTemple = mapModule.TerrainType == "JungleTemple"'; Name = "UITheme JungleTemple 2D minimap palette detection"},
    @{Source = $uiTheme; Needle = 'span.Name = if ch == "W"'; Name = "UITheme 64x64 TerrainGrid run-length-merged 2D minimap rendering"},
    @{Source = $uiTheme; Needle = 'plate.Name = if area.Kind == "Island" then "IslandPlateau"'; Name = "UITheme 2D minimap/preview high-ground & island plateaus"},
    @{Source = $uiTheme; Needle = 'rampFrame.Name = "TerrainRamp"'; Name = "UITheme 2D minimap/preview ramp rendering"},
    @{Source = $uiTheme; Needle = 'block.Name = if isChasm then "AbyssalChasm"'; Name = "UITheme 2D minimap/preview abyssal chasm rendering"},
    # Full bidirectional proportional scaling (1280x720 baseline 0.42x..2.2x via LobbyUiScale + PcHudUiScale + compact/tablet MobileTacticalHud) & PC/Mobile battlefield camera pan
    @{Source = $client; Needle = 'lobbyScaledRoot.Name = "LobbyScaledRoot"'; Name = "Battle.net Lobby virtual-canvas scaled root container"},
    @{Source = $client; Needle = 'lobbyUiScale.Name = "LobbyUiScale"'; Name = "Battle.net Lobby dedicated LobbyUiScale"},
    @{Source = $client; Needle = 'local BASE_W = 1280'; Name = "Bidirectional scaling 16:9 baseline width (1280)"},
    @{Source = $client; Needle = 'local BASE_H = 720'; Name = "Bidirectional scaling 16:9 baseline height (720)"},
    @{Source = $client; Needle = 'local uiScale = math.clamp(math.min(viewport.X / BASE_W, viewport.Y / BASE_H), 0.42, 2.2)'; Name = "Bidirectional uiScale clamping (0.42x..2.2x, scales UP > 1.0 and DOWN < 1.0)"},
    @{Source = $client; Needle = 'UI.lobbyScaledRoot.Size = UDim2.fromScale(1 / uiScale, 1 / uiScale)'; Name = "Edge-to-edge 1 / uiScale virtual-canvas Lobby sizing"},
    @{Source = $client; Needle = 'local topSafe = math.ceil(rawTopSafe / uiScale)'; Name = "Topbar safe offset scaled inside Lobby virtual canvas"},
    @{Source = $client; Needle = 'pcHudRoot.Name = "PcHudRoot"'; Name = "PC In-Game HUD dedicated PcHudRoot container"},
    @{Source = $client; Needle = 'pcHudUiScale.Name = "PcHudUiScale"'; Name = "PC In-Game HUD dedicated PcHudUiScale"},
    @{Source = $client; Needle = 'UI.pcHudRoot.Size = UDim2.fromScale(1 / uiScale, 1 / uiScale)'; Name = "Edge-to-edge 1 / uiScale virtual-canvas PC HUD sizing"},
    @{Source = $client; Needle = 'selectionBox.Parent = matchUi'; Name = "3D drag-box SelectionBox stays OUTSIDE PcHudRoot with zero UIScale"},
    @{Source = $client; Needle = 'settingsModalScale.Name = "InGameMenuScale"'; Name = "Shared Settings modal dedicated InGameMenuScale"},
    @{Source = $client; Needle = 'local mFactor = math.clamp(math.min(viewport.X / 844, viewport.Y / 390), 0.65, 1.65)'; Name = "Bidirectional mobile/tablet HUD scaling factor mFactor (0.65..1.65)"},
    @{Source = $client; Needle = 'math.clamp(math.floor(96 * mFactor), 74, 168)'; Name = "Bidirectional MobileMinimapDock sizing"},
    @{Source = $client; Needle = 'math.clamp(math.floor(44 * mFactor), 34, 74)'; Name = "Bidirectional MobileLeftThumbZone circular button sizing"},
    @{Source = $client; Needle = 'math.clamp(math.floor(46 * mFactor), 36, 78)'; Name = "Bidirectional MobileActionDock circular medallion sizing"},
    @{Source = $client; Needle = 'viewport.X - leftThumbWidth - 24'; Name = "MobileActionDock width clamped clear of MobileLeftThumbZone"},
    @{Source = $client; Needle = 'math.floor(42 * mFactor)'; Name = "Mobile PanBanner compact top-center offset"},
    @{Source = $client; Needle = 'matchUi.Active = false'; Name = "MatchInterface non-blocking Active=false for 3D battlefield input"},
    @{Source = $client; Needle = 'mobileHud.Active = false'; Name = "MobileTacticalHud non-blocking Active=false for 3D battlefield input"},
    @{Source = $client; Needle = 'Enum.UserInputType.MouseButton3'; Name = "PC Middle-Mouse drag battlefield camera pan"},
    @{Source = $client; Needle = 'local edgeMargin = 24'; Name = "PC 24px screen edge-scroll battlefield camera pan"},
    @{Source = $client; Needle = 'S.gestureOwner == "pending" and totalDist > 10'; Name = "Mobile 1-finger drag (>10px) battlefield camera pan"},
    @{Source = $client; Needle = 'Vector2.new(-delta.X * worldPerPx, -delta.Y * worldPerPx)'; Name = "Inverted world-space drag feel for PC/Mobile camera pan"},
    # 3D Environment & Authentic StarCraft 1 Jungle World Workspace.Terrain PBR visual overhaul regression checks
    @{Source = $mapRenderer; Needle = 'workspace.Terrain'; Name = "MapRenderer Workspace.Terrain PBR sculpting reference"},
    @{Source = $mapRenderer; Needle = 'terrain:Clear()'; Name = "MapRenderer Terrain:Clear voxel reset"},
    @{Source = $mapRenderer; Needle = 'terrain:FillBlock('; Name = "MapRenderer Terrain:FillBlock mesa/floor/water sculpting"},
    @{Source = $mapRenderer; Needle = 'terrain:FillWedge('; Name = "MapRenderer Terrain:FillWedge sloped ramp sculpting"},
    @{Source = $mapRenderer; Needle = 'terrain:FillBall('; Name = "MapRenderer Terrain:FillBall natural rocky cliff outcrops"},
    @{Source = $mapRenderer; Needle = 'local function sculptJungleFloorFromGrid('; Name = "MapRenderer .scm 64x64 Jungle World TerrainGrid PBR floor sculpting"},
    @{Source = $mapRenderer; Needle = 'Enum.Material.Grass'; Name = "MapRenderer Jungle World Grass low-ground floor"},
    @{Source = $mapRenderer; Needle = 'Enum.Material.LeafyGrass'; Name = "MapRenderer Jungle World LeafyGrass variation"},
    @{Source = $mapRenderer; Needle = 'Enum.Material.Cobblestone'; Name = "MapRenderer Jungle Temple Cobblestone ancient stone plaza"},
    @{Source = $mapRenderer; Needle = 'Enum.Material.Ground'; Name = "MapRenderer earthy jungle Ground dirt clearings"},
    @{Source = $mapRenderer; Needle = 'Enum.Material.Rock'; Name = "MapRenderer natural Rock cliff faces"},
    @{Source = $mapRenderer; Needle = 'Enum.Material.Water'; Name = "MapRenderer Jungle World Water channels"},
    @{Source = $mapRenderer; Needle = 'terrain.WaterColor = Color3.fromRGB(14, 62, 86)'; Name = "MapRenderer deep jungle-teal WaterColor"},
    @{Source = $mapRenderer; Needle = 'terrain.WaterTransparency = 0.32'; Name = "MapRenderer Jungle World WaterTransparency"},
    @{Source = $mapRenderer; Needle = 'function MapRenderer.clear('; Name = "MapRenderer.clear match-end terrain & model cleanup"},
    @{Source = $server; Needle = 'MapRenderer.clear(matchFolder)'; Name = "Main.server calls MapRenderer.clear on match reset/leave/shutdown"},
    @{Source = $mapRenderer; Needle = 'TemplePlazaOuter'; Name = "MapRenderer central temple stone plaza"},
    @{Source = $mapRenderer; Needle = 'TempleBrazier_'; Name = "MapRenderer central temple corner obelisk crystal braziers"},
    @{Source = $mapRenderer; Needle = 'Instance.new("PointLight")'; Name = "MapRenderer subtle PointLight on temple braziers"},
    @{Source = $mapRenderer; Needle = 'LandingPad_'; Name = "MapRenderer Terran military outpost landing pads"},
    @{Source = $mapRenderer; Needle = 'HazardTrimN_'; Name = "MapRenderer hazard-trimmed Terran landing pad edges"},
    @{Source = $mapRenderer; Needle = 'CanyonDoodads'; Name = "MapRenderer lightweight jungle cliff foliage & rock doodads"},
    @{Source = $mapRenderer; Needle = 'JungleFoliage_'; Name = "MapRenderer Jungle World cliff-rim foliage clusters"},
    @{Source = $mapRenderer; Needle = 'makeDecorWedge(crystals, "Shard"'; Name = "MapRenderer multi-shard faceted StarCraft mineral crystals"},
    @{Source = $mapRenderer; Needle = 'CraterRim_'; Name = "MapRenderer volcanic basalt gas geyser crater rim"},
    @{Source = $mapRenderer; Needle = 'Instance.new("ParticleEmitter")'; Name = "MapRenderer rising Vespene gas plume ParticleEmitter"},
    @{Source = $mapRenderer; Needle = 'Lighting.ClockTime = 14.2'; Name = "MapRenderer bright-daylight Jungle Temple sun ClockTime 14.2"},
    @{Source = $mapRenderer; Needle = 'Lighting.Brightness = 2.45'; Name = "MapRenderer Jungle Temple Brightness 2.45"},
    @{Source = $mapRenderer; Needle = 'bloom.Intensity = 0.35'; Name = "MapRenderer crystal/gas BloomEffect Intensity 0.35"},
    # Admin Map Lobby cleanup, zero startup DataStore warning & StarCraft 1 Terran RTS gameplay/abilities/balance/AI checks
    @{Source = $server; Needle = 'local mapCatalogState = "idle"'; Name = "Server lazy mapCatalogState (no startup DataStore custom-map lookup)"},
    @{Source = $client; Needle = 'UI.mapAdminToggle.Visible = false'; Name = "Client Battle.net Lobby keeps Admin Map button hidden"},
    @{Source = $commandSystem; Needle = 'if action.type == "SetRally" then'; Name = "CommandSystem SetRally normalization"},
    @{Source = $commandSystem; Needle = 'if action.type == "Ability" then'; Name = "CommandSystem Ability normalization"},
    @{Source = $server; Needle = 'elseif action.type == "SetRally" then'; Name = "Server authoritative SetRally handler"},
    @{Source = $server; Needle = 'elseif action.type == "Ability" then'; Name = "Server authoritative Ability handler"},
    @{Source = $server; Needle = 'local buildingRallyPoints:'; Name = "Server buildingRallyPoints tracking"},
    @{Source = $server; Needle = 'playerSupplyCap = function'; Name = "Server CommandCenter/SupplyDepot actual supply cap calculation"},
    @{Source = $server; Needle = 'Gameplay.startWorkerGather = function'; Name = "Server unified continuous mineral/gas worker gathering"},
    @{Source = $server; Needle = 'autoGatherPending'; Name = "Server Auto-Gather on Match Start for starting workers"},
    @{Source = $server; Needle = 'if abilityName == "Stimpack" then'; Name = "Server Marine Stimpack ability"},
    @{Source = $server; Needle = 'elseif abilityName == "ToggleSiege" then'; Name = "Server Siege Tank ToggleSiege ability"},
    @{Source = $server; Needle = 'Combat.calculateSplashDamage('; Name = "Server Siege Mode AoE splash damage"},
    @{Source = $combat; Needle = 'function Combat.calculateSplashDamage('; Name = "Combat AoE splash damage falloff helper"},
    @{Source = $terraEconomy; Needle = 'Cost = 400,'; Name = "StarCraft 1 Command Center 400M cost"},
    @{Source = $terraEconomy; Needle = 'Health = 1500,'; Name = "StarCraft 1 Command Center 1500 HP"},
    @{Source = $terraEconomy; Needle = 'Cost = 150,'; Name = "StarCraft 1 Barracks 150M cost"},
    @{Source = $terraEconomy; Needle = 'Health = 1000,'; Name = "StarCraft 1 Barracks 1000 HP"},
    @{Source = $terraUnits; Needle = 'StimpackEnabled = true'; Name = "StarCraft 1 Marine Stimpack spec"},
    @{Source = $terraUnits; Needle = 'SiegeModeEnabled = true'; Name = "StarCraft 1 Siege Tank Siege Mode spec"},
    @{Source = $terraUnits; Needle = 'SiegeAttackRange = 38'; Name = "StarCraft 1 Siege Tank 38-stud Siege range"},
    @{Source = $terraUnits; Needle = 'SiegeSplashRadius = 8'; Name = "StarCraft 1 Siege Tank 8-stud AoE splash radius"},
    @{Source = $terraUnits; Needle = '"terra-dropship"'; Name = "StarCraft 1 Dropship unit definition"},
    @{Source = $terraUnits; Needle = '"terra-battlecruiser"'; Name = "StarCraft 1 Battlecruiser unit definition"},
    @{Source = $entityVisuals; Needle = 'function EntityVisuals.setSiegeVisual('; Name = "EntityVisuals Siege Mode 3D visual stance updater"},
    @{Source = $aiCommander; Needle = 'AICommander.MAX_WORKERS = 8'; Name = "AI Commander SC1 8-worker macro cap"},
    @{Source = $aiCommander; Needle = 'usedSupply >= supplyCap - 2'; Name = "AI Commander proactive Supply Depot threshold"},
    @{Source = $aiCommander; Needle = 'ctx.triggerAiAbility(aiOwnerId, "Stimpack"'; Name = "AI Commander combat Stimpack micro"},
    @{Source = $aiCommander; Needle = 'ctx.triggerAiAbility(aiOwnerId, "ToggleSiege"'; Name = "AI Commander tactical Siege Mode micro"},
    @{Source = $client; Needle = 'Fn.assignControlGroup = function'; Name = "Client Ctrl+1..9 Control Group assignment"},
    @{Source = $client; Needle = 'Fn.recallControlGroup = function'; Name = "Client 1..9 Control Group recall & double-tap focus"},
    @{Source = $client; Needle = 'type = "SetRally"'; Name = "Client Right-Click building Rally Point dispatch"},
    @{Source = $client; Needle = 'beacon.Name = "RallyBeacon"'; Name = "Client selected-building Rally Point 3D beacon"},
    @{Source = $client; Needle = 'UI.stimpackButton = commandButton("Stimpack"'; Name = "Client Marine Stimpack command card slot"},
    @{Source = $client; Needle = 'UI.siegeButton = commandButton("ToggleSiege"'; Name = "Client Siege Tank Siege Mode command card slot"},
    @{Source = $client; Needle = 'Enum.KeyCode.Home or input.KeyCode == Enum.KeyCode.F1'; Name = "Client Home/F1 snap camera to main Command Center"},
    @{Source = $client; Needle = 'S.lastAlertPosition'; Name = "Client Space snap camera to last combat/alert position"},
    @{Source = $client; Needle = 'match.supplyBlockedToast'; Name = "Client Korean supply-blocked warning toast"},
    @{Source = $client; Needle = 'fx.effect == "SiegeSplash"'; Name = "Client Siege Tank AoE splash shockwave ring VFX"},
    @{Source = $localization; Needle = '보급고가 부족합니다! 서플라이 디포를 건설하세요.'; Name = "Localization Korean supply-blocked warning toast"},
    @{Source = $localization; Needle = '부대 {group} 지정 ({count}기)'; Name = "Localization Korean Control Group assigned toast"}
)

foreach ($check in $checks) {
    if (-not $check.Source.Contains($check.Needle)) {
        throw "Missing $($check.Name)"
    }
}

# Verify all 31 owner-uploaded 2D PNG Asset IDs (22 Terra + 8 Battle.net/Console/Rank UI + dedicated Patrol icon) exist in BOTH AssetCatalog.luau and packaged StarfallCommand.rbxlx
$all31Assets = @(
    @{Key = "UI.LobbyBackdrop"; Id = "rbxassetid://107726853143478"},
    @{Key = "UI.TitleLogo"; Id = "rbxassetid://82694037221908"},
    @{Key = "UI.TopBannerFrame"; Id = "rbxassetid://104933371624042"},
    @{Key = "UI.BattleNetFrame"; Id = "rbxassetid://127348229696496"},
    @{Key = "UI.ConsolePanelFrame"; Id = "rbxassetid://133703048535395"},
    @{Key = "UI.MetalButtonNormal"; Id = "rbxassetid://123503625782611"},
    @{Key = "UI.MetalButtonHover"; Id = "rbxassetid://103677035260359"},
    @{Key = "UI.InGameConsoleFrame"; Id = "rbxassetid://82234032603881"},
    @{Key = "UI.RankBadge"; Id = "rbxassetid://96638905945664"},
    @{Key = "UI.TerranEmblem"; Id = "rbxassetid://82364004753400"},
    @{Key = "UI.MineralsIcon"; Id = "rbxassetid://133620194739080"},
    @{Key = "UI.GasIcon"; Id = "rbxassetid://133691661987171"},
    @{Key = "UI.SupplyIcon"; Id = "rbxassetid://125953228104883"},
    @{Key = "TerraUnits.Worker"; Id = "rbxassetid://100443772720381"},
    @{Key = "TerraUnits.Marine"; Id = "rbxassetid://129754428415336"},
    @{Key = "TerraUnits.SiegeTank"; Id = "rbxassetid://129151526703182"},
    @{Key = "TerraUnits.Dropship"; Id = "rbxassetid://103544769903493"},
    @{Key = "TerraUnits.Valkyrie"; Id = "rbxassetid://83541492273138"},
    @{Key = "TerraUnits.Battlecruiser"; Id = "rbxassetid://70794491735295"},
    @{Key = "TerraBuildings.CommandCenter"; Id = "rbxassetid://113132030478803"},
    @{Key = "TerraBuildings.SupplyDepot"; Id = "rbxassetid://91520928043705"},
    @{Key = "TerraBuildings.Barracks"; Id = "rbxassetid://109110057423366"},
    @{Key = "CommandIcons.Move"; Id = "rbxassetid://88366658184048"},
    @{Key = "CommandIcons.Stop"; Id = "rbxassetid://78463243057466"},
    @{Key = "CommandIcons.Hold"; Id = "rbxassetid://81698073215984"},
    @{Key = "CommandIcons.Attack"; Id = "rbxassetid://113896098607655"},
    @{Key = "CommandIcons.Patrol"; Id = "rbxassetid://119786132951894"},
    @{Key = "CommandIcons.Gather"; Id = "rbxassetid://81690926592400"},
    @{Key = "CommandIcons.Build"; Id = "rbxassetid://94059025768975"},
    @{Key = "CommandIcons.Train"; Id = "rbxassetid://117503822100745"},
    @{Key = "CommandIcons.Cancel"; Id = "rbxassetid://83175694366593"}
)
foreach ($asset in $all31Assets) {
    if (-not $assetCatalog.Contains($asset.Id)) {
        throw "AssetCatalog.luau is missing owner-provided asset ID for $($asset.Key): $($asset.Id)"
    }
    if (-not $text.Contains($asset.Id)) {
        throw "Packaged StarfallCommand.rbxlx is missing owner-provided asset ID for $($asset.Key): $($asset.Id)"
    }
}
if ($uiTheme.Contains("SliceCenter") -or $client.Contains("SliceCenter")) {
    throw "Hardcoded SliceCenter is forbidden on Roblox-downscaled UI PNGs; use ScaleType.Stretch or ScaleType.Fit"
}
if ($client -notmatch '(?s)elseif maxMoved <= 10 then\s+-- Short tap.*?\n\s+if not moveMode and not attackMode then\s+selectEntity\(hitEntity\(endPos\)\)') {
    throw "Touch short tap (<=10px) must select units instead of falling through to position-only gesture handling"
}
$remoteBootstrapIndex = $server.IndexOf('local RoomUpdate = getRemote("RoomUpdate")')
$firstModuleRequireIndex = $server.IndexOf("local RoomManager = require")
if ($remoteBootstrapIndex -lt 0 -or $firstModuleRequireIndex -lt 0 -or $remoteBootstrapIndex -ge $firstModuleRequireIndex) {
    throw "StarfallRemotes must be initialized before server module requires"
}
if ($client -notmatch 'WaitForChild\("StarfallRemotes", 30\)' -or -not $client.Contains("was not initialized by the server within 30 seconds")) {
    throw "Client StarfallRemotes startup wait must have a bounded diagnostic"
}
if ($client -match 'TextChatService:WaitForChild\("TextChannels"\)') {
    throw "TextChannels readiness must not block client startup"
}
if ($client.Contains('TextChatService.TextChannels.RBXGeneral was not ready after 8 seconds')) {
    throw "Client must not fail with 8-second RBXGeneral timeout; use immediate ChannelChat relay"
}
$channelChatRemoteIdx = $server.IndexOf('local ChannelChat = getRemote("ChannelChat")')
if ($channelChatRemoteIdx -lt 0 -or $channelChatRemoteIdx -ge $firstModuleRequireIndex) {
    throw "ChannelChat RemoteEvent must be initialized before server module requires"
}
foreach ($buttonName in @("emptyFilter", "visibilityButton", "maxButton", "mapButton", "modeButton", "join", "moveButton", "attackButton")) {
    $buttonPattern = 'local\s+' + [regex]::Escape($buttonName) + ':\s+TextButton\s*\r?\n\s*' + [regex]::Escape($buttonName) + '\s*=\s*(?:button|commandButton)'
    if ($client -notmatch $buttonPattern) {
        throw "Self-referential button callback must capture initialized local: $buttonName"
    }
}
if ($client -notmatch 'local\s+commandChoice:\s+TextButton\s*\r?\n\s*local\s+barracksChoice:\s+TextButton\s*\r?\n\s*commandChoice\s*=') {
    throw "Self-referential button callback must capture initialized local: commandChoice"
}
if ($client -notmatch 'barracksChoice\s*=') {
    throw "Self-referential button callback must capture initialized local: barracksChoice"
}
if ($server -notmatch 'task\.spawn\(function\(\)\s+roomManager, roomManagerError = RoomManager\.new\("lobby"\)') {
    throw "Room-service initialization must not block server startup"
}
if ($server.Contains('Starfall custom map catalog unavailable: ')) {
    throw "Server must NOT run startup DataStore custom map lookup or emit DataStore unavailable startup warning"
}
if ($client.Contains('UI.mapAdminToggle.Visible = update.isAdministrator') -or $client.Contains('UI.mapAdminToggle.Visible = true')) {
    throw "Admin Map Lobby button must remain permanently hidden from Battle.net Lobby"
}
if (-not $server.Contains('error = roomError') -or -not $client.Contains('t("admin.unavailable"')) {
    throw "Unavailable platform services must be surfaced as unavailable instead of silently appearing ready"
}
if ($roomManager.Contains("Password-protected rooms are unavailable")) {
    throw "Obsolete hard-disabled password stub is still present in RoomManager.luau"
}
$safeBlockMatch = [regex]::Match($roomManager, '(?s)local function copySafeRecord\(record\).*?^end', [System.Text.RegularExpressions.RegexOptions]::Multiline)
if (-not $safeBlockMatch.Success -or $safeBlockMatch.Value.Contains("passwordSalt") -or $safeBlockMatch.Value.Contains("passwordHash")) {
    throw "copySafeRecord must exist and must never expose passwordSalt or passwordHash"
}
if (-not $client.Contains('Fn.sendChatMessage(chatBox.Text, chatBox)') -or
    -not $client.Contains('Fn.sendChatMessage(waitingChatBox.Text, waitingChatBox)') -or
    -not $client.Contains('LobbyRefresh:FireServer({query = "", emptyOnly = false})')) {
    throw "Chat sends must route through immediate ChannelChat sendChatMessage and lobby status must be requested on startup"
}
if ($server -notmatch '(?s)type = "ConstructionStarted",\s*building = buildingSpec\.BuildingId,\s*buildTime = buildingSpec\.BuildTime,\s*\}\)\s*\n\s*elseif action\.type == "Ping" then') {
    throw "Build action branch is malformed before the Ping action branch"
}
if ($rules -notmatch "MAX_SUPPLY\s*=\s*200" -or $rules -notmatch "MAX_SELECTION\s*=\s*12") {
    throw "Game rule caps are missing or changed"
}
if ($roomManager.Contains(':GetMap(') -or $server.Contains(':GetMap(') -or $roomHarness.Contains(':GetMap(')) {
    throw "Invalid MemoryStoreService:GetMap() API call found; use GetHashMap() or GetSortedMap()"
}
if ($client -match 'UDim2\.new\([^,\r\n]+,\s*[^,\r\n]+,\s*(?:[2-9]|\d{2,})\s*,\s*0\)') {
    throw "Swapped Y-scale/Y-offset UDim2.new coordinate found in client UI"
}
if (-not $client.Contains('roomErrorMessage.TextWrapped = true') -or -not $client.Contains('errLabel.TextWrapped = true')) {
    throw "Room error display labels must enable TextWrapped so full error reasons remain readable"
}
if ($server.Contains("ChannelChat:FireAllClients(")) {
    throw "Server must NEVER broadcast channel chat via ChannelChat:FireAllClients; isolate strictly to channel members via FireClient"
}
if ($uiTheme.Contains("UIScale")) {
    throw "UITheme.luau must never attach UIScale"
}
if ($client -match 'Instance\.new\("UIScale"\)\s*[\r\n]+[^\r\n]*\.Parent\s*=\s*(?:ui|matchUi|mobileHud|selectionBox)\b' -or $client -match 'UIScale[^\r\n]*Parent\s*=\s*(?:ui|matchUi|mobileHud|selectionBox)\b') {
    throw "UIScale must NEVER be attached to root ScreenGui, matchUi 3D raycast layer, selectionBox, or MobileTacticalHud (allowed only on LobbyScaledRoot, PcHudRoot, and Settings backdrop)"
}
$uiScaleMatches = [regex]::Matches($client, 'Instance\.new\("UIScale"\)')
if ($uiScaleMatches.Count -lt 1 -or $uiScaleMatches.Count -gt 4) {
    throw "Unexpected UIScale count in Main.client.luau ($($uiScaleMatches.Count)); expected only LobbyUiScale, PcHudUiScale, and Settings InGameMenuScale"
}
if ($client.Contains("FilterStringAsync") -or $client.Contains("GetNonChatStringForBroadcastAsync")) {
    throw "Client must never call TextService filtering directly; filtering must run server-side"
}

# Regression guard: No Luau ambiguous-syntax leading '(' statements after an unterminated line in ANY .luau file
$allLuauFiles = Get-ChildItem -Path (Join-Path $root "src"), (Join-Path $root "tests") -Recurse -Filter *.luau
foreach ($luauFile in $allLuauFiles) {
    $fileLines = Get-Content $luauFile.FullName -Encoding UTF8
    $prevClean = ""
    $prevNum = 0
    for ($lineIdx = 0; $lineIdx -lt $fileLines.Count; $lineIdx++) {
        $cleanLine = ($fileLines[$lineIdx] -replace '--.*$', '').Trim()
        if ($cleanLine -eq "") { continue }
        if ($cleanLine.StartsWith("(")) {
            $isTerminated = ($prevClean -match '(^$|[,{\(\+\-\*\/\%\^=\<\>~#;:]$|\b(then|do|else|return|and|or|not|in|local|elseif|repeat)$)')
            if (-not $isTerminated) {
                throw "Luau ambiguous syntax detected in $($luauFile.Name):$($lineIdx + 1) after line $prevNum [$prevClean] -> [$cleanLine]"
            }
        }
        $prevClean = $cleanLine
        $prevNum = $lineIdx + 1
    }
}

# Regression guard: Client UI files must ONLY use guaranteed Korean Hangul-capable Roblox fonts
$forbiddenFonts = @(
    "Enum.Font.SciFi", "Enum.Font.Michroma", "Enum.Font.Jura", "Enum.Font.Orbitron",
    "Enum.Font.Arcade", "Enum.Font.PressStart2P", "Enum.Font.Code", "Enum.Font.RobotoMono",
    "Enum.Font.Sarpanch", "Enum.Font.TitilliumWeb", "Enum.Font.Oswald", "Enum.Font.Teko",
    "Enum.Font.GothamBlack", "Enum.Font.GothamSemibold"
)
foreach ($badFont in $forbiddenFonts) {
    if ($client.Contains($badFont) -or $uiTheme.Contains($badFont)) {
        throw "Forbidden non-Hangul or deprecated font detected in client UI: $badFont"
    }
}

# Regression guard: Never attach UIGradient directly to TextButton (multiplies and blacks out button TextColor3 in Roblox)
if ($uiTheme -match 'addMetallicGradient\(\s*btn\b') {
    throw "UITheme must never attach UIGradient directly to a TextButton (darkens TextColor3)"
}

# Regression guard: Instance:GetDebugId() requires Plugin capability and crashes normal Server/LocalScripts!
$srcLuauFiles = Get-ChildItem -Path (Join-Path $root "src") -Recurse -Filter *.luau
foreach ($srcFile in $srcLuauFiles) {
    $srcContent = Get-Content $srcFile.FullName -Raw -Encoding UTF8
    if ($srcContent.Contains(":GetDebugId(")) {
        throw "Forbidden Plugin-only :GetDebugId( call detected in $($srcFile.FullName)"
    }
}

# Regression guard: PC PanBanner must never be positioned at Y=8px (overlaps Y=8px top-right Resource/Surrender bar)
if ($client.Contains("UI.panBanner.Position = UDim2.new(0.5, 0, 0, 8)")) {
    throw "PC combat PanBanner overlaps Y=8px top-right Resource/Surrender bar; keep it at Y>=52px"
}

# Regression guard: Portrait and Mobile Medallion and Command Card artwork must use full-bleed ScaleType.Crop
if ($uiTheme -notmatch '(?s)function UITheme\.createPortrait.*?ScaleType = Enum\.ScaleType\.Crop') {
    throw "UITheme.createPortrait must use ScaleType.Crop for full-bleed CRT portrait art"
}
if ($uiTheme -notmatch '(?s)function UITheme\.createMobileMedallion.*?img\.ScaleType = Enum\.ScaleType\.Crop') {
    throw "UITheme.createMobileMedallion must use ScaleType.Crop for full-bleed circular art"
}
if ($uiTheme -notmatch '(?s)function UITheme\.createCommandSlot.*?iconImg\.ScaleType = Enum\.ScaleType\.Crop') {
    throw "UITheme.createCommandSlot must use ScaleType.Crop for full-bleed 3x3 tile art"
}

# Regression guard: UITheme.createButton must NEVER swap bgImage.Image to MetalButtonHover on hover/press (causes visible size jump!)
$createBtnMatch = [regex]::Match($uiTheme, '(?s)function UITheme\.createButton\(.*?\nend\r?\n')
if (-not $createBtnMatch.Success) {
    throw "Could not locate UITheme.createButton function in UITheme.luau"
}
if ($createBtnMatch.Value.Contains("getMetalButtonHover") -or $createBtnMatch.Value.Contains("bgImage.Image =")) {
    throw "UITheme.createButton must keep bgImage.Image constant (MetalButtonNormal) and never swap image on hover/press"
}
if ($uiTheme.Contains("METAL_STROKE_HOVER") -or $createBtnMatch.Value.Contains("Color3.fromRGB(235, 75, 55)")) {
    throw "UITheme.createButton must NEVER render a red hover UIStroke border"
}
if ($uiTheme.Contains('frameArt.Name = "ConsoleFrameArt"')) {
    throw "UITheme.createCrimsonConsole must render uniform 1px crimson UIStroke instead of stretched ConsoleFrameArt PNG"
}
if ($client.Contains("mapButton.TextXAlignment = Enum.TextXAlignment.Left") -or $client.Contains("modeButton.TextXAlignment = Enum.TextXAlignment.Left") -or $client.Contains("maxButton.TextXAlignment = Enum.TextXAlignment.Left")) {
    throw "Create Game dropdown buttons must stay dead-center (never Left-aligned)"
}
if ($client -match 'emblemBox = UITheme\.createCrimsonConsole\(profileModal\.body') {
    throw "Profile Terran Emblem must render cleanly without yellow/red box borders"
}
if ($client -notmatch '(?s)UI\.patrolButton = commandButton\("Patrol".*?"cmd\.patrolTip",\s*"Patrol",\s*"⇄"\)') {
    throw "PC Patrol command slot must use dedicated CommandIcons.Patrol asset with natural white ImageColor3"
}
if ($client -notmatch 'addMobCmd\("MobPatrol",.*"P",\s*"Patrol",') {
    throw "Mobile Patrol command slot must use dedicated CommandIcons.Patrol asset with natural white ImageColor3"
}
if ($assetCatalog -notmatch 'Patrol\s*=\s*"Patrol"') {
    throw "AssetCatalog COMMAND_KEY_MAP must map Patrol directly to Patrol (not Move fallback)"
}
if ($client -notmatch '(?s)local backFromBuildBtn = UITheme\.createCommandSlot\(buildChoices.*?AssetCatalog\.getCommandIcon\("Cancel"\)') {
    throw "BuildBack must use UITheme.createCommandSlot with Cancel full-bleed icon"
}
if ($client -notmatch '(?s)local backFromTrainBtn = UITheme\.createCommandSlot\(barracksChoices.*?AssetCatalog\.getCommandIcon\("Cancel"\)') {
    throw "TrainBack must use UITheme.createCommandSlot with Cancel full-bleed icon"
}

# Exact .scm-parsed LostTemple node & grid count regression checks
$ltMinBlock = [regex]::Match($lostTemple, '(?s)local mineralNodes = \{(.*?)\n\}')
if (-not $ltMinBlock.Success -or ([regex]::Matches($ltMinBlock.Groups[1].Value, 'frozenNode\(')).Count -ne 104) {
    throw "LostTemple.luau must contain exact 104 .scm-parsed MineralNodes"
}
$ltGasBlock = [regex]::Match($lostTemple, '(?s)local gasNodes = \{(.*?)\n\}')
if (-not $ltGasBlock.Success -or ([regex]::Matches($ltGasBlock.Groups[1].Value, 'frozenNode\(')).Count -ne 10) {
    throw "LostTemple.luau must contain exact 10 .scm-parsed GasNodes"
}
$ltStartBlock = [regex]::Match($lostTemple, '(?s)StartLocations = table\.freeze\(\{(.*?)\n\t\}\),')
if (-not $ltStartBlock.Success -or ([regex]::Matches($ltStartBlock.Groups[1].Value, 'Team = ')).Count -ne 4) {
    throw "LostTemple.luau must contain exact 4 .scm-parsed StartLocations"
}
$ltRampBlock = [regex]::Match($lostTemple, '(?s)Ramps = table\.freeze\(\{(.*?)\n\t\}\),')
if (-not $ltRampBlock.Success -or ([regex]::Matches($ltRampBlock.Groups[1].Value, 'frozenRamp\(')).Count -ne 9) {
    throw "LostTemple.luau must contain exact 9 Ramps (4 main + 1 west ridge + 4 central temple)"
}
$ltGridBlock = [regex]::Match($lostTemple, '(?s)local terrainGrid = table\.freeze\(\{(.*?)\n\}\)')
if (-not $ltGridBlock.Success -or ([regex]::Matches($ltGridBlock.Groups[1].Value, '"[WGDTXHIRCK]{64}"')).Count -ne 64) {
    throw "LostTemple.luau must contain exact 64x64 .scm-parsed TerrainGrid rows"
}

# Stage 11: Non-empty Room Name Validation + End-to-End RTS Gameplay Loop & Context-Sensitive 3x3 Command Card
$roomMgr = Get-Content -Raw -Encoding UTF8 (Join-Path $root "src\ServerScriptService\RoomManager.luau")
$roomHarness = Get-Content -Raw -Encoding UTF8 (Join-Path $root "tests\RoomManager_harness.luau")
$entityVis = Get-Content -Raw -Encoding UTF8 (Join-Path $root "src\ReplicatedStorage\Shared\EntityVisuals.luau")
$mapRend = Get-Content -Raw -Encoding UTF8 (Join-Path $root "src\ReplicatedStorage\Shared\MapRenderer.luau")
$cmdSys = Get-Content -Raw -Encoding UTF8 (Join-Path $root "src\ReplicatedStorage\Shared\CommandSystem.luau")

if (-not $roomMgr.Contains('Localization.t("error.roomNameRequired")')) {
    throw "RoomManager.luau must reject empty room names with error.roomNameRequired"
}
if (-not $roomHarness.Contains("방 제목을 입력해 주세요.")) {
    throw "RoomManager_harness.luau must assert empty room name rejection"
}
if (-not $client.Contains('t("error.roomNameRequired")') -or -not $client.Contains('UI.createName:CaptureFocus()')) {
    throw "Client Create Game must validate empty room name, show error.roomNameRequired, and focus UI.createName"
}
if (-not $client.Contains("local function resolveEntityFromHit(") -or -not $client.Contains("local function raycastGround(") -or -not $client.Contains("local function toViewportPos(")) {
    throw "Client must implement ancestor-climbing resolveEntityFromHit, Terrain raycastGround, and GUI-inset-aware toViewportPos"
}
if (-not $client.Contains("WorldToViewportPoint(candidate.Position)")) {
    throw "Client drag-box selection must project entity world positions via WorldToViewportPoint"
}
foreach ($cardMarker in @(
    'EmptyCommandGrid',
    'CommandCenterChoices',
    'CC_TrainWorker',
    'CC_SetRally',
    'Barracks_SetRally',
    'Fn.refreshCommandCard',
    'Fn.syncMobileContext',
    'BuildGhost',
    'Fn.startBuildPlacement',
    'Fn.cancelBuildPlacement'
)) {
    if (-not $client.Contains($cardMarker)) {
        throw "Client context-sensitive 3x3 Command Card / 3D Build Ghost missing marker: $cardMarker"
    }
}
if (-not $entityVis.Contains("sub.CanQuery = true") -or -not $entityVis.Contains("function EntityVisuals.setCarryVisual(")) {
    throw "EntityVisuals.luau must keep visual sub-parts queryable for clicking and support setCarryVisual"
}
if (-not $mapRend.Contains('SetAttribute("ResourceId"') -or -not $mapRend.Contains('SetAttribute("EntityKind", "Resource")')) {
    throw "MapRenderer.luau must tag Mineral/Gas nodes with ResourceId and EntityKind attributes"
}
if (-not $cmdSys.Contains('action.type == "Train"') -or -not $cmdSys.Contains("normalized.unitIds = cleanIds")) {
    throw "CommandSystem.luau must accept Train actions and preserve unitIds"
}
foreach ($srvMarker in @(
    'Gameplay.stepGatherTrips',
    'Gameplay.findClearSpawnPosition',
    'Gameplay.cancelWorkerConstruction',
    'action.type == "Train"',
    'EntityVisuals.setCarryVisual',
    'job.phase == "approaching"',
    'job.phase = "building"',
    'type = "Production"'
)) {
    if (-not $server.Contains($srvMarker)) {
        throw "Main.server.luau end-to-end RTS gameplay loop missing marker: $srvMarker"
    }
}

# BuildGhost placement validation parity, CanQuery=false, live Korean reason tag, and LostTemple 4-base buildability guards
$mapRegSrc = Get-Content -Raw -Encoding UTF8 (Join-Path $root "src\ReplicatedStorage\Shared\MapRegistry.luau")
foreach ($regMarker in @(
    'function MapRegistry:isOnRamp(',
    'function MapRegistry:validateBuildFootprint('
)) {
    if (-not $mapRegSrc.Contains($regMarker)) {
        throw "MapRegistry.luau missing shared building validation helper: $regMarker"
    }
}
if (-not $client.Contains("MapRegistry:validateBuildFootprint(mapId, pos.X, pos.Z, size.X, size.Z)")) {
    throw "Main.client.luau must validate BuildGhost via shared MapRegistry:validateBuildFootprint(mapId, x, z, sizeX, sizeZ)"
}
if (-not $server.Contains("MapRegistry:validateBuildFootprint(mapId, position.X, position.Z, size.X, size.Z)")) {
    throw "Main.server.luau must validate Build via shared MapRegistry:validateBuildFootprint(mapId, x, z, sizeX, sizeZ)"
}
if ($client -match 'MapRegistry:(?:isInsideBounds|isBlocked|isResourcePosition)\(\s*mapId\s*,\s*(?:pos|pt)\s*\)') {
    throw "Regression: Main.client.luau passed Vector3 directly to 2-arg MapRegistry XZ method!"
}
foreach ($ghostMarker in @(
    'ghost.CanQuery = false',
    'ghost.CanCollide = false',
    'reasonGui.Name = "BuildGhostReasonGui"',
    'local function getBuildStatusVisual(',
    'build.statusValid',
    'build.statusInsufficientMinerals',
    'build.statusTerrainBlocked',
    'build.statusOccupied',
    'build.statusOutOfBounds',
    'build.toastInsufficientMinerals',
    'build.toastTerrainBlocked',
    'build.toastOccupied',
    'build.toastOutOfBounds'
)) {
    if (-not $client.Contains($ghostMarker)) {
        throw "Main.client.luau BuildGhost missing required marker: $ghostMarker"
    }
}
foreach ($locGhost in @(
    '건설 가능 (클릭)',
    '미네랄 부족 ({have}/{need})',
    '건설 불가 지형 (절벽·수면·경사로)',
    '다른 건물·자원과 겹침',
    '맵 범위 밖'
)) {
    if (-not $localization.Contains($locGhost)) {
        throw "Localization.luau missing Korean BuildGhost status string: $locGhost"
    }
}

Write-Host "Smoke check passed: project files, valid Roblox XML, packaged source, lobby, room, empty room-name validation, optional-service startup, isolated channel/room chat, Hangul fonts, ambiguous-syntax audit, no GetDebugId, full-bleed 2D art, PreloadAsync, zero red hover stroke, centered ButtonLabel, uniform 1px crimson console, Patrol/Back icons, 4-bay StarCraft PC HUD, context-sensitive 3x3 Command Card + 3D Build Ghost + live Korean reason tag + shared client/server placement validation + multi-part raycast + end-to-end RTS gameplay loop, mobile LobbyUiScale & compact MobileTacticalHud, PC/Mobile battlefield camera pan, authentic SC1 .scm Jungle World LostTemple (104 minerals, 10 geysers, 4 spawns, 9 ramps, 64x64 TerrainGrid) & PBR rendering, and 31-asset verification found"
