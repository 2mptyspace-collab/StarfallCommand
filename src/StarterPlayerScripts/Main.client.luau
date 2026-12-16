local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local StarterGui = game:GetService("StarterGui")
local ContentProvider = game:GetService("ContentProvider")

-- RTS UI: disable CoreGui Health/Backpack/EmotesMenu/PlayerList so Roblox overlays never clash with the top-right HUD or flash red
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.EmotesMenu, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("StarfallRemotes", 30)
if not remotes then
	error("StarfallRemotes was not initialized by the server within 30 seconds")
end

local function waitForRemote(name: string): RemoteEvent
	local remote = remotes:WaitForChild(name, 30)
	if not remote then
		error(string.format("StarfallRemotes.%s was not initialized by the server within 30 seconds", name))
	end
	if not remote:IsA("RemoteEvent") then
		error(string.format("StarfallRemotes.%s must be a RemoteEvent", name))
	end
	return remote
end

local RoomUpdate = waitForRemote("RoomUpdate")
local RoomAction = waitForRemote("RoomAction")
local LobbyRefresh = waitForRemote("LobbyRefresh")
local MatchAction = waitForRemote("MatchAction")
local MatchUpdate = waitForRemote("MatchUpdate")
local MapAdminAction = waitForRemote("MapAdminAction")
local MapAdminUpdate = waitForRemote("MapAdminUpdate")
local ChannelChat = waitForRemote("ChannelChat")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetCatalog = require(Shared:WaitForChild("AssetCatalog"))

-- Preload all 31 Terra Federation & Battle.net/Console/Rank UI 2D PNGs in the background (never blocks lobby UI startup):
-- high-priority LobbyBackdrop + all 8 Battle.net/Console/Rank UI frame & button assets first, then every icon/portrait into Roblox VRAM.
task.spawn(function()
	local priorityIds: {string} = {}
	local priorityGetters = {
		AssetCatalog.getBackdrop,
		AssetCatalog.getTitleLogo,
		AssetCatalog.getTopBannerFrame,
		AssetCatalog.getBattleNetFrame,
		AssetCatalog.getConsolePanelFrame,
		AssetCatalog.getMetalButtonNormal,
		AssetCatalog.getMetalButtonHover,
		AssetCatalog.getInGameConsoleFrame,
		AssetCatalog.getRankBadge,
	}
	for _, getter in priorityGetters do
		local id = getter()
		if id then
			table.insert(priorityIds, id)
		end
	end
	local emblemId = AssetCatalog.getEmblem("Terra Federation")
	if emblemId then
		table.insert(priorityIds, emblemId)
	end
	if #priorityIds > 0 then
		pcall(function()
			ContentProvider:PreloadAsync(priorityIds)
		end)
	end
	local allAssetIds = AssetCatalog.getAllAssetIds()
	if #allAssetIds > 0 then
		pcall(function()
			ContentProvider:PreloadAsync(allAssetIds)
		end)
	end
end)
local Localization = require(Shared:WaitForChild("Localization"))
local CommandSystem = require(Shared:WaitForChild("CommandSystem"))
local Synchronization = require(Shared:WaitForChild("Synchronization"))
local MapRegistry = require(Shared:WaitForChild("MapRegistry")).new()
local TerraUnits = require(Shared:WaitForChild("TerraUnits"))
local TerraEconomy = require(Shared:WaitForChild("TerraEconomy"))
local WaitingRoom = require(Shared:WaitForChild("WaitingRoom"))
local UITheme = require(script.Parent:WaitForChild("UITheme"))

local Colors = UITheme.Colors
local Fonts = UITheme.Fonts
local t = Localization.t

-- Shared state, UI widget registry, and cross-section callbacks
-- Keeps every Luau lexical scope well below the 200-local-variable limit.
local S: {[string]: any} = {
	clientCommandSequence = 0,
	clientSnapshotSequence = 0,
	authoritativeSnapshot = nil,
	edgeScrollEnabled = true,
	combatFxEnabled = true,
	activeLobbyScreen = "channel",
	currentChannel = t("bnet.defaultChannel"),
	activeChannelName = t("bnet.defaultChannel"),
	selectedChannelDraft = t("bnet.defaultChannel"),
	selectedWhisperTarget = nil,
	currentRoomsCache = {},
	customGamesTab = "open",
	emptyOnly = false,
	selectedRoomId = nil,
	selectedRoomEntry = nil,
	selectedPasswordPresent = false,
	selectedHostUserId = nil,
	lastRoomErrorState = false,
	createVisibility = "public",
	createMap = "LostTemple",
	createMode = "Standard",
	createMax = 4,
	createWaitingMode = "2:2",
	createSpeedIndex = 3,
	chatUnavailable = false,
	lastWaitingState = nil,
	cameraPosition = Vector2.new(0, 0),
	cameraZoom = 1,
	mapSize = 320,
	activeMapMetadata = nil,
	matchClockStart = 0,
	selectedEntities = {},
	gestureOwner = nil,
	attackMode = false,
	moveMode = false,
	patrolMode = false,
	gatherMode = false,
	rallyMode = false,
	buildPlacementMode = false,
	buildPlacementBuilding = nil,
	buildGhostValid = false,
	buildGhostReason = nil,
	buildGhostPos = nil,
	playerMinerals = 500,
	playerGas = 150,
	createValidationError = nil,
	lastClickEntity = nil,
	lastClickTime = 0,
	selectMode = false,
	controlGroups = {},
	lastGroupTapKey = nil,
	lastGroupTapTime = 0,
	lastAlertPosition = nil,
	boxSelecting = false,
	boxStart = Vector2.zero,
	deviceMode = "pc",
	touchPoints = {},
	touchStarts = {},
	touchMovedMax = {},
	pinchDistance = nil,
	minimapDragging = false,
	middleDragging = false,
	middleLastPos = nil,
	lobbyScale = 1,
	uiScale = 1,
	lastProductionQueueId = nil,
	selectedBuilding = "terra-command-center",
	activeCardTab = "CMD",
	padState = {forward = false, back = false, left = false, right = false},
	hudRefreshAccumulator = 0,
	lastCameraX = nil,
	lastCameraY = nil,
	lastCameraZoom = nil,
	lastSelectionSig = "",
	lastRoomsSig = "",
	lastCreatedRoomPassword = "",
	playerRecords = {},
	chatTrackers = {},
	channelChatHistories = {},
	channelRosters = {},
	waitingChatHistory = {},
	activeWaitingRoomId = nil,
	targetHighlightEntity = nil,
	targetHighlightColor = nil,
	targetHighlightUntil = 0,
}

local UI: {[string]: any} = {}
local Fn: {[string]: any} = {}
local generalChannel: TextChannel? = nil
local matchCamera = workspace.CurrentCamera

local function fireMatchAction(action)
	S.clientCommandSequence += 1
	action.sequence = S.clientCommandSequence
	MatchAction:FireServer(action)
end

local function mapDisplayName(mapId: any): string
	return Localization.mapName(mapId)
end

local function localizedActionLabel(actionName: string?): string
	if type(actionName) ~= "string" or actionName == "" then
		return ""
	end
	local key = "roomError.action." .. actionName
	local translated = t(key)
	return if translated ~= key then translated else actionName
end

local function resolveMapModule(mapId: any)
	local id = tostring(mapId or "LostTemple")
	local mod = MapRegistry:get(id)
	if mod then
		return mod
	end
	return MapRegistry:get("LostTemple") or MapRegistry:get("LostCanyon")
end

S.activeMapMetadata = resolveMapModule("LostTemple")

local function getPublishedMapIds(): {string}
	local ids: {string} = {}
	local hasLostTemple = false
	local ok, published = pcall(function()
		return MapRegistry:listPublished()
	end)
	if ok and typeof(published) == "table" and #published > 0 then
		for _, entry in published do
			if typeof(entry) == "table" and type(entry.MapId) == "string" then
				if entry.MapId == "LostTemple" then
					hasLostTemple = true
				else
					table.insert(ids, entry.MapId)
				end
			end
		end
	end
	if hasLostTemple then
		table.insert(ids, 1, "LostTemple")
	end
	if #ids == 0 then
		return {"LostTemple", "LostCanyon", "FastInfinite", "Plains2v2"}
	end
	return ids
end

local function formatClock(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	local m = math.floor(s / 60)
	local rem = s % 60
	return string.format("%02d:%02d", m, rem)
end

local function clearListItems(container: Instance)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
end

local function button(parent: Instance, name: string, text: string, position: UDim2, size: UDim2, callback, style: string?, hotkey: string?): TextButton
	return UITheme.createButton(parent, {
		name = name,
		text = text,
		position = position,
		size = size,
		onClick = callback,
		style = style or "secondary",
		hotkey = hotkey,
	})
end

local function label(parent: Instance, name: string, text: string, position: UDim2, size: UDim2, textSize: number?, textColor: Color3?): TextLabel
	return UITheme.createLabel(parent, {
		name = name,
		text = text,
		position = position,
		size = size,
		textSize = textSize or 14,
		textColor = textColor or Colors.TextPrimary,
	})
end

local function getTopSafeOffset(): number
	local inset = GuiService:GetGuiInset()
	return math.clamp(inset.Y, 0, 64)
end

local NON_ENTITY_NAMES: {[string]: boolean} = {
	Ground = true,
	HighGroundPlateaus = true,
	TerrainRamps = true,
	DeploymentPads = true,
	CentralTempleDetails = true,
	CanyonDoodads = true,
	AbyssalChasms = true,
	AbyssalWater = true,
	StarfallMatch = true,
}

local function resolveEntityFromHit(inst: Instance?): BasePart?
	if typeof(inst) ~= "Instance" then
		return nil
	end
	if inst == workspace.Terrain then
		return nil
	end
	local matchFolder = workspace:FindFirstChild("StarfallMatch")
	local cursor: Instance? = inst
	for _ = 1, 5 do
		if not cursor or cursor == workspace or cursor == matchFolder then
			break
		end
		if not NON_ENTITY_NAMES[cursor.Name] then
			local hasEntityAttr = cursor:GetAttribute("EntityId") ~= nil
				or cursor:GetAttribute("UnitId") ~= nil
				or cursor:GetAttribute("BuildingId") ~= nil
				or cursor:GetAttribute("ResourceId") ~= nil
				or cursor:GetAttribute("EntityKind") ~= nil
				or cursor:GetAttribute("Owner") ~= nil
				or cursor:GetAttribute("Resource") ~= nil
				or cursor:GetAttribute("NodeId") ~= nil
			if hasEntityAttr then
				if cursor:IsA("BasePart") then
					return cursor
				elseif cursor:IsA("Model") and cursor.PrimaryPart then
					return cursor.PrimaryPart
				end
			end
		end
		cursor = cursor.Parent
	end
	return nil
end

local function raycastGround(screenPosition: Vector2): Vector3
	local ray = matchCamera:ViewportPointToRay(screenPosition.X, screenPosition.Y)
	local matchFolder = workspace:FindFirstChild("StarfallMatch")
	local groundTargets: {Instance} = {workspace.Terrain}
	if matchFolder then
		for _, name in {"Ground", "HighGroundPlateaus", "TerrainRamps"} do
			local child = matchFolder:FindFirstChild(name)
			if child then
				table.insert(groundTargets, child)
			end
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = groundTargets
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 1500, params)
	if hit then
		return hit.Position
	end
	if math.abs(ray.Direction.Y) > 0.001 then
		local tPlane = -ray.Origin.Y / ray.Direction.Y
		if tPlane > 0 then
			return ray.Origin + ray.Direction * tPlane
		end
	end
	return ray.Origin + ray.Direction.Unit * 100
end

local function raycastPoint(screenPosition: Vector2): Vector3
	return raycastGround(screenPosition)
end

local function clampCamera()
	local clamped = CommandSystem.clampMapPosition(Vector3.new(S.cameraPosition.X, 0, S.cameraPosition.Y), S.mapSize)
	S.cameraPosition = Vector2.new(clamped.X, clamped.Z)
end

local function hpColorForRatio(ratio: number): Color3
	if ratio > 0.65 then
		return Colors.EmeraldBright
	elseif ratio > 0.30 then
		return Colors.Amber
	end
	return Colors.Crimson
end

-- ============================================================================
-- ROOT SCREENGUI & LOBBY CONTAINER
-- ============================================================================
local ui = Instance.new("ScreenGui")
ui.Name = "StarfallCommand"
ui.ResetOnSpawn = false
ui.IgnoreGuiInset = true
ui.DisplayOrder = 10
ui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ui.Parent = player:WaitForChild("PlayerGui")

local lobby = Instance.new("Frame")
lobby.Name = "Lobby"
lobby.Size = UDim2.fromScale(1, 1)
lobby.BackgroundColor3 = Colors.Slate
lobby.BorderSizePixel = 0
lobby.Active = false
lobby.Parent = ui

UITheme.createAtmosphericBackdrop(lobby)

-- Dedicated 2D Battle.net Lobby & Modal virtual-canvas scaled container (LobbyBackdrop stays full-bleed 100% behind it; NEVER on 3D raycast layer)
local lobbyScaledRoot = Instance.new("Frame")
lobbyScaledRoot.Name = "LobbyScaledRoot"
lobbyScaledRoot.Position = UDim2.fromScale(0, 0)
lobbyScaledRoot.Size = UDim2.fromScale(1, 1)
lobbyScaledRoot.BackgroundTransparency = 1
lobbyScaledRoot.BorderSizePixel = 0
lobbyScaledRoot.Active = false
lobbyScaledRoot.ZIndex = 2
lobbyScaledRoot.Parent = lobby

local lobbyUiScale = Instance.new("UIScale")
lobbyUiScale.Name = "LobbyUiScale"
lobbyUiScale.Scale = 1
lobbyUiScale.Parent = lobbyScaledRoot

UI.lobbyScaledRoot = lobbyScaledRoot
UI.lobbyUiScale = lobbyUiScale

local screenStage = Instance.new("Frame")
screenStage.Name = "BattleNetStage"
screenStage.Position = UDim2.fromOffset(12, 84)
screenStage.Size = UDim2.new(1, -24, 1, -96)
screenStage.BackgroundTransparency = 1
screenStage.BorderSizePixel = 0
screenStage.Active = false
screenStage.ZIndex = 2
screenStage.Parent = lobbyScaledRoot

-- ============================================================================
-- BATTLE.NET TOP HEADER STRIP (Shared across Screens A-D)
-- ============================================================================
do
	local titleLogoId = AssetCatalog.getTitleLogo()
	local topBannerId = AssetCatalog.getTopBannerFrame()

	local topBar = UITheme.createArmorFrame(lobbyScaledRoot, {
		name = "TopBar",
		position = UDim2.fromScale(0, 0),
		size = UDim2.new(1, 0, 0, 74),
		backgroundTransparency = 0.24,
		cornerRadius = 0,
		strokeColor = Colors.BronzeLight,
		strokeThickness = 1.5,
		hazardStripes = false,
		rivets = false,
		useFrameArt = false,
		zIndex = 8,
	})

	local headerContent = Instance.new("Frame")
	headerContent.Name = "HeaderContent"
	headerContent.Position = UDim2.fromOffset(0, 0)
	headerContent.Size = UDim2.new(1, 0, 0, 72)
	headerContent.BackgroundTransparency = 1
	headerContent.ZIndex = 2
	headerContent.Parent = topBar

	local logoBadge = UITheme.createPanel(headerContent, {
		name = "LogoBadge",
		anchorPoint = Vector2.new(0, 0.5),
		position = UDim2.new(0, 14, 0.5, 0),
		size = UDim2.fromOffset(if titleLogoId then 256 else 282, if titleLogoId then 54 else 50),
		backgroundColor = Colors.SteelDark,
		backgroundTransparency = if titleLogoId then 1 else 0,
		gradient = titleLogoId == nil,
		gradTop = Color3.fromHex("#292420"),
		gradBot = Color3.fromHex("#110F0D"),
		strokeColor = Colors.BronzeLight,
		strokeThickness = 1.5,
		strokeTransparency = if titleLogoId then 1 else 0,
		cornerRadius = 2,
		rivets = titleLogoId == nil,
	})

	if titleLogoId then
		local titleLogoImg = Instance.new("ImageLabel")
		titleLogoImg.Name = "TitleLogo"
		titleLogoImg.Position = UDim2.fromScale(0, 0)
		titleLogoImg.Size = UDim2.fromScale(1, 1)
		titleLogoImg.BackgroundTransparency = 1
		titleLogoImg.BorderSizePixel = 0
		titleLogoImg.Image = titleLogoId
		titleLogoImg.ScaleType = Enum.ScaleType.Fit
		titleLogoImg.Active = false
		titleLogoImg.ZIndex = 3
		titleLogoImg.Parent = logoBadge
	end

	local emblemHolder = Instance.new("Frame")
	emblemHolder.Name = "TerranEmblem"
	emblemHolder.AnchorPoint = Vector2.new(0, 0.5)
	emblemHolder.Position = UDim2.new(0, 6, 0.5, 0)
	emblemHolder.Size = UDim2.fromOffset(44, 44)
	emblemHolder.BackgroundTransparency = 1
	emblemHolder.Visible = titleLogoId == nil
	emblemHolder.ZIndex = 3
	emblemHolder.Parent = logoBadge
	if titleLogoId == nil then
		UITheme.createEmblem(emblemHolder, "TerranFederation", Colors.Amber)
	end

	local logoTitle = UITheme.createLabel(logoBadge, {
		name = "Logo",
		position = UDim2.fromOffset(56, 6),
		size = UDim2.new(1, -64, 0, 22),
		text = t("app.title"),
		font = Fonts.Display,
		textSize = 18,
		textColor = Color3.fromHex("#F5E9D3"),
	})
	logoTitle.Visible = titleLogoId == nil

	local logoSubtitle = UITheme.createLabel(logoBadge, {
		name = "LogoSubtitle",
		position = UDim2.fromOffset(56, 28),
		size = UDim2.new(1, -64, 0, 15),
		text = t("bnet.subtag"),
		font = Fonts.SemiBold,
		textSize = 10,
		textColor = Colors.IceBlue,
	})
	logoSubtitle.Visible = titleLogoId == nil

	local marqueePanel = UITheme.createCrimsonConsole(headerContent, {
		name = "BattleNetMarquee",
		anchorPoint = Vector2.new(0, 0.5),
		position = UDim2.new(0, 284, 0.5, 0),
		size = UDim2.new(1, -436, 0, 44),
		backgroundColor = Color3.fromHex("#030804"),
		backgroundTransparency = if topBannerId then 0.35 else 0,
		strokeColor = Colors.BronzeLight,
		strokeThickness = 1.5,
		topGlow = false,
		useFrameArt = false,
	})

	if topBannerId then
		local marqueeStroke = marqueePanel:FindFirstChildOfClass("UIStroke")
		if marqueeStroke then
			marqueeStroke.Transparency = 1
		end
		local topBannerArt = Instance.new("ImageLabel")
		topBannerArt.Name = "TopBannerArt"
		topBannerArt.AnchorPoint = Vector2.new(0.5, 0.5)
		topBannerArt.Position = UDim2.fromScale(0.5, 0.5)
		topBannerArt.Size = UDim2.fromScale(1.06, 1.06)
		topBannerArt.BackgroundTransparency = 1
		topBannerArt.BorderSizePixel = 0
		topBannerArt.Image = topBannerId
		topBannerArt.ScaleType = Enum.ScaleType.Stretch
		topBannerArt.Active = false
		topBannerArt.ZIndex = 1
		topBannerArt.Parent = marqueePanel
	else
		local marqueeScan = Instance.new("Frame")
		marqueeScan.Size = UDim2.new(1, 0, 0, 1)
		marqueeScan.Position = UDim2.fromScale(0, 0.5)
		marqueeScan.BackgroundColor3 = Colors.EmeraldBright
		marqueeScan.BackgroundTransparency = 0.85
		marqueeScan.BorderSizePixel = 0
		marqueeScan.Active = false
		marqueeScan.ZIndex = 1
		marqueeScan.Parent = marqueePanel
	end

	local marqueeLabel = UITheme.createLabel(marqueePanel, {
		name = "MarqueeText",
		position = UDim2.fromOffset(26, 4),
		size = UDim2.new(1, -52, 1, -8),
		text = t("bnet.marquee", {online = #Players:GetPlayers(), rooms = 0}),
		font = Fonts.Mono,
		textSize = 13,
		textColor = Colors.EmeraldBright,
		xAlign = Enum.TextXAlignment.Center,
		zIndex = 2,
	})
	marqueeLabel.TextTruncate = Enum.TextTruncate.AtEnd

	local mapAdminToggle = button(headerContent, "MapAdmin", t("header.adminMaps"), UDim2.new(1, -14, 0.5, 2), UDim2.fromOffset(126, 38), function()
		if UI.mapAdminModal then
			UI.mapAdminModal.backdrop.Visible = not UI.mapAdminModal.backdrop.Visible
			if UI.mapAdminModal.backdrop.Visible then
				MapAdminAction:FireServer({type = "Status"})
			end
		end
	end, "amber")
	mapAdminToggle.AnchorPoint = Vector2.new(1, 0.5)
	mapAdminToggle.Visible = false

	UI.topBar = topBar
	UI.headerContent = headerContent
	UI.logoBadge = logoBadge
	UI.logoTitle = logoTitle
	UI.logoSubtitle = logoSubtitle
	UI.marqueePanel = marqueePanel
	UI.marqueeLabel = marqueeLabel
	UI.mapAdminToggle = mapAdminToggle

	Fn.refreshMarquee = function()
		marqueeLabel.Text = t("bnet.marquee", {
			online = #Players:GetPlayers(),
			rooms = #S.currentRoomsCache,
		})
	end
end

-- ============================================================================
-- SCREEN A: BATTLE.NET CHANNEL LOBBY (DEFAULT FIRST SCREEN ON CONNECT!)
-- ============================================================================
do
	local channelLobbyScreen, channelLobbyContent = UITheme.createArmorFrame(screenStage, {
		name = "ChannelLobbyScreen",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		backgroundTransparency = 0.34,
		clipsDescendants = true,
		contentInsetX = 20,
		contentInsetY = 18,
		hazardStripes = true,
		rivets = true,
		zIndex = 3,
	})

	local bnetSidebar = Instance.new("ScrollingFrame")
	bnetSidebar.Name = "BattleNetNavColumn"
	bnetSidebar.Position = UDim2.fromOffset(0, 0)
	bnetSidebar.Size = UDim2.new(0, 174, 1, 0)
	bnetSidebar.BackgroundTransparency = 1
	bnetSidebar.BorderSizePixel = 0
	bnetSidebar.ScrollBarThickness = 3
	bnetSidebar.ScrollBarImageColor3 = Colors.CrimsonBorder
	bnetSidebar.AutomaticCanvasSize = Enum.AutomaticSize.Y
	bnetSidebar.CanvasSize = UDim2.new(0, 0, 0, 0)
	bnetSidebar.ZIndex = 4
	bnetSidebar.Parent = channelLobbyContent

	local sidebarLayout = Instance.new("UIListLayout")
	sidebarLayout.FillDirection = Enum.FillDirection.Vertical
	sidebarLayout.Padding = UDim.new(0, 6)
	sidebarLayout.Parent = bnetSidebar

	local function makeNavButton(name: string, key: string, hotkey: string, callback): TextButton
		return UITheme.createButton(bnetSidebar, {
			name = name,
			size = UDim2.new(1, -2, 0, 46),
			text = t(key),
			style = "bnetNav",
			font = Fonts.Heading,
			textSize = 14,
			hotkey = hotkey,
			zIndex = 5,
			onClick = callback,
		})
	end

	UI.navChannelBtn = makeNavButton("NavChannel", "bnet.navChannel", "1", function() Fn.switchLobbyScreen("channelSelect") end)
	UI.navJoinBtn = makeNavButton("NavJoin", "bnet.navJoin", "2", function() Fn.switchLobbyScreen("customGames") end)
	UI.navCreateBtn = makeNavButton("NavCreate", "bnet.navCreate", "3", function() Fn.switchLobbyScreen("createGame") end)
	UI.navFriendsBtn = makeNavButton("NavFriends", "bnet.navFriends", "4", function()
		if UI.friendsModal then
			Fn.refreshSocial()
			UI.friendsModal.backdrop.Visible = true
		end
	end)
	UI.navLadderBtn = makeNavButton("NavLadder", "bnet.navLadder", "5", function()
		if Fn.refreshProfileStats then Fn.refreshProfileStats() end
		if UI.profileModal then UI.profileModal.backdrop.Visible = true end
	end)
	UI.navSettingsBtn = makeNavButton("NavSettings", "bnet.navSettings", "6", function()
		if UI.settingsSurrenderBtn then UI.settingsSurrenderBtn.Visible = false end
		if UI.settingsModal then UI.settingsModal.backdrop.Visible = true end
	end)

	-- Center Large Channel Chat Area (LobbyChat)
	local channelChatPanel, channelChatContent = UITheme.createCrimsonConsole(channelLobbyContent, {
		name = "LobbyChat",
		position = UDim2.fromOffset(184, 0),
		size = UDim2.new(1, -438, 1, 0),
		backgroundTransparency = 0.16,
		strokeColor = Color3.fromHex("#991B1B"),
		strokeThickness = 1,
		contentInsetX = 12,
		contentInsetY = 12,
		topGlow = true,
		zIndex = 4,
	})

	local _, chatHeaderTitle, chatStatusBadge = UITheme.createSectionHeader(channelChatContent, {
		position = UDim2.fromOffset(0, 0),
		size = UDim2.new(1, 0, 0, 28),
		title = S.currentChannel .. " · " .. t("lobby.chatHeader"),
		pipColor = Colors.EmeraldBright,
		badgeText = t("lobby.chatConnectedBadge"),
		badgeName = "ChatStatusBadge",
		badgeColor = Colors.EmeraldBright,
		badgeSize = UDim2.fromOffset(92, 20),
		height = 28,
		zIndex = 2,
	})

	local chatLog = Instance.new("ScrollingFrame")
	chatLog.Name = "ChatLog"
	chatLog.Position = UDim2.fromOffset(0, 34)
	chatLog.Size = UDim2.new(1, 0, 1, -78)
	chatLog.BackgroundColor3 = Colors.Void
	chatLog.BackgroundTransparency = 0.25
	chatLog.BorderSizePixel = 0
	chatLog.ScrollBarThickness = 6
	chatLog.ScrollBarImageColor3 = Colors.CrimsonBorder
	chatLog.AutomaticCanvasSize = Enum.AutomaticSize.Y
	chatLog.CanvasSize = UDim2.new(0, 0, 0, 0)
	chatLog.ScrollingDirection = Enum.ScrollingDirection.Y
	chatLog.ClipsDescendants = true
	chatLog.ZIndex = 2
	chatLog.Parent = channelChatContent
	local chatLogPad = Instance.new("UIPadding")
	chatLogPad.PaddingLeft = UDim.new(0, 8)
	chatLogPad.PaddingRight = UDim.new(0, 8)
	chatLogPad.PaddingTop = UDim.new(0, 6)
	chatLogPad.PaddingBottom = UDim.new(0, 6)
	chatLogPad.Parent = chatLog
	Instance.new("UIListLayout", chatLog).Padding = UDim.new(0, 4)

	local chatBox = UITheme.createTextBox(channelChatContent, {
		name = "ChatInput",
		anchorPoint = Vector2.new(0, 1),
		position = UDim2.new(0, 0, 1, 0),
		size = UDim2.new(1, -94, 0, 36),
		placeholder = t("lobby.chatInputPlaceholder"),
		textEditable = true,
		strokeColor = Colors.CrimsonBorder,
		zIndex = 2,
	})

	local function handleLocalChatCommand(rawText: string, isWaitingRoom: boolean): boolean
		local trimmed = rawText:match("^%s*(.-)%s*$") or ""
		if trimmed:lower() == "/help" then
			if isWaitingRoom and Fn.appendWaitingSystemLine then
				Fn.appendWaitingSystemLine(t("bnet.helpText"), "#FACC15")
			else
				Fn.appendSystemChatLine(t("bnet.helpText"), "#FACC15")
			end
			return true
		end
		return false
	end

	-- Track latest non-empty text per chat TextBox so Korean Hangul IME commits its final syllable before sending
	Fn.trackImeChatBox = function(box: TextBox)
		if S.chatTrackers[box] then
			return S.chatTrackers[box]
		end
		local tracker = {
			lastText = "",
			sending = false,
			lastSentText = "",
			lastSentClock = 0,
		}
		S.chatTrackers[box] = tracker
		box:GetPropertyChangedSignal("Text"):Connect(function()
			local current = box.Text
			if current ~= "" or box:IsFocused() then
				tracker.lastText = current
			end
		end)
		return tracker
	end

	Fn.sendChatMessage = function(rawText: string, sourceBox: TextBox?)
		local isWaitingRoom = (sourceBox ~= nil and sourceBox == UI.waitingChatBox)
		local function dispatchFinal(textValue: string, tracker: any?)
			local trimmed = Localization.utf8Truncate((textValue:match("^%s*(.-)%s*$") or ""), 200)
			if trimmed == "" then
				if sourceBox then sourceBox.Text = "" end
				if tracker then tracker.lastText = "" end
				return
			end
			local nowClock = os.clock()
			if tracker and tracker.lastSentText == trimmed and (nowClock - tracker.lastSentClock) < 0.08 then
				if sourceBox then sourceBox.Text = "" end
				tracker.lastText = ""
				return
			end
			if tracker then
				tracker.lastSentText = trimmed
				tracker.lastSentClock = nowClock
				tracker.lastText = ""
			end
			if handleLocalChatCommand(trimmed, isWaitingRoom) then
				if sourceBox then sourceBox.Text = "" end
				return
			end
			local targetChannel = S.currentChannel
			if isWaitingRoom then
				local roomId = S.activeWaitingRoomId or (UI.waiting and UI.waiting:GetAttribute("RoomId"))
				if not roomId or tostring(roomId) == "" then
					if sourceBox then sourceBox.Text = "" end
					return
				end
				targetChannel = "room:" .. tostring(roomId)
			end
			ChannelChat:FireServer({
				text = trimmed,
				channel = targetChannel,
			})
			if sourceBox then
				sourceBox.Text = ""
			end
		end

		if sourceBox then
			local tracker = Fn.trackImeChatBox(sourceBox)
			if tracker.sending then
				return
			end
			tracker.sending = true
			local snapshotRaw = if type(rawText) == "string" then rawText else ""
			local snapshotTracked = tracker.lastText or ""
			task.defer(function()
				RunService.Heartbeat:Wait()
				local committed = sourceBox.Text or ""
				local candidate = committed
				if #snapshotRaw > #candidate then
					candidate = snapshotRaw
				end
				if candidate == "" and snapshotTracked ~= "" then
					candidate = snapshotTracked
				elseif #snapshotTracked > #candidate and committed == "" then
					candidate = snapshotTracked
				end
				tracker.sending = false
				dispatchFinal(candidate, tracker)
			end)
			return
		end
		dispatchFinal(tostring(rawText or ""), nil)
	end

	Fn.trackImeChatBox(chatBox)

	local chatSendBtn = button(channelChatContent, "ChatSend", t("lobby.chatSend"), UDim2.new(1, 0, 1, 0), UDim2.fromOffset(86, 36), function()
		Fn.sendChatMessage(chatBox.Text, chatBox)
	end, "crimsonGreen")
	chatSendBtn.AnchorPoint = Vector2.new(1, 1)

	chatBox.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			Fn.sendChatMessage(chatBox.Text, chatBox)
		end
	end)

	-- Right Channel User Roster (FriendsAndPlayers)
	local rosterPanel, rosterContent = UITheme.createCrimsonConsole(channelLobbyContent, {
		name = "FriendsAndPlayers",
		anchorPoint = Vector2.new(1, 0),
		position = UDim2.new(1, 0, 0, 0),
		size = UDim2.new(0, 244, 1, 0),
		backgroundTransparency = 0.16,
		strokeColor = Color3.fromHex("#991B1B"),
		strokeThickness = 1,
		contentInsetX = 12,
		contentInsetY = 12,
		zIndex = 4,
	})

	local rosterHeader = Instance.new("Frame")
	rosterHeader.Name = "RosterHeader"
	rosterHeader.Position = UDim2.fromOffset(0, 0)
	rosterHeader.Size = UDim2.new(1, 0, 0, 28)
	rosterHeader.BackgroundColor3 = Color3.fromHex("#191410")
	rosterHeader.BackgroundTransparency = 0.2
	rosterHeader.BorderSizePixel = 0
	rosterHeader.ZIndex = 2
	rosterHeader.Parent = rosterContent
	local rosterHeaderRule = Instance.new("Frame")
	rosterHeaderRule.AnchorPoint = Vector2.new(0, 1)
	rosterHeaderRule.Position = UDim2.new(0, 0, 1, 0)
	rosterHeaderRule.Size = UDim2.new(1, 0, 0, 1)
	rosterHeaderRule.BackgroundColor3 = Colors.CrimsonBorder
	rosterHeaderRule.BorderSizePixel = 0
	rosterHeaderRule.Parent = rosterHeader

	local rosterTitleLabel = UITheme.createLabel(rosterHeader, {
		name = "SocialTitle",
		position = UDim2.fromOffset(6, 0),
		size = UDim2.new(1, -12, 1, 0),
		text = t("bnet.rosterHeader", {channel = S.activeChannelName, count = #Players:GetPlayers()}),
		font = Fonts.Heading,
		textSize = 12,
		textColor = Colors.IceBlue,
		xAlign = Enum.TextXAlignment.Center,
	})

	local socialList = Instance.new("ScrollingFrame")
	socialList.Name = "SocialList"
	socialList.Position = UDim2.fromOffset(0, 34)
	socialList.Size = UDim2.new(1, 0, 1, -80)
	socialList.BackgroundTransparency = 1
	socialList.BorderSizePixel = 0
	socialList.ScrollBarThickness = 5
	socialList.ScrollBarImageColor3 = Colors.CrimsonBorder
	socialList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	socialList.CanvasSize = UDim2.new(0, 0, 0, 0)
	socialList.ZIndex = 2
	socialList.Parent = rosterContent
	Instance.new("UIListLayout", socialList).Padding = UDim.new(0, 4)

	local rosterFooter = Instance.new("Frame")
	rosterFooter.Name = "RosterFooter"
	rosterFooter.AnchorPoint = Vector2.new(0, 1)
	rosterFooter.Position = UDim2.new(0, 0, 1, 0)
	rosterFooter.Size = UDim2.new(1, 0, 0, 38)
	rosterFooter.BackgroundTransparency = 1
	rosterFooter.ZIndex = 2
	rosterFooter.Parent = rosterContent

	local rosterProfileBtn = button(rosterFooter, "RosterProfile", t("bnet.profileBtn"), UDim2.fromOffset(0, 0), UDim2.new(0.49, -2, 1, 0), function()
		if Fn.refreshProfileStats then Fn.refreshProfileStats() end
		if UI.profileModal then UI.profileModal.backdrop.Visible = true end
	end, "bnetNav")
	rosterProfileBtn.TextSize = 12

	local rosterWhisperBtn = button(rosterFooter, "RosterWhisper", t("bnet.whisperBtn"), UDim2.new(0.51, 2, 0, 0), UDim2.new(0.49, -2, 1, 0), function()
		local target = S.selectedWhisperTarget or player.DisplayName
		Fn.appendSystemChatLine(t("bnet.whisperHint", {name = target}), "#38BDF8")
		if chatBox.TextEditable then
			chatBox.Text = "/w " .. target .. " "
			chatBox:CaptureFocus()
		end
	end, "bnetNav")
	rosterWhisperBtn.TextSize = 12

	UI.channelLobbyScreen = channelLobbyScreen
	UI.bnetSidebar = bnetSidebar
	UI.channelChatPanel = channelChatPanel
	UI.chatHeaderTitle = chatHeaderTitle
	UI.chatStatusBadge = chatStatusBadge
	UI.chatLog = chatLog
	UI.chatBox = chatBox
	UI.chatSendBtn = chatSendBtn
	UI.rosterPanel = rosterPanel
	UI.rosterTitleLabel = rosterTitleLabel
	UI.socialList = socialList
	UI.rosterProfileBtn = rosterProfileBtn
	UI.rosterWhisperBtn = rosterWhisperBtn
end

-- ============================================================================
-- SCREEN B: CHANNEL SELECT (Classic Battle.net Select Channel)
-- ============================================================================
do
	local channelSelectScreen, channelSelectContent = UITheme.createArmorFrame(screenStage, {
		name = "ChannelSelectScreen",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		backgroundTransparency = 0.34,
		clipsDescendants = true,
		contentInsetX = 20,
		contentInsetY = 18,
		hazardStripes = true,
		rivets = true,
		visible = false,
		zIndex = 3,
	})

	local chanTitleLeft = UITheme.createLabel(channelSelectContent, {
		name = "ChannelsHeader",
		position = UDim2.fromOffset(0, 0),
		size = UDim2.new(0.46, -6, 0, 26),
		text = t("channel.listHeader"),
		font = Fonts.Heading,
		textSize = 16,
		textColor = Colors.IceBlue,
		xAlign = Enum.TextXAlignment.Center,
	})

	local chanTitleRight = UITheme.createLabel(channelSelectContent, {
		name = "SelectChannelHeader",
		position = UDim2.new(0.48, 6, 0, 0),
		size = UDim2.new(0.52, -6, 0, 26),
		text = t("channel.title"),
		font = Fonts.Heading,
		textSize = 16,
		textColor = Colors.Amber,
		xAlign = Enum.TextXAlignment.Center,
	})

	local chanListBox, chanListContent = UITheme.createCrimsonConsole(channelSelectContent, {
		name = "ChannelListConsole",
		position = UDim2.fromOffset(0, 32),
		size = UDim2.new(0.46, -6, 1, -32),
		backgroundTransparency = 0.16,
		strokeColor = Color3.fromHex("#991B1B"),
		strokeThickness = 1,
		contentInsetX = 12,
		contentInsetY = 12,
		topGlow = true,
		zIndex = 4,
	})

	local chanListScroll = Instance.new("ScrollingFrame")
	chanListScroll.Name = "ChannelListScroll"
	chanListScroll.Position = UDim2.fromOffset(0, 0)
	chanListScroll.Size = UDim2.fromScale(1, 1)
	chanListScroll.BackgroundTransparency = 1
	chanListScroll.BorderSizePixel = 0
	chanListScroll.ScrollBarThickness = 6
	chanListScroll.ScrollBarImageColor3 = Colors.CrimsonBorder
	chanListScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	chanListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	chanListScroll.ZIndex = 2
	chanListScroll.Parent = chanListContent
	Instance.new("UIListLayout", chanListScroll).Padding = UDim.new(0, 3)

	local chanRightBox, chanRightContent = UITheme.createCrimsonConsole(channelSelectContent, {
		name = "ChannelRightPanel",
		position = UDim2.new(0.48, 6, 0, 32),
		size = UDim2.new(0.52, -6, 1, -86),
		backgroundColor = Color3.fromHex("#06080E"),
		backgroundTransparency = 0.16,
		strokeColor = Color3.fromHex("#991B1B"),
		strokeThickness = 1,
		contentInsetX = 14,
		contentInsetY = 14,
		zIndex = 4,
	})

	local chanPromptLabel = UITheme.createLabel(chanRightContent, {
		name = "ChannelPrompt",
		position = UDim2.fromOffset(4, 4),
		size = UDim2.new(1, -8, 0, 56),
		text = t("channel.prompt"),
		font = Fonts.Body,
		textSize = 14,
		textColor = Colors.TextPrimary,
		wrapped = true,
		yAlign = Enum.TextYAlignment.Top,
	})

	local chanInputLabel = UITheme.createLabel(chanRightContent, {
		name = "ChannelInputLabel",
		position = UDim2.fromOffset(4, 72),
		size = UDim2.fromOffset(108, 38),
		text = t("channel.nameLabel"),
		font = Fonts.Heading,
		textSize = 14,
		textColor = Colors.IceBlue,
	})

	local chanNameInput = UITheme.createTextBox(chanRightContent, {
		name = "ChannelNameInput",
		position = UDim2.fromOffset(118, 72),
		size = UDim2.new(1, -122, 0, 38),
		text = S.activeChannelName,
		placeholder = t("channel.placeholder"),
		strokeColor = Colors.CrimsonBorder,
	})

	local PRESET_KEYS = {
		"channel.preset.central",
		"channel.preset.beginner",
		"channel.preset.duel",
		"channel.preset.team",
		"channel.preset.custom",
		"channel.preset.strategy",
	}

	Fn.renderChannelPresets = function()
		clearListItems(chanListScroll)
		for _, key in PRESET_KEYS do
			local chName = t(key)
			local isSel = (S.selectedChannelDraft == chName)
			local row = Instance.new("TextButton")
			row.Name = "ChannelRow"
			row.Size = UDim2.new(1, -6, 0, 34)
			row.AutomaticSize = Enum.AutomaticSize.None
			row.BackgroundColor3 = isSel and Colors.BnetSelectCyan or Colors.Void
			row.BorderSizePixel = 0
			row.AutoButtonColor = false
			row.Text = "  " .. chName
			row.Font = Fonts.Heading
			row.TextSize = 14
			row.TextColor3 = isSel and Colors.Void or Colors.TextPrimary
			row.TextXAlignment = Enum.TextXAlignment.Left
			row.Parent = chanListScroll
			row.Activated:Connect(function()
				S.selectedChannelDraft = chName
				chanNameInput.Text = chName
				Fn.renderChannelPresets()
			end)
		end
	end
	Fn.renderChannelPresets()

	local confirmChannelBtn = button(channelSelectContent, "ConfirmChannel", t("channel.confirm"), UDim2.new(1, -152, 1, -44), UDim2.fromOffset(142, 42), function()
		if Fn.switchChannel then
			Fn.switchChannel(chanNameInput.Text)
		end
		Fn.switchLobbyScreen("channel")
	end, "crimsonGreen")
	confirmChannelBtn.AnchorPoint = Vector2.new(1, 0)

	chanNameInput.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			if Fn.switchChannel then
				Fn.switchChannel(chanNameInput.Text)
			end
			Fn.switchLobbyScreen("channel")
		end
	end)

	local cancelChannelBtn = button(channelSelectContent, "CancelChannel", t("modal.cancel"), UDim2.new(1, 0, 1, -44), UDim2.fromOffset(142, 42), function()
		Fn.switchLobbyScreen("channel")
	end, "crimson")
	cancelChannelBtn.AnchorPoint = Vector2.new(1, 0)

	UI.channelSelectScreen = channelSelectScreen
	UI.chanTitleLeft = chanTitleLeft
	UI.chanTitleRight = chanTitleRight
	UI.chanPromptLabel = chanPromptLabel
	UI.chanInputLabel = chanInputLabel
	UI.chanNameInput = chanNameInput
	UI.confirmChannelBtn = confirmChannelBtn
	UI.cancelChannelBtn = cancelChannelBtn
end

-- ============================================================================
-- SCREEN C: CUSTOM GAMES / JOIN ROOM (StarCraft Remastered Browser)
-- ============================================================================
do
	local customGamesScreen, customGamesContent = UITheme.createArmorFrame(screenStage, {
		name = "CustomGamesScreen",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		backgroundTransparency = 0.34,
		clipsDescendants = true,
		contentInsetX = 20,
		contentInsetY = 18,
		hazardStripes = true,
		rivets = true,
		visible = false,
		zIndex = 3,
	})

	local customScreenTitle = UITheme.createLabel(customGamesContent, {
		name = "CustomGamesTitle",
		position = UDim2.fromOffset(2, 0),
		size = UDim2.new(0.64, -8, 0, 26),
		text = t("custom.title"),
		font = Fonts.Display,
		textSize = 20,
		textColor = Colors.IceBlue,
	})

	local roomsHeaderSub = UITheme.createLabel(customGamesContent, {
		name = "RoomsTitle",
		anchorPoint = Vector2.new(1, 0),
		position = UDim2.new(0.64, -6, 0, 4),
		size = UDim2.fromOffset(220, 20),
		text = t("lobby.roomsHeader"),
		font = Fonts.SemiBold,
		textSize = 11,
		textColor = Colors.TextMuted,
		xAlign = Enum.TextXAlignment.Right,
	})

	local left, leftContent = UITheme.createCrimsonConsole(customGamesContent, {
		name = "GameRooms",
		position = UDim2.fromOffset(0, 32),
		size = UDim2.new(0.64, -6, 1, -32),
		backgroundTransparency = 0.16,
		strokeColor = Color3.fromHex("#991B1B"),
		strokeThickness = 1,
		contentInsetX = 12,
		contentInsetY = 12,
		topGlow = true,
		zIndex = 4,
	})

	local customTabRow = Instance.new("Frame")
	customTabRow.Name = "CustomGameTabs"
	customTabRow.Position = UDim2.fromOffset(0, 0)
	customTabRow.Size = UDim2.new(1, 0, 0, 28)
	customTabRow.BackgroundTransparency = 1
	customTabRow.ZIndex = 2
	customTabRow.Parent = leftContent

	local openTabBtn: TextButton
	local popularTabBtn: TextButton
	local function setCustomTab(tab: string)
		S.customGamesTab = tab
		UITheme.setButtonActive(openTabBtn, tab == "open", "crimsonGreen", "ghost")
		UITheme.setButtonActive(popularTabBtn, tab == "popular", "crimsonGreen", "ghost")
		if Fn.renderRoomRows then
			Fn.renderRoomRows(S.currentRoomsCache)
		end
	end

	openTabBtn = button(customTabRow, "TabOpenGames", t("custom.tabOpen"), UDim2.fromOffset(0, 0), UDim2.fromOffset(124, 26), function()
		setCustomTab("open")
	end, "crimsonGreen")
	openTabBtn.TextSize = 12

	popularTabBtn = button(customTabRow, "TabPopularGames", t("custom.tabPopular"), UDim2.fromOffset(130, 0), UDim2.fromOffset(124, 26), function()
		setCustomTab("popular")
	end, "ghost")
	popularTabBtn.TextSize = 12

	local roomCountBadge = UITheme.createBadge(customTabRow, {
		name = "RoomCountBadge",
		anchorPoint = Vector2.new(1, 0.5),
		position = UDim2.new(1, 0, 0.5, 0),
		size = UDim2.fromOffset(88, 22),
		text = t("lobby.roomCount", {count = 0}),
		color = Colors.EmeraldBright,
	})

	local browserToolbar = Instance.new("Frame")
	browserToolbar.Name = "BrowserToolbar"
	browserToolbar.Position = UDim2.fromOffset(0, 34)
	browserToolbar.Size = UDim2.new(1, 0, 0, 34)
	browserToolbar.BackgroundTransparency = 1
	browserToolbar.ZIndex = 2
	browserToolbar.Parent = leftContent

	local search = UITheme.createTextBox(browserToolbar, {
		name = "RoomSearch",
		position = UDim2.fromOffset(0, 0),
		size = UDim2.new(1, -242, 1, 0),
		placeholder = t("custom.searchPlaceholder"),
		strokeColor = Colors.CrimsonBorder,
		textSize = 13,
	})

	local emptyFilter: TextButton
	emptyFilter = button(browserToolbar, "EmptyOnly", t("custom.filterBtn"), UDim2.new(1, -236, 0, 0), UDim2.fromOffset(96, 34), function()
		S.emptyOnly = not S.emptyOnly
		emptyFilter.Text = S.emptyOnly and t("lobby.emptyOnly") or t("custom.filterBtn")
		UITheme.setButtonActive(emptyFilter, S.emptyOnly, "amber", "crimsonGreen")
		LobbyRefresh:FireServer({query = search.Text, emptyOnly = S.emptyOnly})
	end, "crimsonGreen")
	emptyFilter.TextSize = 12

	local quickCreateBtn = button(browserToolbar, "QuickCreateRoom", t("custom.createBtn"), UDim2.new(1, -134, 0, 0), UDim2.fromOffset(92, 34), function()
		Fn.switchLobbyScreen("createGame")
	end, "crimsonGreen")
	quickCreateBtn.TextSize = 12

	local refresh = button(browserToolbar, "Refresh", "↻", UDim2.new(1, -36, 0, 0), UDim2.fromOffset(36, 34), function()
		LobbyRefresh:FireServer({query = search.Text, emptyOnly = S.emptyOnly})
	end, "crimsonGreen")
	refresh.TextSize = 17

	search.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			LobbyRefresh:FireServer({query = search.Text, emptyOnly = S.emptyOnly})
		end
	end)

	local columnHeader = Instance.new("Frame")
	columnHeader.Name = "RoomColumnHeader"
	columnHeader.Position = UDim2.fromOffset(0, 74)
	columnHeader.Size = UDim2.new(1, 0, 0, 24)
	columnHeader.BackgroundColor3 = Color3.fromHex("#0C0A0B")
	columnHeader.BorderSizePixel = 0
	columnHeader.ZIndex = 2
	columnHeader.Parent = leftContent
	local colRule = Instance.new("Frame")
	colRule.AnchorPoint = Vector2.new(0, 1)
	colRule.Position = UDim2.new(0, 0, 1, 0)
	colRule.Size = UDim2.new(1, 0, 0, 1)
	colRule.BackgroundColor3 = Colors.CrimsonBorder
	colRule.BorderSizePixel = 0
	colRule.Parent = columnHeader

	local columnLabels: {[string]: TextLabel} = {}
	local function colHead(key: string, xScale: number, wScale: number, xAlign: Enum.TextXAlignment?)
		columnLabels[key] = UITheme.createLabel(columnHeader, {
			position = UDim2.new(xScale, 6, 0, 0),
			size = UDim2.new(wScale, -10, 1, 0),
			text = t(key),
			font = Fonts.SemiBold,
			textSize = 12,
			textColor = Colors.IceBlue,
			xAlign = xAlign or Enum.TextXAlignment.Left,
		})
	end
	colHead("custom.colPlayers", 0, 0.13, Enum.TextXAlignment.Center)
	colHead("custom.colGameName", 0.13, 0.36)
	colHead("custom.colGameType", 0.49, 0.15)
	colHead("custom.colMapName", 0.64, 0.22)
	colHead("custom.colPing", 0.86, 0.14, Enum.TextXAlignment.Center)

	local roomList = Instance.new("ScrollingFrame")
	roomList.Name = "RoomList"
	roomList.Position = UDim2.fromOffset(0, 102)
	roomList.Size = UDim2.new(1, 0, 1, -102)
	roomList.BackgroundTransparency = 1
	roomList.BorderSizePixel = 0
	roomList.ScrollBarThickness = 6
	roomList.ScrollBarImageColor3 = Colors.CrimsonBorder
	roomList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	roomList.CanvasSize = UDim2.new(0, 0, 0, 0)
	roomList.ZIndex = 2
	roomList.Parent = leftContent
	Instance.new("UIListLayout", roomList).Padding = UDim.new(0, 2)

	local emptyState, emptyStateContent = UITheme.createCrimsonConsole(leftContent, {
		name = "RoomEmptyState",
		anchorPoint = Vector2.new(0.5, 0.5),
		position = UDim2.new(0.5, 0, 0.62, 0),
		size = UDim2.new(0.86, 0, 0, 206),
		backgroundColor = Color3.fromHex("#07080A"),
		strokeColor = Colors.CrimsonBorder,
		contentInsetX = 16,
		contentInsetY = 14,
		zIndex = 6,
	})

	local emptyRadarBox = Instance.new("Frame")
	emptyRadarBox.AnchorPoint = Vector2.new(0.5, 0)
	emptyRadarBox.Position = UDim2.new(0.5, 0, 0, 4)
	emptyRadarBox.Size = UDim2.fromOffset(44, 44)
	emptyRadarBox.BackgroundTransparency = 1
	emptyRadarBox.ZIndex = 2
	emptyRadarBox.Parent = emptyStateContent
	UITheme.createEmblem(emptyRadarBox, "Radar", Colors.EmeraldBright)

	local emptyStateTitle = UITheme.createLabel(emptyStateContent, {
		name = "EmptyStateTitle",
		position = UDim2.fromOffset(6, 52),
		size = UDim2.new(1, -12, 0, 22),
		text = t("lobby.emptyTitle"),
		font = Fonts.Heading,
		textSize = 14,
		textColor = Colors.IceBlue,
		xAlign = Enum.TextXAlignment.Center,
	})

	local emptyStateDesc = UITheme.createLabel(emptyStateContent, {
		name = "EmptyStateDesc",
		position = UDim2.fromOffset(8, 76),
		size = UDim2.new(1, -16, 0, 40),
		text = t("lobby.emptyDesc"),
		font = Fonts.Body,
		textSize = 12,
		textColor = Colors.TextMuted,
		xAlign = Enum.TextXAlignment.Center,
		wrapped = true,
	})

	local emptyCreateCta = button(emptyStateContent, "EmptyCreateCTA", t("lobby.emptyCreateCta"), UDim2.new(0.5, 0, 1, -2), UDim2.fromOffset(206, 38), function()
		Fn.switchLobbyScreen("createGame")
	end, "crimsonGreen")
	emptyCreateCta.AnchorPoint = Vector2.new(0.5, 1)

	-- Right Room Briefing Panel (~36% width)
	local center, centerContent = UITheme.createCrimsonConsole(customGamesContent, {
		name = "SelectedRoom",
		position = UDim2.new(0.64, 6, 0, 32),
		size = UDim2.new(0.36, -6, 1, -84),
		backgroundTransparency = 0.16,
		strokeColor = Color3.fromHex("#991B1B"),
		strokeThickness = 1,
		contentInsetX = 12,
		contentInsetY = 12,
		topGlow = true,
		zIndex = 4,
	})

	local roomName = UITheme.createLabel(centerContent, {
		name = "RoomName",
		position = UDim2.fromOffset(0, 0),
		size = UDim2.new(1, 0, 0, 22),
		text = t("lobby.noRoomSelected"),
		font = Fonts.Heading,
		textSize = 15,
		textColor = Colors.IceBlue,
		xAlign = Enum.TextXAlignment.Center,
	})

	local preview = UITheme.createCrimsonConsole(centerContent, {
		name = "RoomPreview",
		anchorPoint = Vector2.new(0.5, 0),
		position = UDim2.new(0.5, 0, 0, 26),
		size = UDim2.new(1, -4, 0.34, 0),
		strokeColor = Colors.BronzeLight,
		clipsDescendants = true,
		useFrameArt = false,
		zIndex = 2,
	})
	local previewConstraint = Instance.new("UISizeConstraint")
	previewConstraint.MinSize = Vector2.new(100, 72)
	previewConstraint.MaxSize = Vector2.new(420, 148)
	previewConstraint.Parent = preview
	UITheme.renderMapPreview(preview, resolveMapModule("LostTemple"))

	local roomDetails = Instance.new("ScrollingFrame")
	roomDetails.Name = "RoomDetails"
	roomDetails.Position = UDim2.new(0, 0, 0.34, 34)
	roomDetails.Size = UDim2.new(1, 0, 0.66, -94)
	roomDetails.BackgroundTransparency = 1
	roomDetails.BorderSizePixel = 0
	roomDetails.ScrollBarThickness = 4
	roomDetails.ScrollBarImageColor3 = Colors.CrimsonBorder
	roomDetails.AutomaticCanvasSize = Enum.AutomaticSize.Y
	roomDetails.CanvasSize = UDim2.new(0, 0, 0, 0)
	roomDetails.ZIndex = 2
	roomDetails.Parent = centerContent
	Instance.new("UIListLayout", roomDetails).Padding = UDim.new(0, 4)

	local inlinePwdPanel = Instance.new("Frame")
	inlinePwdPanel.Name = "InlineJoinPasswordContainer"
	inlinePwdPanel.AnchorPoint = Vector2.new(0, 1)
	inlinePwdPanel.Position = UDim2.new(0, 0, 1, 0)
	inlinePwdPanel.Size = UDim2.new(1, 0, 0, 56)
	inlinePwdPanel.BackgroundTransparency = 1
	inlinePwdPanel.Visible = false
	inlinePwdPanel.ZIndex = 2
	inlinePwdPanel.Parent = centerContent

	local inlinePwdLabel = UITheme.createLabel(inlinePwdPanel, {
		position = UDim2.fromOffset(0, 0),
		size = UDim2.new(1, 0, 0, 18),
		text = t("custom.inlinePasswordLabel"),
		font = Fonts.SemiBold,
		textSize = 11,
		textColor = Colors.Amber,
	})
	local inlinePwdInput = UITheme.createTextBox(inlinePwdPanel, {
		name = "InlineJoinPassword",
		position = UDim2.fromOffset(0, 20),
		size = UDim2.new(1, 0, 0, 34),
		placeholder = t("custom.inlinePasswordPlaceholder"),
		strokeColor = Colors.CrimsonBorder,
	})

	local customActionBar = Instance.new("Frame")
	customActionBar.Name = "CustomGamesActions"
	customActionBar.AnchorPoint = Vector2.new(0, 1)
	customActionBar.Position = UDim2.new(0.64, 6, 1, 0)
	customActionBar.Size = UDim2.new(0.36, -6, 0, 44)
	customActionBar.BackgroundTransparency = 1
	customActionBar.ZIndex = 5
	customActionBar.Parent = customGamesContent

	local join: TextButton
	join = button(customActionBar, "JoinRoom", t("lobby.joinRoom"), UDim2.fromOffset(0, 0), UDim2.new(0.5, -4, 1, 0), function()
		if not S.selectedRoomId then
			join.Text = t("lobby.selectRoomFirst")
			return
		end
		if S.selectedPasswordPresent then
			local inlineText = (inlinePwdInput.Text:match("^%s*(.-)%s*$") or "")
			if inlineText ~= "" then
				RoomAction:FireServer({type = "Join", id = S.selectedRoomId, password = inlineText})
				inlinePwdInput.Text = ""
			else
				UI.passwordOverlay.Visible = true
				UI.passwordInput.Text = ""
			end
		else
			RoomAction:FireServer({type = "Join", id = S.selectedRoomId, password = ""})
		end
	end, "crimsonGreen")
	join.TextSize = 14

	local customCancelBtn = button(customActionBar, "CancelCustomGames", t("custom.backCancel"), UDim2.new(0.5, 4, 0, 0), UDim2.new(0.5, -4, 1, 0), function()
		Fn.switchLobbyScreen("channel")
	end, "crimson")
	customCancelBtn.TextSize = 14

	UI.customGamesScreen = customGamesScreen
	UI.customScreenTitle = customScreenTitle
	UI.roomsHeaderSub = roomsHeaderSub
	UI.left = left
	UI.openTabBtn = openTabBtn
	UI.popularTabBtn = popularTabBtn
	UI.roomCountBadge = roomCountBadge
	UI.search = search
	UI.emptyFilter = emptyFilter
	UI.quickCreateBtn = quickCreateBtn
	UI.columnLabels = columnLabels
	UI.roomList = roomList
	UI.emptyState = emptyState
	UI.emptyStateTitle = emptyStateTitle
	UI.emptyStateDesc = emptyStateDesc
	UI.emptyCreateCta = emptyCreateCta
	UI.center = center
	UI.roomName = roomName
	UI.preview = preview
	UI.roomDetails = roomDetails
	UI.inlinePwdPanel = inlinePwdPanel
	UI.inlinePwdLabel = inlinePwdLabel
	UI.inlinePwdInput = inlinePwdInput
	UI.customActionBar = customActionBar
	UI.join = join
	UI.customCancelBtn = customCancelBtn
end

-- ============================================================================
-- SCREEN D: CREATE GAME (StarCraft Remastered Create Game Screen)
-- ============================================================================
do
	local createGameScreen, createGameContent = UITheme.createArmorFrame(screenStage, {
		name = "CreateGameScreen",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		backgroundTransparency = 0.34,
		clipsDescendants = true,
		contentInsetX = 20,
		contentInsetY = 18,
		hazardStripes = true,
		rivets = true,
		visible = false,
		zIndex = 3,
	})

	local createScreenTitle = UITheme.createLabel(createGameContent, {
		name = "CreateGameTitle",
		position = UDim2.fromOffset(2, 0),
		size = UDim2.new(1, -4, 0, 26),
		text = t("create.screenTitle"),
		font = Fonts.Display,
		textSize = 18,
		textColor = Colors.IceBlue,
	})

	local createFormPanel, createFormContent = UITheme.createCrimsonConsole(createGameContent, {
		name = "CreateForm",
		position = UDim2.fromOffset(0, 32),
		size = UDim2.new(0.61, -6, 0.68, -32),
		backgroundTransparency = 0.16,
		strokeColor = Color3.fromHex("#991B1B"),
		strokeThickness = 1,
		contentInsetX = 14,
		contentInsetY = 12,
		topGlow = true,
		zIndex = 4,
	})

	local createFormScroll = Instance.new("ScrollingFrame")
	createFormScroll.Name = "CreateFormScroll"
	createFormScroll.Position = UDim2.fromOffset(0, 0)
	createFormScroll.Size = UDim2.fromScale(1, 1)
	createFormScroll.BackgroundTransparency = 1
	createFormScroll.BorderSizePixel = 0
	createFormScroll.ScrollBarThickness = 5
	createFormScroll.ScrollBarImageColor3 = Colors.CrimsonBorder
	createFormScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	createFormScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	createFormScroll.ClipsDescendants = true
	createFormScroll.ZIndex = 2
	createFormScroll.Parent = createFormContent
	local createFormPad = Instance.new("UIPadding")
	createFormPad.PaddingRight = UDim.new(0, 6)
	createFormPad.PaddingTop = UDim.new(0, 2)
	createFormPad.PaddingBottom = UDim.new(0, 4)
	createFormPad.Parent = createFormScroll
	Instance.new("UIListLayout", createFormScroll).Padding = UDim.new(0, 8)

	local function makeFormRow(name: string, labelKey: string, height: number?): (Frame, TextLabel, Frame)
		local row = Instance.new("Frame")
		row.Name = name
		row.Size = UDim2.new(1, 0, 0, height or 34)
		row.BackgroundTransparency = 1
		row.Parent = createFormScroll

		local lbl = UITheme.createLabel(row, {
			position = UDim2.fromOffset(0, 0),
			size = UDim2.new(0, 96, 1, 0),
			text = t(labelKey),
			font = Fonts.Heading,
			textSize = 13,
			textColor = Colors.IceBlue,
			xAlign = Enum.TextXAlignment.Right,
		})

		local controlSlot = Instance.new("Frame")
		controlSlot.Name = "Control"
		controlSlot.Position = UDim2.fromOffset(106, 0)
		controlSlot.Size = UDim2.new(1, -108, 1, 0)
		controlSlot.BackgroundTransparency = 1
		controlSlot.Parent = row
		return row, lbl, controlSlot
	end

	local SPEED_KEYS = {"create.speedNormal", "create.speedFast", "create.speedFastest"}
	local TEAM_PRESETS = {
		{mode = "1:1", max = 2},
		{mode = "2:2", max = 4},
		{mode = "3:3", max = 6},
		{mode = "4:4", max = 8},
		{mode = "FFA", max = 8},
	}

	local _, createFieldNameLbl, nameSlot = makeFormRow("RowName", "create.fieldName", 34)
	local createName = UITheme.createTextBox(nameSlot, {
		name = "CreateName",
		size = UDim2.fromScale(1, 1),
		placeholder = t("create.roomNamePlaceholder"),
		strokeColor = Colors.CrimsonBorder,
	})

	local _, createFieldVisLbl, visSlot = makeFormRow("RowVisibility", "create.fieldVisibility", 34)
	local publicRadioBtn = button(visSlot, "PublicRadio", t("create.radioPublic"), UDim2.fromScale(0, 0), UDim2.new(0.48, 0, 1, 0), function()
		S.createVisibility = "public"
		Fn.refreshPrivacyRadios()
	end, "crimson")
	publicRadioBtn.TextSize = 13

	local visibilityButton: TextButton
	visibilityButton = button(visSlot, "Visibility", t("create.radioPrivateOff"), UDim2.new(0.52, 0, 0, 0), UDim2.new(0.48, 0, 1, 0), function()
		S.createVisibility = S.createVisibility == "public" and "private" or "public"
		Fn.refreshPrivacyRadios()
	end, "crimson")
	visibilityButton.TextSize = 13

	local _, createFieldPwdLbl, pwdSlot = makeFormRow("RowPassword", "create.fieldPassword", 34)
	local createPassword = UITheme.createTextBox(pwdSlot, {
		name = "CreatePassword",
		size = UDim2.fromScale(1, 1),
		placeholder = t("create.passwordPublicPlaceholder"),
		textEditable = false,
		textColor = Colors.TextDim,
		backgroundColor = Color3.fromHex("#0D0E11"),
		strokeColor = Colors.BevelRim,
	})

	Fn.syncCreatePasswordField = function()
		local pwdStroke = createPassword:FindFirstChildOfClass("UIStroke")
		if S.createVisibility == "private" then
			createPassword.TextEditable = true
			createPassword.PlaceholderText = t("create.passwordPrivatePlaceholder")
			createPassword.BackgroundColor3 = Colors.Void
			createPassword.TextColor3 = Colors.TextPrimary
			if pwdStroke then pwdStroke.Color = Colors.CrimsonBright end
		else
			createPassword.Text = ""
			createPassword.TextEditable = false
			createPassword.PlaceholderText = t("create.passwordPublicPlaceholder")
			createPassword.BackgroundColor3 = Color3.fromHex("#0D0E11")
			createPassword.TextColor3 = Colors.TextDim
			if pwdStroke then pwdStroke.Color = Colors.BevelRim end
		end
	end

	Fn.refreshPrivacyRadios = function()
		local isPub = S.createVisibility == "public"
		UITheme.setButtonActive(publicRadioBtn, isPub, "primary", "crimson")
		UITheme.setButtonActive(visibilityButton, not isPub, "primary", "crimson")
		publicRadioBtn.Text = isPub and t("create.radioPublic") or t("create.radioPublicOff")
		publicRadioBtn.TextColor3 = isPub and Colors.Amber or Colors.TextMuted
		visibilityButton.Text = (not isPub) and t("create.radioPrivate") or t("create.radioPrivateOff")
		visibilityButton.TextColor3 = (not isPub) and Colors.Amber or Colors.TextMuted
		Fn.syncCreatePasswordField()
		if Fn.refreshCreateStatusLog then Fn.refreshCreateStatusLog() end
	end

	local _, createFieldMapLbl, mapSlot = makeFormRow("RowMap", "create.fieldMap", 34)
	local mapButton: TextButton
	mapButton = button(mapSlot, "Map", mapDisplayName(S.createMap) .. "   ▼", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), function()
		local mapCycle = getPublishedMapIds()
		local nextId = mapCycle[1]
		for index, mapId in mapCycle do
			if mapId == S.createMap then
				nextId = mapCycle[index + 1] or mapCycle[1]
				break
			end
		end
		S.createMap = nextId
		local selectedMapMod = resolveMapModule(S.createMap)
		if selectedMapMod then
			local mapMax = tonumber(selectedMapMod.MaxPlayers) or 8
			local supportedModes = typeof(selectedMapMod.GameModes) == "table" and selectedMapMod.GameModes or {"1:1", "2:2", "3:3", "4:4", "FFA"}
			local currentSupported = false
			for _, m in supportedModes do
				if m == S.createWaitingMode then
					currentSupported = true
					break
				end
			end
			if not currentSupported then
				S.createWaitingMode = if table.find(supportedModes, "2:2") then "2:2" else (supportedModes[1] or "1:1")
			end
			local modeCap = if S.createWaitingMode == "1:1" then 2
				elseif S.createWaitingMode == "2:2" then 4
				elseif S.createWaitingMode == "3:3" then 6
				elseif S.createWaitingMode == "4:4" then 8
				else mapMax
			S.createMax = math.min(modeCap, mapMax)
			if UI.maxButton then
				UI.maxButton.Text = t("create.teamOption", {mode = Localization.modeName(S.createWaitingMode), count = S.createMax}) .. "   ▼"
			end
		end
		mapButton.Text = mapDisplayName(S.createMap) .. "   ▼"
		Fn.updateCreateMapBriefing()
	end, "crimson")

	local _, createFieldModeLbl, modeSlot = makeFormRow("RowGameType", "create.fieldGameType", 34)
	local modeButton: TextButton
	modeButton = button(modeSlot, "Mode", Localization.modeName(S.createMode) .. "   ▼", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), function()
		S.createMode = S.createMode == "Standard" and "Skirmish" or "Standard"
		modeButton.Text = Localization.modeName(S.createMode) .. "   ▼"
		if Fn.refreshCreateStatusLog then Fn.refreshCreateStatusLog() end
	end, "crimson")

	local _, createFieldTeamLbl, teamSlot = makeFormRow("RowTeamCap", "create.fieldTeamCap", 34)
	local maxButton: TextButton
	maxButton = button(teamSlot, "MaxPlayers", t("create.teamOption", {mode = Localization.modeName(S.createWaitingMode), count = S.createMax}) .. "   ▼", UDim2.fromScale(0, 0), UDim2.fromScale(1, 1), function()
		local selectedMapMod = resolveMapModule(S.createMap)
		local mapMax = selectedMapMod and tonumber(selectedMapMod.MaxPlayers) or 8
		local supportedModes = selectedMapMod and typeof(selectedMapMod.GameModes) == "table" and selectedMapMod.GameModes or nil
		local allowedPresets = {}
		for _, preset in TEAM_PRESETS do
			local allowed = true
			if supportedModes then
				allowed = table.find(supportedModes, preset.mode) ~= nil
			end
			if allowed then
				local cap = if preset.mode == "FFA" then mapMax else math.min(preset.max, mapMax)
				table.insert(allowedPresets, {mode = preset.mode, max = cap})
			end
		end
		if #allowedPresets == 0 then
			allowedPresets = TEAM_PRESETS
		end
		local nextPreset = allowedPresets[1]
		for index, preset in allowedPresets do
			if preset.mode == S.createWaitingMode then
				nextPreset = allowedPresets[index + 1] or allowedPresets[1]
				break
			end
		end
		S.createWaitingMode = nextPreset.mode
		S.createMax = nextPreset.max
		maxButton.Text = t("create.teamOption", {mode = Localization.modeName(S.createWaitingMode), count = S.createMax}) .. "   ▼"
		if Fn.refreshCreateStatusLog then Fn.refreshCreateStatusLog() end
	end, "crimson")

	local _, createFieldSpeedLbl, speedSlot = makeFormRow("RowSpeed", "create.fieldSpeed", 34)
	local speedButtons: {TextButton} = {}
	Fn.refreshSpeedButtons = function()
		for idx, btn in speedButtons do
			local active = idx == S.createSpeedIndex
			UITheme.setButtonActive(btn, active, "primary", "crimson")
			btn.Text = (active and "● " or "○ ") .. t(SPEED_KEYS[idx])
			btn.TextColor3 = active and Colors.Amber or Colors.TextMuted
		end
		if Fn.refreshCreateStatusLog then Fn.refreshCreateStatusLog() end
	end
	for idx = 1, 3 do
		local sb = button(speedSlot, "Speed" .. tostring(idx), t(SPEED_KEYS[idx]), UDim2.fromScale((idx - 1) * 0.34, 0), UDim2.new(0.32, 0, 1, 0), function()
			S.createSpeedIndex = idx
			Fn.refreshSpeedButtons()
		end, "crimson")
		sb.TextSize = 12
		table.insert(speedButtons, sb)
	end
	Fn.refreshSpeedButtons()
	Fn.refreshPrivacyRadios()

	-- Right Map Briefing Panel (~39%) — vertical scrollable layout inside padded ConsoleContent (zero overflow/clipping!)
	local createRightPanel, createRightContent = UITheme.createCrimsonConsole(createGameContent, {
		name = "CreateMapBriefing",
		position = UDim2.new(0.61, 6, 0, 32),
		size = UDim2.new(0.39, -6, 1, -84),
		backgroundTransparency = 0.16,
		strokeColor = Color3.fromHex("#991B1B"),
		strokeThickness = 1,
		contentInsetX = 14,
		contentInsetY = 12,
		topGlow = true,
		zIndex = 4,
	})

	local createBriefScroll = Instance.new("ScrollingFrame")
	createBriefScroll.Name = "CreateBriefScroll"
	createBriefScroll.Position = UDim2.fromOffset(0, 0)
	createBriefScroll.Size = UDim2.fromScale(1, 1)
	createBriefScroll.BackgroundTransparency = 1
	createBriefScroll.BorderSizePixel = 0
	createBriefScroll.ScrollBarThickness = 4
	createBriefScroll.ScrollBarImageColor3 = Colors.CrimsonBorder
	createBriefScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	createBriefScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	createBriefScroll.ClipsDescendants = true
	createBriefScroll.ZIndex = 2
	createBriefScroll.Parent = createRightContent
	local createBriefLayout = Instance.new("UIListLayout")
	createBriefLayout.FillDirection = Enum.FillDirection.Vertical
	createBriefLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	createBriefLayout.SortOrder = Enum.SortOrder.LayoutOrder
	createBriefLayout.Padding = UDim.new(0, 8)
	createBriefLayout.Parent = createBriefScroll

	local createPreviewWrap = Instance.new("Frame")
	createPreviewWrap.Name = "CreatePreviewWrap"
	createPreviewWrap.Size = UDim2.new(1, 0, 0, 176)
	createPreviewWrap.BackgroundTransparency = 1
	createPreviewWrap.ClipsDescendants = true
	createPreviewWrap.LayoutOrder = 1
	createPreviewWrap.ZIndex = 2
	createPreviewWrap.Parent = createBriefScroll

	local createPreviewBox = UITheme.createCrimsonConsole(createPreviewWrap, {
		name = "CreateMapPreview",
		anchorPoint = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.5),
		size = UDim2.fromScale(1, 1),
		strokeColor = Colors.BronzeLight,
		clipsDescendants = true,
		useFrameArt = false,
		zIndex = 2,
	})
	local createPreviewAspect = Instance.new("UIAspectRatioConstraint")
	createPreviewAspect.AspectRatio = 1
	createPreviewAspect.DominantAxis = Enum.DominantAxis.Height
	createPreviewAspect.Parent = createPreviewBox

	local createMapTitleLabel = UITheme.createLabel(createBriefScroll, {
		name = "CreateMapTitle",
		size = UDim2.new(1, -4, 0, 22),
		text = mapDisplayName(S.createMap),
		font = Fonts.Display,
		textSize = 15,
		textColor = Colors.Amber,
		xAlign = Enum.TextXAlignment.Center,
		layoutOrder = 2,
	})

	local createMapSpecsLabel = UITheme.createLabel(createBriefScroll, {
		name = "CreateMapSpecs",
		size = UDim2.new(1, -4, 0, 34),
		automaticSize = Enum.AutomaticSize.Y,
		text = "",
		font = Fonts.Mono,
		textSize = 12,
		textColor = Colors.IceBlue,
		xAlign = Enum.TextXAlignment.Center,
		wrapped = true,
		layoutOrder = 3,
	})

	local createMapDescLabel = UITheme.createLabel(createBriefScroll, {
		name = "CreateMapDesc",
		size = UDim2.new(1, -4, 0, 0),
		automaticSize = Enum.AutomaticSize.Y,
		text = t("create.mapDescDefault"),
		font = Fonts.Body,
		textSize = 12,
		textColor = Colors.TextMuted,
		xAlign = Enum.TextXAlignment.Left,
		yAlign = Enum.TextYAlignment.Top,
		wrapped = true,
		layoutOrder = 4,
	})

	Fn.updateCreateMapBriefing = function()
		local mapMod = resolveMapModule(S.createMap)
		UITheme.renderMapPreview(createPreviewBox, mapMod, {showFooter = false})
		createMapTitleLabel.Text = mapDisplayName(S.createMap)
		createMapDescLabel.Text = Localization.mapDescription(S.createMap, mapMod and mapMod.Description)
		local sz = mapMod and mapMod.MapSize or {Width = 280, Length = 280}
		local maxP = mapMod and tonumber(mapMod.MaxPlayers) or 4
		createMapSpecsLabel.Text = t("create.mapSize", {w = sz.Width or 280, l = sz.Length or 280})
			.. "\n" .. t("create.recommendedPlayers", {max = maxP})
		if Fn.refreshCreateStatusLog then Fn.refreshCreateStatusLog() end
	end

	-- Bottom-Left Independent Room Creation Status/Guide Panel (NEVER shares Channel Lobby or Waiting Room chat!)
	local createMiniChat, createMiniChatContent = UITheme.createCrimsonConsole(createGameContent, {
		name = "CreateMiniChat",
		anchorPoint = Vector2.new(0, 1),
		position = UDim2.new(0, 0, 1, 0),
		size = UDim2.new(0.61, -6, 0.32, -8),
		backgroundTransparency = 0.16,
		strokeColor = Color3.fromHex("#991B1B"),
		strokeThickness = 1,
		contentInsetX = 14,
		contentInsetY = 10,
		zIndex = 4,
	})

	local createStatusHeader = UITheme.createLabel(createMiniChatContent, {
		name = "CreateStatusHeader",
		position = UDim2.fromOffset(0, 0),
		size = UDim2.new(1, 0, 0, 20),
		text = t("create.title") .. " · " .. t("create.statusHeader"),
		font = Fonts.Heading,
		textSize = 12,
		textColor = Colors.EmeraldBright,
		zIndex = 2,
	})

	local miniChatLog = Instance.new("ScrollingFrame")
	miniChatLog.Name = "MiniChatLog"
	miniChatLog.Position = UDim2.fromOffset(0, 24)
	miniChatLog.Size = UDim2.new(1, 0, 1, -24)
	miniChatLog.BackgroundTransparency = 1
	miniChatLog.BorderSizePixel = 0
	miniChatLog.ScrollBarThickness = 4
	miniChatLog.ScrollBarImageColor3 = Colors.CrimsonBorder
	miniChatLog.AutomaticCanvasSize = Enum.AutomaticSize.Y
	miniChatLog.CanvasSize = UDim2.new(0, 0, 0, 0)
	miniChatLog.ScrollingDirection = Enum.ScrollingDirection.Y
	miniChatLog.ClipsDescendants = true
	miniChatLog.ZIndex = 2
	miniChatLog.Parent = createMiniChatContent
	Instance.new("UIListLayout", miniChatLog).Padding = UDim.new(0, 4)

	Fn.refreshCreateStatusLog = function()
		clearListItems(miniChatLog)
		if type(S.createValidationError) == "string" and S.createValidationError ~= "" then
			UITheme.createLabel(miniChatLog, {
				name = "CreateValidationWarning",
				size = UDim2.new(1, -6, 0, 0),
				automaticSize = Enum.AutomaticSize.Y,
				text = "⚠ " .. S.createValidationError,
				font = Fonts.Heading,
				textSize = 13,
				textColor = Colors.CrimsonSoft,
				wrapped = true,
				yAlign = Enum.TextYAlignment.Top,
			})
		end
		local privacyStr = if S.createVisibility == "private" then t("create.private") else t("create.public")
		local speedStr = t(SPEED_KEYS[S.createSpeedIndex] or "create.speedFastest")
		local summaryText = t("create.statusSummary", {
			map = mapDisplayName(S.createMap),
			mode = Localization.modeName(S.createMode),
			team = t("create.teamOption", {mode = Localization.modeName(S.createWaitingMode), count = S.createMax}),
			privacy = privacyStr,
			speed = speedStr,
		})
		UITheme.createLabel(miniChatLog, {
			size = UDim2.new(1, -6, 0, 0),
			automaticSize = Enum.AutomaticSize.Y,
			text = summaryText,
			font = Fonts.SemiBold,
			textSize = 12,
			textColor = Colors.IceBlue,
			wrapped = true,
			yAlign = Enum.TextYAlignment.Top,
		})
		UITheme.createLabel(miniChatLog, {
			size = UDim2.new(1, -6, 0, 0),
			automaticSize = Enum.AutomaticSize.Y,
			text = t("create.statusTip"),
			font = Fonts.Body,
			textSize = 12,
			textColor = Colors.TextMuted,
			wrapped = true,
			yAlign = Enum.TextYAlignment.Top,
		})
	end
	Fn.updateCreateMapBriefing()

	createName:GetPropertyChangedSignal("Text"):Connect(function()
		if S.createValidationError ~= nil then
			local trimmed = string.gsub(createName.Text, "^%s*(.-)%s*$", "%1")
			if trimmed ~= "" then
				S.createValidationError = nil
				Fn.refreshCreateStatusLog()
			end
		end
	end)

	-- Bottom-Right Create Action Bar
	local createActionBar = Instance.new("Frame")
	createActionBar.Name = "CreateActionBar"
	createActionBar.AnchorPoint = Vector2.new(0, 1)
	createActionBar.Position = UDim2.new(0.61, 6, 1, 0)
	createActionBar.Size = UDim2.new(0.39, -6, 0, 44)
	createActionBar.BackgroundTransparency = 1
	createActionBar.ZIndex = 5
	createActionBar.Parent = createGameContent

	local confirmCreateButton = button(createActionBar, "ConfirmCreate", t("create.confirmHotkey"), UDim2.fromOffset(0, 0), UDim2.new(0.5, -4, 1, 0), function()
		local trimmedRoomName = string.gsub(createName.Text, "^%s*(.-)%s*$", "%1")
		if trimmedRoomName == "" then
			S.createValidationError = t("error.roomNameRequired")
			if Fn.refreshCreateStatusLog then Fn.refreshCreateStatusLog() end
			Fn.showRoomError(t("error.roomNameRequired"), "Create", true)
			UI.createName:CaptureFocus()
			return
		end
		S.createValidationError = nil
		if Fn.refreshCreateStatusLog then Fn.refreshCreateStatusLog() end
		local outgoingPassword = ""
		if S.createVisibility == "private" then
			local trimmed = (createPassword.Text:match("^%s*(.-)%s*$") or "")
			if trimmed == "" then
				Fn.showRoomError(t("error.privatePasswordRequired"), "Create", true)
				return
			end
			if #trimmed < 4 or #trimmed > 32 then
				Fn.showRoomError(t("error.passwordLengthRange", {min = 4, max = 32}), "Create", true)
				return
			end
			outgoingPassword = trimmed
		end
		local SPEED_VALUES = {"Normal", "Fast", "Fastest"}
		local waitingModeValue = S.createWaitingMode
		S.lastCreatedRoomPassword = if S.createVisibility == "private" then outgoingPassword else ""
		RoomAction:FireServer({
			type = "Create",
			name = trimmedRoomName,
			password = outgoingPassword,
			visibility = S.createVisibility,
			maxPlayers = S.createMax,
			map = S.createMap,
			mode = S.createMode,
			waitingMode = waitingModeValue,
			speed = SPEED_VALUES[S.createSpeedIndex] or "Fastest",
		})
		createPassword.Text = ""
		Fn.switchLobbyScreen("customGames")
	end, "crimsonGreen")
	confirmCreateButton.TextSize = 14

	local cancelCreateButton = button(createActionBar, "CancelCreate", t("create.cancelHotkey"), UDim2.new(0.5, 4, 0, 0), UDim2.new(0.5, -4, 1, 0), function()
		createPassword.Text = ""
		Fn.switchLobbyScreen("channel")
	end, "crimson")
	cancelCreateButton.TextSize = 14

	UI.createGameScreen = createGameScreen
	UI.createScreenTitle = createScreenTitle
	UI.createStatusHeader = createStatusHeader
	UI.createFormPanel = createFormPanel
	UI.createFieldNameLbl = createFieldNameLbl
	UI.createName = createName
	UI.createFieldVisLbl = createFieldVisLbl
	UI.createFieldPwdLbl = createFieldPwdLbl
	UI.createFieldMapLbl = createFieldMapLbl
	UI.createFieldModeLbl = createFieldModeLbl
	UI.createFieldTeamLbl = createFieldTeamLbl
	UI.createFieldSpeedLbl = createFieldSpeedLbl
	UI.mapButton = mapButton
	UI.modeButton = modeButton
	UI.maxButton = maxButton
	UI.createRightPanel = createRightPanel
	UI.createMiniChat = createMiniChat
	UI.miniChatLog = miniChatLog
	UI.createActionBar = createActionBar
	UI.confirmCreateButton = confirmCreateButton
	UI.cancelCreateButton = cancelCreateButton
end

Fn.switchLobbyScreen = function(screenName: string)
	S.activeLobbyScreen = screenName
	UI.channelLobbyScreen.Visible = screenName == "channel"
	UI.channelSelectScreen.Visible = screenName == "channelSelect"
	UI.customGamesScreen.Visible = screenName == "customGames"
	UI.createGameScreen.Visible = screenName == "createGame"

	if screenName == "channelSelect" then
		S.selectedChannelDraft = S.currentChannel
		UI.chanNameInput.Text = S.currentChannel
		Fn.renderChannelPresets()
	elseif screenName == "customGames" then
		LobbyRefresh:FireServer({query = UI.search.Text, emptyOnly = S.emptyOnly})
	elseif screenName == "createGame" then
		Fn.syncCreatePasswordField()
		Fn.updateCreateMapBriefing()
		if Fn.refreshCreateStatusLog then Fn.refreshCreateStatusLog() end
	end
end

-- ============================================================================
-- MODALS (Friends, Profile, Settings, Admin Map Manager, Password, Room Error)
-- ============================================================================
do
	-- 1. Friends Modal
	local friendsModal = UITheme.createModal(lobbyScaledRoot, {
		name = "FriendsOverlay",
		title = t("lobby.socialHeader"),
		size = UDim2.fromOffset(500, 410),
		scaleSize = UDim2.fromScale(0.90, 0.86),
		minSize = Vector2.new(280, 220),
		accentColor = Colors.EmeraldBright,
		zIndex = 27,
	})
	UI.friendsSubLabel = UITheme.createLabel(friendsModal.body, {
		position = UDim2.fromOffset(0, 0),
		size = UDim2.new(1, 0, 0, 20),
		text = t("friends.subtitle", {count = #Players:GetPlayers()}),
		font = Fonts.SemiBold,
		textSize = 12,
		textColor = Colors.IceBlue,
	})
	local friendsScrollPanel, friendsScrollContent = UITheme.createCrimsonConsole(friendsModal.body, {
		position = UDim2.fromOffset(0, 26),
		size = UDim2.new(1, 0, 1, -26),
		contentInsetX = 16,
		contentInsetY = 14,
	})
	local friendsModalList = Instance.new("ScrollingFrame")
	friendsModalList.Name = "FriendsModalList"
	friendsModalList.Position = UDim2.fromOffset(0, 0)
	friendsModalList.Size = UDim2.fromScale(1, 1)
	friendsModalList.BackgroundTransparency = 1
	friendsModalList.BorderSizePixel = 0
	friendsModalList.ScrollBarThickness = 5
	friendsModalList.ScrollBarImageColor3 = Colors.CrimsonBorder
	friendsModalList.AutomaticCanvasSize = Enum.AutomaticSize.Y
	friendsModalList.CanvasSize = UDim2.new(0, 0, 0, 0)
	friendsModalList.ZIndex = 2
	friendsModalList.Parent = friendsScrollContent
	Instance.new("UIListLayout", friendsModalList).Padding = UDim.new(0, 4)

	local closeFriendsBtn = button(friendsModal.footer, "CloseFriends", t("modal.close"), UDim2.new(1, -10, 0.5, 0), UDim2.fromOffset(124, 38), function()
		friendsModal.backdrop.Visible = false
	end, "crimson")
	closeFriendsBtn.AnchorPoint = Vector2.new(1, 0.5)
	UI.friendsModal = friendsModal
	UI.friendsModalList = friendsModalList
	UI.closeFriendsBtn = closeFriendsBtn

	-- 2. Profile Modal (clean Terran Emblem with ZERO yellow/red boxes + crisp 1px uniform crimson console with 14px padding)
	local profileModal = UITheme.createModal(lobbyScaledRoot, {
		name = "ProfileOverlay",
		title = t("profile.title"),
		size = UDim2.fromOffset(500, 380),
		scaleSize = UDim2.fromScale(0.88, 0.84),
		minSize = Vector2.new(280, 220),
		scrollableBody = true,
		accentColor = Color3.fromHex("#991B1B"),
		zIndex = 28,
	})
	local profileBodyPad = Instance.new("UIPadding")
	profileBodyPad.PaddingTop = UDim.new(0, 6)
	profileBodyPad.PaddingBottom = UDim.new(0, 6)
	profileBodyPad.PaddingLeft = UDim.new(0, 2)
	profileBodyPad.PaddingRight = UDim.new(0, 2)
	profileBodyPad.Parent = profileModal.body

	local emblemBox = Instance.new("Frame")
	emblemBox.Name = "ProfileEmblemBox"
	emblemBox.Position = UDim2.fromOffset(0, 0)
	emblemBox.Size = UDim2.fromOffset(88, 88)
	emblemBox.BackgroundTransparency = 1
	emblemBox.BorderSizePixel = 0
	emblemBox.Active = false
	emblemBox.ZIndex = 3
	emblemBox.Parent = profileModal.body

	local profileRankHolder = Instance.new("Frame")
	profileRankHolder.Name = "ProfileRankBadgeHolder"
	profileRankHolder.AnchorPoint = Vector2.new(0.5, 0.5)
	profileRankHolder.Position = UDim2.fromScale(0.5, 0.5)
	profileRankHolder.Size = UDim2.fromScale(1, 1)
	profileRankHolder.BackgroundTransparency = 1
	profileRankHolder.BorderSizePixel = 0
	profileRankHolder.Active = false
	profileRankHolder.ZIndex = 3
	profileRankHolder.Parent = emblemBox
	UITheme.createEmblem(profileRankHolder, "TerranFederation", Colors.Amber)

	UITheme.createLabel(profileModal.body, {
		position = UDim2.fromOffset(102, 4),
		size = UDim2.new(1, -104, 0, 24),
		text = player.DisplayName,
		font = Fonts.Display,
		textSize = 19,
		textColor = Colors.TextPrimary,
	})
	UI.profileSubtitleLabel = UITheme.createLabel(profileModal.body, {
		position = UDim2.fromOffset(102, 30),
		size = UDim2.new(1, -104, 0, 18),
		text = t("profile.subtitle", {name = player.Name}),
		font = Fonts.SemiBold,
		textSize = 12,
		textColor = Colors.IceBlue,
	})
	UI.profileRankBadge = UITheme.createBadge(profileModal.body, {
		position = UDim2.fromOffset(102, 54),
		size = UDim2.fromOffset(132, 22),
		text = t("profile.rankBadge"),
		color = Colors.Amber,
	})
	local statCard, statCardContent = UITheme.createCrimsonConsole(profileModal.body, {
		name = "ProfileStatCard",
		position = UDim2.fromOffset(0, 102),
		size = UDim2.new(1, 0, 0, 136),
		strokeColor = Color3.fromHex("#991B1B"),
		strokeThickness = 1,
		contentInsetX = 14,
		contentInsetY = 14,
	})
	UI.profileSummaryLabel = UITheme.createLabel(statCardContent, {
		position = UDim2.fromOffset(0, 0),
		size = UDim2.fromScale(1, 1),
		text = t("profile.summary"),
		font = Fonts.Body,
		textSize = 13,
		textColor = Colors.TextPrimary,
		wrapped = true,
		yAlign = Enum.TextYAlignment.Top,
	})
	Fn.refreshProfileStats = function()
		local rec = S.playerRecords[tostring(player.UserId)] or {wins = 0, losses = 0}
		local recLine = t("profile.recordLine", {wins = rec.wins or 0, losses = rec.losses or 0})
		UI.profileSummaryLabel.Text = t("profile.summary") .. "\n" .. recLine
	end
	Fn.refreshProfileStats()
	local closeProfBtn = button(profileModal.footer, "CloseProfile", t("modal.close"), UDim2.new(1, -10, 0.5, 0), UDim2.fromOffset(124, 38), function()
		profileModal.backdrop.Visible = false
	end, "crimson")
	closeProfBtn.AnchorPoint = Vector2.new(1, 0.5)
	UI.profileModal = profileModal
	UI.closeProfBtn = closeProfBtn

	-- 3. Settings Modal (accessible in both Lobby and In-Game; uses dedicated InGameMenuScale for compact phones)
	local settingsModal = UITheme.createModal(ui, {
		name = "SettingsOverlay",
		title = t("settings.title"),
		size = UDim2.fromOffset(540, 460),
		scaleSize = UDim2.fromScale(0.90, 0.86),
		minSize = Vector2.new(280, 220),
		scrollableBody = true,
		accentColor = Colors.CrimsonBright,
		zIndex = 58,
	})
	local settingsModalScale = Instance.new("UIScale")
	settingsModalScale.Name = "InGameMenuScale"
	settingsModalScale.Scale = 1
	settingsModalScale.Parent = settingsModal.backdrop
	UI.settingsModalScale = settingsModalScale
	local langRow = UITheme.createCrimsonConsole(settingsModal.body, {position = UDim2.fromOffset(0, 0), size = UDim2.new(1, -6, 0, 46), useFrameArt = false})
	UI.settingsLangLabel = UITheme.createLabel(langRow, {position = UDim2.fromOffset(12, 0), size = UDim2.new(1, -140, 1, 0), text = t("settings.language"), font = Fonts.Heading, textSize = 13, textColor = Colors.IceBlue})
	local settingsLangBtn = button(langRow, "LanguageToggle", t("settings.languageValue"), UDim2.new(1, -10, 0.5, 0), UDim2.fromOffset(118, 30), function()
		local nextLang = if Localization.getLanguage() == "ko" then "en" else "ko"
		Localization.setLanguage(nextLang)
	end, "crimsonGreen")
	settingsLangBtn.AnchorPoint = Vector2.new(1, 0.5)

	local edgeRow = UITheme.createCrimsonConsole(settingsModal.body, {position = UDim2.fromOffset(0, 54), size = UDim2.new(1, -6, 0, 46), useFrameArt = false})
	UI.settingsEdgeLabel = UITheme.createLabel(edgeRow, {position = UDim2.fromOffset(12, 0), size = UDim2.new(1, -140, 1, 0), text = t("settings.edgeScroll"), font = Fonts.Heading, textSize = 13})
	local edgeBtn: TextButton
	edgeBtn = button(edgeRow, "EdgeScrollToggle", t("settings.enabled"), UDim2.new(1, -10, 0.5, 0), UDim2.fromOffset(118, 30), function()
		S.edgeScrollEnabled = not S.edgeScrollEnabled
		edgeBtn.Text = S.edgeScrollEnabled and t("settings.enabled") or t("settings.disabled")
		UITheme.styleButton(edgeBtn, S.edgeScrollEnabled and "success" or "ghost")
	end, "success")
	edgeBtn.AnchorPoint = Vector2.new(1, 0.5)

	local fxRow = UITheme.createCrimsonConsole(settingsModal.body, {position = UDim2.fromOffset(0, 108), size = UDim2.new(1, -6, 0, 46), useFrameArt = false})
	UI.settingsFxLabel = UITheme.createLabel(fxRow, {position = UDim2.fromOffset(12, 0), size = UDim2.new(1, -140, 1, 0), text = t("settings.combatFx"), font = Fonts.Heading, textSize = 13})
	local fxBtn: TextButton
	fxBtn = button(fxRow, "CombatFxToggle", t("settings.enabled"), UDim2.new(1, -10, 0.5, 0), UDim2.fromOffset(118, 30), function()
		S.combatFxEnabled = not S.combatFxEnabled
		fxBtn.Text = S.combatFxEnabled and t("settings.enabled") or t("settings.disabled")
		UITheme.styleButton(fxBtn, S.combatFxEnabled and "success" or "ghost")
	end, "success")
	fxBtn.AnchorPoint = Vector2.new(1, 0.5)

	local controlsCard, controlsCardContent = UITheme.createCrimsonConsole(settingsModal.body, {
		position = UDim2.fromOffset(0, 162),
		size = UDim2.new(1, -6, 0, 140),
		contentInsetX = 18,
		contentInsetY = 16,
	})
	UI.settingsControlsHeader = UITheme.createLabel(controlsCardContent, {position = UDim2.fromOffset(0, 0), size = UDim2.new(1, 0, 0, 18), text = t("settings.controlsHeader"), font = Fonts.SemiBold, textSize = 11, textColor = Colors.IceBlue})
	UI.settingsControlsBody = UITheme.createLabel(controlsCardContent, {position = UDim2.fromOffset(0, 22), size = UDim2.new(1, 0, 1, -22), text = t("settings.controlsBody"), font = Fonts.Body, textSize = 12, textColor = Colors.TextMuted, wrapped = true, yAlign = Enum.TextYAlignment.Top})

	local settingsSurrenderBtn = button(settingsModal.footer, "SettingsSurrender", t("hud.surrender"), UDim2.new(0, 10, 0.5, 0), UDim2.fromOffset(124, 38), function()
		if Fn.requestSurrender then
			Fn.requestSurrender()
		end
	end, "danger")
	settingsSurrenderBtn.AnchorPoint = Vector2.new(0, 0.5)
	settingsSurrenderBtn.Visible = false

	local closeSetBtn = button(settingsModal.footer, "CloseSettings", t("modal.done"), UDim2.new(1, -10, 0.5, 0), UDim2.fromOffset(124, 38), function()
		settingsModal.backdrop.Visible = false
	end, "crimsonGreen")
	closeSetBtn.AnchorPoint = Vector2.new(1, 0.5)

	UI.settingsModal = settingsModal
	UI.settingsLangBtn = settingsLangBtn
	UI.edgeBtn = edgeBtn
	UI.fxBtn = fxBtn
	UI.settingsSurrenderBtn = settingsSurrenderBtn
	UI.closeSetBtn = closeSetBtn
end

-- 4. Admin Map Manager, Password & Room Error Modals
do
	local mapAdminModal = UITheme.createModal(lobbyScaledRoot, {
		name = "MapAdminOverlay",
		title = t("admin.title"),
		size = UDim2.fromOffset(780, 520),
		scaleSize = UDim2.fromScale(0.92, 0.88),
		minSize = Vector2.new(320, 240),
		accentColor = Colors.Amber,
		zIndex = 32,
	})
	local mapAdminOverlay = mapAdminModal.backdrop

	local adminLeftFrame, adminLeftContent = UITheme.createCrimsonConsole(mapAdminModal.body, {name = "AdminFormColumn", position = UDim2.fromOffset(0, 0), size = UDim2.new(0.52, -6, 1, 0), contentInsetX = 18, contentInsetY = 16})
	local adminLeftCol = Instance.new("ScrollingFrame")
	adminLeftCol.Name = "AdminFormScroll"
	adminLeftCol.Position = UDim2.fromOffset(0, 0)
	adminLeftCol.Size = UDim2.fromScale(1, 1)
	adminLeftCol.BackgroundTransparency = 1
	adminLeftCol.BorderSizePixel = 0
	adminLeftCol.ScrollBarThickness = 5
	adminLeftCol.ScrollBarImageColor3 = Colors.CrimsonBorder
	adminLeftCol.AutomaticCanvasSize = Enum.AutomaticSize.Y
	adminLeftCol.CanvasSize = UDim2.new(0, 0, 0, 0)
	adminLeftCol.ZIndex = 2
	adminLeftCol.Parent = adminLeftContent

	local adminRightFrame, adminRightContent = UITheme.createCrimsonConsole(mapAdminModal.body, {name = "AdminActionsColumn", position = UDim2.new(0.52, 6, 0, 0), size = UDim2.new(0.48, -6, 1, 0), contentInsetX = 18, contentInsetY = 16})

	UI.adminFieldIdLbl = UITheme.createLabel(adminLeftCol, {position = UDim2.fromOffset(4, 2), size = UDim2.new(1, -12, 0, 16), text = t("admin.fieldMapId"), font = Fonts.SemiBold, textSize = 11, textColor = Colors.IceBlue})
	local mapIdBox = UITheme.createTextBox(adminLeftCol, {name = "MapId", position = UDim2.fromOffset(4, 20), size = UDim2.new(1, -12, 0, 34), text = "", placeholder = t("admin.mapIdPlaceholder")})

	UI.adminFieldNameLbl = UITheme.createLabel(adminLeftCol, {position = UDim2.fromOffset(4, 62), size = UDim2.new(1, -12, 0, 16), text = t("admin.fieldMapName"), font = Fonts.SemiBold, textSize = 11, textColor = Colors.IceBlue})
	local mapNameBox = UITheme.createTextBox(adminLeftCol, {name = "MapName", position = UDim2.fromOffset(4, 80), size = UDim2.new(1, -12, 0, 34), text = "", placeholder = t("admin.mapNamePlaceholder")})

	UI.adminFieldDescLbl = UITheme.createLabel(adminLeftCol, {position = UDim2.fromOffset(4, 122), size = UDim2.new(1, -12, 0, 16), text = t("admin.fieldMapDesc"), font = Fonts.SemiBold, textSize = 11, textColor = Colors.IceBlue})
	local mapDescription = UITheme.createTextBox(adminLeftCol, {name = "MapDescription", position = UDim2.fromOffset(4, 140), size = UDim2.new(1, -12, 0, 72), text = "", placeholder = t("admin.mapDescPlaceholder"), multiLine = true, wrapped = true, yAlign = Enum.TextYAlignment.Top})

	UI.adminStatusHdr = UITheme.createLabel(adminLeftCol, {position = UDim2.fromOffset(4, 220), size = UDim2.new(1, -12, 0, 16), text = t("admin.statusHeader"), font = Fonts.SemiBold, textSize = 11, textColor = Colors.Amber})
	local adminStatusBox = UITheme.createCrimsonConsole(adminLeftCol, {name = "AdminStatusBox", position = UDim2.fromOffset(4, 238), size = UDim2.new(1, -12, 0, 92), strokeColor = Colors.BronzeLight, useFrameArt = false})
	local adminStatus = UITheme.createLabel(adminStatusBox, {name = "AdminStatus", position = UDim2.fromOffset(8, 6), size = UDim2.new(1, -16, 1, -12), text = t("admin.ready"), font = Fonts.Mono, textSize = 11, textColor = Colors.EmeraldBright, wrapped = true, yAlign = Enum.TextYAlignment.Top})

	UI.adminActionsHdr = UITheme.createLabel(adminRightContent, {position = UDim2.fromOffset(0, 0), size = UDim2.new(1, 0, 0, 18), text = t("admin.actionsHeader"), font = Fonts.SemiBold, textSize = 11, textColor = Colors.IceBlue})
	local adminGrid = Instance.new("ScrollingFrame")
	adminGrid.Name = "AdminButtonGrid"
	adminGrid.Position = UDim2.fromOffset(0, 24)
	adminGrid.Size = UDim2.new(1, 0, 1, -24)
	adminGrid.BackgroundTransparency = 1
	adminGrid.BorderSizePixel = 0
	adminGrid.ScrollBarThickness = 5
	adminGrid.ScrollBarImageColor3 = Colors.CrimsonBorder
	adminGrid.AutomaticCanvasSize = Enum.AutomaticSize.Y
	adminGrid.CanvasSize = UDim2.new(0, 0, 0, 0)
	adminGrid.ZIndex = 2
	adminGrid.Parent = adminRightContent
	local adminGridLayout = Instance.new("UIGridLayout")
	adminGridLayout.CellSize = UDim2.new(0.5, -6, 0, 42)
	adminGridLayout.CellPadding = UDim2.fromOffset(6, 6)
	adminGridLayout.Parent = adminGrid

	local adminButtons: {[string]: TextButton} = {}
	local function adminActionBtn(name: string, key: string, style: string, callback)
		local b = button(adminGrid, name, t(key), UDim2.new(), UDim2.fromOffset(140, 44), callback, style)
		b.TextSize = 12
		b.TextWrapped = true
		adminButtons[key] = b
		return b
	end

	adminActionBtn("Register", "admin.register", "crimsonGreen", function()
		MapAdminAction:FireServer({type = "Register", map = {
			MapName = mapNameBox.Text,
			Description = mapDescription.Text,
			Terrain = "Canyon",
			MapSize = {Width = 220, Length = 220},
			MaxPlayers = 8,
			GameMode = "4:4",
			SpawnPoints = {
				{Position = {X = -70, Y = 4, Z = -70}},
				{Position = {X = -58, Y = 4, Z = -70}},
				{Position = {X = -46, Y = 4, Z = -70}},
				{Position = {X = -34, Y = 4, Z = -70}},
				{Position = {X = 70, Y = 4, Z = 70}},
				{Position = {X = 58, Y = 4, Z = 70}},
				{Position = {X = 46, Y = 4, Z = 70}},
				{Position = {X = 34, Y = 4, Z = 70}},
			},
			ResourceNodes = {{Position = {X = -33, Y = 1, Z = -30}, Amount = 1000}},
			Obstacles = {},
		}})
	end)
	adminActionBtn("Rename", "admin.rename", "crimson", function() MapAdminAction:FireServer({type = "Rename", mapId = mapIdBox.Text, name = mapNameBox.Text}) end)
	adminActionBtn("Description", "admin.description", "crimson", function() MapAdminAction:FireServer({type = "Description", mapId = mapIdBox.Text, description = mapDescription.Text}) end)
	adminActionBtn("Publish", "admin.publish", "success", function() MapAdminAction:FireServer({type = "Publish", mapId = mapIdBox.Text}) end)
	adminActionBtn("Unpublish", "admin.unpublish", "secondary", function() MapAdminAction:FireServer({type = "Unpublish", mapId = mapIdBox.Text}) end)
	adminActionBtn("Delete", "admin.delete", "danger", function() MapAdminAction:FireServer({type = "Delete", mapId = mapIdBox.Text}) end)
	adminActionBtn("Clone", "admin.clone", "crimson", function() MapAdminAction:FireServer({type = "Clone", mapId = mapIdBox.Text}) end)
	adminActionBtn("Version", "admin.version", "crimson", function() MapAdminAction:FireServer({type = "Rename", mapId = mapIdBox.Text, name = mapNameBox.Text}) end)
	adminActionBtn("Preview", "admin.preview", "primary", function() MapAdminAction:FireServer({type = "Preview", mapId = mapIdBox.Text}) end)
	adminActionBtn("SetDefault", "admin.setDefault", "amber", function() MapAdminAction:FireServer({type = "SetDefault", mapId = mapIdBox.Text}) end)

	local closeAdminBtn = button(mapAdminModal.footer, "CloseAdmin", t("modal.close"), UDim2.new(1, -14, 0.5, 0), UDim2.fromOffset(124, 38), function()
		mapAdminOverlay.Visible = false
	end, "crimson")
	closeAdminBtn.AnchorPoint = Vector2.new(1, 0.5)

	MapAdminUpdate.OnClientEvent:Connect(function(update)
		if typeof(update) ~= "table" then return end
		-- Maps are managed via ReplicatedStorage/Shared/Maps/ modules; keep in-game Admin Map button hidden from Battle.net Lobby
		UI.mapAdminToggle.Visible = false
		if update.type == "Rejected" then
			adminStatus.TextColor3 = Colors.CrimsonSoft
			adminStatus.Text = t("admin.denied", {detail = Localization.localizeServerReason(update.error)})
		elseif update.type == "Loading" then
			adminStatus.TextColor3 = Colors.Amber
			adminStatus.Text = t("admin.loading", {detail = tostring(update.error)})
		elseif update.type == "Unavailable" then
			adminStatus.TextColor3 = Colors.CrimsonSoft
			adminStatus.Text = t("admin.unavailable", {detail = tostring(update.error)})
		elseif update.type == "Success" then
			adminStatus.TextColor3 = Colors.EmeraldBright
			adminStatus.Text = t("admin.complete", {action = tostring(update.action)})
			if typeof(update.map) == "table" and type(update.map.MapId) == "string" then
				mapIdBox.Text = update.map.MapId
			end
		end
	end)

	UI.mapAdminModal = mapAdminModal
	UI.mapIdBox = mapIdBox
	UI.mapNameBox = mapNameBox
	UI.mapDescription = mapDescription
	UI.adminButtons = adminButtons
	UI.closeAdminBtn = closeAdminBtn

	-- 5. Password Entry Modal
	local passwordModal = UITheme.createModal(lobbyScaledRoot, {
		name = "PasswordOverlay",
		title = t("password.title"),
		size = UDim2.fromOffset(450, 250),
		scaleSize = UDim2.fromScale(0.86, 0.64),
		minSize = Vector2.new(280, 190),
		scrollableBody = true,
		accentColor = Colors.CrimsonBright,
		zIndex = 26,
	})
	local passwordOverlay = passwordModal.backdrop
	local passwordInput = UITheme.createTextBox(passwordModal.body, {
		name = "PasswordInput",
		position = UDim2.fromOffset(0, 10),
		size = UDim2.new(1, 0, 0, 40),
		placeholder = t("password.placeholder"),
		strokeColor = Colors.CrimsonBorder,
	})
	local cancelPasswordButton = button(passwordModal.footer, "CancelPassword", t("modal.cancel"), UDim2.new(0, 10, 0.5, 0), UDim2.fromOffset(124, 38), function()
		passwordOverlay.Visible = false
	end, "crimson")
	cancelPasswordButton.AnchorPoint = Vector2.new(0, 0.5)
	local confirmPasswordButton = button(passwordModal.footer, "ConfirmPassword", t("password.confirm"), UDim2.new(1, -10, 0.5, 0), UDim2.fromOffset(128, 38), function()
		if S.selectedRoomId then
			RoomAction:FireServer({type = "Join", id = S.selectedRoomId, password = passwordInput.Text})
		end
		passwordOverlay.Visible = false
		passwordInput.Text = ""
	end, "crimsonGreen")
	confirmPasswordButton.AnchorPoint = Vector2.new(1, 0.5)

	UI.passwordModal = passwordModal
	UI.passwordOverlay = passwordOverlay
	UI.passwordInput = passwordInput
	UI.cancelPasswordButton = cancelPasswordButton
	UI.confirmPasswordButton = confirmPasswordButton

	-- 6. Room Error Overlay (ZIndex = 50)
	local roomErrorModal = UITheme.createModal(lobbyScaledRoot, {
		name = "RoomErrorOverlay",
		title = t("roomError.title"),
		titleName = "RoomErrorTitle",
		titleColor = Color3.fromHex("#FCA5A5"),
		size = UDim2.fromOffset(560, 320),
		scaleSize = UDim2.fromScale(0.90, 0.80),
		minSize = Vector2.new(280, 210),
		footerHeight = 66,
		accentColor = Colors.CrimsonBright,
		zIndex = 50,
	})
	local roomErrorOverlay = roomErrorModal.backdrop
	local roomErrorTitle = roomErrorModal.titleLabel

	local roomErrorScroll = Instance.new("ScrollingFrame")
	roomErrorScroll.Name = "RoomErrorBody"
	roomErrorScroll.Position = UDim2.fromOffset(0, 0)
	roomErrorScroll.Size = UDim2.new(1, 0, 1, 0)
	roomErrorScroll.BackgroundColor3 = Colors.Void
	roomErrorScroll.BorderSizePixel = 0
	roomErrorScroll.ScrollBarThickness = 5
	roomErrorScroll.ScrollBarImageColor3 = Colors.CrimsonBright
	roomErrorScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	roomErrorScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	roomErrorScroll.Parent = roomErrorModal.body
	local errScrollStroke = Instance.new("UIStroke")
	errScrollStroke.Color = Colors.CrimsonBorder
	errScrollStroke.Thickness = 1
	errScrollStroke.Parent = roomErrorScroll

	local roomErrorPadding = Instance.new("UIPadding")
	roomErrorPadding.PaddingTop = UDim.new(0, 12)
	roomErrorPadding.PaddingBottom = UDim.new(0, 12)
	roomErrorPadding.PaddingLeft = UDim.new(0, 14)
	roomErrorPadding.PaddingRight = UDim.new(0, 14)
	roomErrorPadding.Parent = roomErrorScroll

	local roomErrorMessage = Instance.new("TextLabel")
	roomErrorMessage.Name = "RoomErrorMessage"
	roomErrorMessage.Position = UDim2.fromOffset(0, 0)
	roomErrorMessage.Size = UDim2.new(1, 0, 0, 0)
	roomErrorMessage.AutomaticSize = Enum.AutomaticSize.Y
	roomErrorMessage.BackgroundTransparency = 1
	roomErrorMessage.Text = ""
	roomErrorMessage.TextColor3 = Colors.TextPrimary
	roomErrorMessage.Font = Fonts.Body
	roomErrorMessage.TextSize = 15
	roomErrorMessage.TextWrapped = true
	roomErrorMessage.TextXAlignment = Enum.TextXAlignment.Left
	roomErrorMessage.TextYAlignment = Enum.TextYAlignment.Top
	roomErrorMessage.Parent = roomErrorScroll

	local roomErrorClose = button(roomErrorModal.footer, "CloseRoomError", t("modal.close"), UDim2.new(1, -14, 0.5, 0), UDim2.fromOffset(148, 52), function()
		roomErrorOverlay.Visible = false
		if S.activeLobbyScreen == "createGame" and UI.createName then
			local trimmed = string.gsub(UI.createName.Text, "^%s*(.-)%s*$", "%1")
			if trimmed == "" then
				UI.createName:CaptureFocus()
			end
		end
	end, "danger")
	roomErrorClose.AnchorPoint = Vector2.new(1, 0.5)

	UI.roomErrorModal = roomErrorModal
	UI.roomErrorClose = roomErrorClose

	local function showRoomError(message: string, actionName: string?, openPopup: boolean)
		local reason = Localization.localizeServerReason(message)
		S.lastRoomErrorState = true
		UI.roomName.Text = t("roomError.title")
		clearListItems(UI.roomDetails)
		local errLabel = label(UI.roomDetails, "Error", reason, UDim2.new(), UDim2.new(1, -6, 0, 54), 13, Color3.fromHex("#FCA5A5"))
		errLabel.TextWrapped = true
		errLabel.AutomaticSize = Enum.AutomaticSize.Y
		errLabel.TextXAlignment = Enum.TextXAlignment.Left
		errLabel.TextYAlignment = Enum.TextYAlignment.Top

		UI.emptyStateTitle.Text = t("lobby.relayAlertTitle")
		UI.emptyStateDesc.Text = reason
		Fn.appendSystemChatLine("[" .. t("roomError.title") .. "] " .. reason, "#F87171")

		if openPopup then
			local actionDisp = localizedActionLabel(actionName)
			roomErrorTitle.Text = if actionDisp ~= ""
				then t("roomError.titleWithAction", {action = actionDisp})
				else t("roomError.title")
			roomErrorMessage.Text = reason
			roomErrorScroll.CanvasPosition = Vector2.zero
			roomErrorOverlay.Visible = true
		end
	end
	Fn.showRoomError = showRoomError
end

-- ============================================================================
-- SOCIAL ROSTER, BATTLE.NET TERMINAL CHAT & CUSTOM GAMES BROWSER LOGIC
-- ============================================================================
do
	local function escapeRichText(str: string): string
		return str:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
	end

	local function appendRichLine(log: Instance, richText: string)
		local line = Instance.new("TextLabel")
		line.Size = UDim2.new(1, -12, 0, 18)
		line.AutomaticSize = Enum.AutomaticSize.Y
		line.BackgroundTransparency = 1
		line.TextTransparency = 0
		line.TextWrapped = true
		line.TextTruncate = Enum.TextTruncate.None
		line.TextXAlignment = Enum.TextXAlignment.Left
		line.TextColor3 = Colors.TextPrimary
		line.Font = Fonts.Body
		line.TextSize = 14
		line.RichText = true
		line.ZIndex = 3
		line.Text = richText
		line.Parent = log
		if log:IsA("ScrollingFrame") then
			task.defer(function()
				if log.Parent then
					log.CanvasPosition = Vector2.new(0, math.max(0, log.AbsoluteCanvasSize.Y - log.AbsoluteWindowSize.Y))
				end
			end)
		end
	end

	Fn.appendRichLine = function(log: Instance, text: string, hexColor: string?)
		local color = if type(hexColor) == "string" and hexColor ~= "" then hexColor else "#E5E7EB"
		appendRichLine(log, string.format('<font color="%s">%s</font>', color, escapeRichText(text)))
	end

	-- Channel Lobby Chat (Screen A): strictly isolated per-channel dictionary S.channelChatHistories[channelName] & UI.chatLog
	local function formatRelayEntry(displayName: string, textContent: string): string
		local isWhisper = textContent:sub(1, 3) == "/w "
		local colorHex = isWhisper and "#38BDF8" or "#E5E7EB"
		local tagHex = isWhisper and "#38BDF8" or "#FACC15"
		return string.format(
			'<font color="%s"><b>&lt;%s&gt;</b></font> <font color="%s">%s</font>',
			tagHex,
			escapeRichText(displayName),
			colorHex,
			escapeRichText(textContent)
		)
	end

	local function appendChannelMessage(channelName: string?, entry: {[string]: any})
		local targetChannel = if type(channelName) == "string" and channelName ~= "" then channelName else S.currentChannel
		local history = S.channelChatHistories[targetChannel]
		if not history then
			history = {}
			S.channelChatHistories[targetChannel] = history
		end
		if type(entry.seq) == "number" then
			for _, existing in history do
				if existing.seq == entry.seq then
					return
				end
			end
		end
		local formatted = entry.formatted
		if type(formatted) ~= "string" or formatted == "" then
			if entry.type == "Message" then
				formatted = formatRelayEntry(tostring(entry.displayName or t("lobby.chatCommanderFallback")), tostring(entry.text or ""))
			else
				local colorHex = if type(entry.color) == "string" and entry.color ~= "" then entry.color else "#38BDF8"
				formatted = string.format('<font color="%s">%s</font>', colorHex, escapeRichText(tostring(entry.text or "")))
			end
			entry.formatted = formatted
		end
		table.insert(history, entry)
		if #history > 120 then
			table.remove(history, 1)
		end
		if targetChannel == S.currentChannel and UI.chatLog then
			appendRichLine(UI.chatLog, formatted)
		end
	end
	Fn.appendChannelMessage = appendChannelMessage

	local function renderActiveChannelChat()
		if not UI.chatLog then
			return
		end
		clearListItems(UI.chatLog)
		local history = S.channelChatHistories[S.currentChannel]
		if typeof(history) == "table" then
			for _, entry in history do
				if typeof(entry) == "table" and type(entry.formatted) == "string" and entry.formatted ~= "" then
					appendRichLine(UI.chatLog, entry.formatted)
				end
			end
		end
	end
	Fn.renderActiveChannelChat = renderActiveChannelChat

	Fn.appendSystemChatLine = function(text: string, hexColor: string, channelName: string?, seq: number?)
		local color = if type(hexColor) == "string" and hexColor ~= "" then hexColor else "#38BDF8"
		local formatted = string.format('<font color="%s">%s</font>', color, escapeRichText(text))
		appendChannelMessage(channelName or S.currentChannel, {
			type = "System",
			text = text,
			color = color,
			seq = seq,
			formatted = formatted,
		})
	end

	Fn.appendRelayChatMessage = function(displayName: string, textContent: string, channelName: string?, timestamp: number?, userId: number?, seq: number?)
		local formatted = formatRelayEntry(displayName, textContent)
		appendChannelMessage(channelName or S.currentChannel, {
			type = "Message",
			userId = userId,
			displayName = displayName,
			text = textContent,
			timestamp = timestamp,
			seq = seq,
			formatted = formatted,
		})
	end

	local function switchChannel(newChannel: string)
		local cleaned = tostring(newChannel or ""):gsub("[%c]", "")
		local chosen = Localization.utf8Truncate((cleaned:match("^%s*(.-)%s*$") or ""), 40)
		if chosen == "" or string.sub(chosen, 1, 5) == "room:" then
			chosen = t("bnet.defaultChannel")
		end
		S.currentChannel = chosen
		S.activeChannelName = chosen
		S.selectedChannelDraft = chosen
		if UI.chatHeaderTitle then
			UI.chatHeaderTitle.Text = S.currentChannel .. " · " .. t("lobby.chatHeader")
		end
		local existingHistory = S.channelChatHistories[S.currentChannel]
		if not existingHistory or #existingHistory == 0 then
			S.channelChatHistories[S.currentChannel] = existingHistory or {}
			table.insert(S.channelChatHistories[S.currentChannel], {
				type = "System",
				text = t("bnet.channelJoinedNotice", {channel = S.currentChannel}),
				color = "#4ADE80",
				formatted = string.format('<font color="#4ADE80">%s</font>', escapeRichText(t("bnet.channelJoinedNotice", {channel = S.currentChannel}))),
			})
		end
		renderActiveChannelChat()
		ChannelChat:FireServer({
			type = "JoinChannel",
			channel = S.currentChannel,
		})
		if Fn.refreshSocial then
			Fn.refreshSocial()
		end
	end
	Fn.switchChannel = switchChannel

	-- Waiting Room Chat (Screen E): strictly isolated to S.waitingChatHistory & UI.waitingChatLog (cleared on room enter/leave)
	Fn.clearWaitingChat = function()
		table.clear(S.waitingChatHistory)
		if UI.waitingChatLog then
			clearListItems(UI.waitingChatLog)
		end
	end

	Fn.appendWaitingSystemLine = function(text: string, hexColor: string?)
		local color = if type(hexColor) == "string" and hexColor ~= "" then hexColor else "#A5B8D9"
		local formatted = string.format('<font color="%s">%s</font>', color, escapeRichText(text))
		table.insert(S.waitingChatHistory, formatted)
		if #S.waitingChatHistory > 120 then
			table.remove(S.waitingChatHistory, 1)
		end
		if UI.waitingChatLog then
			appendRichLine(UI.waitingChatLog, formatted)
		end
	end

	Fn.appendWaitingChatMessage = function(displayName: string, textContent: string)
		local formatted = string.format(
			'<font color="#FACC15"><b>&lt;%s&gt;</b></font> <font color="#E5E7EB">%s</font>',
			escapeRichText(displayName),
			escapeRichText(textContent)
		)
		table.insert(S.waitingChatHistory, formatted)
		if #S.waitingChatHistory > 120 then
			table.remove(S.waitingChatHistory, 1)
		end
		if UI.waitingChatLog then
			appendRichLine(UI.waitingChatLog, formatted)
		end
	end

	Fn.appendChatMessage = function(log: Instance, message)
		local textContent = tostring(message.Text or "")
		local formatted: string
		if message.TextSource then
			local author = Players:GetPlayerByUserId(message.TextSource.UserId)
			local nameStr = author and author.DisplayName or t("lobby.chatCommanderFallback")
			formatted = formatRelayEntry(nameStr, textContent)
		else
			local prefix = message.PrefixText and (escapeRichText(message.PrefixText) .. ": ") or ""
			formatted = string.format('<font color="#4ADE80"><b>[%s]</b> %s%s</font>', escapeRichText(t("lobby.chatNetTag")), prefix, escapeRichText(textContent))
		end
		if log == UI.chatLog then
			appendChannelMessage(S.currentChannel, {
				type = "System",
				text = textContent,
				formatted = formatted,
			})
		else
			appendRichLine(log, formatted)
		end
	end

	ChannelChat.OnClientEvent:Connect(function(payload)
		if typeof(payload) ~= "table" then
			return
		end
		local chan = if type(payload.channel) == "string" then payload.channel else ""
		local isRoomScoped = payload.scope == "room" or string.sub(chan, 1, 5) == "room:"
		if isRoomScoped then
			local activeRoomKey = if S.activeWaitingRoomId then ("room:" .. tostring(S.activeWaitingRoomId)) else ""
			if activeRoomKey == "" or (chan ~= "" and chan ~= activeRoomKey) then
				return
			end
			if payload.type == "System" then
				Fn.appendWaitingSystemLine(tostring(payload.text or ""), tostring(payload.color or "#A5B8D9"))
			elseif payload.type == "Message" then
				local sender = tostring(payload.displayName or t("lobby.chatCommanderFallback"))
				local body = tostring(payload.text or "")
				if body ~= "" then
					Fn.appendWaitingChatMessage(sender, body)
				end
			end
			return
		end
		if payload.type == "ChannelRoster" then
			if chan ~= "" and typeof(payload.members) == "table" then
				S.channelRosters[chan] = payload.members
				if chan == S.currentChannel and Fn.refreshSocial then
					Fn.refreshSocial()
				end
			end
			return
		elseif payload.type == "ChannelSync" then
			local syncChan = if chan ~= "" then chan else S.currentChannel
			if typeof(payload.members) == "table" then
				S.channelRosters[syncChan] = payload.members
			end
			if typeof(payload.history) == "table" then
				local targetHist = S.channelChatHistories[syncChan]
				if not targetHist then
					targetHist = {}
					S.channelChatHistories[syncChan] = targetHist
				end
				for _, entry in payload.history do
					if typeof(entry) == "table" then
						local body = tostring(entry.text or "")
						if body ~= "" then
							if entry.type == "Message" then
								local sender = tostring(entry.displayName or t("lobby.chatCommanderFallback"))
								appendChannelMessage(syncChan, {
									type = "Message",
									userId = entry.userId,
									displayName = sender,
									text = body,
									timestamp = entry.timestamp,
									seq = entry.seq,
									formatted = formatRelayEntry(sender, body),
								})
							else
								local colorHex = tostring(entry.color or "#38BDF8")
								appendChannelMessage(syncChan, {
									type = "System",
									text = body,
									color = colorHex,
									seq = entry.seq,
									formatted = string.format('<font color="%s">%s</font>', colorHex, escapeRichText(body)),
								})
							end
						end
					end
				end
			end
			if syncChan == S.currentChannel then
				renderActiveChannelChat()
				if Fn.refreshSocial then
					Fn.refreshSocial()
				end
			end
			return
		elseif payload.type == "System" then
			local targetChan = if chan ~= "" then chan else S.currentChannel
			Fn.appendSystemChatLine(tostring(payload.text or ""), tostring(payload.color or "#38BDF8"), targetChan, payload.seq)
		elseif payload.type == "Message" then
			local targetChan = if chan ~= "" then chan else S.currentChannel
			local sender = tostring(payload.displayName or t("lobby.chatCommanderFallback"))
			local body = tostring(payload.text or "")
			if body ~= "" then
				Fn.appendRelayChatMessage(sender, body, targetChan, payload.timestamp, payload.userId, payload.seq)
			end
		end
	end)

	local function populateRosterList(container: ScrollingFrame, showWhisperQuick: boolean, entries: {{userId: number, displayName: string}}?)
		clearListItems(container)
		local rosterEntries = entries
		if typeof(rosterEntries) ~= "table" then
			rosterEntries = {}
			for _, connectedPlayer in Players:GetPlayers() do
				table.insert(rosterEntries, {userId = connectedPlayer.UserId, displayName = connectedPlayer.DisplayName})
			end
		end
		for _, member in rosterEntries do
			local isSelf = member.userId == player.UserId
			local memberName = tostring(member.displayName or t("lobby.chatCommanderFallback"))
			local isTarget = S.selectedWhisperTarget == memberName

			local row = Instance.new("TextButton")
			row.Name = "PlayerRow"
			row.Size = UDim2.new(1, -4, 0, 32)
			row.AutomaticSize = Enum.AutomaticSize.None
			row.BackgroundColor3 = isTarget and Colors.RowSelected or (isSelf and Color3.fromHex("#130C0D") or Colors.RowBase)
			row.BorderSizePixel = 0
			row.AutoButtonColor = false
			row.Text = ""
			row.Parent = container

			local rowStroke = Instance.new("UIStroke")
			rowStroke.Color = isTarget and Colors.CrimsonBright or Colors.Bronze
			rowStroke.Thickness = 1
			rowStroke.Transparency = isTarget and 0.1 or 0.65
			rowStroke.Parent = row

			local rankBox = Instance.new("Frame")
			rankBox.Name = "RankBadgeSlot"
			rankBox.AnchorPoint = Vector2.new(0, 0.5)
			rankBox.Position = UDim2.new(0, 5, 0.5, 0)
			rankBox.Size = UDim2.fromOffset(24, 24)
			rankBox.BackgroundTransparency = 1
			rankBox.Active = false
			rankBox.ZIndex = 3
			rankBox.Parent = row
			UITheme.createEmblem(rankBox, "RankCommander", isSelf and Colors.Amber or Colors.IceBlue)

			UITheme.createLabel(row, {
				position = UDim2.fromOffset(34, 0),
				size = UDim2.new(1, showWhisperQuick and -124 or -80, 1, 0),
				text = memberName .. (isSelf and (" (" .. t("lobby.youBadge") .. ")") or ""),
				font = Fonts.Heading,
				textSize = 12,
				textColor = isSelf and Colors.Amber or Colors.TextPrimary,
			})

			UITheme.createPingMeter(row, 5, {
				anchorPoint = Vector2.new(1, 0.5),
				position = UDim2.new(1, showWhisperQuick and -58 or -6, 0.5, 0),
				barWidth = 4,
				barHeight = 10,
				gap = 1,
			})

			if showWhisperQuick then
				local wBtn = button(row, "QuickWhisper", t("bnet.whisperBtn"), UDim2.new(1, -4, 0.5, 0), UDim2.fromOffset(48, 22), function()
					S.selectedWhisperTarget = memberName
					UI.friendsModal.backdrop.Visible = false
					Fn.switchLobbyScreen("channel")
					Fn.appendSystemChatLine(t("bnet.whisperHint", {name = memberName}), "#38BDF8")
					if UI.chatBox.TextEditable then
						UI.chatBox.Text = "/w " .. memberName .. " "
						UI.chatBox:CaptureFocus()
					end
				end, "crimson")
				wBtn.AnchorPoint = Vector2.new(1, 0.5)
				wBtn.TextSize = 10
			end

			row.Activated:Connect(function()
				S.selectedWhisperTarget = memberName
				Fn.refreshSocial()
			end)
		end
	end

	Fn.refreshSocial = function()
		local onlineCount = #Players:GetPlayers()
		local channelMembers = S.channelRosters[S.currentChannel]
		local channelCount = if typeof(channelMembers) == "table" then #channelMembers else onlineCount
		UI.rosterTitleLabel.Text = t("bnet.rosterHeader", {channel = S.currentChannel, count = channelCount})
		UI.friendsSubLabel.Text = t("friends.subtitle", {count = onlineCount})
		populateRosterList(UI.socialList, false, channelMembers)
		populateRosterList(UI.friendsModalList, true, nil)
		Fn.refreshMarquee()
	end

	Players.PlayerAdded:Connect(Fn.refreshSocial)
	Players.PlayerRemoving:Connect(Fn.refreshSocial)

	-- Seed Battle.net welcome notices in the default channel and sync channel membership/history with server
	Fn.appendSystemChatLine(t("bnet.channelWelcome1"), "#4ADE80", S.currentChannel)
	Fn.appendSystemChatLine(t("bnet.channelWelcome2", {channel = S.currentChannel, online = #Players:GetPlayers()}), "#FACC15", S.currentChannel)
	Fn.appendSystemChatLine(t("bnet.channelHelpHint"), "#FACC15", S.currentChannel)
	ChannelChat:FireServer({
		type = "JoinChannel",
		channel = S.currentChannel,
	})
	Fn.refreshSocial()

	local function addBriefingLine(titleStr: string, valueStr: string, valueColor: Color3?)
		local row = Instance.new("Frame")
		row.Name = "DetailRow"
		row.Size = UDim2.new(1, -4, 0, 22)
		row.BackgroundColor3 = Color3.fromHex("#090A0D")
		row.BorderSizePixel = 0
		row.Parent = UI.roomDetails

		UITheme.createLabel(row, {position = UDim2.fromOffset(6, 0), size = UDim2.new(0.42, -6, 1, 0), text = titleStr, font = Fonts.SemiBold, textSize = 11, textColor = Colors.IceBlue})
		UITheme.createLabel(row, {position = UDim2.new(0.42, 2, 0, 0), size = UDim2.new(0.58, -8, 1, 0), text = valueStr, font = Fonts.Heading, textSize = 12, textColor = valueColor or Colors.TextPrimary, xAlign = Enum.TextXAlignment.Right})
	end

	Fn.showDefaultBriefing = function()
		clearListItems(UI.roomDetails)
		UI.inlinePwdPanel.Visible = false
		local featured = resolveMapModule("LostTemple")
		local mapSz = featured and featured.MapSize or {Width = 280, Length = 280}
		UITheme.renderMapPreview(UI.preview, featured)
		addBriefingLine(t("custom.briefMapName"), mapDisplayName(featured and featured.MapId or "LostTemple"), Colors.IceBlue)
		addBriefingLine(t("custom.briefPlayers"), t("lobby.maxPlayersVal", {count = featured and featured.MaxPlayers or 4}))
		addBriefingLine(t("custom.briefSize"), string.format("%dx%d", mapSz.Width or 280, mapSz.Length or 280))
		addBriefingLine(t("custom.briefSpeed"), t("create.speedFastest"), Colors.EmeraldBright)
		addBriefingLine(t("lobby.statusLabel"), t("lobby.selectOrCreate"), Colors.Amber)
	end
	Fn.showDefaultBriefing()

	Fn.selectRoomEntry = function(entry)
		S.selectedRoomId = entry.id
		S.selectedRoomEntry = entry
		S.selectedPasswordPresent = (entry.hasPassword == true or entry.passwordPresent == true)
		S.selectedHostUserId = entry.hostUserId
		S.lastRoomErrorState = false
		UI.roomName.Text = tostring(entry.name or t("lobby.unnamedRoom"))
		UI.join.Text = t("custom.joinConfirm")

		local mapMod = resolveMapModule(entry.map)
		local mapSz = mapMod and mapMod.MapSize or {Width = 220, Length = 220}
		UITheme.renderMapPreview(UI.preview, mapMod)

		clearListItems(UI.roomDetails)
		local passwordLabel = S.selectedPasswordPresent and t("lobby.locked") or t("lobby.open")
		addBriefingLine(t("custom.briefGameName"), tostring(entry.name or t("lobby.unnamedRoom")), Colors.TextPrimary)
		addBriefingLine(t("custom.briefMapName"), mapDisplayName(entry.map), Colors.IceBlue)
		addBriefingLine(t("custom.briefGameType"), Localization.modeName(entry.mode or "Standard"))
		addBriefingLine(t("custom.briefPlayers"), string.format("%d / %d", tonumber(entry.occupied) or 0, tonumber(entry.maxPlayers) or 8), Colors.EmeraldBright)
		addBriefingLine(t("custom.briefHost"), tostring(entry.hostDisplayName or "-"), Colors.Amber)
		addBriefingLine(t("custom.briefSize"), string.format("%dx%d", mapSz.Width or 220, mapSz.Length or 220))
		addBriefingLine(t("custom.briefSpeed"), t("create.speedFastest") .. " · " .. passwordLabel, S.selectedPasswordPresent and Colors.Amber or Colors.EmeraldBright)

		UI.inlinePwdPanel.Visible = S.selectedPasswordPresent
		if not S.selectedPasswordPresent then
			UI.inlinePwdInput.Text = ""
		end

		if S.selectedHostUserId == player.UserId then
			button(UI.roomDetails, "EditSettings", t("lobby.cycleHostSettings"), UDim2.new(), UDim2.new(1, -4, 0, 32), function()
				RoomAction:FireServer({
					type = "UpdateSettings",
					id = S.selectedRoomId,
					map = entry.map == "LostTemple" and "LostCanyon" or "LostTemple",
					mode = entry.mode == "Standard" and "Skirmish" or "Standard",
				})
			end, "crimson")
		end

		button(UI.roomDetails, "LeaveRoom", t("lobby.leaveRoom"), UDim2.new(), UDim2.new(1, -4, 0, 30), function()
			RoomAction:FireServer({type = "Leave"})
			UI.join.Text = t("lobby.joinRoom")
		end, "secondary")
	end

	Fn.renderRoomRows = function(roomsList: {any}, force: boolean?)
		local ordered = table.clone(roomsList)
		if S.customGamesTab == "popular" then
			table.sort(ordered, function(a, b)
				return (tonumber(a.occupied) or 0) > (tonumber(b.occupied) or 0)
			end)
		end

		local sigParts = {S.customGamesTab, tostring(S.selectedRoomId or ""), Localization.getLanguage()}
		for _, entry in ordered do
			table.insert(sigParts, string.format(
				"%s:%s:%s:%s:%s:%s",
				tostring(entry.id),
				tostring(entry.name),
				tostring(entry.occupied),
				tostring(entry.maxPlayers),
				tostring(entry.map),
				tostring(entry.hasPassword == true or entry.passwordPresent == true)
			))
		end
		local sig = table.concat(sigParts, "|")
		if force ~= true and sig == S.lastRoomsSig then
			return
		end
		S.lastRoomsSig = sig

		clearListItems(UI.roomList)

		local roomCount = 0
		for index, entry in ordered do
			roomCount += 1
			local isSelected = S.selectedRoomId == entry.id
			local rowBg = if isSelected then Colors.RowSelected elseif index % 2 == 0 then Colors.RowAlt else Colors.RowBase

			local row = Instance.new("TextButton")
			row.Name = "Room"
			row.Size = UDim2.new(1, -6, 0, 38)
			row.AutomaticSize = Enum.AutomaticSize.None
			row.BackgroundColor3 = rowBg
			row.BorderSizePixel = 0
			row.AutoButtonColor = false
			row.Text = ""
			row.Parent = UI.roomList

			local rowStroke = Instance.new("UIStroke")
			rowStroke.Color = isSelected and Colors.CrimsonBright or Color3.fromHex("#281415")
			rowStroke.Thickness = isSelected and 1.2 or 1
			rowStroke.Transparency = isSelected and 0 or 0.35
			rowStroke.Parent = row

			if isSelected then
				local accentBar = Instance.new("Frame")
				accentBar.Name = "SelectedAccent"
				accentBar.Size = UDim2.new(0, 3, 1, -4)
				accentBar.Position = UDim2.fromOffset(1, 2)
				accentBar.BackgroundColor3 = Colors.CrimsonBright
				accentBar.BorderSizePixel = 0
				accentBar.Parent = row
			end

			local occ = tonumber(entry.occupied) or 0
			local maxP = tonumber(entry.maxPlayers) or 8
			local locked = (entry.hasPassword == true or entry.passwordPresent == true)

			UITheme.createLabel(row, {position = UDim2.new(0, 6, 0, 0), size = UDim2.new(0.13, -8, 1, 0), text = string.format("[%d/%d]", occ, maxP), font = Fonts.Mono, textSize = 12, textColor = if occ >= maxP then Colors.CrimsonSoft else Colors.EmeraldBright, xAlign = Enum.TextXAlignment.Center})
			UITheme.createLabel(row, {position = UDim2.new(0.13, 6, 0, 0), size = UDim2.new(0.36, -8, 1, 0), text = (locked and "🔒 " or "") .. tostring(entry.name or t("lobby.unnamedRoom")), font = Fonts.Heading, textSize = 13, textColor = locked and Colors.Amber or Colors.TextPrimary})
			UITheme.createLabel(row, {position = UDim2.new(0.49, 6, 0, 0), size = UDim2.new(0.15, -8, 1, 0), text = Localization.modeName(entry.mode or "Standard"), font = Fonts.Body, textSize = 12, textColor = Colors.TextMuted})
			UITheme.createLabel(row, {position = UDim2.new(0.64, 6, 0, 0), size = UDim2.new(0.22, -8, 1, 0), text = mapDisplayName(entry.map), font = Fonts.SemiBold, textSize = 12, textColor = Colors.IceBlue})

			UITheme.createPingMeter(row, 5, {
				anchorPoint = Vector2.new(0.5, 0.5),
				position = UDim2.new(0.93, 0, 0.5, 0),
				barWidth = 5,
				barHeight = 12,
				gap = 2,
			})

			row.MouseEnter:Connect(function()
				if S.selectedRoomId ~= entry.id then row.BackgroundColor3 = Colors.RowHover end
			end)
			row.MouseLeave:Connect(function()
				if S.selectedRoomId ~= entry.id then row.BackgroundColor3 = index % 2 == 0 and Colors.RowAlt or Colors.RowBase end
			end)
			row.Activated:Connect(function()
				Fn.selectRoomEntry(entry)
				Fn.renderRoomRows(S.currentRoomsCache)
			end)
		end

		if UI.roomCountBadge then
			UITheme.setBadgeTone(UI.roomCountBadge, t("lobby.roomCount", {count = roomCount}), roomCount > 0 and Colors.EmeraldBright or Colors.TextMuted)
		end
		UI.emptyState.Visible = roomCount == 0
		Fn.refreshMarquee()
	end

	RoomUpdate.OnClientEvent:Connect(function(state)
		if typeof(state) ~= "table" then return end
		local hasError = typeof(state.error) == "string" and state.error ~= ""
		local isPopupError = state.type == "RoomError" or (hasError and typeof(state.rooms) ~= "table")
		if hasError then
			Fn.showRoomError(state.error, state.action, isPopupError)
		elseif typeof(state.rooms) == "table" and not S.selectedRoomId and S.lastRoomErrorState then
			S.lastRoomErrorState = false
			UI.roomName.Text = t("lobby.noRoomSelected")
			Fn.showDefaultBriefing()
		end
		if typeof(state.rooms) ~= "table" then
			return
		end
		if not hasError then
			UI.emptyStateTitle.Text = t("lobby.emptyTitle")
			UI.emptyStateDesc.Text = t("lobby.emptyDesc")
		end
		S.currentRoomsCache = state.rooms
		Fn.renderRoomRows(state.rooms)
	end)
end

-- ============================================================================
-- SCREEN E: AUTHENTIC STARCRAFT WAITING ROOM (3-DROPDOWN ROWS) & CHAT
-- ============================================================================
do
	local waitingModal = UITheme.createModal(lobbyScaledRoot, {
		name = "WaitingRoom",
		title = t("waiting.title"),
		size = UDim2.fromOffset(1000, 650),
		scaleSize = UDim2.fromScale(0.95, 0.92),
		minSize = Vector2.new(320, 260),
		dialogTransparency = 0.12,
		accentColor = Color3.fromHex("#991B1B"),
		headerHeight = 52,
		footerHeight = 56,
		zIndex = 30,
		onClose = function()
			S.lastCreatedRoomPassword = ""
			S.activeWaitingRoomId = nil
			if Fn.clearWaitingChat then Fn.clearWaitingChat() end
			RoomAction:FireServer({type = "Leave"})
		end,
	})
	local waiting = waitingModal.backdrop

	-- Terran Federation Emblem badge in Waiting Room header (40x40 crisp Fit)
	local waitingEmblemHolder = Instance.new("Frame")
	waitingEmblemHolder.Name = "WaitingTerranEmblem"
	waitingEmblemHolder.AnchorPoint = Vector2.new(0, 0.5)
	waitingEmblemHolder.Position = UDim2.new(0, 18, 0.5, 0)
	waitingEmblemHolder.Size = UDim2.fromOffset(40, 40)
	waitingEmblemHolder.BackgroundTransparency = 1
	waitingEmblemHolder.Active = false
	waitingEmblemHolder.ZIndex = 4
	waitingEmblemHolder.Parent = waitingModal.header
	UITheme.createEmblem(waitingEmblemHolder, "TerranFederation", Colors.Amber)
	waitingModal.titleLabel.Position = UDim2.fromOffset(64, 0)
	waitingModal.titleLabel.Size = UDim2.new(1, -126, 1, 0)

	local waitingModeLabel = UITheme.createBadge(waitingModal.header, {
		name = "WaitingMode",
		anchorPoint = Vector2.new(1, 0.5),
		position = UDim2.new(1, -46, 0.5, 0),
		size = UDim2.new(0.42, 0, 0, 22),
		text = t("waiting.modeMapBadge", {mode = "2:2", map = mapDisplayName("LostTemple")}),
		color = Colors.Amber,
		textSize = 11,
	})
	local waitingModeConstraint = Instance.new("UISizeConstraint")
	waitingModeConstraint.MaxSize = Vector2.new(260, 24)
	waitingModeConstraint.MinSize = Vector2.new(90, 20)
	waitingModeConstraint.Parent = waitingModeLabel

	-- Left Column (~60%): Top Slot Panel + Bottom Waiting Room Chat
	local waitingLeft = Instance.new("Frame")
	waitingLeft.Name = "WaitingLeft"
	waitingLeft.Position = UDim2.fromOffset(0, 0)
	waitingLeft.Size = UDim2.new(0.60, -6, 1, 0)
	waitingLeft.BackgroundTransparency = 1
	waitingLeft.Active = false
	waitingLeft.Parent = waitingModal.body

	local slotFrame, slotFrameContent = UITheme.createCrimsonConsole(waitingLeft, {
		name = "SlotList",
		position = UDim2.fromOffset(0, 0),
		size = UDim2.new(1, 0, 0.62, -4),
		backgroundColor = Color3.fromHex("#06080E"),
		backgroundTransparency = 0.16,
		strokeColor = Color3.fromHex("#991B1B"),
		strokeThickness = 1,
		contentInsetX = 12,
		contentInsetY = 12,
		topGlow = true,
	})
	local slotScroll = Instance.new("ScrollingFrame")
	slotScroll.Name = "SlotScroll"
	slotScroll.Position = UDim2.fromOffset(0, 0)
	slotScroll.Size = UDim2.fromScale(1, 1)
	slotScroll.BackgroundTransparency = 1
	slotScroll.BorderSizePixel = 0
	slotScroll.ScrollBarThickness = 5
	slotScroll.ScrollBarImageColor3 = Colors.CrimsonBorder
	slotScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	slotScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	slotScroll.ClipsDescendants = true
	slotScroll.ZIndex = 2
	slotScroll.Parent = slotFrameContent
	local slotScrollPad = Instance.new("UIPadding")
	slotScrollPad.PaddingRight = UDim.new(0, 6)
	slotScrollPad.Parent = slotScroll
	local slotListLayout = Instance.new("UIListLayout")
	slotListLayout.SortOrder = Enum.SortOrder.LayoutOrder
	slotListLayout.Padding = UDim.new(0, 3)
	slotListLayout.Parent = slotScroll

	local function makeTeamGroupHeader(name: string, textKey: string, layoutOrder: number): (Frame, TextLabel)
		local bar = UITheme.createCrimsonConsole(slotScroll, {
			name = name,
			size = UDim2.new(1, -4, 0, 24),
			backgroundColor = Color3.fromHex("#12090B"),
			backgroundTransparency = 0.12,
			strokeColor = Colors.CrimsonBorder,
			useFrameArt = false,
			layoutOrder = layoutOrder,
		})
		local lbl = UITheme.createLabel(bar, {
			name = "HeaderText",
			position = UDim2.fromOffset(8, 0),
			size = UDim2.new(1, -16, 1, 0),
			text = t(textKey),
			font = Fonts.Heading,
			textSize = 12,
			textColor = Colors.EmeraldBright,
		})
		return bar, lbl
	end

	local homeTeamHeaderBar, homeTeamHeaderLbl = makeTeamGroupHeader("HomeTeamHeader", "waiting.homeTeam", 10)
	local awayTeamHeaderBar, awayTeamHeaderLbl = makeTeamGroupHeader("AwayTeamHeader", "waiting.awayTeam", 50)

	local waitingChatPanel, waitingChatContent = UITheme.createCrimsonConsole(waitingLeft, {
		name = "WaitingChatPanel",
		position = UDim2.new(0, 0, 0.62, 4),
		size = UDim2.new(1, 0, 0.38, -4),
		backgroundColor = Color3.fromHex("#06080E"),
		backgroundTransparency = 0.16,
		strokeColor = Color3.fromHex("#991B1B"),
		strokeThickness = 1,
		contentInsetX = 12,
		contentInsetY = 10,
	})
	local waitingChatLog = Instance.new("ScrollingFrame")
	waitingChatLog.Name = "WaitingChatLog"
	waitingChatLog.Position = UDim2.fromOffset(0, 0)
	waitingChatLog.Size = UDim2.new(1, 0, 1, -36)
	waitingChatLog.BackgroundTransparency = 1
	waitingChatLog.BorderSizePixel = 0
	waitingChatLog.ScrollBarThickness = 4
	waitingChatLog.ScrollBarImageColor3 = Colors.CrimsonBorder
	waitingChatLog.AutomaticCanvasSize = Enum.AutomaticSize.Y
	waitingChatLog.CanvasSize = UDim2.new(0, 0, 0, 0)
	waitingChatLog.ScrollingDirection = Enum.ScrollingDirection.Y
	waitingChatLog.ClipsDescendants = true
	waitingChatLog.ZIndex = 2
	waitingChatLog.Parent = waitingChatContent
	local waitingChatPad = Instance.new("UIPadding")
	waitingChatPad.PaddingLeft = UDim.new(0, 4)
	waitingChatPad.PaddingRight = UDim.new(0, 6)
	waitingChatPad.PaddingTop = UDim.new(0, 2)
	waitingChatPad.PaddingBottom = UDim.new(0, 2)
	waitingChatPad.Parent = waitingChatLog
	Instance.new("UIListLayout", waitingChatLog).Padding = UDim.new(0, 2)

	local waitingChatBox = UITheme.createTextBox(waitingChatContent, {
		name = "WaitingChatInput",
		anchorPoint = Vector2.new(0, 1),
		position = UDim2.new(0, 0, 1, 0),
		size = UDim2.new(1, 0, 0, 30),
		placeholder = t("waiting.chatPlaceholder"),
		textEditable = true,
		zIndex = 2,
	})
	Fn.trackImeChatBox(waitingChatBox)
	waitingChatBox.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			Fn.sendChatMessage(waitingChatBox.Text, waitingChatBox)
		end
	end)

	-- 8 StarCraft 3-dropdown slot rows: [Slot/Player ▼] [Faction ▼] [Color ▼]
	local slotRows = {}
	local function nextSlotStateCycle(currentState: string): string
		if currentState == "empty" then
			return "ai"
		elseif currentState == "ai" then
			return "closed"
		end
		return "empty"
	end

	for index = 1, 8 do
		local row = Instance.new("Frame")
		row.Name = "Slot" .. tostring(index)
		row.Size = UDim2.new(1, -4, 0, 30)
		row.BackgroundTransparency = 1
		row.BorderSizePixel = 0
		row.Active = false
		row.LayoutOrder = 10 + index
		row.Parent = slotScroll

		-- 1. Slot / Player selector (~48%)
		local playerBtn = UITheme.createButton(row, {
			name = "SlotPlayerBtn",
			position = UDim2.fromScale(0, 0),
			size = UDim2.new(0.48, -3, 1, 0),
			text = t("waiting.slotOpen") .. "  ▼",
			style = "crimson",
			font = Fonts.SemiBold,
			textSize = 12,
			xAlign = Enum.TextXAlignment.Left,
			zIndex = 4,
		})
		local pPad = Instance.new("UIPadding")
		pPad.PaddingLeft = UDim.new(0, 4)
		pPad.PaddingRight = UDim.new(0, 4)
		pPad.Parent = playerBtn:FindFirstChild("ButtonLabel") or playerBtn

		local kick = UITheme.createButton(row, {
			name = "Kick",
			anchorPoint = Vector2.new(1, 0.5),
			position = UDim2.new(0.48, -6, 0.5, 0),
			size = UDim2.fromOffset(42, 22),
			text = t("waiting.kick"),
			style = "danger",
			font = Fonts.Heading,
			textSize = 10,
			zIndex = 6,
		})
		kick.Visible = false

		-- 2. Faction selector (~27%) with Terran Emblem badge
		local factionBtn = UITheme.createButton(row, {
			name = "SlotFactionBtn",
			position = UDim2.new(0.48, 2, 0, 0),
			size = UDim2.new(0.28, -4, 1, 0),
			text = "-",
			style = "crimson",
			font = Fonts.SemiBold,
			textSize = 11,
			xAlign = Enum.TextXAlignment.Left,
			zIndex = 4,
		})
		local factionEmblem = Instance.new("Frame")
		factionEmblem.Name = "FactionEmblem"
		factionEmblem.AnchorPoint = Vector2.new(0, 0.5)
		factionEmblem.Position = UDim2.new(0, 5, 0.5, 0)
		factionEmblem.Size = UDim2.fromOffset(18, 18)
		factionEmblem.BackgroundTransparency = 1
		factionEmblem.Active = false
		factionEmblem.Visible = false
		factionEmblem.ZIndex = 5
		factionEmblem.Parent = factionBtn
		UITheme.createEmblem(factionEmblem, "TerranFederation", Colors.Amber)
		local fPad = Instance.new("UIPadding")
		fPad.PaddingLeft = UDim.new(0, 4)
		fPad.PaddingRight = UDim.new(0, 2)
		fPad.Parent = factionBtn:FindFirstChild("ButtonLabel") or factionBtn

		-- 3. Color selector (~24%) with color swatch
		local colorBtn = UITheme.createButton(row, {
			name = "SlotColorBtn",
			position = UDim2.new(0.76, 2, 0, 0),
			size = UDim2.new(0.24, -2, 1, 0),
			text = "",
			style = "crimson",
			font = Fonts.SemiBold,
			textSize = 11,
			xAlign = Enum.TextXAlignment.Left,
			zIndex = 4,
		})
		local swatch = Instance.new("Frame")
		swatch.Name = "ColorSwatch"
		swatch.AnchorPoint = Vector2.new(0, 0.5)
		swatch.Position = UDim2.new(0, 7, 0.5, 0)
		swatch.Size = UDim2.fromOffset(12, 12)
		swatch.BackgroundColor3 = WaitingRoom.getColor3(WaitingRoom.defaultColorForSlot(index))
		swatch.BorderSizePixel = 0
		swatch.Active = false
		swatch.ZIndex = 5
		swatch.Parent = colorBtn
		local cPad = Instance.new("UIPadding")
		cPad.PaddingLeft = UDim.new(0, 18)
		cPad.PaddingRight = UDim.new(0, 2)
		cPad.Parent = colorBtn:FindFirstChild("ButtonLabel") or colorBtn

		local slotInfo = {
			index = index,
			row = row,
			playerBtn = playerBtn,
			factionBtn = factionBtn,
			factionEmblem = factionEmblem,
			factionPad = fPad,
			colorBtn = colorBtn,
			swatch = swatch,
			kick = kick,
			slotData = nil,
		}

		playerBtn.Activated:Connect(function()
			local waitingRoomId = waiting:GetAttribute("RoomId")
			local current = slotInfo.slotData
			if not waitingRoomId or typeof(current) ~= "table" then return end
			if current.state == "human" then
				local uid = tostring(current.userId or "")
				local rec = S.playerRecords[uid] or {wins = 0, losses = 0}
				local displayName = tostring(current.name or t("lobby.chatCommanderFallback"))
				Fn.appendWaitingSystemLine(
					t("waiting.recordLine", {name = displayName, wins = rec.wins or 0, losses = rec.losses or 0}),
					"#FACC15"
				)
			elseif waiting:GetAttribute("IsHost") == true then
				local nextState = nextSlotStateCycle(tostring(current.state or "empty"))
				RoomAction:FireServer({
					type = "SetSlotState",
					id = waitingRoomId,
					slotIndex = index,
					state = nextState,
				})
			end
		end)

		kick.Activated:Connect(function()
			local targetUserId = kick:GetAttribute("TargetUserId")
			local waitingRoomId = waiting:GetAttribute("RoomId")
			if typeof(targetUserId) == "number" and waitingRoomId then
				RoomAction:FireServer({type = "Kick", id = waitingRoomId, targetUserId = targetUserId})
			end
		end)

		factionBtn.Activated:Connect(function()
			local waitingRoomId = waiting:GetAttribute("RoomId")
			local current = slotInfo.slotData
			if not waitingRoomId or typeof(current) ~= "table" then return end
			if current.state ~= "human" and current.state ~= "ai" then return end
			local isHost = waiting:GetAttribute("IsHost") == true
			local canEdit = (current.state == "human" and current.userId == player.UserId) or (current.state == "ai" and isHost)
			if not canEdit then return end
			RoomAction:FireServer({
				type = "SetSlotRace",
				id = waitingRoomId,
				slotIndex = index,
				race = "Terra Federation",
			})
			Fn.appendWaitingSystemLine(t("waiting.lockedFactionHint"), "#A5B8D9")
		end)

		colorBtn.Activated:Connect(function()
			local waitingRoomId = waiting:GetAttribute("RoomId")
			local current = slotInfo.slotData
			if not waitingRoomId or typeof(current) ~= "table" then return end
			if current.state ~= "human" and current.state ~= "ai" then return end
			local isHost = waiting:GetAttribute("IsHost") == true
			local canEdit = (current.state == "human" and current.userId == player.UserId) or (current.state == "ai" and isHost)
			if not canEdit then return end
			local nextCol = WaitingRoom.nextColor(current.color or WaitingRoom.defaultColorForSlot(index))
			RoomAction:FireServer({
				type = "SetSlotColor",
				id = waitingRoomId,
				slotIndex = index,
				color = nextCol,
			})
		end)

		slotRows[index] = slotInfo
	end

	-- Right Column (~40%): Square Map Preview + StarCraft Map Briefing Specs
	local waitingRight, waitingRightContent = UITheme.createCrimsonConsole(waitingModal.body, {
		name = "WaitingRight",
		position = UDim2.new(0.60, 6, 0, 0),
		size = UDim2.new(0.40, -6, 1, 0),
		backgroundColor = Color3.fromHex("#06080E"),
		backgroundTransparency = 0.16,
		strokeColor = Color3.fromHex("#991B1B"),
		strokeThickness = 1,
		contentInsetX = 12,
		contentInsetY = 12,
		topGlow = true,
	})

	local previewWrap = Instance.new("Frame")
	previewWrap.Name = "WaitingPreviewWrap"
	previewWrap.Position = UDim2.fromOffset(0, 0)
	previewWrap.Size = UDim2.new(1, 0, 0.44, -4)
	previewWrap.BackgroundTransparency = 1
	previewWrap.Active = false
	previewWrap.ZIndex = 2
	previewWrap.Parent = waitingRightContent

	local waitingMapPreview = UITheme.createCrimsonConsole(previewWrap, {
		name = "WaitingMapPreview",
		anchorPoint = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.5),
		size = UDim2.fromScale(1, 1),
		strokeColor = Colors.BronzeLight,
		clipsDescendants = true,
		useFrameArt = false,
		zIndex = 2,
	})
	local squareConstraint = Instance.new("UIAspectRatioConstraint")
	squareConstraint.AspectRatio = 1
	squareConstraint.DominantAxis = Enum.DominantAxis.Height
	squareConstraint.Parent = waitingMapPreview
	UITheme.renderMapPreview(waitingMapPreview, resolveMapModule("LostTemple"), {showFooter = false})

	local briefingScroll = Instance.new("ScrollingFrame")
	briefingScroll.Name = "WaitingBriefingScroll"
	briefingScroll.Position = UDim2.new(0, 0, 0.44, 4)
	briefingScroll.Size = UDim2.new(1, 0, 0.56, -4)
	briefingScroll.BackgroundTransparency = 1
	briefingScroll.BorderSizePixel = 0
	briefingScroll.ScrollBarThickness = 4
	briefingScroll.ScrollBarImageColor3 = Colors.CrimsonBorder
	briefingScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	briefingScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	briefingScroll.ZIndex = 2
	briefingScroll.Parent = waitingRightContent
	local briefLayout = Instance.new("UIListLayout")
	briefLayout.Padding = UDim.new(0, 4)
	briefLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	briefLayout.Parent = briefingScroll

	local function makeBriefRow(name: string, labelKey: string): (Frame, TextLabel, TextLabel)
		local holder = Instance.new("Frame")
		holder.Name = name
		holder.Size = UDim2.new(1, -4, 0, 22)
		holder.BackgroundTransparency = 1
		holder.Active = false
		holder.Parent = briefingScroll

		local keyLbl = UITheme.createLabel(holder, {
			name = "Key",
			position = UDim2.fromOffset(4, 0),
			size = UDim2.new(0.42, -4, 1, 0),
			text = t(labelKey),
			font = Fonts.SemiBold,
			textSize = 11,
			textColor = Colors.IceBlue,
		})
		local valLbl = UITheme.createLabel(holder, {
			name = "Val",
			position = UDim2.new(0.42, 4, 0, 0),
			size = UDim2.new(0.58, -8, 1, 0),
			text = "-",
			font = Fonts.Heading,
			textSize = 12,
			textColor = Colors.TextPrimary,
			xAlign = Enum.TextXAlignment.Right,
		})
		return holder, keyLbl, valLbl
	end

	local _, briefGameNameKey, briefGameNameVal = makeBriefRow("BriefGameName", "waiting.briefGameName")
	local briefPwdRow, briefPwdKey, briefPwdVal = makeBriefRow("BriefPassword", "waiting.briefPassword")
	briefPwdRow.Visible = false
	local _, briefMapNameKey, briefMapNameVal = makeBriefRow("BriefMapName", "waiting.briefMapName")
	local _, briefGameTypeKey, briefGameTypeVal = makeBriefRow("BriefGameType", "waiting.briefGameType")
	local _, briefTeamsKey, briefTeamsVal = makeBriefRow("BriefTeams", "waiting.briefTeams")
	local _, briefMapSizeKey, briefMapSizeVal = makeBriefRow("BriefMapSize", "waiting.briefMapSize")
	local _, briefSpeedKey, briefSpeedVal = makeBriefRow("BriefGameSpeed", "waiting.briefGameSpeed")

	local waitingReadySummary = UITheme.createLabel(briefingScroll, {
		name = "WaitingReadySummary",
		size = UDim2.new(1, -8, 0, 20),
		text = t("waiting.deployStatus", {ready = 0, occupied = 0}),
		font = Fonts.SemiBold,
		textSize = 11,
		textColor = Colors.EmeraldBright,
		xAlign = Enum.TextXAlignment.Center,
	})

	local hostControlsRow = Instance.new("Frame")
	hostControlsRow.Name = "HostControlsRow"
	hostControlsRow.Size = UDim2.new(1, -4, 0, 28)
	hostControlsRow.BackgroundTransparency = 1
	hostControlsRow.Active = false
	hostControlsRow.Parent = briefingScroll

	local hostMap = button(hostControlsRow, "HostMap", t("waiting.hostMap", {map = mapDisplayName("LostTemple")}), UDim2.fromOffset(0, 0), UDim2.new(0.54, -3, 1, 0), function()
		local waitingRoomId = waiting:GetAttribute("RoomId")
		if waitingRoomId then
			local mapCycle = getPublishedMapIds()
			local nextMap = mapCycle[1]
			for index, mapId in mapCycle do
				if mapId == waiting:GetAttribute("Map") then nextMap = mapCycle[index + 1] or mapCycle[1]; break end
			end
			RoomAction:FireServer({type = "ChangeMap", id = waitingRoomId, map = nextMap})
		end
	end, "crimson")
	hostMap.TextSize = 11
	hostMap.Visible = false

	local hostMode = button(hostControlsRow, "HostMode", t("waiting.hostMode", {mode = "2:2"}), UDim2.new(0.54, 3, 0, 0), UDim2.new(0.46, -3, 1, 0), function()
		local waitingRoomId = waiting:GetAttribute("RoomId")
		if waitingRoomId then
			local mapMod = resolveMapModule(waiting:GetAttribute("Map"))
			local modes = (mapMod and typeof(mapMod.GameModes) == "table" and #mapMod.GameModes > 0)
				and mapMod.GameModes or {"1:1", "2:2", "FFA"}
			local current = waiting:GetAttribute("Mode") or modes[1]
			local nextMode = modes[1]
			for index, mode in modes do
				if mode == current then nextMode = modes[index + 1] or modes[1]; break end
			end
			RoomAction:FireServer({type = "ChangeMode", id = waitingRoomId, mode = nextMode})
		end
	end, "crimson")
	hostMode.TextSize = 11
	hostMode.Visible = false

	-- Footer: Left team-switch control | Right: [Start Game / Ready] + [Leave]
	local switchTeamBtn = button(waitingModal.footer, "SwitchTeam", t("waiting.switchTeam"), UDim2.new(0, 12, 0.5, 0), UDim2.new(0.24, -8, 0, 38), function()
		local waitingRoomId = waiting:GetAttribute("RoomId")
		if not waitingRoomId then return end
		local currentTeam = tonumber(waiting:GetAttribute("SelfTeam")) or 1
		if waiting:GetAttribute("Mode") == "FFA" then
			local nextTeam = currentTeam >= 8 and 1 or currentTeam + 1
			RoomAction:FireServer({type = "SetTeam", id = waitingRoomId, team = nextTeam})
		else
			local nextTeam = currentTeam == 1 and 2 or 1
			RoomAction:FireServer({type = "SetTeam", id = waitingRoomId, team = nextTeam})
		end
	end, "crimson")
	switchTeamBtn.AnchorPoint = Vector2.new(0, 0.5)
	switchTeamBtn.TextSize = 12

	local readyButton: TextButton
	readyButton = button(waitingModal.footer, "Ready", t("waiting.ready"), UDim2.new(0.74, -6, 0.5, 0), UDim2.new(0.32, -8, 0, 38), function()
		local waitingRoomId = waiting:GetAttribute("RoomId")
		local ready = not (waiting:GetAttribute("Ready") == true)
		waiting:SetAttribute("Ready", ready)
		readyButton.Text = ready and t("waiting.readyDone") or t("waiting.ready")
		UITheme.styleButton(readyButton, ready and "success" or "crimsonGreen")
		if waitingRoomId then RoomAction:FireServer({type = "SetReady", id = waitingRoomId, ready = ready}) end
	end, "crimsonGreen")
	readyButton.AnchorPoint = Vector2.new(1, 0.5)
	readyButton.TextSize = 13

	local hostStart = button(waitingModal.footer, "HostStart", t("waiting.startMatch"), UDim2.new(0.74, -6, 0.5, 0), UDim2.new(0.32, -8, 0, 38), function()
		local waitingRoomId = waiting:GetAttribute("RoomId")
		if waitingRoomId then RoomAction:FireServer({type = "Start", id = waitingRoomId}) end
	end, "amber")
	hostStart.AnchorPoint = Vector2.new(1, 0.5)
	hostStart.TextSize = 14
	hostStart.Visible = false

	local closeWaitingBtn = button(waitingModal.footer, "CloseWaiting", t("waiting.leaveShort"), UDim2.new(1, -12, 0.5, 0), UDim2.new(0.24, -8, 0, 38), function()
		S.lastCreatedRoomPassword = ""
		S.activeWaitingRoomId = nil
		if Fn.clearWaitingChat then Fn.clearWaitingChat() end
		RoomAction:FireServer({type = "Leave"})
		waiting.Visible = false
	end, "crimson")
	closeWaitingBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeWaitingBtn.TextSize = 13

	UI.waitingModal = waitingModal
	UI.waiting = waiting
	UI.waitingChatLog = waitingChatLog
	UI.waitingChatBox = waitingChatBox
	UI.closeWaitingBtn = closeWaitingBtn
	UI.readyButton = readyButton
	UI.hostStart = hostStart
	UI.switchTeamBtn = switchTeamBtn

	Fn.refreshChatStatusText = function()
		UI.chatBox.PlaceholderText = t("lobby.chatInputPlaceholder")
		waitingChatBox.PlaceholderText = t("waiting.chatPlaceholder")
		if UI.chatStatusBadge then
			UITheme.setBadgeTone(UI.chatStatusBadge, t("lobby.chatConnectedBadge"), Colors.EmeraldBright)
		end
	end
	Fn.refreshChatStatusText()

	-- Non-blocking optional TextChatService listener (routes ONLY to Channel Lobby chat, never Create Game or Waiting Room)
	local function bindGeneralChannel(channel: TextChannel)
		if generalChannel == channel then return end
		generalChannel = channel
		channel.MessageReceived:Connect(function(message)
			Fn.appendChatMessage(UI.chatLog, message)
		end)
	end

	local function watchTextChannels(channels: Instance)
		if not channels:IsA("Folder") then return end
		local channel = channels:FindFirstChild("RBXGeneral")
		if channel and channel:IsA("TextChannel") then
			bindGeneralChannel(channel)
			return
		end
		channels.ChildAdded:Connect(function(child)
			if child.Name == "RBXGeneral" and child:IsA("TextChannel") then
				bindGeneralChannel(child)
			end
		end)
	end

	local textChannels = TextChatService:FindFirstChild("TextChannels")
	if textChannels then
		watchTextChannels(textChannels)
	else
		TextChatService.ChildAdded:Connect(function(child)
			if child.Name == "TextChannels" then watchTextChannels(child) end
		end)
	end

	Fn.applyWaitingRoom = function(state)
		if typeof(state.records) == "table" then
			S.playerRecords = state.records
			if Fn.refreshProfileStats then Fn.refreshProfileStats() end
		end
		if typeof(state.waitingRoom) ~= "table" or state.started == true then
			waiting.Visible = false
			if S.activeWaitingRoomId ~= nil then
				S.activeWaitingRoomId = nil
				if Fn.clearWaitingChat then Fn.clearWaitingChat() end
			end
			if typeof(state.waitingRoom) ~= "table" then
				S.lastWaitingState = nil
			end
			return
		end
		S.lastWaitingState = state
		local waitingRoom = state.waitingRoom
		if tostring(waitingRoom.roomId or "") ~= tostring(S.activeWaitingRoomId or "") then
			S.activeWaitingRoomId = waitingRoom.roomId
			if Fn.clearWaitingChat then Fn.clearWaitingChat() end
			Fn.appendWaitingSystemLine(
				t("waiting.enteredNotice", {room = tostring(waitingRoom.roomName or state.name or t("lobby.unnamedRoom"))}),
				"#4ADE80"
			)
		end
		waiting.Visible = true
		waiting:SetAttribute("RoomId", waitingRoom.roomId)
		waiting:SetAttribute("Map", waitingRoom.map)
		waiting:SetAttribute("Mode", waitingRoom.mode)

		local isHost = waitingRoom.hostUserId == player.UserId
		waiting:SetAttribute("IsHost", isHost)

		local mapModule = resolveMapModule(waitingRoom.map)
		local mapDisp = mapDisplayName(waitingRoom.map)
		local modeDisp = Localization.modeName(waitingRoom.mode)
		local isTeamMode = waitingRoom.mode == "2:2" or waitingRoom.mode == "3:3" or waitingRoom.mode == "4:4"
		local maxSlots = WaitingRoom.modeMaxSlots(waitingRoom.mode)
		local teamSize = math.floor(maxSlots / 2)

		UITheme.setBadgeTone(waitingModeLabel, t("waiting.modeMapBadge", {mode = modeDisp, map = mapDisp}), Colors.Amber)
		UITheme.renderMapPreview(waitingMapPreview, mapModule, {showFooter = false})

		-- Update briefing labels
		briefGameNameKey.Text = t("waiting.briefGameName")
		briefGameNameVal.Text = tostring(waitingRoom.roomName or state.name or "-")
		briefPwdKey.Text = t("waiting.briefPassword")
		briefPwdRow.Visible = isHost and waitingRoom.hasPassword == true
		briefPwdVal.Text = if S.lastCreatedRoomPassword ~= "" then S.lastCreatedRoomPassword else "••••"
		briefMapNameKey.Text = t("waiting.briefMapName")
		briefMapNameVal.Text = mapDisp
		briefGameTypeKey.Text = t("waiting.briefGameType")
		briefGameTypeVal.Text = Localization.modeName(waitingRoom.gameType or "Standard")
		briefTeamsKey.Text = t("waiting.briefTeams")
		briefTeamsVal.Text = modeDisp
		briefMapSizeKey.Text = t("waiting.briefMapSize")
		local mW = mapModule and mapModule.MapSize and mapModule.MapSize.Width or 240
		local mL = mapModule and mapModule.MapSize and mapModule.MapSize.Length or 240
		briefMapSizeVal.Text = string.format("%dx%d", mW, mL)
		briefSpeedKey.Text = t("waiting.briefGameSpeed")
		briefSpeedVal.Text = Localization.speedName(waitingRoom.gameSpeed or state.speed or "Fastest")

		hostMap.Text = t("waiting.hostMap", {map = mapDisp})
		hostMode.Text = t("waiting.hostMode", {mode = modeDisp})
		hostMap.Visible = isHost
		hostMode.Visible = isHost
		hostControlsRow.Visible = isHost
		hostStart.Visible = isHost
		readyButton.Visible = not isHost
		switchTeamBtn.Text = t("waiting.switchTeam")
		switchTeamBtn.Visible = waitingRoom.mode ~= "1:1"

		-- Group headers: Home Team / Away Team for 2:2, 3:3, 4:4; Players for 1:1 / FFA
		homeTeamHeaderLbl.Text = if isTeamMode then t("waiting.homeTeam") else t("waiting.playersHeader")
		awayTeamHeaderLbl.Text = t("waiting.awayTeam")
		awayTeamHeaderBar.Visible = isTeamMode

		local occupiedCount = 0
		local readyCount = 0
		for index = 1, 8 do
			local slot = waitingRoom.slots and waitingRoom.slots[index]
			local info = slotRows[index]
			info.slotData = slot
			info.kick.Text = t("waiting.kick")

			local visibleSlot = index <= maxSlots
			info.row.Visible = visibleSlot
			if visibleSlot then
				if isTeamMode then
					local slotTeam = (typeof(slot) == "table" and tonumber(slot.team)) or (index <= teamSize and 1 or 2)
					info.row.LayoutOrder = (slotTeam == 1 and 10 or 50) + index
				else
					info.row.LayoutOrder = 10 + index
				end

				local slotState = typeof(slot) == "table" and tostring(slot.state or "empty") or "empty"
				local slotColorKey = (typeof(slot) == "table" and slot.color) or WaitingRoom.defaultColorForSlot(index)
				local slotColor3 = WaitingRoom.getColor3(slotColorKey)

				if slotState == "human" then
					occupiedCount += 1
					if slot.ready then readyCount += 1 end
					local isSlotHost = slot.userId == waitingRoom.hostUserId
					local prefix = isSlotHost and "★ " or ""
					local suffix = slot.ready and " ✓" or ""
					info.playerBtn.Text = prefix .. tostring(slot.name or t("lobby.chatCommanderFallback")) .. suffix
					info.playerBtn.TextColor3 = isSlotHost and Colors.Amber or Colors.EmeraldBright
					info.factionEmblem.Visible = true
					info.factionPad.PaddingLeft = UDim.new(0, 24)
					info.factionBtn.Text = Localization.factionName(slot.race or "Terra Federation") .. " ▼"
					info.factionBtn.TextColor3 = Colors.TextPrimary
					info.swatch.Visible = true
					info.swatch.BackgroundColor3 = slotColor3
					info.colorBtn.Text = Localization.colorName(slotColorKey) .. " ▼"
					info.colorBtn.TextColor3 = Colors.TextPrimary
					info.kick.Visible = isHost and slot.userId ~= player.UserId
					info.kick:SetAttribute("TargetUserId", slot.userId)
					if slot.userId == player.UserId then
						waiting:SetAttribute("Ready", slot.ready == true)
						waiting:SetAttribute("SelfTeam", tonumber(slot.team) or 1)
						readyButton.Text = slot.ready and t("waiting.readyDone") or t("waiting.ready")
						UITheme.styleButton(readyButton, slot.ready and "success" or "crimsonGreen")
					end
				elseif slotState == "ai" then
					occupiedCount += 1
					readyCount += 1
					info.playerBtn.Text = t("waiting.slotComputer") .. (isHost and "  ▼" or "")
					info.playerBtn.TextColor3 = Colors.Cyan
					info.factionEmblem.Visible = true
					info.factionPad.PaddingLeft = UDim.new(0, 24)
					info.factionBtn.Text = Localization.factionName(slot.race or "Terra Federation") .. (isHost and " ▼" or "")
					info.factionBtn.TextColor3 = Colors.TextPrimary
					info.swatch.Visible = true
					info.swatch.BackgroundColor3 = slotColor3
					info.colorBtn.Text = Localization.colorName(slotColorKey) .. (isHost and " ▼" or "")
					info.colorBtn.TextColor3 = Colors.TextPrimary
					info.kick.Visible = false
				elseif slotState == "closed" then
					info.playerBtn.Text = t("waiting.slotClosed") .. (isHost and "  ▼" or "")
					info.playerBtn.TextColor3 = Colors.TextDim
					info.factionEmblem.Visible = false
					info.factionPad.PaddingLeft = UDim.new(0, 6)
					info.factionBtn.Text = "-"
					info.factionBtn.TextColor3 = Colors.TextDim
					info.swatch.Visible = false
					info.colorBtn.Text = "-"
					info.colorBtn.TextColor3 = Colors.TextDim
					info.kick.Visible = false
				else
					info.playerBtn.Text = t("waiting.slotOpen") .. (isHost and "  ▼" or "")
					info.playerBtn.TextColor3 = Colors.EmeraldBright
					info.factionEmblem.Visible = false
					info.factionPad.PaddingLeft = UDim.new(0, 6)
					info.factionBtn.Text = "-"
					info.factionBtn.TextColor3 = Colors.TextDim
					info.swatch.Visible = false
					info.colorBtn.Text = "-"
					info.colorBtn.TextColor3 = Colors.TextDim
					info.kick.Visible = false
				end
			end
		end
		waitingReadySummary.Text = t("waiting.deployStatus", {ready = readyCount, occupied = occupiedCount})
	end

	RoomUpdate.OnClientEvent:Connect(function(state)
		if typeof(state) == "table" and typeof(state.records) == "table" then
			S.playerRecords = state.records
		end
		if typeof(state) == "table" and typeof(state.waitingRoom) == "table" then
			Fn.applyWaitingRoom(state)
		elseif typeof(state) == "table" and state.type == "MatchStarting" then
			waitingModeLabel.Text = t("waiting.matchStarting")
			hostStart.Text = t("waiting.launching")
		elseif typeof(state) == "table" and state.type == "Kicked" then
			waiting.Visible = false
			S.activeWaitingRoomId = nil
			if Fn.clearWaitingChat then Fn.clearWaitingChat() end
			waitingModeLabel.Text = t("waiting.kicked")
		end
	end)
end

LobbyRefresh:FireServer({query = "", emptyOnly = false})

-- ============================================================================
-- IN-GAME RTS HUD: PC 3-PART CONSOLE + MOBILE IRON MARINES TACTICAL HUD
-- ============================================================================
local matchUi = Instance.new("Frame")
matchUi.Name = "MatchInterface"
matchUi.Position = UDim2.fromScale(0, 0)
matchUi.Size = UDim2.fromScale(1, 1)
matchUi.BackgroundTransparency = 1
matchUi.BorderSizePixel = 0
matchUi.Active = false
matchUi.Visible = false
matchUi.ZIndex = 40
matchUi.Parent = ui

-- Dedicated PC In-Game HUD & In-Game Modal proportional-scaling root (SelectionBox & 3D raycast stay OUTSIDE on matchUi with ZERO UIScale!)
do
	local pcHudRoot = Instance.new("Frame")
	pcHudRoot.Name = "PcHudRoot"
	pcHudRoot.Position = UDim2.fromScale(0, 0)
	pcHudRoot.Size = UDim2.fromScale(1, 1)
	pcHudRoot.BackgroundTransparency = 1
	pcHudRoot.BorderSizePixel = 0
	pcHudRoot.Active = false
	pcHudRoot.ZIndex = 45
	pcHudRoot.Parent = matchUi

	local pcHudUiScale = Instance.new("UIScale")
	pcHudUiScale.Name = "PcHudUiScale"
	pcHudUiScale.Scale = 1
	pcHudUiScale.Parent = pcHudRoot

	UI.pcHudRoot = pcHudRoot
	UI.pcHudUiScale = pcHudUiScale
end

local TRAIN_SPECS = {
	{"terra-worker", 0, 0, "cmd.trainWorkerTip", "1", "50", "SCV"},
	{"terra-assault-infantry", 1, 0, "cmd.trainMarineTip", "2", "50", "MRN"},
	{"terra-tank", 2, 0, "cmd.trainTankTip", "3", "150", "TNK"},
	{"terra-dropship", 0, 1, "cmd.trainDropshipTip", "4", "100", "DRP"},
	{"terra-fighter-aircraft", 1, 1, "cmd.trainFighterTip", "5", "250", "VLK"},
	{"terra-battlecruiser", 2, 1, "cmd.trainCruiserTip", "6", "400", "BC"},
}

local function executeGatherNearest()
	local matchFolder = workspace:FindFirstChild("StarfallMatch")
	local nearestMineral: BasePart? = nil
	local nearestDist = math.huge
	local refPos = if #S.selectedEntities > 0 then S.selectedEntities[1].Position else Vector3.new(S.cameraPosition.X, 0, S.cameraPosition.Y)
	if matchFolder then
		for _, candidate in matchFolder:GetChildren() do
			if candidate:IsA("BasePart") and candidate:GetAttribute("Resource") == "Minerals" then
				local d = (candidate.Position - refPos).Magnitude
				if d < nearestDist then
					nearestDist = d
					nearestMineral = candidate
				end
			end
		end
	end
	if nearestMineral then
		fireMatchAction({
			type = "Gather",
			resourceId = tostring(nearestMineral:GetAttribute("ResourceId") or nearestMineral:GetAttribute("NodeId") or ""),
			position = nearestMineral.Position,
			entities = S.selectedEntities,
			unitIds = Fn.collectSelectedUnitIds and Fn.collectSelectedUnitIds(nil) or nil,
		})
		if Fn.spawnOrderBeacon then Fn.spawnOrderBeacon(nearestMineral.Position, "gather") end
		UI.panFeedback.Text = t("match.gatheringFeedback")
	else
		UI.panFeedback.Text = t("match.noMineralPatch")
	end
end

Fn.requestSurrender = function()
	if not matchUi.Visible then return end
	if UI.inGameMenuModal then
		UI.inGameMenuModal.backdrop.Visible = false
	end
	if UI.settingsModal then
		UI.settingsModal.backdrop.Visible = false
	end
	if UI.panFeedback then
		UI.panFeedback.TextColor3 = Colors.CrimsonSoft
		UI.panFeedback.Text = t("match.surrenderRequested")
	end
	fireMatchAction({type = "Surrender"})
end

Fn.returnToLobby = function()
	if UI.inGameMenuModal then UI.inGameMenuModal.backdrop.Visible = false end
	if UI.matchEndModal then UI.matchEndModal.backdrop.Visible = false end
	matchUi.Visible = false
	UI.waiting.Visible = false
	S.activeWaitingRoomId = nil
	if Fn.clearWaitingChat then Fn.clearWaitingChat() end
	if UI.settingsModal then UI.settingsModal.backdrop.Visible = false end
	if UI.settingsSurrenderBtn then UI.settingsSurrenderBtn.Visible = false end
	table.clear(S.selectedEntities)
	table.clear(S.controlGroups)
	S.lastGroupTapKey = nil
	S.lastGroupTapTime = 0
	S.lastAlertPosition = nil
	S.attackMode = false
	S.moveMode = false
	S.patrolMode = false
	S.gatherMode = false
	S.rallyMode = false
	if Fn.cancelBuildPlacement then Fn.cancelBuildPlacement() end
	S.boxSelecting = false
	S.middleDragging = false
	S.middleLastPos = nil
	S.minimapDragging = false
	table.clear(S.touchPoints)
	table.clear(S.touchStarts)
	table.clear(S.touchMovedMax)
	S.gestureOwner = nil
	S.pinchDistance = nil
	S.lastSelectionSig = ""
	S.matchClockStart = 0
	S.lastWaitingState = nil
	S.targetHighlightEntity = nil
	S.targetHighlightUntil = 0
	if Fn.clearMatchVfx then Fn.clearMatchVfx() end
	matchCamera.CameraType = Enum.CameraType.Custom
	lobby.Visible = true
	Fn.switchLobbyScreen("channel")
	RoomAction:FireServer({type = "Leave"})
	LobbyRefresh:FireServer({query = "", emptyOnly = false})
end

Fn.focusHomeBase = function()
	local matchFolder = workspace:FindFirstChild("StarfallMatch")
	local target: BasePart? = nil
	if matchFolder then
		for _, candidate in matchFolder:GetChildren() do
			if candidate:IsA("BasePart") and candidate:GetAttribute("Owner") == player.UserId then
				if candidate:GetAttribute("Kind") == "Command Center" then
					target = candidate
					break
				elseif not target and candidate:GetAttribute("Kind") == "Worker" then
					target = candidate
				end
			end
		end
	end
	if target then
		S.cameraPosition = Vector2.new(target.Position.X, target.Position.Z)
		clampCamera()
		table.clear(S.selectedEntities)
		table.insert(S.selectedEntities, target)
		if Fn.refreshSelectionPanel then Fn.refreshSelectionPanel() end
		if UI.panFeedback then UI.panFeedback.Text = t("mobile.focusedBase") end
	else
		if UI.panFeedback then UI.panFeedback.Text = t("mobile.noBaseFound") end
	end
end

local function rankForKills(kills: number): string
	if kills >= 10 then
		return t("hud.rankCommander")
	elseif kills >= 5 then
		return t("hud.rankCaptain")
	elseif kills >= 2 then
		return t("hud.rankSergeant")
	end
	return t("hud.rankPrivate")
end

-- PC Top HUD (Classic StarCraft Floating Timer + Floating 3-Resource Top-Right) & Modular 4-Bay Armored Bottom Console
do
	local function addTextOutline(lbl: TextLabel)
		local st = Instance.new("UIStroke")
		st.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
		st.Color = Color3.fromRGB(0, 0, 0)
		st.Thickness = 1.6
		st.Transparency = 0.15
		st.Parent = lbl
	end

	local function createSteelBay(parent: Instance, name: string, anchor: Vector2, pos: UDim2, size: UDim2, zIndex: number): Frame
		local bay = Instance.new("Frame")
		bay.Name = name
		bay.AnchorPoint = anchor
		bay.Position = pos
		bay.Size = size
		bay.BackgroundColor3 = Color3.new(1, 1, 1)
		bay.BorderSizePixel = 0
		bay.Active = true
		bay.ClipsDescendants = true
		bay.ZIndex = zIndex
		bay.Parent = parent

		local grad = Instance.new("UIGradient")
		grad.Rotation = 90
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHex("#2A313D")),
			ColorSequenceKeypoint.new(0.18, Color3.fromHex("#1B212B")),
			ColorSequenceKeypoint.new(1, Color3.fromHex("#0D1016")),
		})
		grad.Parent = bay

		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromHex("#475569")
		stroke.Thickness = 1.5
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = bay

		local topRim = Instance.new("Frame")
		topRim.Name = "ArmorTopRim"
		topRim.Position = UDim2.fromOffset(0, 0)
		topRim.Size = UDim2.new(1, 0, 0, 2)
		topRim.BackgroundColor3 = Color3.fromHex("#64748B")
		topRim.BackgroundTransparency = 0.25
		topRim.BorderSizePixel = 0
		topRim.Active = false
		topRim.ZIndex = 1
		topRim.Parent = bay

		UITheme.addRivets(bay, Color3.fromHex("#64748B"), 4)
		return bay
	end

	-- Keep lightweight hidden MatchInfoPill references for telemetry/localization compatibility without cluttering PC top-left
	local matchInfoPill = Instance.new("Frame")
	matchInfoPill.Name = "MatchInfoPill"
	matchInfoPill.Position = UDim2.fromOffset(12, 48)
	matchInfoPill.Size = UDim2.fromOffset(220, 34)
	matchInfoPill.BackgroundTransparency = 1
	matchInfoPill.Visible = false
	matchInfoPill.ZIndex = 42
	matchInfoPill.Parent = UI.pcHudRoot
	UI.matchMapLabel = UITheme.createLabel(matchInfoPill, {name = "MatchMapName", position = UDim2.fromOffset(0, 0), size = UDim2.new(1, 0, 0, 16), text = mapDisplayName("LostTemple"), font = Fonts.Heading, textSize = 12, textColor = Colors.IceBlue})
	UI.matchModePill = UITheme.createLabel(matchInfoPill, {name = "MatchModeTag", position = UDim2.fromOffset(0, 16), size = UDim2.new(1, 0, 0, 14), text = t("hud.modePill", {mode = "2:2"}), font = Fonts.SemiBold, textSize = 10, textColor = Colors.TextMuted})

	-- Top-Center: Classic StarCraft floating match timer (00:00, crisp outlined text, BackgroundTransparency = 1, NO box!)
	local matchTimerLabel = UITheme.createLabel(UI.pcHudRoot, {
		name = "MatchTimer",
		anchorPoint = Vector2.new(0.5, 0),
		position = UDim2.new(0.5, 0, 0, 8),
		size = UDim2.fromOffset(100, 28),
		backgroundTransparency = 1,
		text = "00:00",
		font = Fonts.Mono,
		textSize = 18,
		textColor = Color3.fromHex("#E2E8F0"),
		xAlign = Enum.TextXAlignment.Center,
		yAlign = Enum.TextYAlignment.Center,
		zIndex = 44,
	})
	addTextOutline(matchTimerLabel)

	-- Combat/status notification banner cleanly below top-center timer (Y = 44px virtual on PC inside PcHudRoot; reparented to mobileHud on touch devices)
	local panBanner = UITheme.createCrimsonConsole(UI.pcHudRoot, {name = "PanBanner", anchorPoint = Vector2.new(0.5, 0), position = UDim2.new(0.5, 0, 0, 44), size = UDim2.fromOffset(320, 26), backgroundTransparency = 0.28, strokeColor = Color3.fromHex("#991B1B"), strokeThickness = 1, useFrameArt = false, zIndex = 43})
	panBanner.Active = false
	local panBannerConstraint = Instance.new("UISizeConstraint")
	panBannerConstraint.Name = "PanBannerConstraint"
	panBannerConstraint.MaxSize = Vector2.new(360, 26)
	panBannerConstraint.MinSize = Vector2.new(160, 22)
	panBannerConstraint.Parent = panBanner
	UI.panBannerConstraint = panBannerConstraint
	UI.panFeedback = UITheme.createLabel(panBanner, {name = "PanFeedback", position = UDim2.fromOffset(10, 0), size = UDim2.new(1, -20, 1, 0), text = t("hud.commandOnline"), font = Fonts.SemiBold, textSize = 12, textColor = Colors.EmeraldBright, xAlign = Enum.TextXAlignment.Center})
	UI.panFeedback.TextTruncate = Enum.TextTruncate.AtEnd

	-- Top-Right: ONLY 3 crisp floating resource indicators (Minerals, Gas, Supply) — NO heavy box, NO Surrender/Menu clutter!
	local resourcesPanel = Instance.new("Frame")
	resourcesPanel.Name = "Resources"
	resourcesPanel.AnchorPoint = Vector2.new(1, 0)
	resourcesPanel.Position = UDim2.new(1, -10, 0, 8)
	resourcesPanel.Size = UDim2.fromOffset(304, 28)
	resourcesPanel.BackgroundTransparency = 1
	resourcesPanel.BorderSizePixel = 0
	resourcesPanel.Active = false
	resourcesPanel.ZIndex = 43
	resourcesPanel.Parent = UI.pcHudRoot

	local resLayout = Instance.new("UIListLayout")
	resLayout.FillDirection = Enum.FillDirection.Horizontal
	resLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
	resLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	resLayout.Padding = UDim.new(0, 14)
	resLayout.Parent = resourcesPanel

	local function makeFloatingResourceItem(name: string, width: number, emblemKind: string, initVal: string): TextLabel
		local item = Instance.new("Frame")
		item.Name = name
		item.Size = UDim2.fromOffset(width, 26)
		item.BackgroundTransparency = 1
		item.BorderSizePixel = 0
		item.Active = false
		item.ZIndex = 44
		item.Parent = resourcesPanel

		local iconBox = Instance.new("Frame")
		iconBox.AnchorPoint = Vector2.new(0, 0.5)
		iconBox.Position = UDim2.new(0, 0, 0.5, 0)
		iconBox.Size = UDim2.fromOffset(22, 22)
		iconBox.BackgroundTransparency = 1
		iconBox.Active = false
		iconBox.ZIndex = 45
		iconBox.Parent = item
		UITheme.createEmblem(iconBox, emblemKind, Colors.EmeraldBright)

		local val = UITheme.createLabel(item, {
			name = "Value",
			position = UDim2.fromOffset(26, 0),
			size = UDim2.new(1, -26, 1, 0),
			backgroundTransparency = 1,
			text = initVal,
			font = Fonts.Mono,
			textSize = 16,
			textColor = Color3.fromHex("#4ADE80"),
			xAlign = Enum.TextXAlignment.Left,
			yAlign = Enum.TextYAlignment.Center,
			zIndex = 45,
		})
		addTextOutline(val)
		return val
	end

	UI.mineralValLabel = makeFloatingResourceItem("ResMinerals", 84, "Minerals", "500")
	UI.gasValLabel = makeFloatingResourceItem("ResGas", 78, "Gas", "150")
	UI.supplyValLabel = makeFloatingResourceItem("ResSupply", 98, "Supply", "0/200")
	UI.supplyStroke = nil
	UI.mineralCapLabel = nil
	UI.gasCapLabel = nil
	UI.supplyCapLabel = nil

	local resourceLabel = UITheme.createLabel(resourcesPanel, {name = "ResourceText", size = UDim2.fromOffset(1, 1), text = t("hud.resourceSummary", {mineral = 500, gas = 150, supply = 0, max = 200})})
	resourceLabel.Visible = false

	-- Centered In-Game Menu Modal (opened by Bay 3 '메뉴' button or Mobile '메뉴'; inherits PcHudUiScale cleanly without double-scaling)
	local inGameMenuModal = UITheme.createModal(UI.pcHudRoot, {
		name = "InGameMenuOverlay",
		title = t("inGameMenu.title"),
		size = UDim2.fromOffset(340, 320),
		scaleSize = UDim2.fromScale(0.78, 0.72),
		minSize = Vector2.new(260, 260),
		footerHeight = 20,
		accentColor = Color3.fromHex("#991B1B"),
		zIndex = 56,
	})
	inGameMenuModal.footer.Visible = false
	inGameMenuModal.body.Size = UDim2.new(1, 0, 1, -48)

	local menuBtnStack = Instance.new("Frame")
	menuBtnStack.Name = "InGameMenuButtons"
	menuBtnStack.Position = UDim2.fromOffset(0, 6)
	menuBtnStack.Size = UDim2.new(1, 0, 1, -12)
	menuBtnStack.BackgroundTransparency = 1
	menuBtnStack.ZIndex = 4
	menuBtnStack.Parent = inGameMenuModal.body
	local menuStackLayout = Instance.new("UIListLayout")
	menuStackLayout.FillDirection = Enum.FillDirection.Vertical
	menuStackLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	menuStackLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	menuStackLayout.Padding = UDim.new(0, 10)
	menuStackLayout.Parent = menuBtnStack

	local resumeGameBtn = UITheme.createButton(menuBtnStack, {
		name = "InGameResume",
		size = UDim2.new(1, -12, 0, 42),
		text = t("inGameMenu.resume"),
		style = "crimsonGreen",
		textSize = 14,
		zIndex = 5,
		onClick = function()
			inGameMenuModal.backdrop.Visible = false
		end,
	})

	local surrenderButton = UITheme.createButton(menuBtnStack, {
		name = "Surrender",
		size = UDim2.new(1, -12, 0, 42),
		text = t("hud.surrender"),
		style = "danger",
		textSize = 14,
		zIndex = 5,
		onClick = function()
			Fn.requestSurrender()
		end,
	})

	local inGameSettingsBtn = UITheme.createButton(menuBtnStack, {
		name = "InGameSettings",
		size = UDim2.new(1, -12, 0, 42),
		text = t("header.settings"),
		style = "secondary",
		textSize = 14,
		zIndex = 5,
		onClick = function()
			inGameMenuModal.backdrop.Visible = false
			if UI.settingsSurrenderBtn then UI.settingsSurrenderBtn.Visible = matchUi.Visible end
			UI.settingsModal.backdrop.Visible = true
		end,
	})

	local inGameExitBtn = UITheme.createButton(menuBtnStack, {
		name = "InGameExitLobby",
		size = UDim2.new(1, -12, 0, 42),
		text = t("inGameMenu.exitToLobby"),
		style = "crimson",
		textSize = 14,
		zIndex = 5,
		onClick = function()
			Fn.returnToLobby()
		end,
	})

	UI.inGameMenuModal = inGameMenuModal
	UI.resumeGameBtn = resumeGameBtn
	UI.inGameSettingsBtn = inGameSettingsBtn
	UI.inGameExitBtn = inGameExitBtn

	local selectionBox = Instance.new("Frame")
	selectionBox.Name = "SelectionBox"
	selectionBox.Position = UDim2.fromOffset(0, 0)
	selectionBox.Size = UDim2.fromOffset(1, 1)
	selectionBox.BackgroundColor3 = Colors.EmeraldBright
	selectionBox.BackgroundTransparency = 0.82
	selectionBox.BorderSizePixel = 0
	selectionBox.Active = false
	selectionBox.Visible = false
	selectionBox.ZIndex = 44
	selectionBox.Parent = matchUi
	local selBoxStroke = Instance.new("UIStroke")
	selBoxStroke.Color = Colors.EmeraldBright
	selBoxStroke.Thickness = 1.5
	selBoxStroke.Parent = selectionBox

	-- Modular Pixel-Perfect 4-Bay Dark-Steel Terran Armored Console (Height = 192px virtual inside PcHudRoot, docked seamlessly across bottom)
	local bottomConsole = Instance.new("Frame")
	bottomConsole.Name = "BottomConsole"
	bottomConsole.AnchorPoint = Vector2.new(0.5, 1)
	bottomConsole.Position = UDim2.new(0.5, 0, 1, 0)
	bottomConsole.Size = UDim2.new(1, 0, 0, 192)
	bottomConsole.BackgroundTransparency = 1
	bottomConsole.BorderSizePixel = 0
	bottomConsole.Active = false
	bottomConsole.ClipsDescendants = false
	bottomConsole.ZIndex = 41
	bottomConsole.Parent = UI.pcHudRoot

	-- BAY 1 (Far Left — Width 192px, Height 192px): Armored Minimap Housing + Top Rim Micro-Buttons + 1:1 Square Minimap
	local minimap = createSteelBay(bottomConsole, "Minimap", Vector2.new(0, 1), UDim2.new(0, 0, 1, 0), UDim2.fromOffset(192, 192), 42)
	local minimapHeader = Instance.new("Frame")
	minimapHeader.Name = "MinimapHeader"
	minimapHeader.Position = UDim2.fromOffset(6, 4)
	minimapHeader.Size = UDim2.new(1, -12, 0, 20)
	minimapHeader.BackgroundTransparency = 1
	minimapHeader.BorderSizePixel = 0
	minimapHeader.ZIndex = 43
	minimapHeader.Parent = minimap

	UITheme.createHazardStripeBar(minimapHeader, {
		name = "MinimapHazardAccent",
		anchorPoint = Vector2.new(0, 0.5),
		position = UDim2.new(0, 2, 0.5, 0),
		size = UDim2.fromOffset(42, 8),
		zIndex = 43,
	})

	UI.minimapTitleLabel = UITheme.createLabel(minimapHeader, {name = "MinimapLabel", position = UDim2.fromOffset(48, 0), size = UDim2.new(1, -138, 1, 0), text = t("hud.minimapTitle"), font = Fonts.SemiBold, textSize = 9, textColor = Colors.IceBlue, zIndex = 44})
	UI.minimapTitleLabel.Visible = false

	local homeBtn = UITheme.createButton(minimapHeader, {
		name = "MinimapHome",
		anchorPoint = Vector2.new(1, 0.5),
		position = UDim2.new(1, -46, 0.5, 0),
		size = UDim2.fromOffset(42, 18),
		text = t("hud.homeBase"),
		style = "secondary",
		textSize = 9,
		useMetalArt = false,
		zIndex = 45,
		onClick = function() Fn.focusHomeBase() end,
	})
	UI.homeBtn = homeBtn

	local pingBtn = UITheme.createButton(minimapHeader, {
		name = "MinimapPing",
		anchorPoint = Vector2.new(1, 0.5),
		position = UDim2.new(1, -2, 0.5, 0),
		size = UDim2.fromOffset(40, 18),
		text = t("hud.ping"),
		style = "crimsonGreen",
		textSize = 9,
		useMetalArt = false,
		zIndex = 45,
		onClick = function() fireMatchAction({type = "Ping", position = Vector3.new(S.cameraPosition.X, 0, S.cameraPosition.Y)}) end,
	})

	local minimapWell = Instance.new("Frame")
	minimapWell.Name = "MinimapWell"
	minimapWell.Position = UDim2.fromOffset(10, 26)
	minimapWell.Size = UDim2.new(1, -20, 1, -34)
	minimapWell.BackgroundTransparency = 1
	minimapWell.BorderSizePixel = 0
	minimapWell.ZIndex = 43
	minimapWell.Parent = minimap

	local minimapCanvas = Instance.new("Frame")
	minimapCanvas.Name = "MinimapCanvas"
	minimapCanvas.AnchorPoint = Vector2.new(0.5, 0.5)
	minimapCanvas.Position = UDim2.fromScale(0.5, 0.5)
	minimapCanvas.Size = UDim2.fromScale(1, 1)
	minimapCanvas.BackgroundColor3 = Color3.fromHex("#050908")
	minimapCanvas.BorderSizePixel = 0
	minimapCanvas.ClipsDescendants = true
	minimapCanvas.Active = true
	minimapCanvas.ZIndex = 43
	minimapCanvas.Parent = minimapWell
	local miniAspect = Instance.new("UIAspectRatioConstraint")
	miniAspect.Name = "MinimapSquareAspect"
	miniAspect.AspectRatio = 1
	miniAspect.Parent = minimapCanvas
	local miniStroke = Instance.new("UIStroke")
	miniStroke.Color = Color3.fromHex("#475569")
	miniStroke.Thickness = 1
	miniStroke.Parent = minimapCanvas

	local minimapTerrainLayer = Instance.new("Frame")
	minimapTerrainLayer.Name = "MinimapTerrain"
	minimapTerrainLayer.Size = UDim2.fromScale(1, 1)
	minimapTerrainLayer.BackgroundTransparency = 1
	minimapTerrainLayer.ZIndex = 43
	minimapTerrainLayer.Parent = minimapCanvas

	local minimapEntityLayer = Instance.new("Frame")
	minimapEntityLayer.Name = "MinimapEntities"
	minimapEntityLayer.Size = UDim2.fromScale(1, 1)
	minimapEntityLayer.BackgroundTransparency = 1
	minimapEntityLayer.ZIndex = 45
	minimapEntityLayer.Parent = minimapCanvas

	local minimapCameraRect = Instance.new("Frame")
	minimapCameraRect.Name = "CameraViewportIndicator"
	minimapCameraRect.AnchorPoint = Vector2.new(0.5, 0.5)
	minimapCameraRect.Position = UDim2.fromScale(0.5, 0.5)
	minimapCameraRect.Size = UDim2.fromScale(0.28, 0.22)
	minimapCameraRect.BackgroundTransparency = 1
	minimapCameraRect.BorderSizePixel = 0
	minimapCameraRect.ZIndex = 46
	minimapCameraRect.Parent = minimapCanvas
	local camRectStroke = Instance.new("UIStroke")
	camRectStroke.Color = Color3.new(1, 1, 1)
	camRectStroke.Thickness = 1.2
	camRectStroke.Parent = minimapCameraRect

	local function panCameraFromMinimap(screenPos: Vector2)
		local absPos = minimapCanvas.AbsolutePosition
		local absSize = minimapCanvas.AbsoluteSize
		if absSize.X <= 1 or absSize.Y <= 1 then return end
		local u = math.clamp((screenPos.X - absPos.X) / absSize.X, 0, 1)
		local v = math.clamp((screenPos.Y - absPos.Y) / absSize.Y, 0, 1)
		local w = S.activeMapMetadata and S.activeMapMetadata.MapSize and tonumber(S.activeMapMetadata.MapSize.Width) or S.mapSize
		local l = S.activeMapMetadata and S.activeMapMetadata.MapSize and tonumber(S.activeMapMetadata.MapSize.Length) or S.mapSize
		S.cameraPosition = Vector2.new((u - 0.5) * w, (v - 0.5) * l)
		clampCamera()
	end

	minimapCanvas.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			S.minimapDragging = true
			panCameraFromMinimap(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)
	minimapCanvas.InputChanged:Connect(function(input)
		if S.minimapDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			panCameraFromMinimap(Vector2.new(input.Position.X, input.Position.Y))
		end
	end)
	minimapCanvas.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			S.minimapDragging = false
		end
	end)

	-- BAY 2 (Center-Left — Flex width between Minimap 192px and PortraitBay+CommandCard 340px, Height 158px): Selection / Wireframe / 2x6 Grid
	local selectionBay = createSteelBay(bottomConsole, "SelectionBay", Vector2.new(0, 1), UDim2.new(0, 192, 1, 0), UDim2.new(1, -532, 0, 158), 42)
	local selectionPanel = Instance.new("Frame")
	selectionPanel.Name = "SelectionPanel"
	selectionPanel.Position = UDim2.fromOffset(8, 8)
	selectionPanel.Size = UDim2.new(1, -16, 1, -16)
	selectionPanel.BackgroundColor3 = Color3.fromHex("#05070B")
	selectionPanel.BorderSizePixel = 0
	selectionPanel.ClipsDescendants = true
	selectionPanel.Active = false
	selectionPanel.ZIndex = 43
	selectionPanel.Parent = selectionBay
	local selWellStroke = Instance.new("UIStroke")
	selWellStroke.Color = Color3.fromHex("#334155")
	selWellStroke.Thickness = 1
	selWellStroke.Parent = selectionPanel

	-- BAY 3 (Center-Right — Width 116px, Height 158px, placed directly between Selection Bay and 3x3 Command Card): '메뉴' Button + Square Portrait
	local portraitBay = createSteelBay(bottomConsole, "PortraitBay", Vector2.new(1, 1), UDim2.new(1, -224, 1, 0), UDim2.fromOffset(116, 158), 42)

	local menuToggleButton = UITheme.createButton(portraitBay, {
		name = "MatchMenuBtn",
		position = UDim2.fromOffset(8, 8),
		size = UDim2.new(1, -16, 0, 28),
		text = t("hud.menu"),
		style = "secondary",
		textColor = Color3.fromHex("#FACC15"),
		textSize = 13,
		useMetalArt = false,
		strokeColor = Color3.fromHex("#64748B"),
		zIndex = 44,
		onClick = function()
			inGameMenuModal.backdrop.Visible = not inGameMenuModal.backdrop.Visible
		end,
	})

	local portraitWell = Instance.new("Frame")
	portraitWell.Name = "PortraitWell"
	portraitWell.AnchorPoint = Vector2.new(0.5, 1)
	portraitWell.Position = UDim2.new(0.5, 0, 1, -8)
	portraitWell.Size = UDim2.fromOffset(100, 108)
	portraitWell.BackgroundTransparency = 1
	portraitWell.BorderSizePixel = 0
	portraitWell.ZIndex = 43
	portraitWell.Parent = portraitBay

	local portraitBayBox = Instance.new("Frame")
	portraitBayBox.Name = "PortraitBayBox"
	portraitBayBox.AnchorPoint = Vector2.new(0.5, 0.5)
	portraitBayBox.Position = UDim2.fromScale(0.5, 0.5)
	portraitBayBox.Size = UDim2.fromScale(1, 1)
	portraitBayBox.BackgroundColor3 = Color3.fromHex("#050908")
	portraitBayBox.BorderSizePixel = 0
	portraitBayBox.ClipsDescendants = true
	portraitBayBox.Active = false
	portraitBayBox.ZIndex = 44
	portraitBayBox.Parent = portraitWell
	local portraitAspect = Instance.new("UIAspectRatioConstraint")
	portraitAspect.AspectRatio = 1
	portraitAspect.Parent = portraitBayBox
	local portraitStroke = Instance.new("UIStroke")
	portraitStroke.Color = Color3.fromHex("#475569")
	portraitStroke.Thickness = 1.2
	portraitStroke.Parent = portraitBayBox

	UI.matchInfoPill = matchInfoPill
	UI.matchTimerLabel = matchTimerLabel
	UI.panBanner = panBanner
	UI.resourcesPanel = resourcesPanel
	UI.resourceLabel = resourceLabel
	UI.surrenderButton = surrenderButton
	UI.menuToggleButton = menuToggleButton
	UI.selectionBox = selectionBox
	UI.bottomConsole = bottomConsole
	UI.minimap = minimap
	UI.minimapWell = minimapWell
	UI.pingBtn = pingBtn
	UI.minimapCanvas = minimapCanvas
	UI.minimapTerrainLayer = minimapTerrainLayer
	UI.minimapEntityLayer = minimapEntityLayer
	UI.minimapCameraRect = minimapCameraRect
	UI.selectionBay = selectionBay
	UI.selectionPanel = selectionPanel
	UI.portraitBay = portraitBay
	UI.portraitBayBox = portraitBayBox
end

-- PC Center-Left Selection Panel (Bay 2) & Center-Right Portrait Bay (Bay 3) Renderer
Fn.refreshSelectionPanel = function()
	clearListItems(UI.selectionPanel)
	if UI.portraitBayBox then
		clearListItems(UI.portraitBayBox)
	end
	for i = #S.selectedEntities, 1, -1 do
		if not S.selectedEntities[i] or not S.selectedEntities[i].Parent then
			table.remove(S.selectedEntities, i)
		end
	end
	if Fn.refreshMobileSelectionBanner then
		Fn.refreshMobileSelectionBanner()
	end
	if Fn.refreshCommandCard then
		Fn.refreshCommandCard()
	elseif Fn.syncAbilityButtons then
		Fn.syncAbilityButtons()
	end

	local count = #S.selectedEntities
	if count == 0 then
		local standbyBox = Instance.new("Frame")
		standbyBox.Name = "StandbyTerranEmblem"
		standbyBox.AnchorPoint = Vector2.new(0, 0.5)
		standbyBox.Position = UDim2.new(0, 14, 0.5, 0)
		standbyBox.Size = UDim2.fromOffset(64, 64)
		standbyBox.BackgroundTransparency = 1
		standbyBox.ZIndex = 3
		standbyBox.Parent = UI.selectionPanel
		UITheme.createEmblem(standbyBox, "TerranFederation", Colors.Amber)

		UITheme.createLabel(UI.selectionPanel, {position = UDim2.fromOffset(90, 22), size = UDim2.new(1, -100, 0, 22), text = t("hud.standbyTitle"), font = Fonts.Heading, textSize = 13, textColor = Colors.IceBlue})
		UITheme.createLabel(UI.selectionPanel, {position = UDim2.fromOffset(90, 48), size = UDim2.new(1, -100, 0, 74), text = S.deviceMode == "pc" and t("hud.standbyPc") or t("hud.standbyTouch"), font = Fonts.Body, textSize = 11, textColor = Colors.TextMuted, wrapped = true, yAlign = Enum.TextYAlignment.Top})

		if UI.portraitBayBox then
			local standbyPort = Instance.new("Frame")
			standbyPort.Name = "StandbyPortrait"
			standbyPort.AnchorPoint = Vector2.new(0.5, 0.5)
			standbyPort.Position = UDim2.fromScale(0.5, 0.5)
			standbyPort.Size = UDim2.new(0.68, 0, 0.68, 0)
			standbyPort.BackgroundTransparency = 1
			standbyPort.ZIndex = 2
			standbyPort.Parent = UI.portraitBayBox
			UITheme.createEmblem(standbyPort, "TerranFederation", Colors.Amber)
		end
		return
	end

	-- Update Bay 3 square Portrait with the lead selected unit/building (100% ScaleType.Crop)
	local leadEntity = S.selectedEntities[1]
	local leadKind = tostring(leadEntity:GetAttribute("Kind") or leadEntity.Name)
	local leadUnitId = leadEntity:GetAttribute("UnitId")
	local leadHp = tonumber(leadEntity:GetAttribute("Health")) or 0
	local leadMaxHp = math.max(1, tonumber(leadEntity:GetAttribute("MaxHealth")) or 100)
	local leadHpCol = hpColorForRatio(math.clamp(leadHp / leadMaxHp, 0, 1))
	if UI.portraitBayBox then
		UITheme.createPortrait(UI.portraitBayBox, tostring(leadUnitId or leadKind), leadHpCol)
	end

	if count == 1 then
		local entity = leadEntity
		local kind = leadKind
		local unitId = leadUnitId
		local isBuilding = entity:GetAttribute("Building") == true
		local hp = leadHp
		local maxHp = leadMaxHp
		local kills = tonumber(entity:GetAttribute("Kills")) or 0
		local ratio = math.clamp(hp / maxHp, 0, 1)
		local hpCol = leadHpCol
		local unitSpec = if type(unitId) == "string" then TerraUnits.get(unitId) else TerraUnits.getByName(kind)
		local lookupBldId = entity:GetAttribute("BuildingId") or unitId
		local buildingSpec = if isBuilding and type(lookupBldId) == "string" then TerraEconomy.getBuilding(lookupBldId) else nil

		-- Left: Classic StarCraft green/yellow/red Wireframe Viewport + HP Bar inside Bay 2
		local wireframeFrame = UITheme.createCrimsonConsole(UI.selectionPanel, {name = "WireframeBox", position = UDim2.fromOffset(6, 6), size = UDim2.new(0, 96, 1, -12), strokeColor = hpCol, strokeThickness = 1.4, useFrameArt = false})
		local wireInner = Instance.new("Frame")
		wireInner.Position = UDim2.fromOffset(2, 2)
		wireInner.Size = UDim2.new(1, -4, 1, -34)
		wireInner.BackgroundTransparency = 1
		wireInner.Parent = wireframeFrame
		UITheme.createWireframe(wireInner, tostring(unitId or kind), hpCol, false)

		local hpBarBg = Instance.new("Frame")
		hpBarBg.AnchorPoint = Vector2.new(0, 1)
		hpBarBg.Position = UDim2.new(0, 5, 1, -20)
		hpBarBg.Size = UDim2.new(1, -10, 0, 8)
		hpBarBg.BackgroundColor3 = Colors.SteelDark
		hpBarBg.BorderSizePixel = 0
		hpBarBg.Parent = wireframeFrame
		local hpFill = Instance.new("Frame")
		hpFill.Size = UDim2.fromScale(ratio, 1)
		hpFill.BackgroundColor3 = hpCol
		hpFill.BorderSizePixel = 0
		hpFill.Parent = hpBarBg

		UITheme.createLabel(wireframeFrame, {anchorPoint = Vector2.new(0, 1), position = UDim2.new(0, 4, 1, -2), size = UDim2.new(1, -8, 0, 16), text = string.format("%d / %d", math.floor(hp), math.floor(maxHp)), font = Fonts.Mono, textSize = 10, textColor = hpCol, xAlign = Enum.TextXAlignment.Center})

		-- Right of Wireframe: Unit Name, Rank/Kills, Tactical Stats, Order Badge & Production/Construction Bar
		local displayKindName = isBuilding and Localization.buildingName(unitId or kind) or Localization.unitName(unitId or kind)
		UITheme.createLabel(UI.selectionPanel, {position = UDim2.fromOffset(112, 6), size = UDim2.new(1, -120, 0, 20), text = displayKindName, font = Fonts.Display, textSize = 15, textColor = Colors.TextPrimary})
		local metaLine = if isBuilding
			then t("hud.structureTag")
			else t("hud.rankLabel", {rank = rankForKills(kills)}) .. "  ·  " .. t("hud.killsLabel", {kills = kills})
		UITheme.createLabel(UI.selectionPanel, {position = UDim2.fromOffset(112, 26), size = UDim2.new(1, -120, 0, 15), text = metaLine, font = Fonts.SemiBold, textSize = 10, textColor = isBuilding and Colors.IceBlue or Colors.Amber})

		local statRow = Instance.new("Frame")
		statRow.Position = UDim2.fromOffset(112, 44)
		statRow.Size = UDim2.new(1, -120, 0, 34)
		statRow.BackgroundTransparency = 1
		statRow.ClipsDescendants = true
		statRow.Parent = UI.selectionPanel
		local statLayout = Instance.new("UIListLayout", statRow)
		statLayout.FillDirection = Enum.FillDirection.Horizontal
		statLayout.Padding = UDim.new(0, 5)

		local function statChip(k: string, v: string)
			local c = UITheme.createCrimsonConsole(statRow, {size = UDim2.fromOffset(54, 32), strokeColor = Color3.fromHex("#334155"), useFrameArt = false})
			UITheme.createLabel(c, {position = UDim2.fromOffset(2, 1), size = UDim2.new(1, -4, 0, 11), text = k, font = Fonts.SemiBold, textSize = 9, textColor = Colors.TextMuted, xAlign = Enum.TextXAlignment.Center})
			UITheme.createLabel(c, {position = UDim2.fromOffset(2, 13), size = UDim2.new(1, -4, 0, 16), text = v, font = Fonts.Heading, textSize = 11, textColor = Colors.TextPrimary, xAlign = Enum.TextXAlignment.Center})
		end

		if unitSpec then
			local isSieged = entity:GetAttribute("SiegeMode") == true
			local isStimmed = entity:GetAttribute("StimActive") == true
			local dispAtk = if isSieged and unitSpec.SiegeAttack then unitSpec.SiegeAttack else unitSpec.Attack
			local dispRng = if isSieged and unitSpec.SiegeAttackRange then unitSpec.SiegeAttackRange else unitSpec.AttackRange
			local dispSpd = if isSieged then 0 elseif isStimmed then math.floor(unitSpec.MoveSpeed * 1.45 + 0.5) else unitSpec.MoveSpeed
			statChip(t("hud.statAtk"), tostring(dispAtk))
			statChip(t("hud.statArm"), tostring(unitSpec.Defense))
			statChip(t("hud.statRng"), tostring(dispRng))
			statChip(t("hud.statSpd"), tostring(dispSpd))
		elseif buildingSpec then
			statChip(t("hud.statArm"), tostring(buildingSpec.Defense or 1))
			statChip(t("hud.statSup"), "+" .. tostring(buildingSpec.Supply or 0))
			statChip(t("hud.statCost"), tostring(buildingSpec.Cost))
			statChip(t("hud.statTime"), tostring(buildingSpec.BuildTime) .. "s")
		else
			statChip(t("hud.statArm"), "1")
			statChip(t("hud.statStatus"), t("hud.statusActive"))
		end

		local cmdState = tostring(entity:GetAttribute("CommandState") or "standby")
		if entity:GetAttribute("Gathering") == true then cmdState = "gathering" end
		if entity:GetAttribute("SiegeMode") == true then cmdState = "siege" end
		local badgeText = t("hud.orderBadge", {order = Localization.statusName(cmdState)})
		if entity:GetAttribute("StimActive") == true then
			badgeText = badgeText .. " · " .. t("ability.stimActiveTag")
		end
		UITheme.createBadge(UI.selectionPanel, {position = UDim2.fromOffset(112, 82), size = UDim2.fromOffset(196, 20), text = badgeText, color = entity:GetAttribute("StimActive") == true and Colors.Cyan or Colors.Amber, textSize = 10})

		local prodActive = entity:GetAttribute("ProductionActive") == true
		local prodProgress = tonumber(entity:GetAttribute("ProductionProgress"))
		local buildProgress = tonumber(entity:GetAttribute("ConstructionProgress"))
		local queueSize = tonumber(entity:GetAttribute("ProductionQueueSize")) or 0
		local isConstructingSite = kind == "ConstructionSite"
		if prodActive or isConstructingSite or (buildProgress and buildProgress > 0 and buildProgress < 1) then
			local pct = math.clamp(prodActive and (prodProgress or 0) or (buildProgress or 0), 0, 1)
			local progLabel = prodActive and t("hud.trainingProgress", {pct = math.floor(pct * 100), queue = math.max(1, queueSize)}) or t("hud.buildingProgress", {pct = math.floor(pct * 100)})
			UITheme.createLabel(UI.selectionPanel, {position = UDim2.fromOffset(112, 106), size = UDim2.new(1, -120, 0, 14), text = progLabel, font = Fonts.SemiBold, textSize = 10, textColor = Colors.EmeraldBright})
			local barBg = Instance.new("Frame")
			barBg.Position = UDim2.fromOffset(112, 122)
			barBg.Size = UDim2.new(1, -122, 0, 10)
			barBg.BackgroundColor3 = Colors.SteelDark
			barBg.BorderSizePixel = 0
			barBg.Parent = UI.selectionPanel
			local barFill = Instance.new("Frame")
			barFill.Size = UDim2.fromScale(pct, 1)
			barFill.BackgroundColor3 = Colors.EmeraldBright
			barFill.BorderSizePixel = 0
			barFill.Parent = barBg
		end
		return
	end

	-- Multi-Selection: Classic StarCraft 2-row x 6-column glowing green/yellow/red wireframe grid (up to 12 units)
	UITheme.createLabel(UI.selectionPanel, {position = UDim2.fromOffset(8, 3), size = UDim2.new(1, -16, 0, 16), text = t("hud.squadSelected", {count = count}), font = Fonts.SemiBold, textSize = 10, textColor = Colors.IceBlue})
	local grid = Instance.new("Frame")
	grid.Name = "MultiSelectGrid"
	grid.Position = UDim2.fromOffset(8, 22)
	grid.Size = UDim2.new(1, -16, 1, -26)
	grid.BackgroundTransparency = 1
	grid.ClipsDescendants = true
	grid.Parent = UI.selectionPanel
	local gl = Instance.new("UIGridLayout", grid)
	gl.CellSize = UDim2.fromOffset(50, 50)
	gl.CellPadding = UDim2.fromOffset(5, 5)
	gl.FillDirectionMaxCells = 6

	for _, entity in S.selectedEntities do
		local kind = tostring(entity:GetAttribute("Kind") or entity.Name)
		local unitId = entity:GetAttribute("UnitId")
		local hp = tonumber(entity:GetAttribute("Health")) or 0
		local maxHp = math.max(1, tonumber(entity:GetAttribute("MaxHealth")) or 100)
		local ratio = math.clamp(hp / maxHp, 0, 1)
		local hpCol = hpColorForRatio(ratio)

		local tile = Instance.new("TextButton")
		tile.Name = "UnitTile"
		tile.BackgroundColor3 = Color3.fromHex("#050A07")
		tile.BorderSizePixel = 0
		tile.ClipsDescendants = true
		tile.AutoButtonColor = false
		tile.Text = ""
		tile.Parent = grid
		local ts = Instance.new("UIStroke")
		ts.Color = hpCol
		ts.Thickness = 1.4
		ts.Parent = tile

		local iconSlot = Instance.new("Frame")
		iconSlot.Position = UDim2.fromScale(0, 0)
		iconSlot.Size = UDim2.fromScale(1, 1)
		iconSlot.BackgroundTransparency = 1
		iconSlot.ZIndex = 2
		iconSlot.Parent = tile
		UITheme.createWireframe(iconSlot, tostring(unitId or kind), hpCol, true)

		local tileBar = Instance.new("Frame")
		tileBar.AnchorPoint = Vector2.new(0, 1)
		tileBar.Position = UDim2.fromScale(0, 1)
		tileBar.Size = UDim2.new(1, 0, 0, 4)
		tileBar.BackgroundColor3 = Colors.Void
		tileBar.BackgroundTransparency = 0.2
		tileBar.BorderSizePixel = 0
		tileBar.ZIndex = 5
		tileBar.Parent = tile
		local tileFill = Instance.new("Frame")
		tileFill.Size = UDim2.fromScale(ratio, 1)
		tileFill.BackgroundColor3 = hpCol
		tileFill.BorderSizePixel = 0
		tileFill.ZIndex = 6
		tileFill.Parent = tileBar

		tile.Activated:Connect(function()
			table.clear(S.selectedEntities)
			table.insert(S.selectedEntities, entity)
			Fn.refreshSelectionPanel()
		end)
	end
end

-- BAY 4 (Far Right — Width 224px, Height 192px): Strict 3x3 UIGridLayout Square Command Card
do
	local commandCardDock = Instance.new("Frame")
	commandCardDock.Name = "CommandCardDock"
	commandCardDock.AnchorPoint = Vector2.new(1, 1)
	commandCardDock.Position = UDim2.new(1, 0, 1, 0)
	commandCardDock.Size = UDim2.fromOffset(224, 192)
	commandCardDock.BackgroundColor3 = Color3.new(1, 1, 1)
	commandCardDock.BorderSizePixel = 0
	commandCardDock.Active = true
	commandCardDock.ClipsDescendants = true
	commandCardDock.ZIndex = 42
	commandCardDock.Parent = UI.bottomConsole

	local cmdGrad = Instance.new("UIGradient")
	cmdGrad.Rotation = 90
	cmdGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#2A313D")),
		ColorSequenceKeypoint.new(0.18, Color3.fromHex("#1B212B")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#0D1016")),
	})
	cmdGrad.Parent = commandCardDock

	local cmdBayStroke = Instance.new("UIStroke")
	cmdBayStroke.Color = Color3.fromHex("#475569")
	cmdBayStroke.Thickness = 1.5
	cmdBayStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	cmdBayStroke.Parent = commandCardDock

	local cmdTopRim = Instance.new("Frame")
	cmdTopRim.Position = UDim2.fromOffset(0, 0)
	cmdTopRim.Size = UDim2.new(1, 0, 0, 2)
	cmdTopRim.BackgroundColor3 = Color3.fromHex("#64748B")
	cmdTopRim.BackgroundTransparency = 0.25
	cmdTopRim.BorderSizePixel = 0
	cmdTopRim.Active = false
	cmdTopRim.ZIndex = 1
	cmdTopRim.Parent = commandCardDock
	UITheme.addRivets(commandCardDock, Color3.fromHex("#64748B"), 4)

	local tabHeader = Instance.new("Frame")
	tabHeader.Name = "CommandCardTabs"
	tabHeader.Position = UDim2.fromOffset(8, 4)
	tabHeader.Size = UDim2.new(1, -16, 0, 18)
	tabHeader.BackgroundTransparency = 1
	tabHeader.ZIndex = 43
	tabHeader.Parent = commandCardDock

	-- Recessed square 3x3 Command Grid Well (3 * 48px + 2 * 4px = 152x152 exact square!)
	local commandGridWell = Instance.new("Frame")
	commandGridWell.Name = "CommandGridWell"
	commandGridWell.AnchorPoint = Vector2.new(0.5, 0)
	commandGridWell.Position = UDim2.new(0.5, 0, 0, 24)
	commandGridWell.Size = UDim2.fromOffset(152, 152)
	commandGridWell.BackgroundColor3 = Color3.fromHex("#05080B")
	commandGridWell.BorderSizePixel = 0
	commandGridWell.ClipsDescendants = true
	commandGridWell.ZIndex = 43
	commandGridWell.Parent = commandCardDock
	local wellStroke = Instance.new("UIStroke")
	wellStroke.Color = Color3.fromHex("#334155")
	wellStroke.Thickness = 1
	wellStroke.Parent = commandGridWell

	local function makeCommandGridPage(name: string, visible: boolean): Frame
		local page = Instance.new("Frame")
		page.Name = name
		page.Position = UDim2.fromScale(0, 0)
		page.Size = UDim2.fromScale(1, 1)
		page.BackgroundTransparency = 1
		page.Visible = visible
		page.ZIndex = 43
		page.Parent = commandGridWell
		local gridLayout = Instance.new("UIGridLayout")
		gridLayout.CellSize = UDim2.fromOffset(48, 48)
		gridLayout.CellPadding = UDim2.fromOffset(4, 4)
		gridLayout.FillDirection = Enum.FillDirection.Horizontal
		gridLayout.FillDirectionMaxCells = 3
		gridLayout.SortOrder = Enum.SortOrder.LayoutOrder
		gridLayout.Parent = page
		return page
	end

	local function addEmptyCircuitSlot(parent: Frame, slotOrder: number)
		local blank = Instance.new("Frame")
		blank.Name = "EmptySlot_" .. tostring(slotOrder)
		blank.BackgroundColor3 = Color3.fromHex("#080D11")
		blank.BorderSizePixel = 0
		blank.Active = false
		blank.LayoutOrder = slotOrder
		blank.ZIndex = 43
		blank.Parent = parent
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromHex("#1E293B")
		st.Thickness = 1
		st.Parent = blank
	end

	local emptyGrid = makeCommandGridPage("EmptyCommandGrid", true)
	for slotIdx = 1, 9 do
		addEmptyCircuitSlot(emptyGrid, slotIdx)
	end
	local commandMenu = makeCommandGridPage("CommandMenu", false)
	local ccGrid = makeCommandGridPage("CommandCenterChoices", false)
	local buildChoices = makeCommandGridPage("BuildChoices", false)
	local barracksChoices = makeCommandGridPage("BarracksChoices", false)

	local commandContextLabel = UITheme.createLabel(tabHeader, {
		name = "CommandContextLabel",
		position = UDim2.fromScale(0, 0),
		size = UDim2.fromScale(1, 1),
		text = t("cmd.contextStandby"),
		font = Fonts.SemiBold,
		textSize = 10,
		textColor = Colors.IceBlue,
		xAlign = Enum.TextXAlignment.Center,
		zIndex = 44,
	})

	local commandTooltip = UITheme.createLabel(commandCardDock, {name = "CommandTooltip", anchorPoint = Vector2.new(0, 1), position = UDim2.new(0, 8, 1, -1), size = UDim2.new(1, -16, 0, 14), text = t("cmd.tooltipDefault"), font = Fonts.SemiBold, textSize = 9, textColor = Colors.Amber, xAlign = Enum.TextXAlignment.Center, zIndex = 44})
	commandTooltip.TextTruncate = Enum.TextTruncate.AtEnd

	local tabCmdBtn: TextButton
	local tabBuildBtn: TextButton
	local tabTrainBtn: TextButton

	tabCmdBtn = UITheme.createButton(tabHeader, {name = "TabCMD", text = t("cmd.tabCmd"), position = UDim2.fromScale(0, 0), size = UDim2.new(0.32, 0, 1, 0), style = "crimsonGreen", textSize = 10, useMetalArt = false, zIndex = 44, onClick = function() Fn.setCommandTab("CMD"); commandTooltip.Text = t("cmd.tabCmdTip") end})
	tabBuildBtn = UITheme.createButton(tabHeader, {name = "TabBUILD", text = t("cmd.tabBuild"), position = UDim2.fromScale(0.34, 0), size = UDim2.new(0.32, 0, 1, 0), style = "ghost", textSize = 10, useMetalArt = false, zIndex = 44, onClick = function() Fn.setCommandTab("BUILD"); commandTooltip.Text = t("cmd.tabBuildTip") end})
	tabTrainBtn = UITheme.createButton(tabHeader, {name = "TabTRAIN", text = t("cmd.tabTrain"), position = UDim2.fromScale(0.68, 0), size = UDim2.new(0.32, 0, 1, 0), style = "ghost", textSize = 10, useMetalArt = false, zIndex = 44, onClick = function() Fn.setCommandTab("TRAIN"); commandTooltip.Text = t("cmd.tabTrainTip") end})
	tabCmdBtn.Visible = false
	tabBuildBtn.Visible = false
	tabTrainBtn.Visible = false

	local function gridOrder(col: number, row: number): number
		return row * 3 + col + 1
	end
	local SLOT_SIZE = UDim2.fromOffset(48, 48)

	local function makeEmptySlotRef(parent: Frame, slotOrder: number): Frame
		local blank = Instance.new("Frame")
		blank.Name = "EmptySlot_" .. tostring(slotOrder)
		blank.BackgroundColor3 = Color3.fromHex("#080D11")
		blank.BorderSizePixel = 0
		blank.Active = false
		blank.LayoutOrder = slotOrder
		blank.ZIndex = 43
		blank.Parent = parent
		local st = Instance.new("UIStroke")
		st.Color = Color3.fromHex("#1E293B")
		st.Thickness = 1
		st.Parent = blank
		return blank
	end

	local function commandButton(name: string, text: string, col: number, row: number, callback, style: string?, hotkey: string?, tooltipKey: string?, iconKey: string?, glyph: string?, iconTint: Color3?): TextButton
		local control = UITheme.createCommandSlot(commandMenu, {
			name = name,
			text = text,
			size = SLOT_SIZE,
			style = style or "crimson",
			hotkey = hotkey,
			textSize = 9,
			zIndex = 44,
			layoutOrder = gridOrder(col, row),
			assetId = iconKey and AssetCatalog.getCommandIcon(iconKey) or nil,
			iconTint = iconTint,
			glyph = glyph,
			onClick = callback,
		})
		if tooltipKey then control.MouseEnter:Connect(function() commandTooltip.Text = t(tooltipKey) end) end
		return control
	end

	local function trainFromSelectedBuilding(unitId: string, unitType: string)
		local buildingId: string? = nil
		for _, sel in S.selectedEntities do
			if sel and sel.Parent and sel:GetAttribute("Building") == true and sel:GetAttribute("Owner") == player.UserId then
				buildingId = tostring(sel:GetAttribute("EntityId") or sel.Name)
				break
			end
		end
		fireMatchAction({
			type = "Train",
			buildingId = buildingId,
			unitType = unitType,
			unit = unitId,
			entities = S.selectedEntities,
		})
	end
	Fn.trainFromSelectedBuilding = trainFromSelectedBuilding

	Fn.clearCommandModes = function()
		S.attackMode = false
		S.moveMode = false
		S.patrolMode = false
		S.gatherMode = false
		S.rallyMode = false
		if UI.moveButton then
			UI.moveButton.Text = t("cmd.move")
			UITheme.setButtonActive(UI.moveButton, false, "crimsonGreen", "crimson")
		end
		if UI.attackButton then
			UI.attackButton.Text = t("cmd.attack")
			UITheme.setButtonActive(UI.attackButton, false, "danger", "crimson")
		end
		if UI.patrolButton then
			UI.patrolButton.Text = t("cmd.patrol")
			UITheme.setButtonActive(UI.patrolButton, false, "crimsonGreen", "crimson")
		end
		if UI.gatherButton then
			UI.gatherButton.Text = t("cmd.gather")
			UITheme.setButtonActive(UI.gatherButton, false, "crimsonGreen", "crimson")
		end
		if UI.ccRallyBtn then
			UI.ccRallyBtn.Text = t("cmd.rally")
			UITheme.setButtonActive(UI.ccRallyBtn, false, "amber", "crimson")
		end
		if UI.raxRallyBtn then
			UI.raxRallyBtn.Text = t("cmd.rally")
			UITheme.setButtonActive(UI.raxRallyBtn, false, "amber", "crimson")
		end
	end

	Fn.toggleRallyMode = function()
		local nextState = not S.rallyMode
		Fn.clearCommandModes()
		if Fn.cancelBuildPlacement then Fn.cancelBuildPlacement() end
		S.rallyMode = nextState
		if UI.ccRallyBtn then
			UI.ccRallyBtn.Text = S.rallyMode and t("cmd.rallyActive") or t("cmd.rally")
			UITheme.setButtonActive(UI.ccRallyBtn, S.rallyMode, "amber", "crimson")
		end
		if UI.raxRallyBtn then
			UI.raxRallyBtn.Text = S.rallyMode and t("cmd.rallyActive") or t("cmd.rally")
			UITheme.setButtonActive(UI.raxRallyBtn, S.rallyMode, "amber", "crimson")
		end
		if S.rallyMode and UI.panFeedback then
			UI.panFeedback.TextColor3 = Colors.Amber
			UI.panFeedback.Text = t("cmd.rallyTip")
		end
	end

	Fn.collectSelectedUnitIds = function(filterUnitId: string?): {string}
		local ids: {string} = {}
		for _, entity in S.selectedEntities do
			if entity and entity.Parent then
				local uid = entity:GetAttribute("UnitId")
				if not filterUnitId or uid == filterUnitId then
					table.insert(ids, tostring(entity:GetAttribute("EntityId") or entity.Name))
				end
			end
		end
		return ids
	end

	Fn.triggerStimpack = function(): boolean
		local marineIds = Fn.collectSelectedUnitIds("terra-assault-infantry")
		if #marineIds == 0 then return false end
		fireMatchAction({
			type = "Ability",
			ability = "Stimpack",
			unitIds = marineIds,
			entities = S.selectedEntities,
		})
		return true
	end

	Fn.triggerToggleSiege = function(): boolean
		local tankIds = Fn.collectSelectedUnitIds("terra-tank")
		if #tankIds == 0 then return false end
		fireMatchAction({
			type = "Ability",
			ability = "ToggleSiege",
			unitIds = tankIds,
			entities = S.selectedEntities,
		})
		return true
	end

	-- UNIT COMMAND CARD SLOTS (Row 0: Move[1], Stop[2], Attack[3]; Row 1: Patrol[4], Hold[5], Gather[6]; Row 2: Context Slot 7 / 8 / 9)
	local moveButton: TextButton
	moveButton = commandButton("Move", t("cmd.move"), 0, 0, function()
		local nextState = not S.moveMode
		Fn.clearCommandModes()
		S.moveMode = nextState
		moveButton.Text = S.moveMode and t("cmd.moveActive") or t("cmd.move")
		UITheme.setButtonActive(moveButton, S.moveMode, "crimsonGreen", "crimson")
		if S.moveMode then commandTooltip.Text = t("cmd.moveTip") end
	end, "crimson", "M", "cmd.moveTip", "Move", "➤")

	UI.stopButton = commandButton("Stop", t("cmd.stop"), 1, 0, function()
		fireMatchAction({type = "Stop", entities = S.selectedEntities, unitIds = Fn.collectSelectedUnitIds(nil), position = raycastPoint(workspace.CurrentCamera.ViewportSize * 0.5)})
		Fn.clearCommandModes()
	end, "crimson", "S", "cmd.stopTip", "Stop", "■")

	local attackButton: TextButton
	attackButton = commandButton("Attack", t("cmd.attack"), 2, 0, function()
		local nextState = not S.attackMode
		Fn.clearCommandModes()
		S.attackMode = nextState
		attackButton.Text = S.attackMode and t("cmd.attackActive") or t("cmd.attack")
		UITheme.setButtonActive(attackButton, S.attackMode, "danger", "crimson")
		if S.attackMode then commandTooltip.Text = t("cmd.attackTip") end
	end, "crimson", "A", "cmd.attackTip", "Attack", "⚔")

	UI.patrolButton = commandButton("Patrol", t("cmd.patrol"), 0, 1, function()
		local nextState = not S.patrolMode
		Fn.clearCommandModes()
		S.patrolMode = nextState
		UI.patrolButton.Text = S.patrolMode and t("cmd.patrolActive") or t("cmd.patrol")
		UITheme.setButtonActive(UI.patrolButton, S.patrolMode, "crimsonGreen", "crimson")
		commandTooltip.Text = t("cmd.patrolTip")
	end, "crimson", "P", "cmd.patrolTip", "Patrol", "⇄")

	UI.defendButton = commandButton("Defend", t("cmd.defend"), 1, 1, function()
		fireMatchAction({type = "Defend", entities = S.selectedEntities, unitIds = Fn.collectSelectedUnitIds(nil), position = raycastPoint(workspace.CurrentCamera.ViewportSize * 0.5)})
		Fn.clearCommandModes()
	end, "crimson", "H", "cmd.defendTip", "Hold", "⛨")

	UI.gatherButton = commandButton("GatherCmd", t("cmd.gather"), 2, 1, function()
		local nextState = not S.gatherMode
		Fn.clearCommandModes()
		S.gatherMode = nextState
		UI.gatherButton.Text = S.gatherMode and t("cmd.gatherActive") or t("cmd.gather")
		UITheme.setButtonActive(UI.gatherButton, S.gatherMode, "crimsonGreen", "crimson")
		if S.gatherMode then
			commandTooltip.Text = t("cmd.gatherTip")
			if UI.panFeedback then
				UI.panFeedback.TextColor3 = Colors.Cyan
				UI.panFeedback.Text = t("cmd.gatherTip")
			end
		end
	end, "crimson", "G", "cmd.gatherTip", "Gather", "◈")

	local cmdEmptySlot6 = makeEmptySlotRef(commandMenu, 6)
	cmdEmptySlot6.Visible = false

	UI.buildButton = commandButton("Build", t("cmd.build"), 0, 2, function()
		Fn.clearCommandModes()
		Fn.setCommandTab("BUILD")
	end, "amber", "B", "cmd.buildTip", "Build", "⚒")

	UI.stimpackButton = commandButton("Stimpack", t("ability.stimpack"), 0, 2, function()
		Fn.triggerStimpack()
	end, "crimsonGreen", "T", "ability.stimpackTip", "Attack", "⚡", Color3.fromRGB(110, 235, 255))
	UI.stimpackButton.Visible = false

	UI.siegeButton = commandButton("ToggleSiege", t("ability.siegeMode"), 0, 2, function()
		Fn.triggerToggleSiege()
	end, "amber", "O", "ability.siegeModeTip", "Hold", "◎", Color3.fromRGB(255, 195, 90))
	UI.siegeButton.Visible = false

	local cmdEmptySlot7 = makeEmptySlotRef(commandMenu, 7)
	cmdEmptySlot7.Visible = false
	local cmdEmptySlot8 = makeEmptySlotRef(commandMenu, 8)
	cmdEmptySlot8.Visible = true
	local cmdEmptySlot9 = makeEmptySlotRef(commandMenu, 9)
	cmdEmptySlot9.Visible = true

	-- Hidden legacy compatibility controls (never shown on unit card; CC uses dedicated CommandCenterChoices page!)
	UI.produceButton = commandButton("Produce", t("cmd.worker"), 2, 2, function() trainFromSelectedBuilding("terra-worker", "Worker") end, "crimsonGreen", "S", "cmd.workerTip", "Train", "+")
	UI.produceButton.Visible = false
	UI.cancelProductionButton = commandButton("CancelProduction", t("cmd.cancel"), 2, 2, function()
		fireMatchAction({type = "CancelProduction", queueId = S.lastProductionQueueId, entities = S.selectedEntities})
	end, "danger", "C", "cmd.cancelTip", "Cancel", "✕")
	UI.cancelProductionButton.Visible = false

	-- COMMAND CENTER 3x3 PAGE: Slot 1 Train Worker (sf_Worker) | Slots 2-7 Empty | Slot 8 Cancel (if training) | Slot 9 Rally [R]
	local ccTrainWorkerBtn = UITheme.createCommandSlot(ccGrid, {
		name = "CC_TrainWorker",
		text = Localization.unitShort("terra-worker"),
		size = SLOT_SIZE,
		style = "crimsonGreen",
		hotkey = "S",
		textSize = 9,
		zIndex = 44,
		layoutOrder = 1,
		assetId = AssetCatalog.getUnitIcon("Worker"),
		onClick = function()
			trainFromSelectedBuilding("terra-worker", "Worker")
		end,
	})
	ccTrainWorkerBtn.MouseEnter:Connect(function() commandTooltip.Text = t("cmd.trainWorkerTip") end)
	for slotIdx = 2, 7 do
		addEmptyCircuitSlot(ccGrid, slotIdx)
	end
	local ccCancelBtn = UITheme.createCommandSlot(ccGrid, {
		name = "CC_CancelProduction",
		text = t("cmd.cancel"),
		size = SLOT_SIZE,
		style = "danger",
		hotkey = "C",
		textSize = 9,
		zIndex = 44,
		layoutOrder = 8,
		assetId = AssetCatalog.getCommandIcon("Cancel"),
		onClick = function()
			fireMatchAction({type = "CancelProduction", queueId = S.lastProductionQueueId, entities = S.selectedEntities})
		end,
	})
	ccCancelBtn.MouseEnter:Connect(function() commandTooltip.Text = t("cmd.cancelTip") end)
	ccCancelBtn.Visible = false
	local ccEmptySlot8 = makeEmptySlotRef(ccGrid, 8)
	local ccRallyBtn = UITheme.createCommandSlot(ccGrid, {
		name = "CC_SetRally",
		text = t("cmd.rally"),
		size = SLOT_SIZE,
		style = "amber",
		hotkey = "R",
		textSize = 9,
		zIndex = 44,
		layoutOrder = 9,
		assetId = AssetCatalog.getCommandIcon("Move"),
		iconTint = Color3.fromRGB(250, 204, 21),
		glyph = "⚑",
		onClick = function() Fn.toggleRallyMode() end,
	})
	ccRallyBtn.MouseEnter:Connect(function() commandTooltip.Text = t("cmd.rallyTip") end)
	UI.ccTrainWorkerBtn = ccTrainWorkerBtn
	UI.ccCancelBtn = ccCancelBtn
	UI.ccRallyBtn = ccRallyBtn

	-- WORKER BUILD SUB-MENU (3x3): Slot 1 CC (400M), Slot 2 Depot (100M), Slot 3 Barracks (150M), Slots 4-8 Empty, Slot 9 Back [Esc]
	local depotChoice: TextButton
	local selectBuildChoice: (string, string) -> ()
	local commandChoice: TextButton
	local barracksChoice: TextButton
	commandChoice = UITheme.createCommandSlot(buildChoices, {
		name = "CommandCenterChoice",
		text = Localization.buildingShort("terra-command-center", false),
		size = SLOT_SIZE,
		style = "amber",
		hotkey = "C",
		textSize = 9,
		layoutOrder = gridOrder(0, 0),
		assetId = AssetCatalog.getBuildingIcon("terra-command-center"),
		onClick = function() selectBuildChoice("terra-command-center", "cmd.buildCcTip") end,
	})
	commandChoice.MouseEnter:Connect(function() commandTooltip.Text = t("cmd.buildCcTip") end)

	depotChoice = UITheme.createCommandSlot(buildChoices, {
		name = "SupplyDepotChoice",
		text = Localization.buildingShort("terra-supply-depot", false),
		size = SLOT_SIZE,
		style = "crimson",
		hotkey = "S",
		textSize = 9,
		layoutOrder = gridOrder(1, 0),
		assetId = AssetCatalog.getBuildingIcon("terra-supply-depot"),
		onClick = function() selectBuildChoice("terra-supply-depot", "cmd.buildDepotTip") end,
	})
	depotChoice.MouseEnter:Connect(function() commandTooltip.Text = t("cmd.buildDepotTip") end)

	barracksChoice = UITheme.createCommandSlot(buildChoices, {
		name = "BarracksChoice",
		text = Localization.buildingShort("terra-barracks", false),
		size = SLOT_SIZE,
		style = "crimson",
		hotkey = "B",
		textSize = 9,
		layoutOrder = gridOrder(2, 0),
		assetId = AssetCatalog.getBuildingIcon("terra-barracks"),
		onClick = function() selectBuildChoice("terra-barracks", "cmd.buildBarTip") end,
	})
	barracksChoice.MouseEnter:Connect(function() commandTooltip.Text = t("cmd.buildBarTip") end)

	addEmptyCircuitSlot(buildChoices, 4)
	addEmptyCircuitSlot(buildChoices, 5)
	addEmptyCircuitSlot(buildChoices, 6)
	addEmptyCircuitSlot(buildChoices, 7)
	addEmptyCircuitSlot(buildChoices, 8)

	selectBuildChoice = function(buildingId: string, tipKey: string)
		S.selectedBuilding = buildingId
		commandChoice.Text = Localization.buildingShort("terra-command-center", buildingId == "terra-command-center")
		depotChoice.Text = Localization.buildingShort("terra-supply-depot", buildingId == "terra-supply-depot")
		barracksChoice.Text = Localization.buildingShort("terra-barracks", buildingId == "terra-barracks")
		UITheme.setButtonActive(commandChoice, buildingId == "terra-command-center", "amber", "crimson")
		UITheme.setButtonActive(depotChoice, buildingId == "terra-supply-depot", "amber", "crimson")
		UITheme.setButtonActive(barracksChoice, buildingId == "terra-barracks", "amber", "crimson")
		commandTooltip.Text = t(tipKey)
		if Fn.startBuildPlacement then
			Fn.startBuildPlacement(buildingId)
		end
	end
	Fn.selectBuildChoice = selectBuildChoice

	local placeBuildBtn = UITheme.createCommandSlot(buildChoices, {
		name = "PlaceSelectedBuild",
		text = t("cmd.deploy"),
		size = SLOT_SIZE,
		style = "success",
		hotkey = "E",
		textSize = 9,
		layoutOrder = gridOrder(0, 2),
		assetId = AssetCatalog.getCommandIcon("Build"),
		onClick = function()
			if Fn.startBuildPlacement then
				Fn.startBuildPlacement(S.selectedBuilding)
			end
		end,
	})
	placeBuildBtn.Visible = false

	local backFromBuildBtn = UITheme.createCommandSlot(buildChoices, {
		name = "BuildBack",
		text = t("cmd.back"),
		size = SLOT_SIZE,
		style = "ghost",
		hotkey = "ESC",
		textSize = 9,
		layoutOrder = gridOrder(2, 2),
		assetId = AssetCatalog.getCommandIcon("Cancel"),
		iconTint = Color3.fromRGB(190, 215, 245),
		onClick = function()
			if Fn.cancelBuildPlacement then Fn.cancelBuildPlacement() end
			Fn.setCommandTab("CMD")
		end,
	})

	-- BARRACKS 3x3 PAGE: Slots 1-5 (Marine, SiegeTank, Dropship, Valkyrie, Battlecruiser) | Slots 6-7 Empty | Slot 8 Cancel (if training) | Slot 9 Rally [R]
	local BARRACKS_SPECS = {
		{"terra-assault-infantry", "Marine", 0, 0, "cmd.trainMarineTip", "M"},
		{"terra-tank", "SiegeTank", 1, 0, "cmd.trainTankTip", "T"},
		{"terra-dropship", "Dropship", 2, 0, "cmd.trainDropshipTip", "D"},
		{"terra-fighter-aircraft", "Valkyrie", 0, 1, "cmd.trainFighterTip", "V"},
		{"terra-battlecruiser", "Battlecruiser", 1, 1, "cmd.trainCruiserTip", "B"},
	}
	local trainButtons = {}
	for _, spec in BARRACKS_SPECS do
		local unitId, unitType, col, row, tipKey, hk = spec[1], spec[2], spec[3], spec[4], spec[5], spec[6]
		local control = UITheme.createCommandSlot(barracksChoices, {
			name = "Barracks_" .. unitId,
			text = Localization.unitShort(unitId),
			size = SLOT_SIZE,
			style = "crimsonGreen",
			hotkey = hk,
			textSize = 9,
			layoutOrder = gridOrder(col, row),
			assetId = AssetCatalog.getUnitIcon(unitId),
			onClick = function()
				trainFromSelectedBuilding(unitId, unitType)
			end,
		})
		control.MouseEnter:Connect(function() commandTooltip.Text = t(tipKey) end)
		table.insert(trainButtons, {unitId = unitId, unitType = unitType, button = control})
	end

	addEmptyCircuitSlot(barracksChoices, 6)
	addEmptyCircuitSlot(barracksChoices, 7)

	local trainCancelBtn = UITheme.createCommandSlot(barracksChoices, {
		name = "TrainCancel",
		text = t("cmd.cancel"),
		size = SLOT_SIZE,
		style = "danger",
		hotkey = "C",
		textSize = 9,
		layoutOrder = 8,
		assetId = AssetCatalog.getCommandIcon("Cancel"),
		onClick = function()
			fireMatchAction({type = "CancelProduction", queueId = S.lastProductionQueueId, entities = S.selectedEntities})
		end,
	})
	trainCancelBtn.Visible = false
	local raxEmptySlot8 = makeEmptySlotRef(barracksChoices, 8)

	local raxRallyBtn = UITheme.createCommandSlot(barracksChoices, {
		name = "Barracks_SetRally",
		text = t("cmd.rally"),
		size = SLOT_SIZE,
		style = "amber",
		hotkey = "R",
		textSize = 9,
		zIndex = 44,
		layoutOrder = 9,
		assetId = AssetCatalog.getCommandIcon("Move"),
		iconTint = Color3.fromRGB(250, 204, 21),
		glyph = "⚑",
		onClick = function() Fn.toggleRallyMode() end,
	})
	raxRallyBtn.MouseEnter:Connect(function() commandTooltip.Text = t("cmd.rallyTip") end)
	UI.raxRallyBtn = raxRallyBtn

	local backFromTrainBtn = UITheme.createCommandSlot(barracksChoices, {
		name = "TrainBack",
		text = t("cmd.back"),
		size = SLOT_SIZE,
		style = "ghost",
		hotkey = "ESC",
		textSize = 9,
		layoutOrder = gridOrder(2, 2),
		assetId = AssetCatalog.getCommandIcon("Cancel"),
		iconTint = Color3.fromRGB(190, 215, 245),
		onClick = function() Fn.setCommandTab("CMD") end,
	})
	backFromTrainBtn.Visible = false

	-- Context-Sensitive Command Card Driver: updates PC 3x3 Card + Mobile Action Dock immediately on selection/state change!
	Fn.refreshCommandCard = function()
		local selCount = #S.selectedEntities
		local hasWorker = false
		local hasMarine = false
		local hasTank = false
		local anyTankSieged = false
		local singleFriendlyBld: BasePart? = nil
		local hasMobileUnit = false

		for _, entity in S.selectedEntities do
			if entity and entity.Parent and entity:GetAttribute("Owner") == player.UserId then
				if entity:GetAttribute("Building") == true then
					singleFriendlyBld = singleFriendlyBld or entity
				else
					hasMobileUnit = true
					local uid = entity:GetAttribute("UnitId")
					local kind = entity:GetAttribute("Kind")
					if kind == "Worker" or uid == "terra-worker" then
						hasWorker = true
					elseif uid == "terra-assault-infantry" then
						hasMarine = true
					elseif uid == "terra-tank" then
						hasTank = true
						if entity:GetAttribute("SiegeMode") == true then
							anyTankSieged = true
						end
					end
				end
			end
		end

		-- Reset all pages hidden first
		emptyGrid.Visible = false
		commandMenu.Visible = false
		ccGrid.Visible = false
		buildChoices.Visible = false
		barracksChoices.Visible = false

		if selCount == 0 or (not hasMobileUnit and not singleFriendlyBld) then
			-- 1. Nothing selected: all 9 slots cleanly blank/disabled
			S.activeCardTab = "EMPTY"
			emptyGrid.Visible = true
			commandContextLabel.Text = t("cmd.contextStandby")
			commandTooltip.Text = t("cmd.tooltipDefault")
			if UI.mobileActionDock then UI.mobileActionDock.Visible = false end
			return
		end

		if singleFriendlyBld and not hasMobileUnit then
			local bldKind = tostring(singleFriendlyBld:GetAttribute("Kind") or singleFriendlyBld.Name)
			local isTraining = singleFriendlyBld:GetAttribute("ProductionActive") == true
			if bldKind == "Command Center" then
				-- 2. CommandCenter Selected: Slot 1 Worker [S] + Slot 9 Rally [R] (+ Slot 8 Cancel if training)
				S.activeCardTab = "CC"
				ccGrid.Visible = true
				ccCancelBtn.Visible = isTraining
				ccEmptySlot8.Visible = not isTraining
				commandContextLabel.Text = Localization.buildingName("terra-command-center")
				if UI.mobileActionDock then
					UI.mobileActionDock.Visible = true
					if Fn.syncMobileContext then Fn.syncMobileContext("CC", hasWorker, hasMarine, hasTank, anyTankSieged, isTraining) end
				end
			elseif bldKind == "Barracks" then
				-- 3. Barracks Selected: Slots 1-5 (Marine, Tank, Dropship, Valkyrie, Battlecruiser) + Slot 9 Rally [R]
				S.activeCardTab = "TRAIN"
				barracksChoices.Visible = true
				trainCancelBtn.Visible = isTraining
				raxEmptySlot8.Visible = not isTraining
				commandContextLabel.Text = Localization.buildingName("terra-barracks")
				if UI.mobileActionDock then
					UI.mobileActionDock.Visible = true
					if Fn.syncMobileContext then Fn.syncMobileContext("BARRACKS", hasWorker, hasMarine, hasTank, anyTankSieged, isTraining) end
				end
			else
				-- 4. SupplyDepot or ConstructionSite Selected: 3x3 grid cleanly blank
				S.activeCardTab = "EMPTY"
				emptyGrid.Visible = true
				commandContextLabel.Text = Localization.buildingName(bldKind)
				commandTooltip.Text = t("cmd.contextStructure")
				if UI.mobileActionDock then UI.mobileActionDock.Visible = false end
			end
			return
		end

		-- Units Selected (Worker / Marine / SiegeTank / Air / Mixed)
		if S.activeCardTab == "BUILD" and hasWorker then
			buildChoices.Visible = true
			commandContextLabel.Text = t("cmd.contextBuild")
			if UI.mobileActionDock then
				UI.mobileActionDock.Visible = true
				if Fn.syncMobileContext then Fn.syncMobileContext("BUILD", hasWorker, hasMarine, hasTank, anyTankSieged, false) end
			end
			return
		end

		S.activeCardTab = "CMD"
		commandMenu.Visible = true
		commandContextLabel.Text = t("cmd.contextUnit")

		-- Slot 6: Gather [G] ONLY for Workers
		UI.gatherButton.Visible = hasWorker
		cmdEmptySlot6.Visible = not hasWorker

		-- Slots 7 & 8: Context-sensitive Build [B] / Stimpack [T] / Siege Mode [O]
		UI.buildButton.Visible = false
		UI.stimpackButton.Visible = false
		UI.siegeButton.Visible = false
		cmdEmptySlot7.Visible = true
		cmdEmptySlot8.Visible = true
		cmdEmptySlot9.Visible = true

		if hasMarine and hasTank then
			UI.stimpackButton.LayoutOrder = 7
			UI.stimpackButton.Visible = true
			UI.siegeButton.LayoutOrder = 8
			UI.siegeButton.Visible = true
			UI.siegeButton.Text = anyTankSieged and t("ability.tankMode") or t("ability.siegeMode")
			cmdEmptySlot7.Visible = false
			cmdEmptySlot8.Visible = false
		elseif hasMarine then
			UI.stimpackButton.LayoutOrder = 7
			UI.stimpackButton.Visible = true
			cmdEmptySlot7.Visible = false
			if hasWorker then
				UI.buildButton.LayoutOrder = 8
				UI.buildButton.Visible = true
				cmdEmptySlot8.Visible = false
			end
		elseif hasTank then
			UI.siegeButton.LayoutOrder = 7
			UI.siegeButton.Visible = true
			UI.siegeButton.Text = anyTankSieged and t("ability.tankMode") or t("ability.siegeMode")
			cmdEmptySlot7.Visible = false
			if hasWorker then
				UI.buildButton.LayoutOrder = 8
				UI.buildButton.Visible = true
				cmdEmptySlot8.Visible = false
			end
		elseif hasWorker then
			UI.buildButton.LayoutOrder = 7
			UI.buildButton.Visible = true
			cmdEmptySlot7.Visible = false
		end

		if UI.mobileActionDock then
			UI.mobileActionDock.Visible = true
			if Fn.syncMobileContext then Fn.syncMobileContext("UNIT", hasWorker, hasMarine, hasTank, anyTankSieged, false) end
		end
	end

	Fn.syncAbilityButtons = Fn.refreshCommandCard

	Fn.setCommandTab = function(tabName: string)
		S.activeCardTab = tabName
		if tabName ~= "BUILD" and Fn.cancelBuildPlacement then
			Fn.cancelBuildPlacement()
		end
		Fn.refreshCommandCard()
	end

	UI.commandCardDock = commandCardDock
	UI.commandContextLabel = commandContextLabel
	UI.commandTooltip = commandTooltip
	UI.tabCmdBtn = tabCmdBtn
	UI.tabBuildBtn = tabBuildBtn
	UI.tabTrainBtn = tabTrainBtn
	UI.moveButton = moveButton
	UI.attackButton = attackButton
	UI.commandChoice = commandChoice
	UI.depotChoice = depotChoice
	UI.barracksChoice = barracksChoice
	UI.placeBuildBtn = placeBuildBtn
	UI.backFromBuildBtn = backFromBuildBtn
	UI.trainButtons = trainButtons
	UI.trainCancelBtn = trainCancelBtn
	UI.backFromTrainBtn = backFromTrainBtn
end

-- ============================================================================
-- PART 2: MOBILE IRON MARINES FULL-SCREEN TACTICAL HUD (Phone & Tablet)
-- ============================================================================
do
	local mobileHud = Instance.new("Frame")
	mobileHud.Name = "MobileTacticalHud"
	mobileHud.Position = UDim2.fromScale(0, 0)
	mobileHud.Size = UDim2.fromScale(1, 1)
	mobileHud.BackgroundTransparency = 1
	mobileHud.BorderSizePixel = 0
	mobileHud.Active = false
	mobileHud.Visible = false
	mobileHud.ZIndex = 42
	mobileHud.Parent = matchUi

	-- 1. Slim Translucent Top HUD Ribbon (shifted right of top-left Roblox icon and raised to Y=6px)
	local mobileTopRibbon = Instance.new("Frame")
	mobileTopRibbon.Name = "MobileTopRibbon"
	mobileTopRibbon.Position = UDim2.fromOffset(92, 6)
	mobileTopRibbon.Size = UDim2.new(1, -98, 0, 32)
	mobileTopRibbon.BackgroundColor3 = Color3.fromHex("#090E16")
	mobileTopRibbon.BackgroundTransparency = 0.24
	mobileTopRibbon.BorderSizePixel = 0
	mobileTopRibbon.Active = true
	mobileTopRibbon.ClipsDescendants = true
	mobileTopRibbon.ZIndex = 44
	mobileTopRibbon.Parent = mobileHud
	local mobTopLine = Instance.new("Frame")
	mobTopLine.AnchorPoint = Vector2.new(0, 1)
	mobTopLine.Position = UDim2.new(0, 0, 1, 0)
	mobTopLine.Size = UDim2.new(1, 0, 0, 1)
	mobTopLine.BackgroundColor3 = Colors.Cyan
	mobTopLine.BackgroundTransparency = 0.5
	mobTopLine.BorderSizePixel = 0
	mobTopLine.Parent = mobileTopRibbon

	local mobBasePill = Instance.new("Frame")
	mobBasePill.Name = "MobileBaseHpPill"
	mobBasePill.AnchorPoint = Vector2.new(0, 0.5)
	mobBasePill.Position = UDim2.new(0, 10, 0.5, 0)
	mobBasePill.Size = UDim2.fromOffset(132, 26)
	mobBasePill.BackgroundColor3 = Color3.fromHex("#0C1320")
	mobBasePill.BorderSizePixel = 0
	mobBasePill.ZIndex = 45
	mobBasePill.Parent = mobileTopRibbon
	Instance.new("UICorner", mobBasePill).CornerRadius = UDim.new(0, 3)
	local mobBaseStroke = Instance.new("UIStroke")
	mobBaseStroke.Color = Colors.Cyan
	mobBaseStroke.Thickness = 1.2
	mobBaseStroke.Transparency = 0.25
	mobBaseStroke.Parent = mobBasePill

	local mobBaseHpBarBg = Instance.new("Frame")
	mobBaseHpBarBg.Position = UDim2.fromOffset(4, 4)
	mobBaseHpBarBg.Size = UDim2.new(1, -8, 1, -8)
	mobBaseHpBarBg.BackgroundColor3 = Color3.fromHex("#1A0B0D")
	mobBaseHpBarBg.BorderSizePixel = 0
	mobBaseHpBarBg.ZIndex = 46
	mobBaseHpBarBg.Parent = mobBasePill
	local mobBaseHpFill = Instance.new("Frame")
	mobBaseHpFill.Name = "BaseHpFill"
	mobBaseHpFill.Size = UDim2.fromScale(1, 1)
	mobBaseHpFill.BackgroundColor3 = Color3.fromHex("#DC2626")
	mobBaseHpFill.BorderSizePixel = 0
	mobBaseHpFill.ZIndex = 47
	mobBaseHpFill.Parent = mobBaseHpBarBg

	local mobBaseHpLabel = UITheme.createLabel(mobBasePill, {name = "BaseHpText", position = UDim2.fromOffset(8, 0), size = UDim2.new(1, -14, 1, 0), text = t("mobile.baseHp") .. " 1500", font = Fonts.Mono, textSize = 11, textColor = Color3.new(1, 1, 1), xAlign = Enum.TextXAlignment.Right, zIndex = 48})

	local mobResStrip = Instance.new("Frame")
	mobResStrip.Name = "MobileResourceStrip"
	mobResStrip.AnchorPoint = Vector2.new(0, 0.5)
	mobResStrip.Position = UDim2.new(0, 148, 0.5, 0)
	mobResStrip.Size = UDim2.fromOffset(244, 26)
	mobResStrip.BackgroundTransparency = 1
	mobResStrip.ZIndex = 45
	mobResStrip.Parent = mobileTopRibbon
	local mobResLayout = Instance.new("UIListLayout", mobResStrip)
	mobResLayout.FillDirection = Enum.FillDirection.Horizontal
	mobResLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	mobResLayout.Padding = UDim.new(0, 8)

	local mobResItems = {}
	local function makeMobResItem(emblemKind: string, initVal: string, color: Color3): TextLabel
		local item = Instance.new("Frame")
		item.Size = UDim2.fromOffset(68, 22)
		item.BackgroundTransparency = 1
		item.Active = false
		item.ZIndex = 45
		item.Parent = mobResStrip
		local ico = Instance.new("Frame")
		ico.AnchorPoint = Vector2.new(0, 0.5)
		ico.Position = UDim2.new(0, 0, 0.5, 0)
		ico.Size = UDim2.fromOffset(20, 20)
		ico.BackgroundTransparency = 1
		ico.Active = false
		ico.ZIndex = 46
		ico.Parent = item
		UITheme.createEmblem(ico, emblemKind, color)
		local valLbl = UITheme.createLabel(item, {position = UDim2.fromOffset(23, 0), size = UDim2.new(1, -23, 1, 0), text = initVal, font = Fonts.Mono, textSize = 12, textColor = color, zIndex = 46})
		table.insert(mobResItems, {frame = item, icon = ico, label = valLbl})
		return valLbl
	end

	UI.mobMineralLabel = makeMobResItem("Minerals", "500", Colors.Cyan)
	UI.mobGasLabel = makeMobResItem("Gas", "150", Colors.EmeraldBright)
	UI.mobSupplyLabel = makeMobResItem("Supply", "0/200", Colors.TextPrimary)

	UI.mobTimerLabel = UITheme.createLabel(mobileTopRibbon, {name = "MobileMatchTimer", anchorPoint = Vector2.new(1, 0.5), position = UDim2.new(1, -92, 0.5, 0), size = UDim2.fromOffset(48, 22), text = "00:00", font = Fonts.Mono, textSize = 12, textColor = Colors.TextPrimary, xAlign = Enum.TextXAlignment.Right, zIndex = 46})

	local mobSurrenderBtn = button(mobileTopRibbon, "MobileSurrender", "⚑", UDim2.new(1, -54, 0.5, 0), UDim2.fromOffset(28, 24), function() Fn.requestSurrender() end, "danger")
	mobSurrenderBtn.AnchorPoint = Vector2.new(1, 0.5)
	mobSurrenderBtn.TextSize = 13
	mobSurrenderBtn.ZIndex = 46

	local mobMenuBtn = UITheme.createButton(mobileTopRibbon, {
		name = "MobileMenuBtn",
		anchorPoint = Vector2.new(1, 0.5),
		position = UDim2.new(1, -4, 0.5, 0),
		size = UDim2.fromOffset(46, 24),
		text = t("hud.menu"),
		style = "secondary",
		textColor = Color3.fromHex("#FACC15"),
		textSize = 11,
		useMetalArt = false,
		zIndex = 46,
		onClick = function()
			if UI.inGameMenuModal then
				UI.inGameMenuModal.backdrop.Visible = not UI.inGameMenuModal.backdrop.Visible
			else
				if UI.settingsSurrenderBtn then UI.settingsSurrenderBtn.Visible = matchUi.Visible end
				UI.settingsModal.backdrop.Visible = true
			end
		end,
	})

	-- 2. Upper-Right Edge Docked Square Minimap
	local mobileMinimapDock = Instance.new("Frame")
	mobileMinimapDock.Name = "MobileMinimapDock"
	mobileMinimapDock.AnchorPoint = Vector2.new(1, 0)
	mobileMinimapDock.Position = UDim2.new(1, -8, 0, 44)
	mobileMinimapDock.Size = UDim2.fromOffset(96, 96)
	mobileMinimapDock.BackgroundColor3 = Color3.fromHex("#09111C")
	mobileMinimapDock.BackgroundTransparency = 0.12
	mobileMinimapDock.BorderSizePixel = 0
	mobileMinimapDock.Active = true
	mobileMinimapDock.ClipsDescendants = true
	mobileMinimapDock.ZIndex = 44
	mobileMinimapDock.Parent = mobileHud
	Instance.new("UICorner", mobileMinimapDock).CornerRadius = UDim.new(0, 4)
	local mobMiniStroke = Instance.new("UIStroke")
	mobMiniStroke.Color = Colors.Cyan
	mobMiniStroke.Thickness = 1.6
	mobMiniStroke.Transparency = 0.2
	mobMiniStroke.Parent = mobileMinimapDock

	local mobileMinimapViewport = Instance.new("Frame")
	mobileMinimapViewport.Name = "MobileMinimapViewport"
	mobileMinimapViewport.Position = UDim2.fromOffset(3, 3)
	mobileMinimapViewport.Size = UDim2.new(1, -6, 1, -6)
	mobileMinimapViewport.BackgroundTransparency = 1
	mobileMinimapViewport.ZIndex = 45
	mobileMinimapViewport.Parent = mobileMinimapDock

	-- 3. Bottom-Left Thumb Zone (3 circular glowing blue medallions)
	local mobileLeftZone = Instance.new("Frame")
	mobileLeftZone.Name = "MobileLeftThumbZone"
	mobileLeftZone.AnchorPoint = Vector2.new(0, 1)
	mobileLeftZone.Position = UDim2.new(0, 8, 1, -8)
	mobileLeftZone.Size = UDim2.fromOffset(54, 156)
	mobileLeftZone.BackgroundTransparency = 1
	mobileLeftZone.Active = false
	mobileLeftZone.ZIndex = 45
	mobileLeftZone.Parent = mobileHud
	local mobLeftLayout = Instance.new("UIListLayout", mobileLeftZone)
	mobLeftLayout.FillDirection = Enum.FillDirection.Vertical
	mobLeftLayout.VerticalAlignment = Enum.VerticalAlignment.Bottom
	mobLeftLayout.Padding = UDim.new(0, 8)

	local mobBaseBtn, mobBaseBtnCap = UITheme.createMobileMedallion(mobileLeftZone, {
		name = "MobileQuickBase", diameter = 44, ringColor = Colors.Cyan, glyph = "HQ", label = t("mobile.quickBase"), assetId = AssetCatalog.getBuildingIcon("terra-command-center"), zIndex = 46,
		onClick = function() Fn.focusHomeBase() end,
	})

	local mobArmyBtn, mobArmyBtnCap = UITheme.createMobileMedallion(mobileLeftZone, {
		name = "MobileQuickArmy", diameter = 44, ringColor = Colors.Cyan, glyph = "⚔", label = t("mobile.quickArmy"), assetId = AssetCatalog.getUnitIcon("Marine"), zIndex = 46,
		onClick = function()
			local matchFolder = workspace:FindFirstChild("StarfallMatch")
			local found: {BasePart} = {}
			if matchFolder then
				for _, candidate in matchFolder:GetChildren() do
					if candidate:IsA("BasePart") and candidate:GetAttribute("Owner") == player.UserId and candidate:GetAttribute("Building") ~= true and candidate:GetAttribute("Kind") ~= "Worker" then
						table.insert(found, candidate)
						if #found >= 12 then break end
					end
				end
			end
			if #found > 0 then
				table.clear(S.selectedEntities)
				for _, unit in found do table.insert(S.selectedEntities, unit) end
				Fn.refreshSelectionPanel()
				UI.panFeedback.Text = t("mobile.selectedArmy", {count = #found})
			else
				UI.panFeedback.Text = t("mobile.noArmyFound")
			end
		end,
	})

	local mobClearBtn, mobClearBtnCap = UITheme.createMobileMedallion(mobileLeftZone, {
		name = "MobileQuickClear", diameter = 44, ringColor = Colors.IceBlue, glyph = "✕", label = t("mobile.quickClear"), assetId = AssetCatalog.getCommandIcon("Cancel"), zIndex = 46,
		onClick = function()
			table.clear(S.selectedEntities)
			S.attackMode = false
			S.moveMode = false
			Fn.refreshSelectionPanel()
		end,
	})

	-- Floating selection pill above action dock
	local mobileSelectionPill = Instance.new("Frame")
	mobileSelectionPill.Name = "MobileSelectionPill"
	mobileSelectionPill.AnchorPoint = Vector2.new(1, 1)
	mobileSelectionPill.Position = UDim2.new(1, -12, 1, -120)
	mobileSelectionPill.Size = UDim2.fromOffset(220, 26)
	mobileSelectionPill.BackgroundColor3 = Color3.fromHex("#09111C")
	mobileSelectionPill.BackgroundTransparency = 0.18
	mobileSelectionPill.BorderSizePixel = 0
	mobileSelectionPill.Visible = false
	mobileSelectionPill.ZIndex = 45
	mobileSelectionPill.Parent = mobileHud
	Instance.new("UICorner", mobileSelectionPill).CornerRadius = UDim.new(0, 3)
	local mobSelStroke = Instance.new("UIStroke")
	mobSelStroke.Color = Colors.Cyan
	mobSelStroke.Thickness = 1
	mobSelStroke.Parent = mobileSelectionPill
	local mobileSelectionLabel = UITheme.createLabel(mobileSelectionPill, {position = UDim2.fromOffset(8, 0), size = UDim2.new(1, -16, 1, 0), text = "", font = Fonts.SemiBold, textSize = 11, textColor = Colors.IceBlue, xAlign = Enum.TextXAlignment.Center, zIndex = 46})

	Fn.refreshMobileSelectionBanner = function()
		local cnt = #S.selectedEntities
		if cnt == 0 then mobileSelectionPill.Visible = false; return end
		mobileSelectionPill.Visible = true
		local first = S.selectedEntities[1]
		local isBld = first:GetAttribute("Building") == true
		local uid = first:GetAttribute("UnitId") or first:GetAttribute("Kind") or first.Name
		local disp = isBld and Localization.buildingName(uid) or Localization.unitName(uid)
		mobileSelectionLabel.Text = t("mobile.selectedCount", {name = disp, count = cnt})
	end

	-- 4. Bottom-Right Floating Angled Dark-Steel Action Dock
	local mobileActionDock = Instance.new("Frame")
	mobileActionDock.Name = "MobileActionDock"
	mobileActionDock.AnchorPoint = Vector2.new(1, 1)
	mobileActionDock.Position = UDim2.new(1, -8, 1, -8)
	mobileActionDock.Size = UDim2.fromOffset(380, 92)
	mobileActionDock.BackgroundColor3 = Color3.fromHex("#0D1520")
	mobileActionDock.BackgroundTransparency = 0.14
	mobileActionDock.BorderSizePixel = 0
	mobileActionDock.Active = true
	mobileActionDock.ZIndex = 45
	mobileActionDock.Parent = mobileHud
	Instance.new("UICorner", mobileActionDock).CornerRadius = UDim.new(0, 6)
	local dockStroke = Instance.new("UIStroke")
	dockStroke.Color = Color3.fromHex("#3A5878")
	dockStroke.Thickness = 1.6
	dockStroke.Parent = mobileActionDock

	local dockTopAccent = Instance.new("Frame")
	dockTopAccent.Position = UDim2.fromOffset(10, 0)
	dockTopAccent.Size = UDim2.new(1, -20, 0, 2)
	dockTopAccent.BackgroundColor3 = Colors.Cyan
	dockTopAccent.BackgroundTransparency = 0.25
	dockTopAccent.BorderSizePixel = 0
	dockTopAccent.ZIndex = 46
	dockTopAccent.Parent = mobileActionDock

	local mobTabStrip = Instance.new("Frame")
	mobTabStrip.Name = "MobileDockTabs"
	mobTabStrip.Position = UDim2.fromOffset(8, 5)
	mobTabStrip.Size = UDim2.new(1, -16, 0, 22)
	mobTabStrip.BackgroundTransparency = 1
	mobTabStrip.ZIndex = 46
	mobTabStrip.Parent = mobileActionDock

	local mobCmdRow = Instance.new("ScrollingFrame")
	mobCmdRow.Name = "MobileCmdRow"
	mobCmdRow.Position = UDim2.fromOffset(8, 28)
	mobCmdRow.Size = UDim2.new(1, -16, 0, 74)
	mobCmdRow.BackgroundTransparency = 1
	mobCmdRow.BorderSizePixel = 0
	mobCmdRow.ScrollBarThickness = 2
	mobCmdRow.ScrollingDirection = Enum.ScrollingDirection.X
	mobCmdRow.AutomaticCanvasSize = Enum.AutomaticSize.X
	mobCmdRow.CanvasSize = UDim2.new(0, 0, 0, 0)
	mobCmdRow.ZIndex = 46
	mobCmdRow.Parent = mobileActionDock
	local mobCmdLayout = Instance.new("UIListLayout", mobCmdRow)
	mobCmdLayout.FillDirection = Enum.FillDirection.Horizontal
	mobCmdLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	mobCmdLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	mobCmdLayout.Padding = UDim.new(0, 8)
	local mobCmdPad = Instance.new("UIPadding", mobCmdRow)
	mobCmdPad.PaddingTop = UDim.new(0, 8)
	mobCmdPad.PaddingBottom = UDim.new(0, 6)
	mobCmdPad.PaddingLeft = UDim.new(0, 4)
	mobCmdPad.PaddingRight = UDim.new(0, 4)

	local mobBuildRow = Instance.new("ScrollingFrame")
	mobBuildRow.Name = "MobileBuildRow"
	mobBuildRow.Position = UDim2.fromOffset(8, 28)
	mobBuildRow.Size = UDim2.new(1, -16, 0, 74)
	mobBuildRow.BackgroundTransparency = 1
	mobBuildRow.BorderSizePixel = 0
	mobBuildRow.ScrollBarThickness = 2
	mobBuildRow.ScrollingDirection = Enum.ScrollingDirection.X
	mobBuildRow.AutomaticCanvasSize = Enum.AutomaticSize.X
	mobBuildRow.CanvasSize = UDim2.new(0, 0, 0, 0)
	mobBuildRow.Visible = false
	mobBuildRow.ZIndex = 46
	mobBuildRow.Parent = mobileActionDock
	local mobBuildLayout = Instance.new("UIListLayout", mobBuildRow)
	mobBuildLayout.FillDirection = Enum.FillDirection.Horizontal
	mobBuildLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	mobBuildLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	mobBuildLayout.Padding = UDim.new(0, 10)
	local mobBuildPad = Instance.new("UIPadding", mobBuildRow)
	mobBuildPad.PaddingTop = UDim.new(0, 8)
	mobBuildPad.PaddingBottom = UDim.new(0, 6)
	mobBuildPad.PaddingLeft = UDim.new(0, 4)
	mobBuildPad.PaddingRight = UDim.new(0, 4)

	local mobTrainRow = Instance.new("ScrollingFrame")
	mobTrainRow.Name = "MobileTrainRow"
	mobTrainRow.Position = UDim2.fromOffset(8, 28)
	mobTrainRow.Size = UDim2.new(1, -16, 0, 74)
	mobTrainRow.BackgroundTransparency = 1
	mobTrainRow.BorderSizePixel = 0
	mobTrainRow.ScrollBarThickness = 2
	mobTrainRow.ScrollingDirection = Enum.ScrollingDirection.X
	mobTrainRow.AutomaticCanvasSize = Enum.AutomaticSize.X
	mobTrainRow.CanvasSize = UDim2.new(0, 0, 0, 0)
	mobTrainRow.Visible = false
	mobTrainRow.ZIndex = 46
	mobTrainRow.Parent = mobileActionDock
	local mobTrainLayout = Instance.new("UIListLayout", mobTrainRow)
	mobTrainLayout.FillDirection = Enum.FillDirection.Horizontal
	mobTrainLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left
	mobTrainLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	mobTrainLayout.Padding = UDim.new(0, 8)
	local mobTrainPad = Instance.new("UIPadding", mobTrainRow)
	mobTrainPad.PaddingTop = UDim.new(0, 8)
	mobTrainPad.PaddingBottom = UDim.new(0, 6)
	mobTrainPad.PaddingLeft = UDim.new(0, 4)
	mobTrainPad.PaddingRight = UDim.new(0, 4)

	local mobTabCmd = button(mobTabStrip, "MobTabCmd", t("cmd.tabCmd"), UDim2.fromScale(0, 0), UDim2.new(0.32, 0, 1, 0), function() Fn.setCommandTab("CMD") end, "crimsonGreen")
	mobTabCmd.TextSize = 11; mobTabCmd.ZIndex = 47
	local mobTabBuild = button(mobTabStrip, "MobTabBuild", t("cmd.tabBuild"), UDim2.fromScale(0.34, 0), UDim2.new(0.32, 0, 1, 0), function() Fn.setCommandTab("BUILD") end, "ghost")
	mobTabBuild.TextSize = 11; mobTabBuild.ZIndex = 47
	local mobTabTrain = button(mobTabStrip, "MobTabTrain", t("cmd.tabTrain"), UDim2.fromScale(0.68, 0), UDim2.new(0.32, 0, 1, 0), function() Fn.setCommandTab("TRAIN") end, "ghost")
	mobTabTrain.TextSize = 11; mobTabTrain.ZIndex = 47
	mobTabStrip.Visible = false

	local mobMedallionCaps = {}
	local mobActionButtons: {TextButton} = {}
	local function addMobCmd(name: string, glyph: string, key: string, ringColor: Color3, subBadge: string, iconKey: string?, onClick, iconTint: Color3?): TextButton
		local btn, cap = UITheme.createMobileMedallion(mobCmdRow, {name = name, diameter = 46, ringColor = ringColor, glyph = glyph, label = t(key), subBadge = subBadge, assetId = iconKey and AssetCatalog.getCommandIcon(iconKey) or nil, iconTint = iconTint, zIndex = 47, onClick = onClick})
		table.insert(mobActionButtons, btn)
		table.insert(mobMedallionCaps, {key = key, label = cap})
		return btn
	end

	addMobCmd("MobMove", "➤", "cmd.move", Colors.Cyan, "M", "Move", function() local nextS = not S.moveMode; Fn.clearCommandModes(); S.moveMode = nextS; UI.moveButton.Text = S.moveMode and t("cmd.moveActive") or t("cmd.move"); UI.panFeedback.Text = t("cmd.moveTip") end)
	addMobCmd("MobAttack", "⚔", "cmd.attack", Color3.fromHex("#F97316"), "A", "Attack", function() local nextS = not S.attackMode; Fn.clearCommandModes(); S.attackMode = nextS; UI.attackButton.Text = S.attackMode and t("cmd.attackActive") or t("cmd.attack"); UI.panFeedback.Text = t("cmd.attackTip") end)
	addMobCmd("MobStop", "■", "cmd.stop", Colors.IceBlue, "S", "Stop", function() fireMatchAction({type = "Stop", entities = S.selectedEntities, unitIds = Fn.collectSelectedUnitIds(nil), position = raycastPoint(workspace.CurrentCamera.ViewportSize * 0.5)}); Fn.clearCommandModes() end)
	addMobCmd("MobDefend", "⛨", "cmd.defend", Colors.Cyan, "H", "Hold", function() fireMatchAction({type = "Defend", entities = S.selectedEntities, unitIds = Fn.collectSelectedUnitIds(nil), position = raycastPoint(workspace.CurrentCamera.ViewportSize * 0.5)}); Fn.clearCommandModes() end)
	addMobCmd("MobPatrol", "⇄", "cmd.patrol", Colors.Cyan, "P", "Patrol", function() local nextS = not S.patrolMode; Fn.clearCommandModes(); S.patrolMode = nextS; UI.panFeedback.Text = t("cmd.patrolTip") end)
	local mobGatherBtn = addMobCmd("MobGather", "◈", "cmd.gather", Colors.EmeraldBright, "G", "Gather", function() local nextS = not S.gatherMode; Fn.clearCommandModes(); S.gatherMode = nextS; UI.panFeedback.Text = t("cmd.gatherTip") end)
	local mobBuildBtn = addMobCmd("MobBuild", "⚒", "cmd.build", Colors.Amber, "B", "Build", function() Fn.clearCommandModes(); Fn.setCommandTab("BUILD") end)

	local mobStimBtn, mobStimCap = UITheme.createMobileMedallion(mobCmdRow, {name = "MobStimpack", diameter = 46, ringColor = Colors.Cyan, glyph = "⚡", label = t("ability.stimpack"), subBadge = "T", assetId = AssetCatalog.getCommandIcon("Attack"), iconTint = Color3.fromRGB(110, 235, 255), zIndex = 47, onClick = function() Fn.triggerStimpack() end})
	mobStimBtn.Visible = false
	table.insert(mobActionButtons, mobStimBtn)
	table.insert(mobMedallionCaps, {key = "ability.stimpack", label = mobStimCap})
	UI.mobStimBtn = mobStimBtn
	UI.mobStimCap = mobStimCap

	local mobSiegeBtn, mobSiegeCap = UITheme.createMobileMedallion(mobCmdRow, {name = "MobSiege", diameter = 46, ringColor = Colors.Amber, glyph = "◎", label = t("ability.siegeMode"), subBadge = "O", assetId = AssetCatalog.getCommandIcon("Hold"), iconTint = Color3.fromRGB(255, 195, 90), zIndex = 47, onClick = function() Fn.triggerToggleSiege() end})
	mobSiegeBtn.Visible = false
	table.insert(mobActionButtons, mobSiegeBtn)
	UI.mobSiegeBtn = mobSiegeBtn
	UI.mobSiegeCap = mobSiegeCap

	local mobBuildCcBtn, mobBuildCcCap = UITheme.createMobileMedallion(mobBuildRow, {name = "MobBuildCC", diameter = 46, ringColor = Colors.Amber, glyph = "CC", label = Localization.buildingName("terra-command-center"), cost = "400", assetId = AssetCatalog.getBuildingIcon("terra-command-center"), zIndex = 47, onClick = function() Fn.selectBuildChoice("terra-command-center", "cmd.buildCcTip") end})
	local mobBuildDepBtn, mobBuildDepCap = UITheme.createMobileMedallion(mobBuildRow, {name = "MobBuildDepot", diameter = 46, ringColor = Colors.Amber, glyph = "DEP", label = Localization.buildingName("terra-supply-depot"), cost = "100", assetId = AssetCatalog.getBuildingIcon("terra-supply-depot"), zIndex = 47, onClick = function() Fn.selectBuildChoice("terra-supply-depot", "cmd.buildDepotTip") end})
	local mobBuildBarBtn, mobBuildBarCap = UITheme.createMobileMedallion(mobBuildRow, {name = "MobBuildBar", diameter = 46, ringColor = Colors.Amber, glyph = "BRK", label = Localization.buildingName("terra-barracks"), cost = "150", assetId = AssetCatalog.getBuildingIcon("terra-barracks"), zIndex = 47, onClick = function() Fn.selectBuildChoice("terra-barracks", "cmd.buildBarTip") end})
	local mobBuildBackBtn, mobBuildBackCap = UITheme.createMobileMedallion(mobBuildRow, {name = "MobBuildBack", diameter = 46, ringColor = Colors.IceBlue, glyph = "✕", label = t("cmd.back"), subBadge = "ESC", assetId = AssetCatalog.getCommandIcon("Cancel"), zIndex = 47, onClick = function() if Fn.cancelBuildPlacement then Fn.cancelBuildPlacement() end; Fn.setCommandTab("CMD") end})
	table.insert(mobActionButtons, mobBuildCcBtn)
	table.insert(mobActionButtons, mobBuildDepBtn)
	table.insert(mobActionButtons, mobBuildBarBtn)
	table.insert(mobActionButtons, mobBuildBackBtn)
	table.insert(mobMedallionCaps, {key = "cmd.back", label = mobBuildBackCap})

	local mobTrainCaps = {}
	local mobTrainBtns: {[string]: TextButton} = {}
	local mobUnitTypeMap: {[string]: string} = {
		["terra-worker"] = "Worker",
		["terra-assault-infantry"] = "Marine",
		["terra-tank"] = "SiegeTank",
		["terra-dropship"] = "Dropship",
		["terra-fighter-aircraft"] = "Valkyrie",
		["terra-battlecruiser"] = "Battlecruiser",
	}
	local trainRingColors = {
		["terra-worker"] = Colors.EmeraldBright,
		["terra-assault-infantry"] = Colors.Cyan,
		["terra-tank"] = Color3.fromHex("#F97316"),
		["terra-dropship"] = Colors.Amber,
		["terra-fighter-aircraft"] = Colors.IceBlue,
		["terra-battlecruiser"] = Color3.fromHex("#A855F7"),
	}
	for _, spec in TRAIN_SPECS do
		local unitId, hk, cost, glyph = spec[1], spec[5], spec[6], spec[7]
		local unitType = mobUnitTypeMap[unitId] or unitId
		local tBtn, cap = UITheme.createMobileMedallion(mobTrainRow, {name = "MobTrain_" .. unitId, diameter = 46, ringColor = trainRingColors[unitId] or Colors.Cyan, glyph = glyph, label = Localization.unitName(unitId), cost = cost, subBadge = hk, assetId = AssetCatalog.getUnitIcon(unitId), zIndex = 47, onClick = function() Fn.trainFromSelectedBuilding(unitId, unitType) end})
		mobTrainBtns[unitId] = tBtn
		table.insert(mobActionButtons, tBtn)
		table.insert(mobTrainCaps, {unitId = unitId, label = cap})
	end
	local mobTrainRallyBtn, mobTrainRallyCap = UITheme.createMobileMedallion(mobTrainRow, {name = "MobRally", diameter = 46, ringColor = Colors.Amber, glyph = "⚑", label = t("cmd.rally"), subBadge = "R", assetId = AssetCatalog.getCommandIcon("Move"), iconTint = Color3.fromRGB(250, 204, 21), zIndex = 47, onClick = function() Fn.toggleRallyMode() end})
	table.insert(mobActionButtons, mobTrainRallyBtn)
	table.insert(mobMedallionCaps, {key = "cmd.rally", label = mobTrainRallyCap})
	local mobTrainCancelBtn, mobTrainCancelCap = UITheme.createMobileMedallion(mobTrainRow, {name = "MobTrainCancel", diameter = 46, ringColor = Colors.Crimson, glyph = "✕", label = t("cmd.cancel"), subBadge = "C", assetId = AssetCatalog.getCommandIcon("Cancel"), zIndex = 47, onClick = function() fireMatchAction({type = "CancelProduction", queueId = S.lastProductionQueueId, entities = S.selectedEntities}) end})
	table.insert(mobActionButtons, mobTrainCancelBtn)
	table.insert(mobMedallionCaps, {key = "cmd.cancel", label = mobTrainCancelCap})

	Fn.syncMobileDockTabs = function(tabName: string)
		mobCmdRow.Visible = tabName == "CMD"
		mobBuildRow.Visible = tabName == "BUILD"
		mobTrainRow.Visible = tabName == "TRAIN"
		UITheme.setButtonActive(mobTabCmd, tabName == "CMD", "crimsonGreen", "ghost")
		UITheme.setButtonActive(mobTabBuild, tabName == "BUILD", "amber", "ghost")
		UITheme.setButtonActive(mobTabTrain, tabName == "TRAIN", "crimsonGreen", "ghost")
	end

	Fn.syncMobileContext = function(mode: string, hasWorker: boolean, hasMarine: boolean, hasTank: boolean, anyTankSieged: boolean, isTraining: boolean)
		mobCmdRow.Visible = (mode == "UNIT")
		mobBuildRow.Visible = (mode == "BUILD")
		mobTrainRow.Visible = (mode == "CC" or mode == "BARRACKS")
		if mode == "UNIT" then
			mobGatherBtn.Visible = hasWorker
			mobBuildBtn.Visible = hasWorker
			mobStimBtn.Visible = hasMarine
			mobSiegeBtn.Visible = hasTank
			mobSiegeCap.Text = anyTankSieged and t("ability.tankMode") or t("ability.siegeMode")
		elseif mode == "CC" then
			for unitId, btn in mobTrainBtns do
				btn.Visible = (unitId == "terra-worker")
			end
			mobTrainRallyBtn.Visible = true
			mobTrainCancelBtn.Visible = isTraining
		elseif mode == "BARRACKS" then
			for unitId, btn in mobTrainBtns do
				btn.Visible = (unitId ~= "terra-worker")
			end
			mobTrainRallyBtn.Visible = true
			mobTrainCancelBtn.Visible = isTraining
		end
	end

	-- Preserved Phone Camera Virtual Pad (LeftVirtualPad)
	local leftPad = UITheme.createCrimsonConsole(matchUi, {name = "LeftVirtualPad", anchorPoint = Vector2.new(0, 1), position = UDim2.new(0, 88, 1, -18), size = UDim2.fromOffset(172, 172), backgroundTransparency = 0.25, strokeColor = Colors.Cyan, useFrameArt = false, zIndex = 43})
	leftPad.Visible = false
	local function padButton(name: string, text: string, position: UDim2)
		local control = button(leftPad, name, text, position, UDim2.fromOffset(52, 52), function() end, "secondary")
		control.ZIndex = 44
		control.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				S.padState[name] = true
				UITheme.setButtonActive(control, true, "crimsonGreen", "secondary")
			end
		end)
		control.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				S.padState[name] = false
				UITheme.setButtonActive(control, false, "crimsonGreen", "secondary")
			end
		end)
	end
	padButton("forward", "^", UDim2.fromOffset(60, 6))
	padButton("left", "<", UDim2.fromOffset(6, 60))
	padButton("back", "V", UDim2.fromOffset(60, 114))
	padButton("right", ">", UDim2.fromOffset(114, 60))

	-- Match End Result Modal (inherits PcHudUiScale cleanly without double-scaling; crisp victory/defeat/surrender summary + clean Return to Lobby reset)
	local matchEndModal = UITheme.createModal(UI.pcHudRoot, {name = "MatchEndOverlay", title = t("match.completeTitle"), size = UDim2.fromOffset(500, 300), scaleSize = UDim2.fromScale(0.86, 0.72), minSize = Vector2.new(280, 220), scrollableBody = true, accentColor = Colors.Amber, zIndex = 55})
	UI.matchEndHeading = UITheme.createLabel(matchEndModal.body, {position = UDim2.fromOffset(0, 8), size = UDim2.new(1, 0, 0, 36), text = t("match.victory"), font = Fonts.Display, textSize = 26, textColor = Colors.EmeraldBright, xAlign = Enum.TextXAlignment.Center})
	UI.matchEndDetails = UITheme.createLabel(matchEndModal.body, {position = UDim2.fromOffset(0, 50), size = UDim2.new(1, 0, 0, 68), text = t("match.endDetails", {elapsed = "00:00", reason = "-"}), font = Fonts.SemiBold, textSize = 13, textColor = Colors.TextMuted, xAlign = Enum.TextXAlignment.Center, wrapped = true})
	local matchEndReturn = button(matchEndModal.footer, "ReturnToLobby", t("match.returnToLobby"), UDim2.new(0.5, 0, 0.5, 0), UDim2.fromOffset(196, 40), function()
		Fn.returnToLobby()
	end, "crimsonGreen")
	matchEndReturn.AnchorPoint = Vector2.new(0.5, 0.5)

	UI.mobileHud = mobileHud
	UI.mobileTopRibbon = mobileTopRibbon
	UI.mobBasePill = mobBasePill
	UI.mobBaseHpFill = mobBaseHpFill
	UI.mobBaseHpLabel = mobBaseHpLabel
	UI.mobResStrip = mobResStrip
	UI.mobResLayout = mobResLayout
	UI.mobResItems = mobResItems
	UI.mobSurrenderBtn = mobSurrenderBtn
	UI.mobMenuBtn = mobMenuBtn
	UI.mobileMinimapDock = mobileMinimapDock
	UI.mobileMinimapViewport = mobileMinimapViewport
	UI.mobileLeftZone = mobileLeftZone
	UI.mobLeftLayout = mobLeftLayout
	UI.mobLeftButtons = {mobBaseBtn, mobArmyBtn, mobClearBtn}
	UI.mobileSelectionPill = mobileSelectionPill
	UI.mobileSelectionLabel = mobileSelectionLabel
	UI.mobileActionDock = mobileActionDock
	UI.mobTabStrip = mobTabStrip
	UI.mobCmdRow = mobCmdRow
	UI.mobBuildRow = mobBuildRow
	UI.mobTrainRow = mobTrainRow
	UI.mobActionButtons = mobActionButtons
	UI.mobTabCmd = mobTabCmd
	UI.mobTabBuild = mobTabBuild
	UI.mobTabTrain = mobTabTrain
	UI.mobBaseBtnCap = mobBaseBtnCap
	UI.mobArmyBtnCap = mobArmyBtnCap
	UI.mobClearBtnCap = mobClearBtnCap
	UI.mobBuildCcCap = mobBuildCcCap
	UI.mobBuildDepCap = mobBuildDepCap
	UI.mobBuildBarCap = mobBuildBarCap
	UI.mobMedallionCaps = mobMedallionCaps
	UI.mobTrainCaps = mobTrainCaps
	UI.leftPad = leftPad
	UI.matchEndModal = matchEndModal
	UI.matchEndReturn = matchEndReturn
end

-- ============================================================================
-- CLIENT 3D FX, CAMERA, INPUT, SELECTION & MATCH UPDATES
-- ============================================================================
do
	local clientFxFolder = workspace:FindFirstChild("StarfallClientFX")
	if not clientFxFolder then
		clientFxFolder = Instance.new("Folder")
		clientFxFolder.Name = "StarfallClientFX"
		clientFxFolder.Parent = workspace
	end

	local selectionRingPool: {Part} = {}
	local function getSelectionRing(index: number): Part
		local ring = selectionRingPool[index]
		if ring and ring.Parent then return ring end
		ring = Instance.new("Part")
		ring.Name = "SelectionRing_" .. tostring(index)
		ring.Shape = Enum.PartType.Cylinder
		ring.Material = Enum.Material.Neon
		ring.Color = Colors.EmeraldBright
		ring.Transparency = 0.28
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CanTouch = false
		ring.CastShadow = false
		ring.Parent = clientFxFolder
		selectionRingPool[index] = ring
		return ring
	end

	-- Pooled ground order beacons (green Move chevron/ring, red Attack target reticle, cyan Gather ring)
	local MAX_ORDER_BEACONS = 6
	local orderBeaconPool: {{ring: Part, core: Part, active: boolean, elapsed: number, duration: number, pos: Vector3, kind: string}} = {}
	local orderBeaconCursor = 0
	local function ensureOrderBeacon(index: number)
		local slot = orderBeaconPool[index]
		if slot and slot.ring.Parent and slot.core.Parent then
			return slot
		end
		local ring = Instance.new("Part")
		ring.Name = "OrderBeacon_" .. tostring(index)
		ring.Shape = Enum.PartType.Cylinder
		ring.Material = Enum.Material.Neon
		ring.Color = Colors.EmeraldBright
		ring.Transparency = 1
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CanTouch = false
		ring.CastShadow = false
		ring.Parent = clientFxFolder

		local core = Instance.new("Part")
		core.Name = "OrderChevron_" .. tostring(index)
		core.Shape = Enum.PartType.Block
		core.Material = Enum.Material.Neon
		core.Color = Colors.EmeraldBright
		core.Transparency = 1
		core.Anchored = true
		core.CanCollide = false
		core.CanQuery = false
		core.CanTouch = false
		core.CastShadow = false
		core.Parent = clientFxFolder

		slot = {ring = ring, core = core, active = false, elapsed = 0, duration = 0.42, pos = Vector3.zero, kind = "move"}
		orderBeaconPool[index] = slot
		return slot
	end

	Fn.spawnOrderBeacon = function(pos: Vector3, kind: string)
		if not matchUi.Visible then return end
		orderBeaconCursor = (orderBeaconCursor % MAX_ORDER_BEACONS) + 1
		local slot = ensureOrderBeacon(orderBeaconCursor)
		local color = if kind == "attack" then Colors.Crimson
			elseif kind == "gather" then Colors.Cyan
			elseif kind == "rally" then Colors.Amber
			else Colors.EmeraldBright
		slot.ring.Color = color
		slot.core.Color = color
		local mapId = S.activeMapMetadata and S.activeMapMetadata.MapId or "LostTemple"
		local beaconY = MapRegistry:getElevation(mapId, pos.X, pos.Z) + 0.3
		slot.pos = Vector3.new(pos.X, beaconY, pos.Z)
		slot.kind = kind
		slot.elapsed = 0
		slot.duration = kind == "attack" and 0.48 or 0.38
		slot.active = true
	end

	-- Pooled Siege Splash / Stimpack shockwave rings & selected-building Rally Point beacon/line
	local MAX_SHOCKWAVES = 8
	local shockwavePool: {{ring: Part, active: boolean, elapsed: number, duration: number, pos: Vector3, startRadius: number, endRadius: number}} = {}
	local shockwaveCursor = 0
	local function ensureShockwave(index: number)
		local slot = shockwavePool[index]
		if slot and slot.ring.Parent then return slot end
		local ring = Instance.new("Part")
		ring.Name = "ShockwaveRing_" .. tostring(index)
		ring.Shape = Enum.PartType.Cylinder
		ring.Material = Enum.Material.Neon
		ring.Color = Colors.Amber
		ring.Transparency = 1
		ring.Anchored = true
		ring.CanCollide = false
		ring.CanQuery = false
		ring.CanTouch = false
		ring.CastShadow = false
		ring.Parent = clientFxFolder
		slot = {ring = ring, active = false, elapsed = 0, duration = 0.36, pos = Vector3.zero, startRadius = 2, endRadius = 16}
		shockwavePool[index] = slot
		return slot
	end

	local function spawnShockwave(pos: Vector3, color: Color3, startRadius: number, endRadius: number, duration: number)
		if not S.combatFxEnabled or not matchUi.Visible then return end
		shockwaveCursor = (shockwaveCursor % MAX_SHOCKWAVES) + 1
		local slot = ensureShockwave(shockwaveCursor)
		slot.ring.Color = color
		local mapId = S.activeMapMetadata and S.activeMapMetadata.MapId or "LostTemple"
		local groundY = MapRegistry:getElevation(mapId, pos.X, pos.Z) + 0.35
		slot.pos = Vector3.new(pos.X, groundY, pos.Z)
		slot.startRadius = startRadius
		slot.endRadius = endRadius
		slot.elapsed = 0
		slot.duration = duration
		slot.active = true
	end

	local rallyVisual = {
		line = nil :: Part?,
		beacon = nil :: Part?,
	}
	local function ensureRallyVisual()
		if rallyVisual.line and rallyVisual.line.Parent and rallyVisual.beacon and rallyVisual.beacon.Parent then
			return
		end
		local line = Instance.new("Part")
		line.Name = "RallyLine"
		line.Material = Enum.Material.Neon
		line.Color = Colors.Amber
		line.Transparency = 1
		line.Anchored = true
		line.CanCollide = false
		line.CanQuery = false
		line.CanTouch = false
		line.CastShadow = false
		line.Parent = clientFxFolder

		local beacon = Instance.new("Part")
		beacon.Name = "RallyBeacon"
		beacon.Shape = Enum.PartType.Cylinder
		beacon.Material = Enum.Material.Neon
		beacon.Color = Colors.Amber
		beacon.Transparency = 1
		beacon.Anchored = true
		beacon.CanCollide = false
		beacon.CanQuery = false
		beacon.CanTouch = false
		beacon.CastShadow = false
		beacon.Parent = clientFxFolder

		rallyVisual.line = line
		rallyVisual.beacon = beacon
	end

	-- 3D Translucent Build Placement Ghost Preview + Live Korean Reason Tag
	-- Vivid green when valid & affordable, amber when terrain valid but low minerals, red when blocked/occupied/out-of-bounds.
	local BUILDING_PREVIEW_SPEC: {[string]: {size: Vector3, cost: number, buildingType: string}} = {
		["terra-command-center"] = {size = Vector3.new(12, 5, 12), cost = 400, buildingType = "CommandCenter"},
		["terra-supply-depot"] = {size = Vector3.new(8, 4, 8), cost = 100, buildingType = "SupplyDepot"},
		["terra-barracks"] = {size = Vector3.new(10, 5, 10), cost = 150, buildingType = "Barracks"},
	}

	local GHOST_COLOR_VALID = Color3.fromRGB(34, 211, 96)
	local GHOST_COLOR_AMBER = Color3.fromRGB(245, 158, 11)
	local GHOST_COLOR_INVALID = Color3.fromRGB(239, 68, 68)
	local AIRCRAFT_UNIT_TYPES: {[string]: boolean} = {
		Dropship = true,
		Valkyrie = true,
		Battlecruiser = true,
	}

	local buildGhost: {
		part: Part?,
		outline: SelectionBox?,
		reasonGui: BillboardGui?,
		reasonStroke: UIStroke?,
		reasonLabel: TextLabel?,
	} = {}

	local function ensureBuildGhost(): Part
		if buildGhost.part and buildGhost.part.Parent then
			return buildGhost.part
		end
		local ghost = Instance.new("Part")
		ghost.Name = "BuildGhost"
		ghost.Shape = Enum.PartType.Block
		ghost.Material = Enum.Material.Neon
		ghost.Color = GHOST_COLOR_VALID
		ghost.Transparency = 1
		ghost.Anchored = true
		ghost.CanCollide = false
		ghost.CanQuery = false
		ghost.CanTouch = false
		ghost.CastShadow = false
		ghost.Size = Vector3.new(10, 5, 10)
		ghost.Parent = clientFxFolder

		local outline = Instance.new("SelectionBox")
		outline.Name = "BuildGhostOutline"
		outline.Adornee = ghost
		outline.Color3 = GHOST_COLOR_VALID
		outline.LineThickness = 0.08
		outline.SurfaceTransparency = 0.72
		outline.SurfaceColor3 = GHOST_COLOR_VALID
		outline.Visible = false
		outline.Parent = ghost

		local reasonGui = Instance.new("BillboardGui")
		reasonGui.Name = "BuildGhostReasonGui"
		reasonGui.Adornee = ghost
		reasonGui.AlwaysOnTop = true
		reasonGui.ResetOnSpawn = false
		reasonGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		reasonGui.Size = UDim2.fromOffset(252, 32)
		reasonGui.StudsOffset = Vector3.new(0, 5.5, 0)
		reasonGui.MaxDistance = 320
		reasonGui.Enabled = false
		reasonGui.Parent = ghost

		local badge = Instance.new("Frame")
		badge.Name = "ReasonBadge"
		badge.Size = UDim2.fromScale(1, 1)
		badge.BackgroundColor3 = Color3.fromRGB(10, 14, 22)
		badge.BackgroundTransparency = 0.14
		badge.BorderSizePixel = 0
		badge.Parent = reasonGui

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 6)
		corner.Parent = badge

		local stroke = Instance.new("UIStroke")
		stroke.Color = GHOST_COLOR_VALID
		stroke.Thickness = 1.6
		stroke.Parent = badge

		local reasonLabel = Instance.new("TextLabel")
		reasonLabel.Name = "ReasonLabel"
		reasonLabel.Size = UDim2.new(1, -12, 1, -4)
		reasonLabel.Position = UDim2.fromOffset(6, 2)
		reasonLabel.BackgroundTransparency = 1
		reasonLabel.Font = Enum.Font.GothamBold
		reasonLabel.TextSize = 13
		reasonLabel.TextColor3 = GHOST_COLOR_VALID
		reasonLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		reasonLabel.TextStrokeTransparency = 0.45
		reasonLabel.TextXAlignment = Enum.TextXAlignment.Center
		reasonLabel.TextYAlignment = Enum.TextYAlignment.Center
		reasonLabel.TextTruncate = Enum.TextTruncate.AtEnd
		reasonLabel.Text = ""
		reasonLabel.Parent = badge

		buildGhost.part = ghost
		buildGhost.outline = outline
		buildGhost.reasonGui = reasonGui
		buildGhost.reasonStroke = stroke
		buildGhost.reasonLabel = reasonLabel
		return ghost
	end

	local function canPlaceClientPreview(mapId: string, pos: Vector3, size: Vector3, cost: number): (boolean, string)
		-- Shared canonical map bounds, terrain, ramp, cliff-flatness & resource node validation (matches Server 1:1)
		local fpOk, fpReason = MapRegistry:validateBuildFootprint(mapId, pos.X, pos.Z, size.X, size.Z)
		if not fpOk then
			return false, tostring(fpReason or "TerrainBlocked")
		end
		local halfX = size.X * 0.5
		local halfZ = size.Z * 0.5
		local ignoreWorker: BasePart? = nil
		for _, sel in S.selectedEntities do
			if sel and sel.Parent and sel:GetAttribute("Owner") == player.UserId and sel:GetAttribute("Kind") == "Worker" then
				ignoreWorker = sel
				break
			end
		end
		local matchFolder = workspace:FindFirstChild("StarfallMatch")
		if matchFolder then
			for _, child in matchFolder:GetChildren() do
				if child:IsA("BasePart") and child ~= ignoreWorker and not NON_ENTITY_NAMES[child.Name] then
					if child:GetAttribute("Owner") ~= nil then
						local unitType = tostring(child:GetAttribute("UnitType") or "")
						if not AIRCRAFT_UNIT_TYPES[unitType] then
							local isBld = child:GetAttribute("Building") == true
							local otherHalfX = if isBld then (child.Size.X * 0.5 + 1.0) else 1.6
							local otherHalfZ = if isBld then (child.Size.Z * 0.5 + 1.0) else 1.6
							if math.abs(child.Position.X - pos.X) < (halfX + otherHalfX)
								and math.abs(child.Position.Z - pos.Z) < (halfZ + otherHalfZ)
							then
								return false, "Occupied"
							end
						end
					end
				end
			end
		end
		if S.playerMinerals < cost then
			return false, "InsufficientMinerals"
		end
		return true, "Valid"
	end

	local function getBuildStatusVisual(reason: string, cost: number): (Color3, string)
		if reason == "Valid" then
			return GHOST_COLOR_VALID, t("build.statusValid")
		elseif reason == "InsufficientMinerals" then
			return GHOST_COLOR_AMBER, t("build.statusInsufficientMinerals", {have = S.playerMinerals, need = cost})
		elseif reason == "TerrainBlocked" then
			return GHOST_COLOR_INVALID, t("build.statusTerrainBlocked")
		elseif reason == "Occupied" then
			return GHOST_COLOR_INVALID, t("build.statusOccupied")
		elseif reason == "OutOfBounds" then
			return GHOST_COLOR_INVALID, t("build.statusOutOfBounds")
		end
		return GHOST_COLOR_INVALID, t("cmd.buildPlacementInvalid")
	end

	local function updateBuildGhost(screenPosOverride: Vector2?)
		if not S.buildPlacementMode or not matchUi.Visible then
			if buildGhost.part then buildGhost.part.Transparency = 1 end
			if buildGhost.outline then buildGhost.outline.Visible = false end
			if buildGhost.reasonGui then buildGhost.reasonGui.Enabled = false end
			return
		end
		local bId = S.buildPlacementBuilding or S.selectedBuilding or "terra-barracks"
		local spec = BUILDING_PREVIEW_SPEC[bId] or BUILDING_PREVIEW_SPEC["terra-barracks"]
		local screenPos = screenPosOverride or UserInputService:GetMouseLocation()
		local groundPos = raycastGround(screenPos)
		local mapId = S.activeMapMetadata and S.activeMapMetadata.MapId or "LostTemple"
		local snappedX = math.floor(groundPos.X + 0.5)
		local snappedZ = math.floor(groundPos.Z + 0.5)
		local elevY = MapRegistry:getElevation(mapId, snappedX, snappedZ)
		local snappedPos = Vector3.new(snappedX, elevY, snappedZ)
		local ok, reason = canPlaceClientPreview(mapId, snappedPos, spec.size, spec.cost)

		S.buildGhostPos = snappedPos
		S.buildGhostValid = ok
		S.buildGhostReason = reason

		local ghost = ensureBuildGhost()
		local previewColor, statusText = getBuildStatusVisual(reason, spec.cost)
		ghost.Size = spec.size
		ghost.CFrame = CFrame.new(snappedPos.X, elevY + spec.size.Y * 0.5, snappedPos.Z)
		ghost.Color = previewColor
		ghost.Transparency = 0.52
		if buildGhost.outline then
			buildGhost.outline.Color3 = previewColor
			buildGhost.outline.SurfaceColor3 = previewColor
			buildGhost.outline.Visible = true
		end
		if buildGhost.reasonGui then
			buildGhost.reasonGui.StudsOffset = Vector3.new(0, spec.size.Y * 0.5 + 3.2, 0)
			buildGhost.reasonGui.Enabled = true
		end
		if buildGhost.reasonStroke then
			buildGhost.reasonStroke.Color = previewColor
		end
		if buildGhost.reasonLabel then
			buildGhost.reasonLabel.TextColor3 = previewColor
			buildGhost.reasonLabel.Text = statusText
		end
	end

	Fn.cancelBuildPlacement = function()
		S.buildPlacementMode = false
		S.buildPlacementBuilding = nil
		S.buildGhostValid = false
		S.buildGhostReason = nil
		S.buildGhostPos = nil
		if buildGhost.part then buildGhost.part.Transparency = 1 end
		if buildGhost.outline then buildGhost.outline.Visible = false end
		if buildGhost.reasonGui then buildGhost.reasonGui.Enabled = false end
	end

	Fn.startBuildPlacement = function(buildingId: string)
		Fn.clearCommandModes()
		S.selectedBuilding = buildingId
		S.buildPlacementBuilding = buildingId
		S.buildPlacementMode = true
		if UI.panFeedback then
			UI.panFeedback.TextColor3 = Colors.Amber
			UI.panFeedback.Text = t("cmd.buildPlacementHint", {building = Localization.buildingName(buildingId)})
		end
		updateBuildGhost(nil)
	end

	-- Strictly pooled combat tracer bolts & hit/explosion flashes (zero per-shot Instance.new, 60 FPS locked)
	local MAX_TRACERS = 16
	local MAX_FLASHES = 16
	local tracerPool: {{part: Part, active: boolean, elapsed: number, duration: number}} = {}
	local flashPool: {{part: Part, active: boolean, elapsed: number, duration: number, startSize: number, endSize: number}} = {}
	local tracerCursor = 0
	local flashCursor = 0

	local function getPooledTracer(index: number)
		local entry = tracerPool[index]
		if entry and entry.part.Parent then return entry end
		local p = Instance.new("Part")
		p.Name = "CombatTracer_" .. tostring(index)
		p.Material = Enum.Material.Neon
		p.Color = Colors.Amber
		p.Transparency = 1
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = clientFxFolder
		entry = {part = p, active = false, elapsed = 0, duration = 0.11}
		tracerPool[index] = entry
		return entry
	end

	local function getPooledFlash(index: number)
		local entry = flashPool[index]
		if entry and entry.part.Parent then return entry end
		local p = Instance.new("Part")
		p.Name = "CombatFlash_" .. tostring(index)
		p.Shape = Enum.PartType.Ball
		p.Material = Enum.Material.Neon
		p.Color = Colors.Amber
		p.Transparency = 1
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.CastShadow = false
		p.Parent = clientFxFolder
		entry = {part = p, active = false, elapsed = 0, duration = 0.16, startSize = 1.6, endSize = 2.6}
		flashPool[index] = entry
		return entry
	end

	local function spawnCombatFlash(pos: Vector3, isDeath: boolean, attackerPos: Vector3?, weaponType: string?)
		if not S.combatFxEnabled then return end
		flashCursor = (flashCursor % MAX_FLASHES) + 1
		local flash = getPooledFlash(flashCursor)
		flash.part.Color = isDeath and Colors.Amber or (weaponType == "Energy" and Colors.Cyan or Color3.fromHex("#FDE047"))
		flash.part.Position = pos
		flash.startSize = isDeath and 2.6 or 1.1
		flash.endSize = isDeath and 5.4 or 2.2
		flash.part.Size = Vector3.new(flash.startSize, flash.startSize, flash.startSize)
		flash.part.Transparency = 0.12
		flash.elapsed = 0
		flash.duration = isDeath and 0.28 or 0.14
		flash.active = true

		if typeof(attackerPos) == "Vector3" then
			local deltaVec = pos - attackerPos
			local dist = deltaVec.Magnitude
			if dist > 0.5 then
				tracerCursor = (tracerCursor % MAX_TRACERS) + 1
				local tracer = getPooledTracer(tracerCursor)
				local boltColor = if weaponType == "Energy" or weaponType == "AntiAir" then Colors.Cyan else Color3.fromHex("#FDE047")
				local thickness = if weaponType == "Heavy" then 0.42 else 0.22
				tracer.part.Color = boltColor
				tracer.part.Size = Vector3.new(thickness, thickness, math.min(dist, 42))
				tracer.part.CFrame = CFrame.lookAt(attackerPos:Lerp(pos, 0.5), pos)
				tracer.part.Transparency = 0.1
				tracer.elapsed = 0
				tracer.duration = 0.11
				tracer.active = true

				-- Crisp muzzle spark at attacker
				flashCursor = (flashCursor % MAX_FLASHES) + 1
				local muzzle = getPooledFlash(flashCursor)
				muzzle.part.Color = boltColor
				muzzle.part.Position = attackerPos + deltaVec.Unit * 1.4
				muzzle.startSize = 0.9
				muzzle.endSize = 1.5
				muzzle.part.Size = Vector3.new(0.9, 0.9, 0.9)
				muzzle.part.Transparency = 0.2
				muzzle.elapsed = 0
				muzzle.duration = 0.09
				muzzle.active = true
			end
		end
	end

	local function stepPooledVfx(delta: number)
		for _, slot in orderBeaconPool do
			if slot.active then
				slot.elapsed += delta
				local alpha = math.clamp(slot.elapsed / slot.duration, 0, 1)
				if alpha >= 1 then
					slot.active = false
					slot.ring.Transparency = 1
					slot.core.Transparency = 1
				else
					local radius = if slot.kind == "attack" then (5.2 - alpha * 2.8) else (1.4 + alpha * 4.4)
					slot.ring.Size = Vector3.new(0.14, radius, radius)
					slot.ring.CFrame = CFrame.new(slot.pos) * CFrame.Angles(0, 0, math.rad(90))
					slot.ring.Transparency = 0.22 + alpha * 0.78
					local coreScale = math.max(0.35, 1.4 * (1 - alpha))
					slot.core.Size = Vector3.new(coreScale, 0.18, coreScale)
					slot.core.CFrame = CFrame.new(slot.pos.X, slot.pos.Y + 0.12 + (1 - alpha) * 1.1, slot.pos.Z) * CFrame.Angles(0, math.rad(45 + alpha * 90), 0)
					slot.core.Transparency = 0.15 + alpha * 0.85
				end
			end
		end
		for _, tracer in tracerPool do
			if tracer.active then
				tracer.elapsed += delta
				local alpha = math.clamp(tracer.elapsed / tracer.duration, 0, 1)
				if alpha >= 1 then
					tracer.active = false
					tracer.part.Transparency = 1
				else
					tracer.part.Transparency = 0.1 + alpha * 0.9
				end
			end
		end
		for _, flash in flashPool do
			if flash.active then
				flash.elapsed += delta
				local alpha = math.clamp(flash.elapsed / flash.duration, 0, 1)
				if alpha >= 1 then
					flash.active = false
					flash.part.Transparency = 1
				else
					local sz = flash.startSize + (flash.endSize - flash.startSize) * alpha
					flash.part.Size = Vector3.new(sz, sz, sz)
					flash.part.Transparency = 0.15 + alpha * 0.85
				end
			end
		end
		for _, sw in shockwavePool do
			if sw.active then
				sw.elapsed += delta
				local alpha = math.clamp(sw.elapsed / sw.duration, 0, 1)
				if alpha >= 1 then
					sw.active = false
					sw.ring.Transparency = 1
				else
					local diam = sw.startRadius + (sw.endRadius - sw.startRadius) * alpha
					sw.ring.Size = Vector3.new(0.2, diam, diam)
					sw.ring.CFrame = CFrame.new(sw.pos) * CFrame.Angles(0, 0, math.rad(90))
					sw.ring.Transparency = 0.18 + alpha * 0.82
				end
			end
		end
	end

	Fn.clearMatchVfx = function()
		for _, ring in selectionRingPool do
			if ring and ring.Parent then ring.Transparency = 1 end
		end
		for _, slot in orderBeaconPool do
			slot.active = false
			if slot.ring and slot.ring.Parent then slot.ring.Transparency = 1 end
			if slot.core and slot.core.Parent then slot.core.Transparency = 1 end
		end
		for _, tracer in tracerPool do
			tracer.active = false
			if tracer.part and tracer.part.Parent then tracer.part.Transparency = 1 end
		end
		for _, flash in flashPool do
			flash.active = false
			if flash.part and flash.part.Parent then flash.part.Transparency = 1 end
		end
		for _, sw in shockwavePool do
			sw.active = false
			if sw.ring and sw.ring.Parent then sw.ring.Transparency = 1 end
		end
		if rallyVisual.line and rallyVisual.line.Parent then rallyVisual.line.Transparency = 1 end
		if rallyVisual.beacon and rallyVisual.beacon.Parent then rallyVisual.beacon.Transparency = 1 end
		if Fn.cancelBuildPlacement then Fn.cancelBuildPlacement() end
	end

	local function updateSelectionRings()
		local visibleCount = 0
		local shownRally = false
		if matchUi.Visible then
			local activeMapId = S.activeMapMetadata and S.activeMapMetadata.MapId or "LostTemple"
			-- Friendly selected units/buildings: classic bright StarCraft green rings scaled cleanly to entity footprint
			for _, entity in S.selectedEntities do
				if entity and entity.Parent then
					visibleCount += 1
					local ring = getSelectionRing(visibleCount)
					local footprint = math.max(entity.Size.X, entity.Size.Z)
					local radius = if entity:GetAttribute("Building") == true
						then math.max(9.5, footprint * 1.18)
						else math.max(4.6, footprint * 1.35)
					local groundY = MapRegistry:getElevation(activeMapId, entity.Position.X, entity.Position.Z)
					ring.Color = if entity:GetAttribute("StimActive") == true then Colors.Cyan
						elseif entity:GetAttribute("SiegeMode") == true then Colors.Amber
						else Colors.EmeraldBright
					ring.Size = Vector3.new(0.18, radius, radius)
					ring.CFrame = CFrame.new(entity.Position.X, groundY + 0.25, entity.Position.Z) * CFrame.Angles(0, 0, math.rad(90))
					ring.Transparency = 0.28
				end
			end
			-- Subtle Rally Point beacon & connector line when a friendly Command Center / Barracks is selected
			if #S.selectedEntities == 1 then
				local bld = S.selectedEntities[1]
				if bld and bld.Parent and bld:GetAttribute("Building") == true and bld:GetAttribute("Owner") == player.UserId then
					local rx = bld:GetAttribute("RallyX")
					local rz = bld:GetAttribute("RallyZ")
					if type(rx) == "number" and type(rz) == "number" then
						ensureRallyVisual()
						local bldGroundY = MapRegistry:getElevation(activeMapId, bld.Position.X, bld.Position.Z) + 0.6
						local rGroundY = MapRegistry:getElevation(activeMapId, rx, rz) + 0.45
						local pA = Vector3.new(bld.Position.X, bldGroundY, bld.Position.Z)
						local pB = Vector3.new(rx, rGroundY, rz)
						local deltaVec = pB - pA
						local dist = deltaVec.Magnitude
						local hasRes = tostring(bld:GetAttribute("RallyResourceId") or "") ~= ""
						local rallyCol = if hasRes then Colors.Cyan else Colors.Amber
						if rallyVisual.beacon then
							rallyVisual.beacon.Color = rallyCol
							rallyVisual.beacon.Size = Vector3.new(0.22, 3.6, 3.6)
							rallyVisual.beacon.CFrame = CFrame.new(pB) * CFrame.Angles(0, 0, math.rad(90))
							rallyVisual.beacon.Transparency = 0.24
						end
						if rallyVisual.line and dist > 1 then
							rallyVisual.line.Color = rallyCol
							rallyVisual.line.Size = Vector3.new(0.24, 0.14, dist)
							rallyVisual.line.CFrame = CFrame.lookAt(pA:Lerp(pB, 0.5), pB)
							rallyVisual.line.Transparency = 0.42
						elseif rallyVisual.line then
							rallyVisual.line.Transparency = 1
						end
						shownRally = true
					end
				end
			end
			-- Enemy (red) or Neutral mineral/gas (yellow) target highlight circle
			if S.targetHighlightEntity and S.targetHighlightEntity.Parent and os.clock() < S.targetHighlightUntil then
				visibleCount += 1
				local ring = getSelectionRing(visibleCount)
				local radius = S.targetHighlightEntity:GetAttribute("Building") == true and 13.8 or 5.2
				local targetGroundY = MapRegistry:getElevation(activeMapId, S.targetHighlightEntity.Position.X, S.targetHighlightEntity.Position.Z)
				ring.Color = S.targetHighlightColor or Colors.Crimson
				ring.Size = Vector3.new(0.20, radius, radius)
				ring.CFrame = CFrame.new(S.targetHighlightEntity.Position.X, targetGroundY + 0.28, S.targetHighlightEntity.Position.Z) * CFrame.Angles(0, 0, math.rad(90))
				ring.Transparency = 0.22
			end
		end
		if not shownRally then
			if rallyVisual.line and rallyVisual.line.Parent then rallyVisual.line.Transparency = 1 end
			if rallyVisual.beacon and rallyVisual.beacon.Parent then rallyVisual.beacon.Transparency = 1 end
		end
		for i = visibleCount + 1, #selectionRingPool do
			local ring = selectionRingPool[i]
			if ring and ring.Parent then ring.Transparency = 1 end
		end
	end

	Fn.setDeviceLayout = function()
		local viewport = workspace.CurrentCamera.ViewportSize
		local isTouchDevice = UserInputService.TouchEnabled and (not UserInputService.MouseEnabled or viewport.X < 1000 or viewport.Y < 560)
		S.deviceMode = CommandSystem.detectDevice(viewport.X, viewport.Y, isTouchDevice)
		local insetTopLeft = GuiService:GetGuiInset()
		local isMobileHud = (S.deviceMode == "phone" or S.deviceMode == "tablet")

		if isMobileHud then
			UI.bottomConsole.Visible = false
			UI.matchInfoPill.Visible = false
			UI.matchTimerLabel.Visible = false
			UI.resourcesPanel.Visible = false
			UI.leftPad.Visible = false
			UI.mobileHud.Visible = true
			if UI.panBanner.Parent ~= UI.mobileHud then
				UI.panBanner.Parent = UI.mobileHud
			end

			-- True-pixel touch-safe bidirectional mobile/tablet scaling (NO UIScale on 3D raycast / MobileTacticalHud layer!)
			local mFactor = math.clamp(math.min(viewport.X / 844, viewport.Y / 390), 0.65, 1.65)
			local topLeftSafe = math.max(92, math.floor(insetTopLeft.X) + 92)
			local ribbonH = math.clamp(math.floor(32 * mFactor), 24, 54)
			local ribbonW = math.max(220, viewport.X - topLeftSafe - 6)
			local mobFontSm = math.clamp(math.floor(12 * mFactor), 10, 20)
			local iconDim = math.clamp(math.floor(20 * mFactor), 16, 32)
			local btnH = math.max(20, ribbonH - 6)

			-- 1. MobileTopRibbon (compact height on phones, scales smoothly up on tablets, zero right-edge overflow)
			UI.mobileTopRibbon.Position = UDim2.fromOffset(topLeftSafe, 6)
			UI.mobileTopRibbon.Size = UDim2.fromOffset(ribbonW, ribbonH)

			local menuW = math.clamp(math.floor(46 * mFactor), 38, 78)
			local surrW = math.clamp(math.floor(28 * mFactor), 22, 48)
			local showSurr = ribbonW >= 340
			local timerW = math.clamp(math.floor(48 * mFactor), 38, 80)
			if UI.mobMenuBtn then
				UI.mobMenuBtn.Position = UDim2.new(1, -4, 0.5, 0)
				UI.mobMenuBtn.Size = UDim2.fromOffset(menuW, btnH)
				UI.mobMenuBtn.TextSize = math.clamp(math.floor(11 * mFactor), 10, 18)
			end
			local rightUsed = menuW + 8
			if UI.mobSurrenderBtn then
				UI.mobSurrenderBtn.Visible = showSurr
				if showSurr then
					UI.mobSurrenderBtn.Position = UDim2.new(1, -rightUsed, 0.5, 0)
					UI.mobSurrenderBtn.Size = UDim2.fromOffset(surrW, btnH)
					UI.mobSurrenderBtn.TextSize = mobFontSm
					rightUsed += surrW + 6
				end
			end
			if UI.mobTimerLabel then
				UI.mobTimerLabel.Position = UDim2.new(1, -rightUsed, 0.5, 0)
				UI.mobTimerLabel.Size = UDim2.fromOffset(timerW, btnH)
				UI.mobTimerLabel.TextSize = mobFontSm
				rightUsed += timerW + 8
			end

			local showBasePill = ribbonW >= 410
			local leftUsed = 6
			if UI.mobBasePill then
				UI.mobBasePill.Visible = showBasePill
				if showBasePill then
					local baseW = math.clamp(math.floor(108 * mFactor), 80, 180)
					UI.mobBasePill.Position = UDim2.new(0, 6, 0.5, 0)
					UI.mobBasePill.Size = UDim2.fromOffset(baseW, btnH)
					if UI.mobBaseHpLabel then
						UI.mobBaseHpLabel.TextSize = math.clamp(math.floor(11 * mFactor), 10, 18)
					end
					leftUsed = baseW + 12
				end
			end

			local resAvailW = math.max(120, ribbonW - leftUsed - rightUsed)
			if UI.mobResStrip then
				UI.mobResStrip.Position = UDim2.new(0, leftUsed, 0.5, 0)
				UI.mobResStrip.Size = UDim2.fromOffset(resAvailW, btnH)
			end
			local resPad = math.clamp(math.floor(6 * mFactor), 3, 12)
			if UI.mobResLayout then
				UI.mobResLayout.Padding = UDim.new(0, resPad)
			end
			local itemW = math.min(math.clamp(math.floor(68 * mFactor), 48, 114), math.max(40, math.floor((resAvailW - resPad * 2) / 3)))
			if UI.mobResItems then
				for _, entry in UI.mobResItems do
					entry.frame.Size = UDim2.fromOffset(itemW, btnH)
					entry.icon.Size = UDim2.fromOffset(iconDim, iconDim)
					entry.label.Position = UDim2.fromOffset(iconDim + 3, 0)
					entry.label.Size = UDim2.new(1, -(iconDim + 3), 1, 0)
					entry.label.TextSize = mobFontSm
				end
			end

			-- 2. MobileLeftThumbZone (bottom-left circular squad/base buttons sized 34..74px)
			local thumbBtnDim = math.clamp(math.floor(44 * mFactor), 34, 74)
			local thumbPad = math.clamp(math.floor(8 * mFactor), 6, 14)
			if UI.mobLeftButtons then
				for _, btn in UI.mobLeftButtons do
					btn.Size = UDim2.fromOffset(thumbBtnDim, thumbBtnDim)
				end
			end
			if UI.mobLeftLayout then
				UI.mobLeftLayout.Padding = UDim.new(0, thumbPad)
			end
			local leftThumbWidth = thumbBtnDim + 16
			if UI.mobileLeftZone then
				UI.mobileLeftZone.Position = UDim2.new(0, 8, 1, -8)
				UI.mobileLeftZone.Size = UDim2.fromOffset(thumbBtnDim + 8, thumbBtnDim * 3 + thumbPad * 2 + 8)
			end

			-- 3. MobileActionDock (bottom-right circular medallions 36..78px, clamped to never collide with MobileLeftThumbZone)
			local actionBtnDim = math.clamp(math.floor(46 * mFactor), 36, 78)
			local tabH = math.clamp(math.floor(20 * mFactor), 16, 34)
			local rowH = actionBtnDim + math.clamp(math.floor(18 * mFactor), 14, 28)
			local dockH = tabH + rowH + 10
			local maxDockW = math.max(160, viewport.X - leftThumbWidth - 24)
			local dockW = math.min(math.floor(388 * mFactor), maxDockW)
			UI.mobileActionDock.Position = UDim2.new(1, -8, 1, -8)
			UI.mobileActionDock.Size = UDim2.fromOffset(dockW, dockH)
			if UI.mobTabStrip then
				UI.mobTabStrip.Position = UDim2.fromOffset(6, 4)
				UI.mobTabStrip.Size = UDim2.new(1, -12, 0, tabH)
			end
			local tabFontSize = math.clamp(math.floor(11 * mFactor), 9, 18)
			UI.mobTabCmd.TextSize = tabFontSize
			UI.mobTabBuild.TextSize = tabFontSize
			UI.mobTabTrain.TextSize = tabFontSize
			for _, row in {UI.mobCmdRow, UI.mobBuildRow, UI.mobTrainRow} do
				if row then
					row.Position = UDim2.fromOffset(6, tabH + 6)
					row.Size = UDim2.new(1, -12, 0, rowH)
				end
			end
			if UI.mobActionButtons then
				for _, btn in UI.mobActionButtons do
					btn.Size = UDim2.fromOffset(actionBtnDim, actionBtnDim)
				end
			end
			local selPillH = math.clamp(math.floor(24 * mFactor), 18, 38)
			UI.mobileSelectionPill.Position = UDim2.new(1, -8, 1, -(dockH + 14))
			UI.mobileSelectionPill.Size = UDim2.fromOffset(math.min(math.floor(200 * mFactor), dockW), selPillH)

			-- 4. MobileMinimapDock (top-right below MobileTopRibbon, 74..168px square, guaranteed clear of MobileActionDock)
			local miniTop = 6 + ribbonH + 6
			local maxMiniVert = math.max(74, viewport.Y - miniTop - dockH - selPillH - 28)
			local miniDim = math.min(math.clamp(math.floor(96 * mFactor), 74, 168), maxMiniVert)
			UI.mobileMinimapDock.Position = UDim2.new(1, -8, 0, miniTop)
			UI.mobileMinimapDock.Size = UDim2.fromOffset(miniDim, miniDim)

			UI.minimapCanvas.Parent = UI.mobileMinimapViewport
			UI.minimapCanvas.AnchorPoint = Vector2.zero
			UI.minimapCanvas.Position = UDim2.fromOffset(0, 0)
			UI.minimapCanvas.Size = UDim2.fromScale(1, 1)

			-- 5. PanBanner cleanly below MobileTopRibbon with clamped width
			local panY = math.max(6 + ribbonH + 4, math.floor(42 * mFactor))
			local panH = math.clamp(math.floor(24 * mFactor), 18, 38)
			local panW = math.clamp(viewport.X - miniDim * 2 - 24, 148, math.floor(280 * mFactor))
			UI.panBanner.Position = UDim2.new(0.5, 0, 0, panY)
			UI.panBanner.Size = UDim2.fromOffset(panW, panH)
			if UI.panBannerConstraint then
				UI.panBannerConstraint.MinSize = Vector2.new(140, 18)
				UI.panBannerConstraint.MaxSize = Vector2.new(math.max(160, panW), panH)
			end
			UI.panFeedback.TextSize = math.clamp(math.floor(11 * mFactor), 10, 18)
			UI.panFeedback.Text = S.deviceMode == "phone" and t("hud.phoneHint") or t("hud.tabletHint")
		else
			UI.mobileHud.Visible = false
			UI.leftPad.Visible = false
			UI.bottomConsole.Visible = true
			UI.matchInfoPill.Visible = false
			UI.matchTimerLabel.Visible = true
			UI.resourcesPanel.Visible = true
			if UI.pcHudRoot and UI.panBanner.Parent ~= UI.pcHudRoot then
				UI.panBanner.Parent = UI.pcHudRoot
			end

			local pcUiScale = math.clamp(math.min(viewport.X / 1280, viewport.Y / 720), 0.42, 2.2)
			local pcVirtualW = viewport.X / pcUiScale

			-- Classic StarCraft Top HUD (virtual 1280x720 coordinates inside PcHudRoot scaled by PcHudUiScale): floating top-center timer (Y=8px), floating top-right 3 resources (Y=8px), PanBanner cleanly below (Y=44px)
			UI.matchTimerLabel.Position = UDim2.new(0.5, 0, 0, 8)
			UI.panBanner.Position = UDim2.new(0.5, 0, 0, 44)
			UI.panBanner.Size = UDim2.fromOffset(math.clamp(math.floor(pcVirtualW) - 640, 180, 340), 26)
			if UI.panBannerConstraint then
				UI.panBannerConstraint.MinSize = Vector2.new(160, 22)
				UI.panBannerConstraint.MaxSize = Vector2.new(360, 26)
			end
			UI.panFeedback.TextSize = 12
			UI.resourcesPanel.Position = UDim2.new(1, -10, 0, 8)
			UI.resourcesPanel.Size = UDim2.fromOffset(304, 28)

			-- Modular Pixel-Perfect 4-Bay Bottom Console (Bay 1: 192px | Bay 2: Flex | Bay 3: 116px | Bay 4: 224px)
			UI.bottomConsole.Position = UDim2.new(0.5, 0, 1, 0)
			UI.bottomConsole.Size = UDim2.new(1, 0, 0, 192)
			UI.minimap.Visible = true
			UI.minimap.AnchorPoint = Vector2.new(0, 1)
			UI.minimap.Position = UDim2.new(0, 0, 1, 0)
			UI.minimap.Size = UDim2.fromOffset(192, 192)
			UI.minimapCanvas.Parent = UI.minimapWell
			UI.minimapCanvas.AnchorPoint = Vector2.new(0.5, 0.5)
			UI.minimapCanvas.Position = UDim2.fromScale(0.5, 0.5)
			UI.minimapCanvas.Size = UDim2.fromScale(1, 1)

			UI.selectionBay.Visible = true
			UI.selectionBay.AnchorPoint = Vector2.new(0, 1)
			UI.selectionBay.Position = UDim2.new(0, 192, 1, 0)
			UI.selectionBay.Size = UDim2.new(1, -532, 0, 158)

			UI.portraitBay.Visible = true
			UI.portraitBay.AnchorPoint = Vector2.new(1, 1)
			UI.portraitBay.Position = UDim2.new(1, -224, 1, 0)
			UI.portraitBay.Size = UDim2.fromOffset(116, 158)

			UI.commandCardDock.Visible = true
			UI.commandCardDock.AnchorPoint = Vector2.new(1, 1)
			UI.commandCardDock.Position = UDim2.new(1, 0, 1, 0)
			UI.commandCardDock.Size = UDim2.fromOffset(224, 192)
			UI.panFeedback.Text = t("hud.pcHint")
		end
		Fn.refreshSelectionPanel()
	end

	local function applyCamera(force: boolean?)
		if not force
			and S.lastCameraX == S.cameraPosition.X
			and S.lastCameraY == S.cameraPosition.Y
			and S.lastCameraZoom == S.cameraZoom
			and matchCamera.CameraType == Enum.CameraType.Scriptable
		then
			return
		end
		S.lastCameraX = S.cameraPosition.X
		S.lastCameraY = S.cameraPosition.Y
		S.lastCameraZoom = S.cameraZoom
		local zoomDistance = 78 / S.cameraZoom
		local cameraHeight = 78 / S.cameraZoom
		matchCamera.CameraType = Enum.CameraType.Scriptable
		matchCamera.CFrame = CFrame.lookAt(
			Vector3.new(S.cameraPosition.X, cameraHeight, S.cameraPosition.Y + zoomDistance),
			Vector3.new(S.cameraPosition.X, 0, S.cameraPosition.Y)
		)
		matchCamera.FieldOfView = 60
	end

	local function activeTouchCount()
		local count = 0
		for _ in S.touchPoints do count += 1 end
		return count
	end

	local function toViewportPos(rawPos: Vector3 | Vector2): Vector2
		local inset = GuiService:GetGuiInset()
		return Vector2.new(rawPos.X + inset.X, rawPos.Y + inset.Y)
	end

	local function hitEntity(screenPosition: Vector2): BasePart?
		local matchFolder = workspace:FindFirstChild("StarfallMatch")
		if matchFolder then
			local ray = matchCamera:ViewportPointToRay(screenPosition.X, screenPosition.Y)
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = {matchFolder, workspace.Terrain}
			local hit = workspace:Raycast(ray.Origin, ray.Direction * 1500, params)
			if hit and hit.Instance then
				local resolved = resolveEntityFromHit(hit.Instance)
				if resolved then
					return resolved
				end
			end
		end
		-- Footprint-aware XZ proximity fallback (never selects Ground/plateaus/ramps)
		local position = raycastGround(screenPosition)
		local nearest: BasePart? = nil
		local nearestScore = math.huge
		if matchFolder then
			for _, candidate in matchFolder:GetChildren() do
				if candidate:IsA("BasePart") and not NON_ENTITY_NAMES[candidate.Name] then
					if candidate:GetAttribute("EntityKind") ~= nil or candidate:GetAttribute("Owner") ~= nil or candidate:GetAttribute("Resource") ~= nil then
						local isBld = candidate:GetAttribute("Building") == true
						local maxRadius = isBld and math.max(8, math.max(candidate.Size.X, candidate.Size.Z) * 0.65) or 5.5
						local dx = candidate.Position.X - position.X
						local dz = candidate.Position.Z - position.Z
						local distXZ = math.sqrt(dx * dx + dz * dz)
						if distXZ < maxRadius and distXZ < nearestScore then
							nearestScore = distXZ
							nearest = candidate
						end
					end
				end
			end
		end
		return nearest
	end

	local function selectEntity(entity: BasePart?)
		if Fn.cancelBuildPlacement then Fn.cancelBuildPlacement() end
		if not entity or entity:GetAttribute("Owner") ~= player.UserId then
			if S.attackMode then
				local targetPos = entity and entity.Position or raycastGround(workspace.CurrentCamera.ViewportSize * 0.5)
				fireMatchAction({type = "Attack", target = targetPos, targetInstance = entity, entities = S.selectedEntities, unitIds = Fn.collectSelectedUnitIds(nil)})
				Fn.spawnOrderBeacon(targetPos, "attack")
				if entity and entity:GetAttribute("Owner") ~= nil then
					S.targetHighlightEntity = entity
					S.targetHighlightColor = Colors.Crimson
					S.targetHighlightUntil = os.clock() + 1.2
				end
				Fn.clearCommandModes()
			else
				table.clear(S.selectedEntities)
				S.activeCardTab = "EMPTY"
				if entity then
					if entity:GetAttribute("Resource") ~= nil or entity:GetAttribute("ResourceKind") ~= nil then
						S.targetHighlightEntity = entity
						S.targetHighlightColor = Colors.Amber
						S.targetHighlightUntil = os.clock() + 1.5
					elseif entity:GetAttribute("Owner") ~= nil then
						S.targetHighlightEntity = entity
						S.targetHighlightColor = Colors.Crimson
						S.targetHighlightUntil = os.clock() + 1.5
					end
				end
				Fn.refreshSelectionPanel()
			end
			return
		end

		local nowClock = os.clock()
		local isDoubleClick = (S.lastClickEntity == entity) and ((nowClock - (S.lastClickTime or 0)) <= 0.35)
		S.lastClickEntity = entity
		S.lastClickTime = nowClock

		table.clear(S.selectedEntities)
		local isBuilding = entity:GetAttribute("Building") == true
		if isBuilding then
			-- StarCraft rule: selecting a friendly building deselects units and shows building-only card
			table.insert(S.selectedEntities, entity)
			local kind = tostring(entity:GetAttribute("Kind") or "")
			if kind == "Command Center" then
				S.activeCardTab = "CC"
			elseif kind == "Barracks" then
				S.activeCardTab = "TRAIN"
			else
				S.activeCardTab = "EMPTY"
			end
		else
			-- Selecting friendly unit(s): double-click selects up to 12 of same type on screen
			table.insert(S.selectedEntities, entity)
			if isDoubleClick then
				local matchFolder = workspace:FindFirstChild("StarfallMatch")
				local targetUid = entity:GetAttribute("UnitId") or entity:GetAttribute("Kind")
				local viewport = workspace.CurrentCamera.ViewportSize
				if matchFolder and targetUid then
					for _, cand in matchFolder:GetChildren() do
						if cand:IsA("BasePart") and cand ~= entity and cand:GetAttribute("Owner") == player.UserId and cand:GetAttribute("Building") ~= true then
							if (cand:GetAttribute("UnitId") or cand:GetAttribute("Kind")) == targetUid then
								local vp, inFront = matchCamera:WorldToViewportPoint(cand.Position)
								if inFront and vp.X >= 0 and vp.X <= viewport.X and vp.Y >= 0 and vp.Y <= viewport.Y then
									table.insert(S.selectedEntities, cand)
									if #S.selectedEntities >= 12 then break end
								end
							end
						end
					end
				end
			end
			S.activeCardTab = "CMD"
		end
		Fn.clearCommandModes()
		Fn.refreshSelectionPanel()
	end

	local function findResourceNearPos(position: Vector3): BasePart?
		local matchFolder = workspace:FindFirstChild("StarfallMatch")
		if not matchFolder then return nil end
		local nearest: BasePart? = nil
		local nearestDist = 14
		for _, candidate in matchFolder:GetChildren() do
			if candidate:IsA("BasePart") then
				local resType = candidate:GetAttribute("Resource") or candidate:GetAttribute("ResourceKind")
				if resType == "Minerals" or resType == "Gas" then
					local dx = candidate.Position.X - position.X
					local dz = candidate.Position.Z - position.Z
					local d = math.sqrt(dx * dx + dz * dz)
					if d < nearestDist then
						nearestDist = d
						nearest = candidate
					end
				end
			end
		end
		return nearest
	end

	local function issueAtPosition(screenPosition: Vector2)
		local position = raycastGround(screenPosition)
		if S.buildPlacementMode then
			updateBuildGhost(screenPosition)
			local bId = S.buildPlacementBuilding or S.selectedBuilding or "terra-barracks"
			local spec = BUILDING_PREVIEW_SPEC[bId] or BUILDING_PREVIEW_SPEC["terra-barracks"]
			if S.buildGhostValid and S.buildGhostPos then
				local workerId: string? = nil
				for _, sel in S.selectedEntities do
					if sel and sel.Parent and sel:GetAttribute("Owner") == player.UserId and sel:GetAttribute("Kind") == "Worker" then
						workerId = tostring(sel:GetAttribute("EntityId") or sel.Name)
						break
					end
				end
				fireMatchAction({
					type = "Build",
					workerId = workerId,
					buildingType = spec.buildingType,
					building = bId,
					position = S.buildGhostPos,
					entities = S.selectedEntities,
				})
				Fn.spawnOrderBeacon(S.buildGhostPos, "move")
				Fn.cancelBuildPlacement()
				Fn.setCommandTab("CMD")
			else
				if UI.panFeedback then
					local reason = tostring(S.buildGhostReason or "")
					if reason == "InsufficientMinerals" then
						UI.panFeedback.TextColor3 = Colors.Amber
						UI.panFeedback.Text = t("build.toastInsufficientMinerals", {have = S.playerMinerals, need = spec.cost})
					elseif reason == "TerrainBlocked" then
						UI.panFeedback.TextColor3 = Colors.CrimsonSoft
						UI.panFeedback.Text = t("build.toastTerrainBlocked")
					elseif reason == "Occupied" then
						UI.panFeedback.TextColor3 = Colors.CrimsonSoft
						UI.panFeedback.Text = t("build.toastOccupied")
					elseif reason == "OutOfBounds" then
						UI.panFeedback.TextColor3 = Colors.CrimsonSoft
						UI.panFeedback.Text = t("build.toastOutOfBounds")
					else
						UI.panFeedback.TextColor3 = Colors.CrimsonSoft
						UI.panFeedback.Text = t("cmd.buildPlacementInvalid")
					end
				end
			end
			return
		elseif S.rallyMode then
			local rallyBuilding: BasePart? = nil
			for _, sel in S.selectedEntities do
				if sel and sel.Parent and sel:GetAttribute("Owner") == player.UserId and sel:GetAttribute("Building") == true then
					local k = sel:GetAttribute("Kind")
					if k == "Command Center" or k == "Barracks" then
						rallyBuilding = sel
						break
					end
				end
			end
			if rallyBuilding then
				local clicked = hitEntity(screenPosition)
				local resourceTarget = if clicked and (clicked:GetAttribute("Resource") ~= nil or clicked:GetAttribute("ResourceKind") ~= nil)
					then clicked
					else findResourceNearPos(position)
				local rallyTargetPos = if resourceTarget then resourceTarget.Position else position
				local resNodeId = if resourceTarget then tostring(resourceTarget:GetAttribute("ResourceId") or resourceTarget:GetAttribute("NodeId") or "") else nil
				fireMatchAction({
					type = "SetRally",
					buildingId = tostring(rallyBuilding:GetAttribute("EntityId") or rallyBuilding.Name),
					entities = S.selectedEntities,
					targetPos = rallyTargetPos,
					resourceId = resNodeId,
				})
				Fn.spawnOrderBeacon(rallyTargetPos, "rally")
				UI.panFeedback.TextColor3 = Colors.Amber
				UI.panFeedback.Text = t("match.rallySet")
			end
			Fn.clearCommandModes()
		elseif S.attackMode then
			local target = hitEntity(screenPosition)
			local targetPos = target and target.Position or position
			fireMatchAction({type = "Attack", target = targetPos, targetInstance = target, entities = S.selectedEntities, unitIds = Fn.collectSelectedUnitIds(nil)})
			Fn.spawnOrderBeacon(targetPos, "attack")
			if target and target:GetAttribute("Owner") ~= nil and target:GetAttribute("Owner") ~= player.UserId then
				S.targetHighlightEntity = target
				S.targetHighlightColor = Colors.Crimson
				S.targetHighlightUntil = os.clock() + 1.2
			end
			Fn.clearCommandModes()
		elseif S.moveMode then
			fireMatchAction({type = "Move", position = position, entities = S.selectedEntities, unitIds = Fn.collectSelectedUnitIds(nil)})
			Fn.spawnOrderBeacon(position, "move")
			Fn.clearCommandModes()
		elseif S.patrolMode then
			fireMatchAction({type = "Patrol", target = position, entities = S.selectedEntities, unitIds = Fn.collectSelectedUnitIds(nil)})
			Fn.spawnOrderBeacon(position, "move")
			Fn.clearCommandModes()
		elseif S.gatherMode then
			local clicked = hitEntity(screenPosition)
			local resourceTarget = if clicked and (clicked:GetAttribute("Resource") ~= nil or clicked:GetAttribute("ResourceKind") ~= nil)
				then clicked
				else findResourceNearPos(position)
			if resourceTarget then
				fireMatchAction({
					type = "Gather",
					resourceId = tostring(resourceTarget:GetAttribute("ResourceId") or resourceTarget:GetAttribute("NodeId") or ""),
					position = resourceTarget.Position,
					entities = S.selectedEntities,
					unitIds = Fn.collectSelectedUnitIds(nil),
				})
				Fn.spawnOrderBeacon(resourceTarget.Position, "gather")
				S.targetHighlightEntity = resourceTarget
				S.targetHighlightColor = Colors.Amber
				S.targetHighlightUntil = os.clock() + 1.2
				UI.panFeedback.TextColor3 = Colors.Cyan
				UI.panFeedback.Text = t("match.gatheringFeedback")
			else
				executeGatherNearest()
			end
			Fn.clearCommandModes()
		end
	end

	local CONTROL_GROUP_KEY_MAP: {[Enum.KeyCode]: number} = {
		[Enum.KeyCode.One] = 1,
		[Enum.KeyCode.Two] = 2,
		[Enum.KeyCode.Three] = 3,
		[Enum.KeyCode.Four] = 4,
		[Enum.KeyCode.Five] = 5,
		[Enum.KeyCode.Six] = 6,
		[Enum.KeyCode.Seven] = 7,
		[Enum.KeyCode.Eight] = 8,
		[Enum.KeyCode.Nine] = 9,
	}

	Fn.assignControlGroup = function(slotNum: number)
		local saved: {BasePart} = {}
		for _, entity in S.selectedEntities do
			if entity and entity.Parent and entity:GetAttribute("Owner") == player.UserId then
				table.insert(saved, entity)
				if #saved >= 12 then break end
			end
		end
		if #saved == 0 then
			UI.panFeedback.TextColor3 = Colors.Amber
			UI.panFeedback.Text = t("match.controlGroupEmpty", {group = slotNum})
			return
		end
		S.controlGroups[slotNum] = saved
		UI.panFeedback.TextColor3 = Colors.EmeraldBright
		UI.panFeedback.Text = t("match.controlGroupAssigned", {group = slotNum, count = #saved})
	end

	Fn.recallControlGroup = function(slotNum: number)
		local group = S.controlGroups[slotNum]
		if typeof(group) ~= "table" then
			return
		end
		local alive: {BasePart} = {}
		local sumX = 0
		local sumZ = 0
		for _, entity in group do
			if entity and entity.Parent and entity:GetAttribute("Owner") == player.UserId then
				table.insert(alive, entity)
				sumX += entity.Position.X
				sumZ += entity.Position.Z
			end
		end
		S.controlGroups[slotNum] = alive
		if #alive == 0 then
			return
		end
		table.clear(S.selectedEntities)
		for _, entity in alive do
			table.insert(S.selectedEntities, entity)
		end
		Fn.refreshSelectionPanel()
		local nowClock = os.clock()
		if S.lastGroupTapKey == slotNum and (nowClock - (S.lastGroupTapTime or 0)) <= 0.35 then
			S.cameraPosition = Vector2.new(sumX / #alive, sumZ / #alive)
			clampCamera()
			UI.panFeedback.TextColor3 = Colors.Cyan
			UI.panFeedback.Text = t("match.controlGroupFocused", {group = slotNum, count = #alive})
		else
			UI.panFeedback.TextColor3 = Colors.IceBlue
			UI.panFeedback.Text = t("match.controlGroupSelected", {group = slotNum, count = #alive})
		end
		S.lastGroupTapKey = slotNum
		S.lastGroupTapTime = nowClock
	end

	local function isAnyInGameModalOpen(): boolean
		if UI.inGameMenuModal and UI.inGameMenuModal.backdrop.Visible then return true end
		if UI.matchEndModal and UI.matchEndModal.backdrop.Visible then return true end
		if UI.settingsModal and UI.settingsModal.backdrop.Visible then return true end
		return false
	end

	local function getDragWorldPerPixel(): number
		local viewport = workspace.CurrentCamera.ViewportSize
		return (1.25 * (78 / S.cameraZoom)) / math.max(viewport.Y, 320)
	end

	UserInputService.InputBegan:Connect(function(input, processed)
		if not matchUi.Visible or processed then return end
		if isAnyInGameModalOpen() then
			if input.KeyCode == Enum.KeyCode.Escape then
				if UI.inGameMenuModal and UI.inGameMenuModal.backdrop.Visible then
					UI.inGameMenuModal.backdrop.Visible = false
				elseif UI.settingsModal and UI.settingsModal.backdrop.Visible then
					UI.settingsModal.backdrop.Visible = false
				end
			end
			return
		end
		local groupNum = CONTROL_GROUP_KEY_MAP[input.KeyCode]
		if groupNum then
			local ctrlDown = UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl)
			if ctrlDown then
				Fn.assignControlGroup(groupNum)
			else
				Fn.recallControlGroup(groupNum)
			end
			return
		end
		if input.KeyCode == Enum.KeyCode.Home or input.KeyCode == Enum.KeyCode.F1 then
			Fn.focusHomeBase()
		elseif input.KeyCode == Enum.KeyCode.Space then
			if S.lastAlertPosition then
				S.cameraPosition = S.lastAlertPosition
				clampCamera()
				UI.panFeedback.TextColor3 = Colors.Amber
				UI.panFeedback.Text = t("match.cameraToAlert")
			else
				Fn.focusHomeBase()
			end
		elseif input.KeyCode == Enum.KeyCode.Escape then
			if S.buildPlacementMode then
				Fn.cancelBuildPlacement()
			elseif S.activeCardTab == "BUILD" or S.attackMode or S.moveMode or S.patrolMode or S.gatherMode or S.rallyMode then
				Fn.clearCommandModes()
				if S.activeCardTab == "BUILD" then Fn.setCommandTab("CMD") end
			elseif UI.inGameMenuModal then
				UI.inGameMenuModal.backdrop.Visible = true
			end
		elseif S.activeCardTab == "CC" and input.UserInputType == Enum.UserInputType.Keyboard then
			if input.KeyCode == Enum.KeyCode.S or input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.T then
				Fn.trainFromSelectedBuilding("terra-worker", "Worker")
			elseif input.KeyCode == Enum.KeyCode.R then
				Fn.toggleRallyMode()
			elseif input.KeyCode == Enum.KeyCode.C then
				fireMatchAction({type = "CancelProduction", queueId = S.lastProductionQueueId, entities = S.selectedEntities})
			end
		elseif S.activeCardTab == "TRAIN" and input.UserInputType == Enum.UserInputType.Keyboard then
			if input.KeyCode == Enum.KeyCode.M then
				Fn.trainFromSelectedBuilding("terra-assault-infantry", "Marine")
			elseif input.KeyCode == Enum.KeyCode.T then
				Fn.trainFromSelectedBuilding("terra-tank", "SiegeTank")
			elseif input.KeyCode == Enum.KeyCode.D then
				Fn.trainFromSelectedBuilding("terra-dropship", "Dropship")
			elseif input.KeyCode == Enum.KeyCode.V then
				Fn.trainFromSelectedBuilding("terra-fighter-aircraft", "Valkyrie")
			elseif input.KeyCode == Enum.KeyCode.B then
				Fn.trainFromSelectedBuilding("terra-battlecruiser", "Battlecruiser")
			elseif input.KeyCode == Enum.KeyCode.R then
				Fn.toggleRallyMode()
			elseif input.KeyCode == Enum.KeyCode.C then
				fireMatchAction({type = "CancelProduction", queueId = S.lastProductionQueueId, entities = S.selectedEntities})
			end
		elseif S.activeCardTab == "BUILD" and input.UserInputType == Enum.UserInputType.Keyboard then
			if input.KeyCode == Enum.KeyCode.C then
				Fn.selectBuildChoice("terra-command-center", "cmd.buildCcTip")
			elseif input.KeyCode == Enum.KeyCode.S then
				Fn.selectBuildChoice("terra-supply-depot", "cmd.buildDepotTip")
			elseif input.KeyCode == Enum.KeyCode.B then
				Fn.selectBuildChoice("terra-barracks", "cmd.buildBarTip")
			end
		elseif S.activeCardTab == "CMD" and input.UserInputType == Enum.UserInputType.Keyboard then
			if input.KeyCode == Enum.KeyCode.A then
				local nextState = not S.attackMode
				Fn.clearCommandModes()
				S.attackMode = nextState
				UI.attackButton.Text = S.attackMode and t("cmd.attackActive") or t("cmd.attack")
				UITheme.setButtonActive(UI.attackButton, S.attackMode, "danger", "crimson")
			elseif input.KeyCode == Enum.KeyCode.M then
				local nextState = not S.moveMode
				Fn.clearCommandModes()
				S.moveMode = nextState
				UI.moveButton.Text = S.moveMode and t("cmd.moveActive") or t("cmd.move")
				UITheme.setButtonActive(UI.moveButton, S.moveMode, "crimsonGreen", "crimson")
			elseif input.KeyCode == Enum.KeyCode.S then
				fireMatchAction({type = "Stop", entities = S.selectedEntities, unitIds = Fn.collectSelectedUnitIds(nil), position = raycastPoint(workspace.CurrentCamera.ViewportSize * 0.5)})
				Fn.clearCommandModes()
			elseif input.KeyCode == Enum.KeyCode.H then
				fireMatchAction({type = "Defend", entities = S.selectedEntities, unitIds = Fn.collectSelectedUnitIds(nil), position = raycastPoint(workspace.CurrentCamera.ViewportSize * 0.5)})
				Fn.clearCommandModes()
			elseif input.KeyCode == Enum.KeyCode.P then
				local nextState = not S.patrolMode
				Fn.clearCommandModes()
				S.patrolMode = nextState
				UI.patrolButton.Text = S.patrolMode and t("cmd.patrolActive") or t("cmd.patrol")
				UITheme.setButtonActive(UI.patrolButton, S.patrolMode, "crimsonGreen", "crimson")
			elseif input.KeyCode == Enum.KeyCode.G and UI.gatherButton.Visible then
				local nextState = not S.gatherMode
				Fn.clearCommandModes()
				S.gatherMode = nextState
				UI.gatherButton.Text = S.gatherMode and t("cmd.gatherActive") or t("cmd.gather")
				UITheme.setButtonActive(UI.gatherButton, S.gatherMode, "crimsonGreen", "crimson")
			elseif input.KeyCode == Enum.KeyCode.B and UI.buildButton.Visible then
				Fn.clearCommandModes()
				Fn.setCommandTab("BUILD")
			elseif input.KeyCode == Enum.KeyCode.T then
				Fn.triggerStimpack()
			elseif input.KeyCode == Enum.KeyCode.O then
				Fn.triggerToggleSiege()
			end
		elseif input.UserInputType == Enum.UserInputType.MouseButton3 then
			-- PC Middle-Mouse drag camera pan directly on the 3D battlefield
			S.middleDragging = true
			S.middleLastPos = toViewportPos(input.Position)
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
			local vp = toViewportPos(input.Position)
			if S.buildPlacementMode or S.rallyMode or S.attackMode or S.moveMode or S.patrolMode or S.gatherMode then
				issueAtPosition(vp)
			else
				S.boxStart = vp
				S.boxSelecting = true
				UI.selectionBox.Visible = true
				UI.selectionBox.Position = UDim2.fromOffset(S.boxStart.X, S.boxStart.Y)
				UI.selectionBox.Size = UDim2.fromOffset(1, 1)
			end
		elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
			if S.buildPlacementMode then
				Fn.cancelBuildPlacement()
			elseif S.rallyMode or S.attackMode or S.moveMode or S.patrolMode or S.gatherMode then
				Fn.clearCommandModes()
			else
				local screenPos = toViewportPos(input.Position)
				local position = raycastGround(screenPos)
				local clickedEntity = hitEntity(screenPos)
				local resourceTarget = if clickedEntity and (clickedEntity:GetAttribute("Resource") ~= nil or clickedEntity:GetAttribute("ResourceKind") ~= nil)
					then clickedEntity
					else findResourceNearPos(position)

				-- Check selected friendly entities: Production Buildings vs Workers vs Combat Units
				local rallyBuilding: BasePart? = nil
				local hasMobileUnit = false
				local hasSelectedWorker = false
				for _, sel in S.selectedEntities do
					if sel and sel.Parent and sel:GetAttribute("Owner") == player.UserId then
						local selKind = sel:GetAttribute("Kind")
						if sel:GetAttribute("Building") == true then
							if selKind == "Command Center" or selKind == "Barracks" then
								rallyBuilding = rallyBuilding or sel
							end
						else
							hasMobileUnit = true
							if selKind == "Worker" or sel:GetAttribute("UnitId") == "terra-worker" then
								hasSelectedWorker = true
							end
						end
					end
				end

				if rallyBuilding and not hasMobileUnit then
					local rallyTargetPos = if resourceTarget then resourceTarget.Position else position
					local resNodeId = if resourceTarget then tostring(resourceTarget:GetAttribute("ResourceId") or resourceTarget:GetAttribute("NodeId") or "") else nil
					fireMatchAction({
						type = "SetRally",
						buildingId = tostring(rallyBuilding:GetAttribute("EntityId") or rallyBuilding.Name),
						entities = S.selectedEntities,
						targetPos = rallyTargetPos,
						resourceId = resNodeId,
					})
					Fn.spawnOrderBeacon(rallyTargetPos, "rally")
					UI.panFeedback.TextColor3 = Colors.Amber
					UI.panFeedback.Text = t("match.rallySet")
				elseif hasMobileUnit and clickedEntity and clickedEntity:GetAttribute("Owner") ~= nil and clickedEntity:GetAttribute("Owner") ~= player.UserId then
					fireMatchAction({type = "Attack", target = clickedEntity.Position, targetInstance = clickedEntity, entities = S.selectedEntities, unitIds = Fn.collectSelectedUnitIds(nil)})
					Fn.spawnOrderBeacon(clickedEntity.Position, "attack")
					S.targetHighlightEntity = clickedEntity
					S.targetHighlightColor = Colors.Crimson
					S.targetHighlightUntil = os.clock() + 1.2
				elseif hasSelectedWorker and resourceTarget then
					fireMatchAction({
						type = "Gather",
						resourceId = tostring(resourceTarget:GetAttribute("ResourceId") or resourceTarget:GetAttribute("NodeId") or ""),
						position = resourceTarget.Position,
						entities = S.selectedEntities,
						unitIds = Fn.collectSelectedUnitIds(nil),
					})
					Fn.spawnOrderBeacon(resourceTarget.Position, "gather")
					S.targetHighlightEntity = resourceTarget
					S.targetHighlightColor = Colors.Amber
					S.targetHighlightUntil = os.clock() + 1.2
					UI.panFeedback.TextColor3 = Colors.Cyan
					UI.panFeedback.Text = t("match.gatheringFeedback")
				elseif hasMobileUnit then
					fireMatchAction({type = "Move", position = position, entities = S.selectedEntities, unitIds = Fn.collectSelectedUnitIds(nil)})
					Fn.spawnOrderBeacon(position, "move")
				end
			end
		elseif input.UserInputType == Enum.UserInputType.Touch then
			local touchPos = toViewportPos(input.Position)
			S.touchPoints[input] = touchPos
			S.touchStarts[input] = touchPos
			S.touchMovedMax[input] = 0
			if activeTouchCount() >= 2 then
				S.gestureOwner = "pinch"
				S.pinchDistance = nil
			else
				local ok, owner = CommandSystem.beginGesture(S.gestureOwner, "pending")
				if ok then S.gestureOwner = owner end
			end
		end
	end)

	UserInputService.InputChanged:Connect(function(input, _processed)
		if not matchUi.Visible then return end
		if input.UserInputType == Enum.UserInputType.MouseWheel and not isAnyInGameModalOpen() then
			S.cameraZoom = CommandSystem.clampZoom(S.cameraZoom + input.Position.Z * 0.08)
		elseif S.middleDragging and input.UserInputType == Enum.UserInputType.MouseMovement then
			local curPos = toViewportPos(input.Position)
			local prevPos = S.middleLastPos or curPos
			local delta = curPos - prevPos
			S.middleLastPos = curPos
			local worldPerPx = getDragWorldPerPixel()
			S.cameraPosition += Vector2.new(-delta.X * worldPerPx, -delta.Y * worldPerPx)
			clampCamera()
		elseif S.boxSelecting and input.UserInputType == Enum.UserInputType.MouseMovement then
			local current = toViewportPos(input.Position)
			local minimum = Vector2.new(math.min(S.boxStart.X, current.X), math.min(S.boxStart.Y, current.Y))
			local maximum = Vector2.new(math.max(S.boxStart.X, current.X), math.max(S.boxStart.Y, current.Y))
			UI.selectionBox.Position = UDim2.fromOffset(minimum.X, minimum.Y)
			UI.selectionBox.Size = UDim2.fromOffset(maximum.X - minimum.X, maximum.Y - minimum.Y)
		elseif input.UserInputType == Enum.UserInputType.Touch then
			local prevPos = S.touchPoints[input]
			if not prevPos then return end
			local curPos = toViewportPos(input.Position)
			local delta = curPos - prevPos
			S.touchPoints[input] = curPos
			if activeTouchCount() >= 2 then
				local points = {}
				for _, position in S.touchPoints do table.insert(points, position) end
				if #points >= 2 then
					local distance = (points[1] - points[2]).Magnitude
					if S.pinchDistance then
						S.cameraZoom = CommandSystem.clampZoom(S.cameraZoom + (distance - S.pinchDistance) / 220)
					end
					S.pinchDistance = distance
					S.gestureOwner = "pinch"
				end
			else
				local startPos = S.touchStarts[input] or curPos
				local totalDist = (curPos - startPos).Magnitude
				S.touchMovedMax[input] = math.max(S.touchMovedMax[input] or 0, totalDist)
				-- Mobile 1-finger drag (> 10px) smoothly pans the camera in world space (inverted drag feel like Iron Marines)
				if S.gestureOwner == "pending" and totalDist > 10 then
					S.gestureOwner = "pan"
				end
				if S.gestureOwner == "pan" then
					local worldPerPx = getDragWorldPerPixel()
					S.cameraPosition += Vector2.new(-delta.X * worldPerPx, -delta.Y * worldPerPx)
					clampCamera()
				end
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if not matchUi.Visible then return end
		if input.UserInputType == Enum.UserInputType.MouseButton3 then
			S.middleDragging = false
			S.middleLastPos = nil
		elseif input.UserInputType == Enum.UserInputType.MouseButton1 and S.boxSelecting then
			S.boxSelecting = false
			UI.selectionBox.Visible = false
			local dragSize = UI.selectionBox.Size
			if dragSize.X.Offset > 8 or dragSize.Y.Offset > 8 then
				if Fn.cancelBuildPlacement then Fn.cancelBuildPlacement() end
				local minX = UI.selectionBox.Position.X.Offset
				local minY = UI.selectionBox.Position.Y.Offset
				local maxX = minX + dragSize.X.Offset
				local maxY = minY + dragSize.Y.Offset
				local unitMatches: {BasePart} = {}
				local firstBuilding: BasePart? = nil
				local matchFolder = workspace:FindFirstChild("StarfallMatch")
				if matchFolder then
					for _, candidate in matchFolder:GetChildren() do
						if candidate:IsA("BasePart") and candidate:GetAttribute("Owner") == player.UserId then
							local vp, inFront = matchCamera:WorldToViewportPoint(candidate.Position)
							if inFront and vp.X >= minX and vp.X <= maxX and vp.Y >= minY and vp.Y <= maxY then
								if candidate:GetAttribute("Building") == true then
									firstBuilding = firstBuilding or candidate
								elseif #unitMatches < 12 then
									table.insert(unitMatches, candidate)
								end
							end
						end
					end
				end
				table.clear(S.selectedEntities)
				if #unitMatches > 0 then
					for _, u in unitMatches do
						table.insert(S.selectedEntities, u)
					end
					S.activeCardTab = "CMD"
				elseif firstBuilding then
					table.insert(S.selectedEntities, firstBuilding)
					local bKind = tostring(firstBuilding:GetAttribute("Kind") or "")
					S.activeCardTab = if bKind == "Command Center" then "CC" elseif bKind == "Barracks" then "TRAIN" else "EMPTY"
				else
					S.activeCardTab = "EMPTY"
				end
				Fn.clearCommandModes()
				Fn.refreshSelectionPanel()
			else
				selectEntity(hitEntity(toViewportPos(input.Position)))
			end
		elseif input.UserInputType == Enum.UserInputType.Touch then
			if S.touchPoints[input] == nil then return end
			local endPos = toViewportPos(input.Position)
			local startPos = S.touchStarts[input] or endPos
			local maxMoved = math.max(S.touchMovedMax[input] or 0, (endPos - startPos).Magnitude)
			S.touchPoints[input] = nil
			S.touchStarts[input] = nil
			S.touchMovedMax[input] = nil
			local gestureOwner = S.gestureOwner
			local moveMode = S.moveMode or S.buildPlacementMode or S.rallyMode or S.patrolMode or S.gatherMode
			local attackMode = S.attackMode
			if gestureOwner == "pinch" then
				S.pinchDistance = nil
			elseif gestureOwner == "pan" then
				-- Completed 1-finger camera pan: never trigger accidental tap selection or order
			elseif maxMoved <= 10 then
				-- Short tap (<= 10px): unit selection or active move/attack command
				if not moveMode and not attackMode then
					selectEntity(hitEntity(endPos))
				else
					issueAtPosition(endPos)
				end
			end
			if activeTouchCount() == 0 then
				S.gestureOwner = nil
				S.pinchDistance = nil
			end
		end
	end)

	local minimapBlipPool: {Frame} = {}
	local function getMinimapBlip(index: number): Frame
		local blip = minimapBlipPool[index]
		if blip and blip.Parent == UI.minimapEntityLayer then
			return blip
		end
		blip = Instance.new("Frame")
		blip.Name = "MinimapBlip_" .. tostring(index)
		blip.AnchorPoint = Vector2.new(0.5, 0.5)
		blip.BorderSizePixel = 0
		blip.Active = false
		blip.ZIndex = 45
		blip.Parent = UI.minimapEntityLayer
		minimapBlipPool[index] = blip
		return blip
	end

	local function refreshMinimapEntities()
		local w = S.activeMapMetadata and S.activeMapMetadata.MapSize and tonumber(S.activeMapMetadata.MapSize.Width) or S.mapSize
		local l = S.activeMapMetadata and S.activeMapMetadata.MapSize and tonumber(S.activeMapMetadata.MapSize.Length) or S.mapSize
		local baseHp = 0
		local baseMaxHp = 0
		local usedBlips = 0

		local selectedSet: {[BasePart]: boolean} = {}
		for _, sel in S.selectedEntities do
			selectedSet[sel] = true
		end

		local matchFolder = workspace:FindFirstChild("StarfallMatch")
		if matchFolder then
			for _, child in matchFolder:GetChildren() do
				if child:IsA("BasePart") and child:GetAttribute("Owner") ~= nil then
					usedBlips += 1
					local u = math.clamp((child.Position.X + w * 0.5) / w, 0, 1)
					local v = math.clamp((child.Position.Z + l * 0.5) / l, 0, 1)
					local isFriendly = child:GetAttribute("Owner") == player.UserId
					local isBuilding = child:GetAttribute("Building") == true
					local slotColorAttr = child:GetAttribute("SlotColor")
					local blip = getMinimapBlip(usedBlips)
					blip.Position = UDim2.fromScale(u, v)
					blip.Size = isBuilding and UDim2.fromOffset(7, 7) or UDim2.fromOffset(4, 4)
					blip.BackgroundColor3 = if type(slotColorAttr) == "string" and WaitingRoom.isValidColor(slotColorAttr)
						then WaitingRoom.getColor3(slotColorAttr)
						else (isFriendly and Colors.EmeraldBright or Colors.Crimson)
					blip.Visible = true

					-- Clean StarCraft overhead HP bars: show on selected or damaged entities
					local hpBar = child:FindFirstChild("HealthBar")
					if hpBar and hpBar:IsA("BillboardGui") then
						local hpVal = tonumber(child:GetAttribute("Health")) or 0
						local maxHpVal = math.max(1, tonumber(child:GetAttribute("MaxHealth")) or 1)
						hpBar.Enabled = (selectedSet[child] == true) or (hpVal < maxHpVal)
					end

					if isFriendly and child:GetAttribute("Kind") == "Command Center" then
						baseHp += tonumber(child:GetAttribute("Health")) or 0
						baseMaxHp += tonumber(child:GetAttribute("MaxHealth")) or 1500
					end
				end
			end
		end
		for i = usedBlips + 1, #minimapBlipPool do
			local blip = minimapBlipPool[i]
			if blip then blip.Visible = false end
		end

		if baseMaxHp > 0 then
			UI.mobBaseHpFill.Size = UDim2.fromScale(math.clamp(baseHp / baseMaxHp, 0, 1), 1)
			UI.mobBaseHpLabel.Text = string.format("%s %d", t("mobile.baseHp"), math.floor(baseHp))
		end

		local cu = math.clamp((S.cameraPosition.X + w * 0.5) / w, 0, 1)
		local cv = math.clamp((S.cameraPosition.Y + l * 0.5) / l, 0, 1)
		UI.minimapCameraRect.Position = UDim2.fromScale(cu, cv)
		local viewScale = math.clamp(0.32 / S.cameraZoom, 0.12, 0.65)
		UI.minimapCameraRect.Size = UDim2.fromScale(viewScale, viewScale * 0.78)
	end

	local function computeSelectionSignature(): string
		local count = #S.selectedEntities
		if count == 0 then
			return "0"
		end
		local parts = {tostring(count), Localization.getLanguage()}
		for _, entity in S.selectedEntities do
			if entity and entity.Parent then
				table.insert(parts, string.format(
					"%s:%d:%s:%d:%d:%s:%s",
					entity.Name,
					math.floor(tonumber(entity:GetAttribute("Health")) or 0),
					tostring(entity:GetAttribute("CommandState") or ""),
					math.floor((tonumber(entity:GetAttribute("ProductionProgress")) or 0) * 100),
					math.floor((tonumber(entity:GetAttribute("ConstructionProgress")) or 0) * 100),
					tostring(entity:GetAttribute("StimActive") == true),
					tostring(entity:GetAttribute("SiegeMode") == true)
				))
			end
		end
		return table.concat(parts, ";")
	end

	RunService.RenderStepped:Connect(function(delta)
		-- Strict lobby gate: ZERO camera math, ZERO raycasting, ZERO minimap/HUD work when not in an active match
		if not matchUi.Visible then return end
		local anyModalOpen = isAnyInGameModalOpen()
		if S.middleDragging and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton3) then
			S.middleDragging = false
			S.middleLastPos = nil
		end

		local movement = Vector2.zero
		local viewport = workspace.CurrentCamera.ViewportSize
		-- PC Screen Edge-Scroll (~24px margin) while inMatch and no modal/drag/textbox active
		if S.deviceMode == "pc" and S.edgeScrollEnabled and UserInputService.MouseEnabled
			and not anyModalOpen and not S.middleDragging and not S.minimapDragging and not S.boxSelecting
			and UserInputService:GetFocusedTextBox() == nil
			and viewport.X > 100 and viewport.Y > 100
		then
			local mouse = UserInputService:GetMouseLocation()
			local edgeMargin = 24
			if mouse.X >= 0 and mouse.Y >= 0 and mouse.X <= viewport.X and mouse.Y <= viewport.Y then
				if mouse.X <= edgeMargin then movement -= Vector2.new(1, 0) end
				if mouse.X >= viewport.X - edgeMargin then movement += Vector2.new(1, 0) end
				if mouse.Y <= edgeMargin then movement -= Vector2.new(0, 1) end
				if mouse.Y >= viewport.Y - edgeMargin then movement += Vector2.new(0, 1) end
			end
		end

		-- WASD & Arrow keys (independent of virtual padState so paired keys never cancel each other)
		if not anyModalOpen and UserInputService:GetFocusedTextBox() == nil then
			if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then movement -= Vector2.new(1, 0) end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then movement += Vector2.new(1, 0) end
			if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) then movement -= Vector2.new(0, 1) end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then movement += Vector2.new(0, 1) end
		end
		if S.padState.left then movement -= Vector2.new(1, 0) end
		if S.padState.right then movement += Vector2.new(1, 0) end
		if S.padState.forward then movement -= Vector2.new(0, 1) end
		if S.padState.back then movement += Vector2.new(0, 1) end
		if movement.Magnitude > 0 then
			S.cameraPosition += movement.Unit * 72 * delta / S.cameraZoom
			clampCamera()
		end
		applyCamera(false)
		if S.buildPlacementMode then
			updateBuildGhost(nil)
		end
		if #S.selectedEntities > 0 or #selectionRingPool > 0 or S.targetHighlightEntity ~= nil then
			updateSelectionRings()
		end
		stepPooledVfx(delta)

		S.hudRefreshAccumulator += delta
		if S.hudRefreshAccumulator >= 0.18 then
			S.hudRefreshAccumulator = 0
			if S.matchClockStart > 0 then
				local clockStr = formatClock(os.clock() - S.matchClockStart)
				if UI.matchTimerLabel.Text ~= clockStr then
					UI.matchTimerLabel.Text = clockStr
					UI.mobTimerLabel.Text = clockStr
				end
			end
			refreshMinimapEntities()
			if #S.selectedEntities > 0 then
				local selSig = computeSelectionSignature()
				if selSig ~= S.lastSelectionSig then
					S.lastSelectionSig = selSig
					Fn.refreshSelectionPanel()
				end
			end
		end
	end)

	MatchUpdate.OnClientEvent:Connect(function(update)
		if typeof(update) ~= "table" then return end
		if update.type == "Snapshot" then
			if Synchronization.isStale(S.clientSnapshotSequence, update.sequence) then return end
			S.clientSnapshotSequence = update.sequence
			if update.delta == true then
				if typeof(S.authoritativeSnapshot) ~= "table" then return end
				for key, unit in update.unitsChanged or {} do S.authoritativeSnapshot.units[key] = unit end
				for _, key in update.unitsRemoved or {} do S.authoritativeSnapshot.units[key] = nil end
				S.authoritativeSnapshot.room = update.room or S.authoritativeSnapshot.room
				S.authoritativeSnapshot.resources = update.resources or S.authoritativeSnapshot.resources
			else
				S.authoritativeSnapshot = update.snapshot
			end
		elseif update.type == "Started" then
			-- Hide Lobby and EVERY modal overlay so zero invisible full-screen frames can block 3D battlefield mouse/touch input
			lobby.Visible = false
			UI.waiting.Visible = false
			if UI.friendsModal then UI.friendsModal.backdrop.Visible = false end
			if UI.profileModal then UI.profileModal.backdrop.Visible = false end
			if UI.settingsModal then UI.settingsModal.backdrop.Visible = false end
			if UI.mapAdminModal then UI.mapAdminModal.backdrop.Visible = false end
			if UI.passwordModal then UI.passwordModal.backdrop.Visible = false end
			if UI.roomErrorModal then UI.roomErrorModal.backdrop.Visible = false end
			if UI.inGameMenuModal then UI.inGameMenuModal.backdrop.Visible = false end
			UI.matchEndModal.backdrop.Visible = false
			S.boxSelecting = false
			S.middleDragging = false
			S.middleLastPos = nil
			S.minimapDragging = false
			table.clear(S.controlGroups)
			S.lastGroupTapKey = nil
			S.lastGroupTapTime = 0
			S.lastAlertPosition = nil
			Fn.clearCommandModes()
			if Fn.cancelBuildPlacement then Fn.cancelBuildPlacement() end
			S.playerMinerals = 500
			S.playerGas = 150
			table.clear(S.selectedEntities)
			S.activeCardTab = "EMPTY"
			table.clear(S.touchPoints)
			table.clear(S.touchStarts)
			table.clear(S.touchMovedMax)
			S.gestureOwner = nil
			S.pinchDistance = nil
			matchUi.Visible = true
			S.matchClockStart = os.clock()

			local mapData = update.mapData
			S.activeMapMetadata = if typeof(mapData) == "table" then mapData else resolveMapModule(update.map)
			S.mapSize = typeof(S.activeMapMetadata) == "table" and typeof(S.activeMapMetadata.MapSize) == "table" and tonumber(S.activeMapMetadata.MapSize.Width) or 220

			UI.matchMapLabel.Text = mapDisplayName(S.activeMapMetadata and S.activeMapMetadata.MapId or update.map or "LostTemple")
			UI.matchModePill.Text = t("hud.modePill", {mode = Localization.modeName(update.mode or "4:4")})
			UITheme.renderMapPreview(UI.minimapTerrainLayer, S.activeMapMetadata, {showFooter = false, showSpawns = false})

			S.cameraPosition = Vector2.new(0, 0)
			local matchFolder = workspace:FindFirstChild("StarfallMatch")
			if matchFolder then
				for _, child in matchFolder:GetChildren() do
					if child:IsA("BasePart") and child:GetAttribute("Owner") == player.UserId and child:GetAttribute("Kind") == "Command Center" then
						S.cameraPosition = Vector2.new(child.Position.X, child.Position.Z)
						break
					end
				end
			end
			S.cameraZoom = 1
			clampCamera()
			Fn.setDeviceLayout()
			applyCamera(true)
			refreshMinimapEntities()
		elseif update.type == "Resources" then
			local minVal = tonumber(update.mineral) or 0
			local gasVal = tonumber(update.gas) or 0
			local supVal = tonumber(update.supply) or 0
			local maxSup = tonumber(update.maxSupply) or 200
			S.playerMinerals = minVal
			S.playerGas = gasVal
			if S.buildPlacementMode then
				updateBuildGhost(nil)
			end
			UI.mineralValLabel.Text = tostring(minVal)
			UI.gasValLabel.Text = tostring(gasVal)
			UI.supplyValLabel.Text = string.format("%d/%d", supVal, maxSup)
			UI.mobMineralLabel.Text = tostring(minVal)
			UI.mobGasLabel.Text = tostring(gasVal)
			UI.mobSupplyLabel.Text = string.format("%d/%d", supVal, maxSup)

			local capped = supVal >= maxSup
			UI.supplyValLabel.TextColor3 = capped and Colors.CrimsonSoft or Color3.fromHex("#4ADE80")
			UI.mobSupplyLabel.TextColor3 = capped and Colors.CrimsonSoft or Colors.TextPrimary
			if UI.supplyStroke then UI.supplyStroke.Color = capped and Colors.CrimsonBright or Colors.Bronze end
			UI.resourceLabel.Text = t("hud.resourceSummary", {mineral = minVal, gas = gasVal, supply = supVal, max = maxSup})
		elseif update.type == "Production" then
			S.lastSelectionSig = ""
			if #S.selectedEntities > 0 then
				Fn.refreshSelectionPanel()
			end
		elseif update.type == "Ping" then
			UI.panFeedback.Text = t("match.pingFeedback")
			if typeof(update.position) == "Vector3" then
				S.lastAlertPosition = Vector2.new(update.position.X, update.position.Z)
				spawnCombatFlash(update.position + Vector3.new(0, 2, 0), true)
			end
		elseif update.type == "RallySet" then
			UI.panFeedback.TextColor3 = Colors.Amber
			UI.panFeedback.Text = t("match.rallySet")
		elseif update.type == "AbilityUsed" then
			if update.ability == "Stimpack" then
				UI.panFeedback.TextColor3 = Colors.Cyan
				UI.panFeedback.Text = t("ability.stimpackActivated", {count = tonumber(update.count) or 1})
			elseif update.ability == "ToggleSiege" then
				UI.panFeedback.TextColor3 = Colors.Amber
				UI.panFeedback.Text = t("ability.siegeToggled", {count = tonumber(update.count) or 1})
			end
		elseif update.type == "Rejected" then
			UI.panFeedback.TextColor3 = Colors.CrimsonSoft
			local rawReason = tostring(update.reason or "")
			if rawReason == "Supply blocked" or rawReason == "Insufficient supply" then
				UI.panFeedback.Text = t("match.supplyBlockedToast")
			elseif rawReason == "Insufficient minerals" then
				UI.panFeedback.Text = t("match.insufficientMineralsToast")
			elseif rawReason == "Insufficient gas" then
				UI.panFeedback.Text = t("match.insufficientGasToast")
			else
				UI.panFeedback.Text = Localization.localizeServerReason(update.reason or t("match.commandRejected"))
			end
		elseif update.type == "Gathered" then
			UI.panFeedback.TextColor3 = if update.resource == "Gas" then Colors.EmeraldBright else Colors.Cyan
			UI.panFeedback.Text = if update.resource == "Gas"
				then t("match.gasExtracted", {amount = update.amount or 8})
				else t("match.mineralsExtracted", {amount = update.amount or 8})
		elseif update.type == "ProductionStarted" then
			S.lastProductionQueueId = typeof(update.queueId) == "string" and update.queueId or nil
			UI.panFeedback.TextColor3 = Colors.EmeraldBright
			UI.panFeedback.Text = t("match.trainingStarted", {seconds = update.buildTime or 3})
		elseif update.type == "ProductionCancelled" then
			UI.panFeedback.TextColor3 = Colors.Amber
			UI.panFeedback.Text = t("match.productionCancelled")
		elseif update.type == "Produced" then
			UI.panFeedback.TextColor3 = Colors.EmeraldBright
			UI.panFeedback.Text = t("match.unitDeployed", {unit = Localization.unitName(update.unit or "terra-worker")})
		elseif update.type == "ConstructionStarted" then
			UI.panFeedback.TextColor3 = Colors.Amber
			UI.panFeedback.Text = t("match.constructionStarted", {seconds = update.buildTime or 6})
		elseif update.type == "ConstructionProgress" then
			UI.panFeedback.TextColor3 = Colors.Cyan
			UI.panFeedback.Text = t("match.constructionProgress", {pct = math.floor((update.progress or 0) * 100)})
		elseif update.type == "ConstructionCompleted" then
			UI.panFeedback.TextColor3 = Colors.EmeraldBright
			UI.panFeedback.Text = t("match.constructionCompleted")
		elseif update.type == "ConstructionCancelled" then
			UI.panFeedback.TextColor3 = Colors.Amber
			UI.panFeedback.Text = t("match.constructionCancelled")
		elseif update.type == "Victory" then
			UI.panFeedback.TextColor3 = Colors.Amber
			UI.panFeedback.Text = t("match.winnerBanner", {winner = tostring(update.winner or "")})
		elseif update.type == "CombatEffects" then
			local fxList = update.effects or {}
			local combatHits = 0
			for _, fx in fxList do
				if typeof(fx) == "table" and typeof(fx.position) == "Vector3" then
					if fx.effect == "Stimpack" then
						spawnShockwave(fx.position, Colors.Cyan, 1.5, 6.2, 0.34)
						spawnCombatFlash(fx.position + Vector3.new(0, 1.2, 0), false, nil, "Energy")
					elseif fx.effect == "SiegeToggle" then
						spawnShockwave(fx.position, Colors.Amber, 2.2, 7.0, 0.32)
					elseif fx.effect == "SiegeSplash" then
						combatHits += 1
						S.lastAlertPosition = Vector2.new(fx.position.X, fx.position.Z)
						local blastDiam = (tonumber(fx.splashRadius) or 8) * 2
						spawnShockwave(fx.position, Color3.fromHex("#F97316"), 2.4, blastDiam, 0.42)
						spawnCombatFlash(fx.position, true, fx.attackerPos, "Heavy")
					else
						combatHits += 1
						S.lastAlertPosition = Vector2.new(fx.position.X, fx.position.Z)
						spawnCombatFlash(fx.position, fx.effect == "Death", fx.attackerPos, fx.weaponType)
					end
				end
			end
			if combatHits > 0 then
				UI.panFeedback.TextColor3 = Colors.Amber
				UI.panFeedback.Text = t("match.combatHits", {count = combatHits})
			end
		elseif update.type == "MatchEnd" then
			local isWin = update.outcome == "Victory"
			local isDraw = update.outcome == "Draw"
			local isSurrenderLoss = (not isWin and not isDraw and update.reason == "Surrendered")
			local outcomeText = if isWin then t("match.victory")
				elseif isDraw then t("match.draw")
				elseif isSurrenderLoss then t("match.defeatSurrendered")
				else t("match.defeat")
			local elapsedStr = formatClock(tonumber(update.elapsed) or 0)
			UI.panFeedback.TextColor3 = isWin and Colors.EmeraldBright or (isDraw and Colors.Amber or Colors.CrimsonSoft)
			UI.panFeedback.Text = outcomeText .. "  |  " .. elapsedStr
			UI.matchEndHeading.Text = outcomeText
			UI.matchEndHeading.TextColor3 = isWin and Colors.EmeraldBright or (isDraw and Colors.Amber or Colors.CrimsonSoft)
			local reasonStr = Localization.localizeServerReason(update.reason or "ObjectiveDestroyed")
			if update.minerals ~= nil or update.gas ~= nil then
				UI.matchEndDetails.Text = t("match.endStats", {
					elapsed = elapsedStr,
					reason = reasonStr,
					minerals = tonumber(update.minerals) or 0,
					gas = tonumber(update.gas) or 0,
				})
			else
				UI.matchEndDetails.Text = t("match.endDetails", {elapsed = elapsedStr, reason = reasonStr})
			end
			UI.matchEndReturn.Text = t("match.returnToLobby")
			UI.matchEndModal.backdrop.Visible = true
		end
	end)
end

-- ============================================================================
-- LIVE LANGUAGE SWITCH REFRESH & RESPONSIVE LAYOUT
-- ============================================================================
local function refreshLocalizedText()
	UI.logoTitle.Text = t("app.title")
	UI.logoSubtitle.Text = t("bnet.subtag")
	UI.mapAdminToggle.Text = t("header.adminMaps")
	Fn.refreshMarquee()

	UI.navChannelBtn.Text = t("bnet.navChannel")
	UI.navJoinBtn.Text = t("bnet.navJoin")
	UI.navCreateBtn.Text = t("bnet.navCreate")
	UI.navFriendsBtn.Text = t("bnet.navFriends")
	UI.navLadderBtn.Text = t("bnet.navLadder")
	UI.navSettingsBtn.Text = t("bnet.navSettings")
	if UI.chatHeaderTitle then UI.chatHeaderTitle.Text = S.currentChannel .. " · " .. t("lobby.chatHeader") end
	UI.chatSendBtn.Text = t("lobby.chatSend")
	UI.rosterProfileBtn.Text = t("bnet.profileBtn")
	UI.rosterWhisperBtn.Text = t("bnet.whisperBtn")
	Fn.refreshChatStatusText()

	UI.chanTitleLeft.Text = t("channel.listHeader")
	UI.chanTitleRight.Text = t("channel.title")
	UI.chanPromptLabel.Text = t("channel.prompt")
	UI.chanInputLabel.Text = t("channel.nameLabel")
	UI.chanNameInput.PlaceholderText = t("channel.placeholder")
	UI.confirmChannelBtn.Text = t("channel.confirm")
	UI.cancelChannelBtn.Text = t("modal.cancel")
	Fn.renderChannelPresets()

	UI.customScreenTitle.Text = t("custom.title")
	UI.roomsHeaderSub.Text = t("lobby.roomsHeader")
	UI.openTabBtn.Text = t("custom.tabOpen")
	UI.popularTabBtn.Text = t("custom.tabPopular")
	UI.search.PlaceholderText = t("custom.searchPlaceholder")
	UI.emptyFilter.Text = S.emptyOnly and t("lobby.emptyOnly") or t("custom.filterBtn")
	UI.quickCreateBtn.Text = t("custom.createBtn")
	for key, lbl in UI.columnLabels do lbl.Text = t(key) end
	UI.emptyStateTitle.Text = t("lobby.emptyTitle")
	UI.emptyStateDesc.Text = t("lobby.emptyDesc")
	UI.emptyCreateCta.Text = t("lobby.emptyCreateCta")
	UI.inlinePwdLabel.Text = t("custom.inlinePasswordLabel")
	UI.inlinePwdInput.PlaceholderText = t("custom.inlinePasswordPlaceholder")
	UI.join.Text = S.selectedRoomEntry and t("custom.joinConfirm") or t("lobby.joinRoom")
	UI.customCancelBtn.Text = t("custom.backCancel")
	if S.selectedRoomEntry then Fn.selectRoomEntry(S.selectedRoomEntry) else UI.roomName.Text = t("lobby.noRoomSelected"); Fn.showDefaultBriefing() end
	Fn.renderRoomRows(S.currentRoomsCache, true)

	UI.createScreenTitle.Text = t("create.screenTitle")
	if UI.createStatusHeader then UI.createStatusHeader.Text = t("create.title") .. " · " .. t("create.statusHeader") end
	UI.createFieldNameLbl.Text = t("create.fieldName")
	UI.createName.PlaceholderText = t("create.roomNamePlaceholder")
	UI.createFieldVisLbl.Text = t("create.fieldVisibility")
	UI.createFieldPwdLbl.Text = t("create.fieldPassword")
	UI.createFieldMapLbl.Text = t("create.fieldMap")
	UI.createFieldModeLbl.Text = t("create.fieldGameType")
	UI.createFieldTeamLbl.Text = t("create.fieldTeamCap")
	UI.createFieldSpeedLbl.Text = t("create.fieldSpeed")
	Fn.refreshPrivacyRadios()
	UI.mapButton.Text = mapDisplayName(S.createMap) .. "   ▼"
	UI.modeButton.Text = Localization.modeName(S.createMode) .. "   ▼"
	UI.maxButton.Text = t("create.teamOption", {mode = Localization.modeName(S.createWaitingMode), count = S.createMax}) .. "   ▼"
	Fn.refreshSpeedButtons()
	Fn.updateCreateMapBriefing()
	UI.confirmCreateButton.Text = t("create.confirmHotkey")
	UI.cancelCreateButton.Text = t("create.cancelHotkey")

	UI.friendsModal.titleLabel.Text = t("lobby.socialHeader")
	UI.closeFriendsBtn.Text = t("modal.close")
	Fn.refreshSocial()

	UI.profileModal.titleLabel.Text = t("profile.title")
	UI.profileSubtitleLabel.Text = t("profile.subtitle", {name = player.Name})
	UI.profileRankBadge.Text = t("profile.rankBadge")
	if Fn.refreshProfileStats then Fn.refreshProfileStats() else UI.profileSummaryLabel.Text = t("profile.summary") end
	UI.closeProfBtn.Text = t("modal.close")

	UI.settingsModal.titleLabel.Text = t("settings.title")
	UI.settingsLangLabel.Text = t("settings.language")
	UI.settingsLangBtn.Text = t("settings.languageValue")
	UI.settingsEdgeLabel.Text = t("settings.edgeScroll")
	UI.edgeBtn.Text = S.edgeScrollEnabled and t("settings.enabled") or t("settings.disabled")
	UI.settingsFxLabel.Text = t("settings.combatFx")
	UI.fxBtn.Text = S.combatFxEnabled and t("settings.enabled") or t("settings.disabled")
	UI.settingsControlsHeader.Text = t("settings.controlsHeader")
	UI.settingsControlsBody.Text = t("settings.controlsBody")
	if UI.settingsSurrenderBtn then UI.settingsSurrenderBtn.Text = t("hud.surrender") end
	UI.closeSetBtn.Text = t("modal.done")

	UI.mapAdminModal.titleLabel.Text = t("admin.title")
	UI.adminFieldIdLbl.Text = t("admin.fieldMapId")
	UI.adminFieldNameLbl.Text = t("admin.fieldMapName")
	UI.adminFieldDescLbl.Text = t("admin.fieldMapDesc")
	UI.adminActionsHdr.Text = t("admin.actionsHeader")
	UI.adminStatusHdr.Text = t("admin.statusHeader")
	UI.mapIdBox.PlaceholderText = t("admin.mapIdPlaceholder")
	UI.mapNameBox.PlaceholderText = t("admin.mapNamePlaceholder")
	UI.mapDescription.PlaceholderText = t("admin.mapDescPlaceholder")
	for key, btn in UI.adminButtons do btn.Text = t(key) end
	UI.closeAdminBtn.Text = t("modal.close")

	UI.passwordModal.titleLabel.Text = t("password.title")
	UI.passwordInput.PlaceholderText = t("password.placeholder")
	UI.cancelPasswordButton.Text = t("modal.cancel")
	UI.confirmPasswordButton.Text = t("password.confirm")
	UI.roomErrorModal.titleLabel.Text = t("roomError.title")
	UI.roomErrorClose.Text = t("modal.close")

	UI.waitingModal.titleLabel.Text = t("waiting.title")
	UI.switchTeamBtn.Text = t("waiting.switchTeam")
	UI.closeWaitingBtn.Text = t("waiting.leaveShort")
	UI.readyButton.Text = UI.waiting:GetAttribute("Ready") == true and t("waiting.readyDone") or t("waiting.ready")
	UI.hostStart.Text = t("waiting.startMatch")
	if S.lastWaitingState then Fn.applyWaitingRoom(S.lastWaitingState) end

	if UI.mineralCapLabel then UI.mineralCapLabel.Text = t("hud.minerals") end
	if UI.gasCapLabel then UI.gasCapLabel.Text = t("hud.gas") end
	if UI.supplyCapLabel then UI.supplyCapLabel.Text = t("hud.supply") end
	if UI.inGameMenuModal then UI.inGameMenuModal.titleLabel.Text = t("inGameMenu.title") end
	if UI.resumeGameBtn then UI.resumeGameBtn.Text = t("inGameMenu.resume") end
	if UI.inGameSettingsBtn then UI.inGameSettingsBtn.Text = t("header.settings") end
	if UI.inGameExitBtn then UI.inGameExitBtn.Text = t("inGameMenu.exitToLobby") end
	UI.surrenderButton.Text = t("hud.surrender")
	UI.menuToggleButton.Text = t("hud.menu")
	if UI.mobMenuBtn then UI.mobMenuBtn.Text = t("hud.menu") end
	UI.minimapTitleLabel.Text = t("hud.minimapTitle")
	if UI.homeBtn then UI.homeBtn.Text = t("hud.homeBase") end
	UI.pingBtn.Text = t("hud.ping")
	UI.tabCmdBtn.Text = t("cmd.tabCmd")
	UI.tabBuildBtn.Text = t("cmd.tabBuild")
	UI.tabTrainBtn.Text = t("cmd.tabTrain")
	UI.mobTabCmd.Text = t("cmd.tabCmd")
	UI.mobTabBuild.Text = t("cmd.tabBuild")
	UI.mobTabTrain.Text = t("cmd.tabTrain")
	UI.commandTooltip.Text = t("cmd.tooltipDefault")
	UI.moveButton.Text = S.moveMode and t("cmd.moveActive") or t("cmd.move")
	UI.stopButton.Text = t("cmd.stop")
	UI.defendButton.Text = t("cmd.defend")
	UI.attackButton.Text = S.attackMode and t("cmd.attackActive") or t("cmd.attack")
	UI.patrolButton.Text = S.patrolMode and t("cmd.patrolActive") or t("cmd.patrol")
	UI.gatherButton.Text = S.gatherMode and t("cmd.gatherActive") or t("cmd.gather")
	if UI.stimpackButton then UI.stimpackButton.Text = t("ability.stimpack") end
	if UI.siegeButton then UI.siegeButton.Text = t("ability.siegeMode") end
	if Fn.syncAbilityButtons then Fn.syncAbilityButtons() end
	UI.produceButton.Text = t("cmd.worker")
	UI.buildButton.Text = t("cmd.build")
	UI.cancelProductionButton.Text = t("cmd.cancel")
	UI.commandChoice.Text = Localization.buildingShort("terra-command-center", S.selectedBuilding == "terra-command-center")
	if UI.depotChoice then UI.depotChoice.Text = Localization.buildingShort("terra-supply-depot", S.selectedBuilding == "terra-supply-depot") end
	UI.barracksChoice.Text = Localization.buildingShort("terra-barracks", S.selectedBuilding == "terra-barracks")
	UI.placeBuildBtn.Text = t("cmd.deploy")
	UI.backFromBuildBtn.Text = t("cmd.back")
	for _, entry in UI.trainButtons do entry.button.Text = Localization.unitShort(entry.unitId) end
	UI.trainCancelBtn.Text = t("cmd.cancel")
	UI.backFromTrainBtn.Text = t("cmd.back")
	if UI.ccTrainWorkerBtn then UI.ccTrainWorkerBtn.Text = Localization.unitShort("terra-worker") end
	if UI.ccCancelBtn then UI.ccCancelBtn.Text = t("cmd.cancel") end
	if UI.ccRallyBtn then UI.ccRallyBtn.Text = S.rallyMode and t("cmd.rallyActive") or t("cmd.rally") end
	if UI.raxRallyBtn then UI.raxRallyBtn.Text = S.rallyMode and t("cmd.rallyActive") or t("cmd.rally") end
	if Fn.refreshCommandCard then Fn.refreshCommandCard() end

	UI.mobBaseBtnCap.Text = t("mobile.quickBase")
	UI.mobArmyBtnCap.Text = t("mobile.quickArmy")
	UI.mobClearBtnCap.Text = t("mobile.quickClear")
	UI.mobBuildCcCap.Text = Localization.buildingName("terra-command-center")
	if UI.mobBuildDepCap then UI.mobBuildDepCap.Text = Localization.buildingName("terra-supply-depot") end
	UI.mobBuildBarCap.Text = Localization.buildingName("terra-barracks")
	for _, entry in UI.mobMedallionCaps do entry.label.Text = t(entry.key) end
	for _, entry in UI.mobTrainCaps do entry.label.Text = Localization.unitName(entry.unitId) end

	UI.matchEndModal.titleLabel.Text = t("match.completeTitle")
	UI.matchEndReturn.Text = t("match.returnToLobby")
	Fn.refreshSelectionPanel()
end

Localization.onLanguageChanged(refreshLocalizedText)

local function applyResponsiveLayout()
	local viewport = workspace.CurrentCamera.ViewportSize
	local rawTopSafe = getTopSafeOffset()

	-- Full Bidirectional Proportional Virtual-Canvas Scaling (Baseline 16:9 1280x720, smoothly scales UP to 2.2x on 1080p/1440p/4K AND DOWN to 0.42x on Studio small panes/phones!)
	local BASE_W = 1280
	local BASE_H = 720
	local uiScale = math.clamp(math.min(viewport.X / BASE_W, viewport.Y / BASE_H), 0.42, 2.2)
	S.uiScale = uiScale
	S.lobbyScale = uiScale

	-- 1. Battle.net Lobby 5 Screens & Lobby Modals (LobbyBackdrop stays 100% full-bleed behind LobbyScaledRoot)
	if UI.lobbyUiScale then
		UI.lobbyUiScale.Scale = uiScale
	end
	if UI.lobbyScaledRoot then
		UI.lobbyScaledRoot.Position = UDim2.fromScale(0, 0)
		UI.lobbyScaledRoot.Size = UDim2.fromScale(1 / uiScale, 1 / uiScale)
	end

	-- 2. PC In-Game HUD & In-Game Modals (PcHudRoot + PcHudUiScale; 3D raycast input & SelectionBox stay OUTSIDE with ZERO UIScale!)
	if UI.pcHudUiScale then
		UI.pcHudUiScale.Scale = uiScale
	end
	if UI.pcHudRoot then
		UI.pcHudRoot.Position = UDim2.fromScale(0, 0)
		UI.pcHudRoot.Size = UDim2.fromScale(1 / uiScale, 1 / uiScale)
	end

	-- 3. Shared Settings Modal (accessible in both Lobby & In-Game; uses dedicated InGameMenuScale)
	if UI.settingsModalScale then
		UI.settingsModalScale.Scale = uiScale
	end
	if UI.settingsModal and UI.settingsModal.backdrop then
		UI.settingsModal.backdrop.Position = UDim2.fromScale(0, 0)
		UI.settingsModal.backdrop.Size = UDim2.fromScale(1 / uiScale, 1 / uiScale)
	end

	local topSafe = math.ceil(rawTopSafe / uiScale)
	local headerHeight = 60 + topSafe

	UI.topBar.Size = UDim2.new(1, 0, 0, headerHeight)
	UI.headerContent.Position = UDim2.fromOffset(0, topSafe)
	UI.headerContent.Size = UDim2.new(1, 0, 0, 60)
	screenStage.Position = UDim2.fromOffset(10, headerHeight + 6)
	screenStage.Size = UDim2.new(1, -20, 1, -(headerHeight + 14))

	-- Keep every modal strictly clamped inside topbar-safe scaled viewport bounds (both X and Y)
	local modalSafeTop = math.max(math.ceil(44 / uiScale), topSafe + 8)
	local allModals = {
		UI.friendsModal,
		UI.profileModal,
		UI.settingsModal,
		UI.mapAdminModal,
		UI.passwordModal,
		UI.roomErrorModal,
		UI.waitingModal,
		UI.inGameMenuModal,
		UI.matchEndModal,
	}
	for _, modal in allModals do
		if modal and modal.safePadding then
			modal.safePadding.PaddingTop = UDim.new(0, modalSafeTop)
		end
	end

	local virtualW = viewport.X / uiScale
	local hasTitleLogo = AssetCatalog.getTitleLogo() ~= nil
	if virtualW < 740 then
		UI.logoBadge.Size = UDim2.fromOffset(if hasTitleLogo then 220 else 212, if hasTitleLogo then 48 else 46)
		UI.logoTitle.TextSize = 14
		UI.marqueePanel.Visible = false

		UI.bnetSidebar.Position = UDim2.fromOffset(0, 0)
		UI.bnetSidebar.Size = UDim2.new(0, 108, 1, 0)
		UI.channelChatPanel.Position = UDim2.fromOffset(116, 0)
		UI.channelChatPanel.Size = UDim2.new(1, -116, 1, 0)
		UI.rosterPanel.Visible = false

		UI.left.Position = UDim2.fromOffset(0, 30)
		UI.left.Size = UDim2.new(1, 0, 0.56, -30)
		UI.center.Position = UDim2.new(0, 0, 0.56, 6)
		UI.center.Size = UDim2.new(1, 0, 0.44, -56)
		UI.customActionBar.Position = UDim2.new(0, 0, 1, 0)
		UI.customActionBar.Size = UDim2.new(1, 0, 0, 42)

		UI.createFormPanel.Position = UDim2.fromOffset(0, 30)
		UI.createFormPanel.Size = UDim2.new(1, 0, 1, -80)
		UI.createRightPanel.Visible = false
		UI.createMiniChat.Visible = false
		UI.createActionBar.Position = UDim2.new(0, 0, 1, 0)
		UI.createActionBar.Size = UDim2.new(1, 0, 0, 42)
	elseif virtualW < 1100 then
		UI.logoBadge.Size = UDim2.fromOffset(if hasTitleLogo then 244 else 252, if hasTitleLogo then 52 else 50)
		UI.logoTitle.TextSize = 16
		UI.marqueePanel.Visible = true
		UI.marqueePanel.Position = UDim2.new(0, 268, 0.5, 0)
		UI.marqueePanel.Size = UDim2.new(1, -284, 0, 40)

		UI.bnetSidebar.Position = UDim2.fromOffset(0, 0)
		UI.bnetSidebar.Size = UDim2.new(0, 142, 1, 0)
		UI.rosterPanel.Visible = true
		UI.rosterPanel.Size = UDim2.new(0, 204, 1, 0)
		UI.channelChatPanel.Position = UDim2.fromOffset(152, 0)
		UI.channelChatPanel.Size = UDim2.new(1, -366, 1, 0)

		UI.left.Position = UDim2.fromOffset(0, 32)
		UI.left.Size = UDim2.new(0.62, -6, 1, -32)
		UI.center.Position = UDim2.new(0.62, 6, 0, 32)
		UI.center.Size = UDim2.new(0.38, -6, 1, -84)
		UI.customActionBar.Position = UDim2.new(0.62, 6, 1, 0)
		UI.customActionBar.Size = UDim2.new(0.38, -6, 0, 44)

		UI.createFormPanel.Position = UDim2.fromOffset(0, 32)
		UI.createFormPanel.Size = UDim2.new(0.60, -6, 0.68, -32)
		UI.createRightPanel.Visible = true
		UI.createRightPanel.Position = UDim2.new(0.60, 6, 0, 32)
		UI.createRightPanel.Size = UDim2.new(0.40, -6, 1, -84)
		UI.createMiniChat.Visible = true
		UI.createMiniChat.Position = UDim2.new(0, 0, 1, 0)
		UI.createMiniChat.Size = UDim2.new(0.60, -6, 0.32, -8)
		UI.createActionBar.Position = UDim2.new(0.60, 6, 1, 0)
		UI.createActionBar.Size = UDim2.new(0.40, -6, 0, 44)
	else
		UI.logoBadge.Size = UDim2.fromOffset(if hasTitleLogo then 260 else 286, if hasTitleLogo then 56 else 50)
		UI.logoTitle.TextSize = 18
		UI.marqueePanel.Visible = true
		UI.marqueePanel.Position = UDim2.new(0, 286, 0.5, 0)
		UI.marqueePanel.Size = UDim2.new(1, -302, 0, 44)

		UI.bnetSidebar.Position = UDim2.fromOffset(0, 0)
		UI.bnetSidebar.Size = UDim2.new(0, 174, 1, 0)
		UI.rosterPanel.Visible = true
		local rosterW = math.clamp(math.floor(virtualW * 0.25), 240, 320)
		UI.rosterPanel.Size = UDim2.new(0, rosterW, 1, 0)
		UI.channelChatPanel.Position = UDim2.fromOffset(184, 0)
		UI.channelChatPanel.Size = UDim2.new(1, -(194 + rosterW), 1, 0)

		UI.left.Position = UDim2.fromOffset(0, 32)
		UI.left.Size = UDim2.new(0.64, -6, 1, -32)
		UI.center.Position = UDim2.new(0.64, 6, 0, 32)
		UI.center.Size = UDim2.new(0.36, -6, 1, -84)
		UI.customActionBar.Position = UDim2.new(0.64, 6, 1, 0)
		UI.customActionBar.Size = UDim2.new(0.36, -6, 0, 44)

		UI.createFormPanel.Position = UDim2.fromOffset(0, 32)
		UI.createFormPanel.Size = UDim2.new(0.61, -6, 0.68, -32)
		UI.createRightPanel.Visible = true
		UI.createRightPanel.Position = UDim2.new(0.61, 6, 0, 32)
		UI.createRightPanel.Size = UDim2.new(0.39, -6, 1, -84)
		UI.createMiniChat.Visible = true
		UI.createMiniChat.Position = UDim2.new(0, 0, 1, 0)
		UI.createMiniChat.Size = UDim2.new(0.61, -6, 0.32, -8)
		UI.createActionBar.Position = UDim2.new(0.61, 6, 1, 0)
		UI.createActionBar.Size = UDim2.new(0.39, -6, 0, 44)
	end
end

workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	Fn.setDeviceLayout()
	applyResponsiveLayout()
end)

-- Start on Screen A: Battle.net Channel Lobby
Fn.switchLobbyScreen("channel")
Fn.setDeviceLayout()
applyResponsiveLayout()
