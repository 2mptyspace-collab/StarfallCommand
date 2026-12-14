local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")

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

local clientCommandSequence = 0
local clientSnapshotSequence = 0
local authoritativeSnapshot = nil

local function fireMatchAction(action)
	clientCommandSequence += 1
	action.sequence = clientCommandSequence
	MatchAction:FireServer(action)
end

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Localization = require(Shared:WaitForChild("Localization"))
local CommandSystem = require(Shared:WaitForChild("CommandSystem"))
local Synchronization = require(Shared:WaitForChild("Synchronization"))
local MapRegistry = require(Shared:WaitForChild("MapRegistry")).new()
local TerraUnits = require(Shared:WaitForChild("TerraUnits"))
local TerraEconomy = require(Shared:WaitForChild("TerraEconomy"))
local UITheme = require(script.Parent:WaitForChild("UITheme"))

local Colors = UITheme.Colors
local Fonts = UITheme.Fonts
local t = Localization.t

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
	local id = tostring(mapId or "LostCanyon")
	local mod = MapRegistry:get(id)
	if mod then
		return mod
	end
	return MapRegistry:get("LostCanyon")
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

-- Styled helper wrappers backed by UITheme (preserves clean declaration ergonomics)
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

-- ============================================================================
-- ROOT SCREENGUI
-- ============================================================================
local ui = Instance.new("ScreenGui")
ui.Name = "StarfallCommand"
ui.ResetOnSpawn = false
ui.IgnoreGuiInset = true
ui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ui.Parent = player:WaitForChild("PlayerGui")

local lobby = Instance.new("Frame")
lobby.Name = "Lobby"
lobby.Size = UDim2.fromScale(1, 1)
lobby.BackgroundColor3 = Colors.Void
lobby.BorderSizePixel = 0
lobby.Parent = ui

UITheme.createAtmosphericBackdrop(lobby)

-- Settings state
local edgeScrollEnabled = true
local combatFxEnabled = true

-- ============================================================================
-- TOP COMMAND HEADER (Classic Battle.net SF Console Bar)
-- ============================================================================
local topBar = UITheme.createPanel(lobby, {
	name = "TopBar",
	position = UDim2.fromScale(0, 0),
	size = UDim2.new(1, 0, 0, 74),
	backgroundColor = Colors.Slate,
	gradTop = Color3.fromHex("#131D2E"),
	gradBot = Color3.fromHex("#090E18"),
	strokeColor = Colors.BevelRim,
	cornerRadius = 0,
	accentColor = Colors.Cyan,
	zIndex = 5,
})

local headerContent = Instance.new("Frame")
headerContent.Name = "HeaderContent"
headerContent.Position = UDim2.fromOffset(0, 0)
headerContent.Size = UDim2.new(1, 0, 0, 72)
headerContent.BackgroundTransparency = 1
headerContent.Parent = topBar

local emblemHolder = Instance.new("Frame")
emblemHolder.Name = "TerranEmblem"
emblemHolder.AnchorPoint = Vector2.new(0, 0.5)
emblemHolder.Position = UDim2.new(0, 16, 0.5, 0)
emblemHolder.Size = UDim2.fromOffset(44, 44)
emblemHolder.BackgroundTransparency = 1
emblemHolder.Parent = headerContent
UITheme.createEmblem(emblemHolder, "TerranFederation", Colors.Cyan)

local logoTitle = UITheme.createLabel(headerContent, {
	name = "Logo",
	position = UDim2.fromOffset(70, 12),
	size = UDim2.fromOffset(290, 28),
	text = t("app.title"),
	font = Fonts.Display,
	textSize = 22,
	textColor = Colors.TextPrimary,
})
logoTitle.TextXAlignment = Enum.TextXAlignment.Left

local logoSubtitle = UITheme.createLabel(headerContent, {
	name = "LogoSubtitle",
	position = UDim2.fromOffset(70, 40),
	size = UDim2.fromOffset(310, 18),
	text = t("app.subtitle"),
	font = Fonts.SemiBold,
	textSize = 11,
	textColor = Colors.Cyan,
})

local statusDot = Instance.new("Frame")
statusDot.Name = "LiveStatusDot"
statusDot.AnchorPoint = Vector2.new(0, 0.5)
statusDot.Position = UDim2.new(0, 370, 0.5, 0)
statusDot.Size = UDim2.fromOffset(8, 8)
statusDot.BackgroundColor3 = Colors.Emerald
statusDot.BorderSizePixel = 0
statusDot.Parent = headerContent
Instance.new("UICorner", statusDot).CornerRadius = UDim.new(1, 0)

local statusText = UITheme.createLabel(headerContent, {
	name = "LiveStatusText",
	anchorPoint = Vector2.new(0, 0.5),
	position = UDim2.new(0, 384, 0.5, 0),
	size = UDim2.fromOffset(150, 18),
	text = t("header.online"),
	font = Fonts.SemiBold,
	textSize = 11,
	textColor = Colors.Emerald,
})

-- Right-side header controls
local playerCard = UITheme.createPanel(headerContent, {
	name = "PlayerCard",
	anchorPoint = Vector2.new(1, 0.5),
	position = UDim2.new(1, -244, 0.5, 0),
	size = UDim2.fromOffset(192, 46),
	backgroundColor = Colors.SteelDark,
	strokeColor = Colors.BevelRim,
	cornerRadius = 5,
})

local rankPip = Instance.new("Frame")
rankPip.AnchorPoint = Vector2.new(0, 0.5)
rankPip.Position = UDim2.new(0, 8, 0.5, 0)
rankPip.Size = UDim2.fromOffset(28, 28)
rankPip.BackgroundTransparency = 1
rankPip.Parent = playerCard
UITheme.createEmblem(rankPip, "RankCommander", Colors.Amber)

local playerName = UITheme.createLabel(playerCard, {
	name = "PlayerName",
	position = UDim2.fromOffset(42, 5),
	size = UDim2.new(1, -50, 0, 19),
	text = player.DisplayName,
	font = Fonts.Heading,
	textSize = 13,
	textColor = Colors.TextPrimary,
})
local playerSubLabel = UITheme.createLabel(playerCard, {
	name = "PlayerSub",
	position = UDim2.fromOffset(42, 24),
	size = UDim2.new(1, -50, 0, 16),
	text = t("header.commanderPrefix", {name = player.Name}),
	font = Fonts.Mono,
	textSize = 10,
	textColor = Colors.TextMuted,
})

-- Forward declare modal backdrops for header buttons
local profileModal
local settingsModal
local mapAdminModal

local profile = button(headerContent, "Profile", t("header.profile"), UDim2.new(1, -124, 0.5, 0), UDim2.fromOffset(108, 42), function()
	if profileModal then
		profileModal.backdrop.Visible = true
	end
end, "secondary")
profile.AnchorPoint = Vector2.new(1, 0.5)

local settings = button(headerContent, "Settings", t("header.settings"), UDim2.new(1, -12, 0.5, 0), UDim2.fromOffset(104, 42), function()
	if settingsModal then
		settingsModal.backdrop.Visible = true
	end
end, "secondary")
settings.AnchorPoint = Vector2.new(1, 0.5)

local mapAdminToggle = button(headerContent, "MapAdmin", t("header.adminMaps"), UDim2.new(1, -444, 0.5, 0), UDim2.fromOffset(118, 42), function()
	if mapAdminModal then
		mapAdminModal.backdrop.Visible = not mapAdminModal.backdrop.Visible
		if mapAdminModal.backdrop.Visible then
			MapAdminAction:FireServer({type = "Status"})
		end
	end
end, "amber")
mapAdminToggle.AnchorPoint = Vector2.new(1, 0.5)
mapAdminToggle.Visible = false

-- ============================================================================
-- MODALS (Dimmed Backdrop, Active = true, Beveled SF Dialogs)
-- ============================================================================

-- 1. Profile Modal
profileModal = UITheme.createModal(lobby, {
	name = "ProfileOverlay",
	title = t("profile.title"),
	size = UDim2.fromOffset(460, 320),
	accentColor = Colors.Cyan,
	zIndex = 28,
})
local profileSubtitleLabel: TextLabel
local profileRankBadge: TextLabel
local profileSummaryLabel: TextLabel
local closeProfBtn: TextButton
do
	local emblemBox = UITheme.createPanel(profileModal.body, {
		name = "ProfileEmblemBox",
		position = UDim2.fromOffset(0, 0),
		size = UDim2.fromOffset(96, 96),
		backgroundColor = Colors.Void,
		strokeColor = Colors.Amber,
	})
	UITheme.createEmblem(emblemBox, "RankCommander", Colors.Amber)

	UITheme.createLabel(profileModal.body, {
		position = UDim2.fromOffset(112, 6),
		size = UDim2.new(1, -112, 0, 26),
		text = player.DisplayName,
		font = Fonts.Display,
		textSize = 20,
		textColor = Colors.TextPrimary,
	})
	profileSubtitleLabel = UITheme.createLabel(profileModal.body, {
		position = UDim2.fromOffset(112, 34),
		size = UDim2.new(1, -112, 0, 20),
		text = t("profile.subtitle", {name = player.Name}),
		font = Fonts.SemiBold,
		textSize = 12,
		textColor = Colors.Cyan,
	})
	profileRankBadge = UITheme.createBadge(profileModal.body, {
		position = UDim2.fromOffset(112, 62),
		size = UDim2.fromOffset(132, 24),
		text = t("profile.rankBadge"),
		color = Colors.Amber,
	})

	local statCard = UITheme.createPanel(profileModal.body, {
		position = UDim2.fromOffset(0, 112),
		size = UDim2.new(1, 0, 0, 82),
		backgroundColor = Colors.Void,
		strokeColor = Colors.BevelRim,
	})
	profileSummaryLabel = UITheme.createLabel(statCard, {
		position = UDim2.fromOffset(12, 8),
		size = UDim2.new(1, -24, 1, -16),
		text = t("profile.summary"),
		font = Fonts.Body,
		textSize = 13,
		textColor = Colors.TextMuted,
		wrapped = true,
	})

	closeProfBtn = button(profileModal.footer, "CloseProfile", t("modal.close"), UDim2.new(1, -14, 0.5, 0), UDim2.fromOffset(128, 40), function()
		profileModal.backdrop.Visible = false
	end, "primary")
	closeProfBtn.AnchorPoint = Vector2.new(1, 0.5)
end

-- 2. Settings Modal (parented to ui so accessible from both Lobby and In-Game MENU)
settingsModal = UITheme.createModal(ui, {
	name = "SettingsOverlay",
	title = t("settings.title"),
	size = UDim2.fromOffset(520, 420),
	accentColor = Colors.Cyan,
	zIndex = 58,
})
local settingsLangLabel: TextLabel
local settingsLangBtn: TextButton
local settingsEdgeLabel: TextLabel
local edgeBtn: TextButton
local settingsFxLabel: TextLabel
local fxBtn: TextButton
local settingsControlsHeader: TextLabel
local settingsControlsBody: TextLabel
local closeSetBtn: TextButton
do
	local langRow = UITheme.createPanel(settingsModal.body, {
		position = UDim2.fromOffset(0, 0),
		size = UDim2.new(1, 0, 0, 48),
		backgroundColor = Colors.SteelDark,
	})
	settingsLangLabel = UITheme.createLabel(langRow, {
		position = UDim2.fromOffset(12, 0),
		size = UDim2.new(1, -140, 1, 0),
		text = t("settings.language"),
		font = Fonts.Heading,
		textSize = 13,
	})
	settingsLangBtn = button(langRow, "LanguageToggle", t("settings.languageValue"), UDim2.new(1, -10, 0.5, 0), UDim2.fromOffset(118, 32), function()
		local nextLang = if Localization.getLanguage() == "ko" then "en" else "ko"
		Localization.setLanguage(nextLang)
	end, "primary")
	settingsLangBtn.AnchorPoint = Vector2.new(1, 0.5)

	local edgeRow = UITheme.createPanel(settingsModal.body, {
		position = UDim2.fromOffset(0, 56),
		size = UDim2.new(1, 0, 0, 48),
		backgroundColor = Colors.SteelDark,
	})
	settingsEdgeLabel = UITheme.createLabel(edgeRow, {
		position = UDim2.fromOffset(12, 0),
		size = UDim2.new(1, -140, 1, 0),
		text = t("settings.edgeScroll"),
		font = Fonts.Heading,
		textSize = 13,
	})
	edgeBtn = button(edgeRow, "EdgeScrollToggle", t("settings.enabled"), UDim2.new(1, -10, 0.5, 0), UDim2.fromOffset(118, 32), function()
		edgeScrollEnabled = not edgeScrollEnabled
		edgeBtn.Text = edgeScrollEnabled and t("settings.enabled") or t("settings.disabled")
		UITheme.styleButton(edgeBtn, edgeScrollEnabled and "success" or "ghost")
	end, "success")
	edgeBtn.AnchorPoint = Vector2.new(1, 0.5)

	local fxRow = UITheme.createPanel(settingsModal.body, {
		position = UDim2.fromOffset(0, 112),
		size = UDim2.new(1, 0, 0, 48),
		backgroundColor = Colors.SteelDark,
	})
	settingsFxLabel = UITheme.createLabel(fxRow, {
		position = UDim2.fromOffset(12, 0),
		size = UDim2.new(1, -140, 1, 0),
		text = t("settings.combatFx"),
		font = Fonts.Heading,
		textSize = 13,
	})
	fxBtn = button(fxRow, "CombatFxToggle", t("settings.enabled"), UDim2.new(1, -10, 0.5, 0), UDim2.fromOffset(118, 32), function()
		combatFxEnabled = not combatFxEnabled
		fxBtn.Text = combatFxEnabled and t("settings.enabled") or t("settings.disabled")
		UITheme.styleButton(fxBtn, combatFxEnabled and "success" or "ghost")
	end, "success")
	fxBtn.AnchorPoint = Vector2.new(1, 0.5)

	local controlsCard = UITheme.createPanel(settingsModal.body, {
		position = UDim2.fromOffset(0, 170),
		size = UDim2.new(1, 0, 1, -170),
		backgroundColor = Colors.Void,
	})
	settingsControlsHeader = UITheme.createLabel(controlsCard, {
		position = UDim2.fromOffset(12, 8),
		size = UDim2.new(1, -24, 0, 20),
		text = t("settings.controlsHeader"),
		font = Fonts.SemiBold,
		textSize = 11,
		textColor = Colors.Cyan,
	})
	settingsControlsBody = UITheme.createLabel(controlsCard, {
		position = UDim2.fromOffset(12, 30),
		size = UDim2.new(1, -24, 1, -36),
		text = t("settings.controlsBody"),
		font = Fonts.Body,
		textSize = 12,
		textColor = Colors.TextMuted,
		wrapped = true,
		yAlign = Enum.TextYAlignment.Top,
	})

	closeSetBtn = button(settingsModal.footer, "CloseSettings", t("modal.done"), UDim2.new(1, -14, 0.5, 0), UDim2.fromOffset(128, 40), function()
		settingsModal.backdrop.Visible = false
	end, "primary")
	closeSetBtn.AnchorPoint = Vector2.new(1, 0.5)
end

-- 3. Admin Map Manager Modal (MapAdminOverlay)
mapAdminModal = UITheme.createModal(lobby, {
	name = "MapAdminOverlay",
	title = t("admin.title"),
	size = UDim2.fromOffset(640, 520),
	accentColor = Colors.Amber,
	zIndex = 32,
})
local mapAdminOverlay = mapAdminModal.backdrop

local mapIdBox = UITheme.createTextBox(mapAdminModal.body, {
	name = "MapId",
	position = UDim2.fromOffset(0, 0),
	size = UDim2.new(0.5, -6, 0, 38),
	placeholder = t("admin.mapIdPlaceholder"),
})
local mapNameBox = UITheme.createTextBox(mapAdminModal.body, {
	name = "MapName",
	position = UDim2.new(0.5, 6, 0, 0),
	size = UDim2.new(0.5, -6, 0, 38),
	placeholder = t("admin.mapNamePlaceholder"),
})
local mapDescription = UITheme.createTextBox(mapAdminModal.body, {
	name = "MapDescription",
	position = UDim2.fromOffset(0, 46),
	size = UDim2.new(1, 0, 0, 62),
	placeholder = t("admin.mapDescPlaceholder"),
	multiLine = true,
	wrapped = true,
	yAlign = Enum.TextYAlignment.Top,
})

local adminGrid = Instance.new("Frame")
adminGrid.Name = "AdminButtonGrid"
adminGrid.Position = UDim2.fromOffset(0, 118)
adminGrid.Size = UDim2.new(1, 0, 0, 198)
adminGrid.BackgroundTransparency = 1
adminGrid.Parent = mapAdminModal.body
local adminGridLayout = Instance.new("UIGridLayout")
adminGridLayout.CellSize = UDim2.new(0.32, 0, 0, 42)
adminGridLayout.CellPadding = UDim2.fromOffset(8, 8)
adminGridLayout.Parent = adminGrid

local adminButtons: {[string]: TextButton} = {}
local function adminActionBtn(name: string, key: string, style: string, callback)
	local b = button(adminGrid, name, t(key), UDim2.new(), UDim2.fromOffset(180, 42), callback, style)
	b.TextWrapped = true
	adminButtons[key] = b
	return b
end

adminActionBtn("Register", "admin.register", "primary", function()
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
adminActionBtn("Rename", "admin.rename", "secondary", function() MapAdminAction:FireServer({type = "Rename", mapId = mapIdBox.Text, name = mapNameBox.Text}) end)
adminActionBtn("Description", "admin.description", "secondary", function() MapAdminAction:FireServer({type = "Description", mapId = mapIdBox.Text, description = mapDescription.Text}) end)
adminActionBtn("Publish", "admin.publish", "success", function() MapAdminAction:FireServer({type = "Publish", mapId = mapIdBox.Text}) end)
adminActionBtn("Unpublish", "admin.unpublish", "secondary", function() MapAdminAction:FireServer({type = "Unpublish", mapId = mapIdBox.Text}) end)
adminActionBtn("Delete", "admin.delete", "danger", function() MapAdminAction:FireServer({type = "Delete", mapId = mapIdBox.Text}) end)
adminActionBtn("Clone", "admin.clone", "secondary", function() MapAdminAction:FireServer({type = "Clone", mapId = mapIdBox.Text}) end)
adminActionBtn("Version", "admin.version", "secondary", function() MapAdminAction:FireServer({type = "Rename", mapId = mapIdBox.Text, name = mapNameBox.Text}) end)
adminActionBtn("Preview", "admin.preview", "primary", function() MapAdminAction:FireServer({type = "Preview", mapId = mapIdBox.Text}) end)
adminActionBtn("SetDefault", "admin.setDefault", "amber", function() MapAdminAction:FireServer({type = "SetDefault", mapId = mapIdBox.Text}) end)

local adminStatusBox = UITheme.createPanel(mapAdminModal.body, {
	name = "AdminStatusBox",
	position = UDim2.fromOffset(0, 324),
	size = UDim2.new(1, 0, 1, -324),
	backgroundColor = Colors.Void,
	strokeColor = Colors.BevelRim,
})
local adminStatus = UITheme.createLabel(adminStatusBox, {
	name = "AdminStatus",
	position = UDim2.fromOffset(10, 6),
	size = UDim2.new(1, -20, 1, -12),
	text = t("admin.ready"),
	font = Fonts.SemiBold,
	textSize = 12,
	textColor = Colors.TextMuted,
	wrapped = true,
	yAlign = Enum.TextYAlignment.Top,
})

local closeAdminBtn = button(mapAdminModal.footer, "CloseAdmin", t("modal.close"), UDim2.new(1, -14, 0.5, 0), UDim2.fromOffset(128, 40), function()
	mapAdminOverlay.Visible = false
end, "secondary")
closeAdminBtn.AnchorPoint = Vector2.new(1, 0.5)

MapAdminUpdate.OnClientEvent:Connect(function(update)
	if typeof(update) ~= "table" then return end
	if update.type == "PublicMaps" then
		mapAdminToggle.Visible = update.isAdministrator == true
	elseif update.type == "Success" and update.action == "Status" then
		mapAdminToggle.Visible = true
	end
	if update.type == "Rejected" then
		adminStatus.TextColor3 = Colors.Crimson
		adminStatus.Text = t("admin.denied", {detail = Localization.localizeServerReason(update.error)})
	elseif update.type == "Loading" then
		adminStatus.TextColor3 = Colors.Amber
		adminStatus.Text = t("admin.loading", {detail = tostring(update.error)})
	elseif update.type == "Unavailable" then
		adminStatus.TextColor3 = Colors.Crimson
		adminStatus.Text = t("admin.unavailable", {detail = tostring(update.error)})
	elseif update.type == "Success" then
		adminStatus.TextColor3 = Colors.Emerald
		adminStatus.Text = t("admin.complete", {action = tostring(update.action)})
		if typeof(update.map) == "table" and type(update.map.MapId) == "string" then
			mapIdBox.Text = update.map.MapId
		end
	end
end)

-- ============================================================================
-- MAIN LOBBY WORKSPACE: LEFT (~63% BATTLE ROOM BROWSER) & RIGHT (~37% BRIEFING + PERSONNEL)
-- ============================================================================
local left = UITheme.createPanel(lobby, {
	name = "GameRooms",
	position = UDim2.fromOffset(14, 86),
	size = UDim2.new(0.63, -20, 0.76, -98),
	backgroundColor = Colors.Slate,
	accentColor = Colors.Cyan,
	brackets = true,
	clipsDescendants = true,
	zIndex = 2,
})

local _, roomsHeaderTitle, roomCountBadge = UITheme.createSectionHeader(left, {
	title = t("lobby.roomsHeader"),
	titleName = "RoomsTitle",
	pipColor = Colors.Cyan,
	badgeText = t("lobby.roomCount", {count = 0}),
	badgeName = "RoomCountBadge",
	badgeColor = Colors.Cyan,
})

-- Browser Toolbar
local browserToolbar = Instance.new("Frame")
browserToolbar.Name = "BrowserToolbar"
browserToolbar.Position = UDim2.fromOffset(12, 42)
browserToolbar.Size = UDim2.new(1, -24, 0, 38)
browserToolbar.BackgroundTransparency = 1
browserToolbar.Parent = left

local search = UITheme.createTextBox(browserToolbar, {
	name = "RoomSearch",
	position = UDim2.fromOffset(0, 0),
	size = UDim2.new(1, -244, 1, 0),
	placeholder = t("lobby.searchPlaceholder"),
})

local emptyOnly = false
local emptyFilter: TextButton
emptyFilter = button(browserToolbar, "EmptyOnly", t("lobby.allRooms"), UDim2.new(1, -236, 0, 0), UDim2.fromOffset(122, 38), function()
	emptyOnly = not emptyOnly
	emptyFilter.Text = emptyOnly and t("lobby.emptyOnly") or t("lobby.allRooms")
	UITheme.setButtonActive(emptyFilter, emptyOnly, "primary", "secondary")
	LobbyRefresh:FireServer({query = search.Text, emptyOnly = emptyOnly})
end, "secondary")

local refresh = button(browserToolbar, "Refresh", t("lobby.refresh"), UDim2.new(1, -106, 0, 0), UDim2.fromOffset(106, 38), function()
	LobbyRefresh:FireServer({query = search.Text, emptyOnly = emptyOnly})
end, "primary")

search.FocusLost:Connect(function(enterPressed)
	if enterPressed then
		LobbyRefresh:FireServer({query = search.Text, emptyOnly = emptyOnly})
	end
end)

-- Column Header Strip
local columnHeader = Instance.new("Frame")
columnHeader.Name = "RoomColumnHeader"
columnHeader.Position = UDim2.fromOffset(12, 88)
columnHeader.Size = UDim2.new(1, -24, 0, 26)
columnHeader.BackgroundColor3 = Colors.Void
columnHeader.BorderSizePixel = 0
columnHeader.Parent = left
Instance.new("UICorner", columnHeader).CornerRadius = UDim.new(0, 4)

local columnLabels: {[string]: TextLabel} = {}
local function colHead(key: string, xScale: number, wScale: number, xAlign: Enum.TextXAlignment?)
	columnLabels[key] = UITheme.createLabel(columnHeader, {
		position = UDim2.new(xScale, 8, 0, 0),
		size = UDim2.new(wScale, -12, 1, 0),
		text = t(key),
		font = Fonts.SemiBold,
		textSize = 11,
		textColor = Colors.TextMuted,
		xAlign = xAlign or Enum.TextXAlignment.Left,
	})
end
colHead("lobby.colRoomName", 0, 0.34)
colHead("lobby.colMap", 0.34, 0.20)
colHead("lobby.colMode", 0.54, 0.13)
colHead("lobby.colSlots", 0.67, 0.11, Enum.TextXAlignment.Center)
colHead("lobby.colStatus", 0.78, 0.10, Enum.TextXAlignment.Center)
colHead("lobby.colAction", 0.88, 0.12, Enum.TextXAlignment.Center)

local roomList = Instance.new("ScrollingFrame")
roomList.Name = "RoomList"
roomList.Position = UDim2.fromOffset(12, 120)
roomList.Size = UDim2.new(1, -24, 1, -132)
roomList.BackgroundTransparency = 1
roomList.BorderSizePixel = 0
roomList.ScrollBarThickness = 5
roomList.ScrollBarImageColor3 = Colors.BevelBright
roomList.AutomaticCanvasSize = Enum.AutomaticSize.Y
roomList.CanvasSize = UDim2.new(0, 0, 0, 0)
roomList.Parent = left
Instance.new("UIListLayout", roomList).Padding = UDim.new(0, 5)

-- Tactical Empty State inside Room Browser
local emptyState = UITheme.createPanel(left, {
	name = "RoomEmptyState",
	anchorPoint = Vector2.new(0.5, 0.5),
	position = UDim2.new(0.5, 0, 0.58, 0),
	size = UDim2.new(0.84, 0, 0, 196),
	backgroundColor = Colors.Void,
	backgroundTransparency = 0.2,
	strokeColor = Colors.BevelRim,
	zIndex = 3,
})

local emptyRadarBox = Instance.new("Frame")
emptyRadarBox.AnchorPoint = Vector2.new(0.5, 0)
emptyRadarBox.Position = UDim2.new(0.5, 0, 0, 14)
emptyRadarBox.Size = UDim2.fromOffset(54, 54)
emptyRadarBox.BackgroundTransparency = 1
emptyRadarBox.Parent = emptyState
UITheme.createEmblem(emptyRadarBox, "Radar", Colors.Cyan)

local emptyStateTitle = UITheme.createLabel(emptyState, {
	name = "EmptyStateTitle",
	position = UDim2.fromOffset(16, 74),
	size = UDim2.new(1, -32, 0, 22),
	text = t("lobby.emptyTitle"),
	font = Fonts.Heading,
	textSize = 14,
	textColor = Colors.TextPrimary,
	xAlign = Enum.TextXAlignment.Center,
})

local emptyStateDesc = UITheme.createLabel(emptyState, {
	name = "EmptyStateDesc",
	position = UDim2.fromOffset(20, 98),
	size = UDim2.new(1, -40, 0, 38),
	text = t("lobby.emptyDesc"),
	font = Fonts.Body,
	textSize = 12,
	textColor = Colors.TextMuted,
	xAlign = Enum.TextXAlignment.Center,
	wrapped = true,
})

-- Forward declare createOverlay & sync helper for empty state CTA
local createOverlay
local openCreateRoomModal: () -> ()

local emptyCreateCta = button(emptyState, "EmptyCreateCTA", t("lobby.emptyCreateCta"), UDim2.new(0.5, 0, 1, -14), UDim2.fromOffset(226, 40), function()
	if openCreateRoomModal then
		openCreateRoomModal()
	elseif createOverlay then
		createOverlay.Visible = true
	end
end, "amber")
emptyCreateCta.AnchorPoint = Vector2.new(0.5, 1)

-- ============================================================================
-- RIGHT COLUMN (~37%): TACTICAL BRIEFING + OPERATIONS + FRIENDS/PLAYERS
-- ============================================================================
local center = UITheme.createPanel(lobby, {
	name = "SelectedRoom",
	position = UDim2.new(0.63, 4, 0, 86),
	size = UDim2.new(0.37, -18, 0.50, -68),
	backgroundColor = Colors.Slate,
	accentColor = Colors.Amber,
	brackets = true,
	clipsDescendants = true,
	zIndex = 2,
})

local _, briefingHeaderTitle = UITheme.createSectionHeader(center, {
	title = t("lobby.briefingHeader"),
	pipColor = Colors.Amber,
})

local roomName = UITheme.createLabel(center, {
	name = "RoomName",
	position = UDim2.fromOffset(12, 38),
	size = UDim2.new(1, -24, 0, 24),
	text = t("lobby.noRoomSelected"),
	font = Fonts.Heading,
	textSize = 16,
	textColor = Colors.TextPrimary,
})

local preview = UITheme.createPanel(center, {
	name = "RoomPreview",
	position = UDim2.fromOffset(12, 66),
	size = UDim2.new(0.54, -14, 1, -166),
	backgroundColor = Colors.Void,
	strokeColor = Colors.BevelBright,
	gradient = false,
	clipsDescendants = true,
})
UITheme.renderMapPreview(preview, resolveMapModule("LostCanyon"))

local roomDetails = Instance.new("ScrollingFrame")
roomDetails.Name = "RoomDetails"
roomDetails.Position = UDim2.new(0.54, 4, 0, 66)
roomDetails.Size = UDim2.new(0.46, -16, 1, -166)
roomDetails.BackgroundTransparency = 1
roomDetails.BorderSizePixel = 0
roomDetails.ScrollBarThickness = 4
roomDetails.ScrollBarImageColor3 = Colors.BevelBright
roomDetails.AutomaticCanvasSize = Enum.AutomaticSize.Y
roomDetails.CanvasSize = UDim2.new(0, 0, 0, 0)
roomDetails.Parent = center
Instance.new("UIListLayout", roomDetails).Padding = UDim.new(0, 5)

local function addDetailChip(title: string, value: string, valueColor: Color3?)
	local chip = UITheme.createPanel(roomDetails, {
		name = "Detail_" .. title,
		size = UDim2.new(1, -4, 0, 38),
		backgroundColor = Colors.SteelDark,
		strokeColor = Colors.BevelRim,
		cornerRadius = 4,
	})
	UITheme.createLabel(chip, {
		position = UDim2.fromOffset(8, 3),
		size = UDim2.new(1, -16, 0, 14),
		text = title,
		font = Fonts.SemiBold,
		textSize = 10,
		textColor = Colors.TextMuted,
	})
	UITheme.createLabel(chip, {
		position = UDim2.fromOffset(8, 17),
		size = UDim2.new(1, -16, 0, 18),
		text = value,
		font = Fonts.Heading,
		textSize = 12,
		textColor = valueColor or Colors.TextPrimary,
	})
end

local function showDefaultBriefing()
	clearListItems(roomDetails)
	local featured = resolveMapModule("LostCanyon")
	UITheme.renderMapPreview(preview, featured)
	addDetailChip(t("lobby.featuredMap"), mapDisplayName(featured and featured.MapId or "LostCanyon"), Colors.Cyan)
	addDetailChip(t("lobby.maxPlayers"), t("lobby.maxPlayersVal", {count = featured and featured.MaxPlayers or 8}))
	addDetailChip(t("lobby.modesLabel"), "1:1 / 2:2 / 3:3 / 4:4 / " .. Localization.modeName("FFA"))
	addDetailChip(t("lobby.statusLabel"), t("lobby.selectOrCreate"), Colors.Amber)
end
showDefaultBriefing()

local selectedRoomId: string? = nil
local selectedRoomEntry: any = nil
local selectedPasswordPresent = false
local selectedHostUserId: number? = nil
local currentRoomsCache: {any} = {}
local lastRoomErrorState = false

-- Briefing Bottom Action Strip
local briefingActions = Instance.new("Frame")
briefingActions.Name = "BriefingActions"
briefingActions.AnchorPoint = Vector2.new(0, 1)
briefingActions.Position = UDim2.new(0, 12, 1, -10)
briefingActions.Size = UDim2.new(1, -24, 0, 86)
briefingActions.BackgroundTransparency = 1
briefingActions.Parent = center

-- Forward declare passwordOverlay for join callback
local passwordOverlay
local passwordInput

local join: TextButton
join = button(briefingActions, "JoinRoom", t("lobby.joinRoom"), UDim2.fromOffset(0, 0), UDim2.new(0.62, -4, 0, 38), function()
	if not selectedRoomId then
		join.Text = t("lobby.selectRoomFirst")
		return
	end
	if selectedPasswordPresent then
		passwordOverlay.Visible = true
		passwordInput.Text = ""
	else
		RoomAction:FireServer({type = "Join", id = selectedRoomId, password = ""})
	end
end, "primary")

local leave = button(briefingActions, "LeaveRoom", t("lobby.leaveRoom"), UDim2.new(0.62, 4, 0, 0), UDim2.new(0.38, -4, 0, 38), function()
	RoomAction:FireServer({type = "Leave"})
	join.Text = t("lobby.joinRoom")
end, "secondary")

local createRoomBtn = button(briefingActions, "CreateRoom", t("lobby.createRoom"), UDim2.fromOffset(0, 44), UDim2.new(1, 0, 0, 42), function()
	if openCreateRoomModal then
		openCreateRoomModal()
	elseif createOverlay then
		createOverlay.Visible = true
	end
end, "amber")
createRoomBtn.TextSize = 14

-- Personnel / Friends & Players Card (Right Column Lower Section)
local right = UITheme.createPanel(lobby, {
	name = "FriendsAndPlayers",
	position = UDim2.new(0.63, 4, 0.50, 26),
	size = UDim2.new(0.37, -18, 0.26, -38),
	backgroundColor = Colors.Slate,
	accentColor = Colors.Emerald,
	clipsDescendants = true,
	zIndex = 2,
})

local _, socialHeaderTitle, connected = UITheme.createSectionHeader(right, {
	title = t("lobby.socialHeader"),
	titleName = "SocialTitle",
	pipColor = Colors.Emerald,
	badgeText = t("lobby.connectedCount", {count = 0}),
	badgeName = "ConnectedCount",
	badgeColor = Colors.Emerald,
	badgeSize = UDim2.fromOffset(104, 20),
})

local socialList = Instance.new("ScrollingFrame")
socialList.Name = "SocialList"
socialList.Position = UDim2.fromOffset(10, 40)
socialList.Size = UDim2.new(1, -20, 1, -48)
socialList.BackgroundTransparency = 1
socialList.BorderSizePixel = 0
socialList.ScrollBarThickness = 4
socialList.ScrollBarImageColor3 = Colors.BevelBright
socialList.AutomaticCanvasSize = Enum.AutomaticSize.Y
socialList.CanvasSize = UDim2.new(0, 0, 0, 0)
socialList.Parent = right
Instance.new("UIListLayout", socialList).Padding = UDim.new(0, 5)

local function refreshSocial()
	local list = Players:GetPlayers()
	if connected then
		UITheme.setBadgeTone(connected, t("lobby.connectedCount", {count = #list}), Colors.Emerald)
	end
	clearListItems(socialList)
	for _, connectedPlayer in list do
		local isSelf = connectedPlayer == player
		local row = UITheme.createPanel(socialList, {
			name = "PlayerRow",
			size = UDim2.new(1, -4, 0, 36),
			backgroundColor = isSelf and Colors.RowSelected or Colors.RowBase,
			strokeColor = isSelf and Colors.Cyan or Colors.BevelRim,
			cornerRadius = 4,
			gradient = false,
		})
		local onlineDot = Instance.new("Frame")
		onlineDot.AnchorPoint = Vector2.new(0, 0.5)
		onlineDot.Position = UDim2.new(0, 10, 0.5, 0)
		onlineDot.Size = UDim2.fromOffset(7, 7)
		onlineDot.BackgroundColor3 = Colors.Emerald
		onlineDot.BorderSizePixel = 0
		onlineDot.Parent = row
		Instance.new("UICorner", onlineDot).CornerRadius = UDim.new(1, 0)

		UITheme.createLabel(row, {
			position = UDim2.fromOffset(24, 2),
			size = UDim2.new(1, -86, 0, 17),
			text = connectedPlayer.DisplayName,
			font = Fonts.Heading,
			textSize = 12,
			textColor = Colors.TextPrimary,
		})
		UITheme.createLabel(row, {
			position = UDim2.fromOffset(24, 18),
			size = UDim2.new(1, -86, 0, 15),
			text = "@" .. connectedPlayer.Name,
			font = Fonts.Mono,
			textSize = 10,
			textColor = Colors.TextMuted,
		})
		if isSelf then
			UITheme.createBadge(row, {
				anchorPoint = Vector2.new(1, 0.5),
				position = UDim2.new(1, -8, 0.5, 0),
				size = UDim2.fromOffset(44, 18),
				text = t("lobby.youBadge"),
				color = Colors.Cyan,
				textSize = 10,
			})
		end
	end
end

Players.PlayerAdded:Connect(refreshSocial)
Players.PlayerRemoving:Connect(refreshSocial)
refreshSocial()

-- ============================================================================
-- CREATE ROOM MODAL (CreateRoomOverlay)
-- ============================================================================
local createModal = UITheme.createModal(lobby, {
	name = "CreateRoomOverlay",
	title = t("create.title"),
	size = UDim2.fromOffset(640, 420),
	accentColor = Colors.Amber,
	zIndex = 24,
})
createOverlay = createModal.backdrop

local createFormLeft = Instance.new("Frame")
createFormLeft.Name = "CreateForm"
createFormLeft.Position = UDim2.fromOffset(0, 0)
createFormLeft.Size = UDim2.new(0.56, -8, 1, 0)
createFormLeft.BackgroundTransparency = 1
createFormLeft.Parent = createModal.body

local createPreviewBox = UITheme.createPanel(createModal.body, {
	name = "CreateMapPreview",
	position = UDim2.new(0.56, 8, 0, 20),
	size = UDim2.new(0.44, -8, 1, -24),
	backgroundColor = Colors.Void,
	strokeColor = Colors.BevelBright,
	gradient = false,
	clipsDescendants = true,
})
local createPreviewTitle = UITheme.createLabel(createModal.body, {
	position = UDim2.new(0.56, 8, 0, 0),
	size = UDim2.new(0.44, -8, 0, 18),
	text = t("create.mapPreview"),
	font = Fonts.SemiBold,
	textSize = 11,
	textColor = Colors.Cyan,
})

local createNameLabel = UITheme.createLabel(createFormLeft, {
	position = UDim2.fromOffset(0, 0),
	size = UDim2.new(1, 0, 0, 18),
	text = t("create.roomNameLabel"),
	font = Fonts.SemiBold,
	textSize = 11,
	textColor = Colors.TextMuted,
})
local createName = UITheme.createTextBox(createFormLeft, {
	name = "CreateName",
	position = UDim2.fromOffset(0, 20),
	size = UDim2.new(1, 0, 0, 38),
	placeholder = t("create.roomNamePlaceholder"),
})

local createVisCapLabel = UITheme.createLabel(createFormLeft, {
	position = UDim2.fromOffset(0, 66),
	size = UDim2.new(1, 0, 0, 18),
	text = t("create.visibilityCapacityLabel"),
	font = Fonts.SemiBold,
	textSize = 11,
	textColor = Colors.TextMuted,
})

local createVisibility = "public"
local createMap = "LostCanyon"
local createMode = "Standard"
local createMax = 8

local createPassword: TextBox
local syncCreatePasswordField: () -> ()

local visibilityButton: TextButton
visibilityButton = button(createFormLeft, "Visibility", t("create.public"), UDim2.fromOffset(0, 86), UDim2.new(0.48, 0, 0, 38), function()
	createVisibility = createVisibility == "public" and "private" or "public"
	visibilityButton.Text = createVisibility == "public" and t("create.public") or t("create.private")
	UITheme.styleButton(visibilityButton, createVisibility == "public" and "primary" or "amber")
	if syncCreatePasswordField then
		syncCreatePasswordField()
	end
end, "primary")

local maxButton: TextButton
maxButton = button(createFormLeft, "MaxPlayers", t("create.maxPlayersBtn", {count = 8}), UDim2.new(0.52, 0, 0, 86), UDim2.new(0.48, 0, 0, 38), function()
	local capacities = {2, 4, 6, 8}
	for index, capacity in capacities do
		if capacity == createMax then createMax = capacities[index + 1] or capacities[1]; break end
	end
	maxButton.Text = t("create.maxPlayersBtn", {count = createMax})
end, "secondary")

local createMapModeLabel = UITheme.createLabel(createFormLeft, {
	position = UDim2.fromOffset(0, 132),
	size = UDim2.new(1, 0, 0, 18),
	text = t("create.mapModeLabel"),
	font = Fonts.SemiBold,
	textSize = 11,
	textColor = Colors.TextMuted,
})

local mapButton: TextButton
mapButton = button(createFormLeft, "Map", mapDisplayName(createMap), UDim2.fromOffset(0, 152), UDim2.new(0.56, 0, 0, 38), function()
	local mapCycle = {"LostCanyon", "FastInfinite", "Plains2v2"}
	for index, mapId in mapCycle do
		if mapId == createMap then createMap = mapCycle[index + 1] or mapCycle[1]; break end
	end
	if createMap == "Plains2v2" then
		createMax = 4
		maxButton.Text = t("create.maxPlayersBtn", {count = 4})
	end
	mapButton.Text = mapDisplayName(createMap)
	UITheme.renderMapPreview(createPreviewBox, resolveMapModule(createMap))
end, "primary")

local modeButton: TextButton
modeButton = button(createFormLeft, "Mode", Localization.modeName(createMode), UDim2.new(0.58, 0, 0, 152), UDim2.new(0.42, 0, 0, 38), function()
	createMode = createMode == "Standard" and "Skirmish" or "Standard"
	modeButton.Text = Localization.modeName(createMode)
end, "secondary")

local createPasswordLabel = UITheme.createLabel(createFormLeft, {
	position = UDim2.fromOffset(0, 198),
	size = UDim2.new(1, 0, 0, 18),
	text = t("create.passwordLabel"),
	font = Fonts.SemiBold,
	textSize = 11,
	textColor = Colors.TextMuted,
})
createPassword = UITheme.createTextBox(createFormLeft, {
	name = "CreatePassword",
	position = UDim2.fromOffset(0, 218),
	size = UDim2.new(1, 0, 0, 36),
	placeholder = t("create.passwordPublicPlaceholder"),
	textEditable = false,
	textColor = Colors.TextDim,
	backgroundColor = Colors.SteelDark,
})

syncCreatePasswordField = function()
	if createVisibility == "private" then
		createPassword.TextEditable = true
		createPassword.PlaceholderText = t("create.passwordPrivatePlaceholder")
		createPassword.BackgroundColor3 = Colors.Void
		createPassword.TextColor3 = Colors.TextPrimary
	else
		-- Public rooms never require or transmit a password
		createPassword.Text = ""
		createPassword.TextEditable = false
		createPassword.PlaceholderText = t("create.passwordPublicPlaceholder")
		createPassword.BackgroundColor3 = Colors.SteelDark
		createPassword.TextColor3 = Colors.TextDim
	end
end
syncCreatePasswordField()

openCreateRoomModal = function()
	syncCreatePasswordField()
	UITheme.renderMapPreview(createPreviewBox, resolveMapModule(createMap))
	createOverlay.Visible = true
end

UITheme.renderMapPreview(createPreviewBox, resolveMapModule(createMap))

local cancelCreateButton = button(createModal.footer, "CancelCreate", t("modal.cancel"), UDim2.new(0, 16, 0.5, 0), UDim2.fromOffset(132, 42), function()
	createPassword.Text = ""
	createOverlay.Visible = false
end, "secondary")
cancelCreateButton.AnchorPoint = Vector2.new(0, 0.5)

-- Forward declare showRoomError for client-side private password validation
local showRoomError: (string, string?, boolean) -> ()

local confirmCreateButton = button(createModal.footer, "ConfirmCreate", t("create.confirm"), UDim2.new(1, -16, 0.5, 0), UDim2.fromOffset(172, 42), function()
	local outgoingPassword = ""
	if createVisibility == "private" then
		local trimmed = (createPassword.Text:match("^%s*(.-)%s*$") or "")
		if trimmed == "" then
			showRoomError(t("error.privatePasswordRequired"), "Create", true)
			return
		end
		if #trimmed < 4 or #trimmed > 32 then
			showRoomError(t("error.passwordLengthRange", {min = 4, max = 32}), "Create", true)
			return
		end
		outgoingPassword = trimmed
	end
	RoomAction:FireServer({
		type = "Create",
		name = createName.Text,
		password = outgoingPassword,
		visibility = createVisibility,
		maxPlayers = createMax,
		map = createMap,
		mode = createMode,
		waitingMode = if createMode == "Skirmish" then "FFA" elseif createMax == 2 then "1:1" elseif createMax == 4 then "2:2" elseif createMax == 6 then "3:3" else "4:4",
	})
	createPassword.Text = ""
	createOverlay.Visible = false
end, "amber")
confirmCreateButton.AnchorPoint = Vector2.new(1, 0.5)

-- ============================================================================
-- PASSWORD ENTRY MODAL (PasswordOverlay)
-- ============================================================================
local passwordModal = UITheme.createModal(lobby, {
	name = "PasswordOverlay",
	title = t("password.title"),
	size = UDim2.fromOffset(420, 210),
	accentColor = Colors.Cyan,
	zIndex = 26,
})
passwordOverlay = passwordModal.backdrop

passwordInput = UITheme.createTextBox(passwordModal.body, {
	name = "PasswordInput",
	position = UDim2.fromOffset(0, 10),
	size = UDim2.new(1, 0, 0, 42),
	placeholder = t("password.placeholder"),
})

local cancelPasswordButton = button(passwordModal.footer, "CancelPassword", t("modal.cancel"), UDim2.new(0, 16, 0.5, 0), UDim2.fromOffset(128, 40), function()
	passwordOverlay.Visible = false
end, "secondary")
cancelPasswordButton.AnchorPoint = Vector2.new(0, 0.5)

local confirmPasswordButton = button(passwordModal.footer, "ConfirmPassword", t("password.confirm"), UDim2.new(1, -16, 0.5, 0), UDim2.fromOffset(132, 40), function()
	if selectedRoomId then
		RoomAction:FireServer({type = "Join", id = selectedRoomId, password = passwordInput.Text})
	end
	passwordOverlay.Visible = false
	passwordInput.Text = ""
end, "primary")
confirmPasswordButton.AnchorPoint = Vector2.new(1, 0.5)

-- ============================================================================
-- ROOM ERROR OVERLAY (RoomErrorOverlay, ZIndex = 50)
-- ============================================================================
local roomErrorModal = UITheme.createModal(lobby, {
	name = "RoomErrorOverlay",
	title = t("roomError.title"),
	titleName = "RoomErrorTitle",
	titleColor = Color3.fromHex("#FCA5A5"),
	size = UDim2.fromOffset(540, 286),
	accentColor = Colors.Crimson,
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
roomErrorScroll.ScrollBarImageColor3 = Colors.Crimson
roomErrorScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
roomErrorScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
roomErrorScroll.Parent = roomErrorModal.body
Instance.new("UICorner", roomErrorScroll).CornerRadius = UDim.new(0, 5)
local errScrollStroke = Instance.new("UIStroke")
errScrollStroke.Color = Colors.CrimsonDim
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

local roomErrorClose = button(roomErrorModal.footer, "CloseRoomError", t("modal.close"), UDim2.new(1, -16, 0.5, 0), UDim2.fromOffset(148, 52), function()
	roomErrorOverlay.Visible = false
end, "danger")
roomErrorClose.AnchorPoint = Vector2.new(1, 0.5)

showRoomError = function(message: string, actionName: string?, openPopup: boolean)
	local reason = Localization.localizeServerReason(message)
	lastRoomErrorState = true
	roomName.Text = t("roomError.title")
	clearListItems(roomDetails)
	local errLabel = label(roomDetails, "Error", reason, UDim2.new(), UDim2.new(1, -6, 0, 54), 13, Color3.fromHex("#FCA5A5"))
	errLabel.TextWrapped = true
	errLabel.AutomaticSize = Enum.AutomaticSize.Y
	errLabel.TextXAlignment = Enum.TextXAlignment.Left
	errLabel.TextYAlignment = Enum.TextYAlignment.Top

	emptyStateTitle.Text = t("lobby.relayAlertTitle")
	emptyStateDesc.Text = reason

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

-- ============================================================================
-- BOTTOM CHANNEL CHAT CONSOLE (LobbyChat, ~24% height)
-- ============================================================================
local bottom = UITheme.createPanel(lobby, {
	name = "LobbyChat",
	anchorPoint = Vector2.new(0, 1),
	position = UDim2.new(0, 14, 1, -12),
	size = UDim2.new(1, -28, 0.24, -12),
	backgroundColor = Colors.Slate,
	accentColor = Colors.BevelBright,
	clipsDescendants = true,
	zIndex = 2,
})

local _, chatHeaderTitle, chatStatusBadge = UITheme.createSectionHeader(bottom, {
	title = t("lobby.chatHeader"),
	pipColor = Colors.Amber,
	badgeText = t("lobby.chatConnectingBadge"),
	badgeName = "ChatStatusBadge",
	badgeColor = Colors.Amber,
	badgeSize = UDim2.fromOffset(108, 20),
	height = 30,
})

local chatLog = Instance.new("ScrollingFrame")
chatLog.Name = "ChatLog"
chatLog.Position = UDim2.fromOffset(12, 34)
chatLog.Size = UDim2.new(1, -24, 1, -86)
chatLog.BackgroundColor3 = Colors.Void
chatLog.BorderSizePixel = 0
chatLog.ScrollBarThickness = 5
chatLog.ScrollBarImageColor3 = Colors.BevelBright
chatLog.AutomaticCanvasSize = Enum.AutomaticSize.Y
chatLog.CanvasSize = UDim2.new(0, 0, 0, 0)
chatLog.Parent = bottom
Instance.new("UICorner", chatLog).CornerRadius = UDim.new(0, 4)
local chatLogPad = Instance.new("UIPadding")
chatLogPad.PaddingLeft = UDim.new(0, 8)
chatLogPad.PaddingRight = UDim.new(0, 8)
chatLogPad.PaddingTop = UDim.new(0, 4)
chatLogPad.PaddingBottom = UDim.new(0, 4)
chatLogPad.Parent = chatLog
Instance.new("UIListLayout", chatLog).Padding = UDim.new(0, 3)

local chatBox = UITheme.createTextBox(bottom, {
	name = "ChatInput",
	anchorPoint = Vector2.new(0, 1),
	position = UDim2.new(0, 12, 1, -8),
	size = UDim2.new(1, -118, 0, 38),
	placeholder = t("lobby.chatConnectingPlaceholder"),
	textEditable = false,
})

local generalChannel: TextChannel? = nil
local chatUnavailable = false

local chatSendBtn = button(bottom, "ChatSend", t("lobby.chatSend"), UDim2.new(1, -12, 1, -8), UDim2.fromOffset(90, 38), function()
	if chatBox.Text ~= "" and generalChannel then
		generalChannel:SendAsync(chatBox.Text)
		chatBox.Text = ""
	end
end, "primary")
chatSendBtn.AnchorPoint = Vector2.new(1, 1)

chatBox.FocusLost:Connect(function(enterPressed)
	if enterPressed and chatBox.Text ~= "" and generalChannel then
		generalChannel:SendAsync(chatBox.Text)
		chatBox.Text = ""
	end
end)

local function appendChatMessage(log: Instance, message)
	local line = Instance.new("TextLabel")
	line.Size = UDim2.new(1, -6, 0, 20)
	line.AutomaticSize = Enum.AutomaticSize.Y
	line.BackgroundTransparency = 1
	line.TextWrapped = true
	line.TextXAlignment = Enum.TextXAlignment.Left
	line.TextColor3 = Colors.TextPrimary
	line.Font = Fonts.Body
	line.TextSize = 13
	line.RichText = true
	if message.TextSource then
		local author = Players:GetPlayerByUserId(message.TextSource.UserId)
		local nameStr = author and author.DisplayName or t("lobby.chatCommanderFallback")
		line.Text = string.format('<font color="#38BDF8"><b>[%s]</b></font> %s', nameStr, tostring(message.Text or ""))
	else
		local prefix = message.PrefixText and (message.PrefixText .. ": ") or ""
		line.Text = string.format('<font color="#F59E0B"><b>[%s]</b></font> %s%s', t("lobby.chatNetTag"), prefix, tostring(message.Text or ""))
	end
	line.Parent = log
	if log:IsA("ScrollingFrame") then
		log.CanvasPosition = Vector2.new(0, math.huge)
	end
end

-- ============================================================================
-- ROOM BROWSER POPULATION
-- ============================================================================
local function selectRoomEntry(entry)
	selectedRoomId = entry.id
	selectedRoomEntry = entry
	selectedPasswordPresent = (entry.hasPassword == true or entry.passwordPresent == true)
	selectedHostUserId = entry.hostUserId
	lastRoomErrorState = false
	roomName.Text = tostring(entry.name or t("lobby.unnamedRoom"))
	join.Text = t("lobby.joinRoom")

	local mapMod = resolveMapModule(entry.map)
	UITheme.renderMapPreview(preview, mapMod)

	clearListItems(roomDetails)
	local passwordLabel = selectedPasswordPresent and t("lobby.locked") or t("lobby.open")
	addDetailChip(t("lobby.detailMap"), mapDisplayName(entry.map), Colors.Cyan)
	addDetailChip(t("lobby.detailPlayers"), t("lobby.detailPlayersVal", {occupied = entry.occupied or 0, max = entry.maxPlayers or 8}))
	addDetailChip(t("lobby.detailHost"), tostring(entry.hostDisplayName or "-"), Colors.Amber)
	addDetailChip(t("lobby.detailMode"), Localization.modeName(entry.mode or "Standard"))
	addDetailChip(t("lobby.detailAccess"), Localization.statusName(entry.status or "waiting") .. " · " .. passwordLabel, selectedPasswordPresent and Colors.Amber or Colors.Emerald)

	if selectedHostUserId == player.UserId then
		button(roomDetails, "EditSettings", t("lobby.cycleHostSettings"), UDim2.new(), UDim2.new(1, -4, 0, 36), function()
			RoomAction:FireServer({
				type = "UpdateSettings",
				id = selectedRoomId,
				map = entry.map == "LostCanyon" and "FastInfinite" or "LostCanyon",
				mode = entry.mode == "Standard" and "Skirmish" or "Standard",
			})
		end, "secondary")
	end
end

local function renderRoomRows(roomsList: {any})
	clearListItems(roomList)
	local roomCount = 0
	for index, entry in roomsList do
		roomCount += 1
		local isSelected = selectedRoomId == entry.id
		local rowBg = if isSelected then Colors.RowSelected elseif index % 2 == 0 then Colors.RowAlt else Colors.RowBase

		local row = Instance.new("TextButton")
		row.Name = "Room"
		row.Size = UDim2.new(1, -4, 0, 48)
		row.BackgroundColor3 = rowBg
		row.BorderSizePixel = 0
		row.AutoButtonColor = false
		row.Text = ""
		row.Parent = roomList
		Instance.new("UICorner", row).CornerRadius = UDim.new(0, 4)

		local rowStroke = Instance.new("UIStroke")
		rowStroke.Color = isSelected and Colors.Cyan or Colors.BevelRim
		rowStroke.Thickness = isSelected and 1.5 or 1
		rowStroke.Transparency = isSelected and 0 or 0.4
		rowStroke.Parent = row

		if isSelected then
			local accentBar = Instance.new("Frame")
			accentBar.Name = "SelectedAccent"
			accentBar.Size = UDim2.new(0, 3, 1, -6)
			accentBar.Position = UDim2.fromOffset(2, 3)
			accentBar.BackgroundColor3 = Colors.Cyan
			accentBar.BorderSizePixel = 0
			accentBar.Parent = row
		end

		UITheme.createLabel(row, {
			position = UDim2.new(0, 12, 0, 6),
			size = UDim2.new(0.34, -14, 0, 19),
			text = tostring(entry.name or t("lobby.unnamedRoom")),
			font = Fonts.Heading,
			textSize = 13,
			textColor = Colors.TextPrimary,
		})
		UITheme.createLabel(row, {
			position = UDim2.new(0, 12, 0, 26),
			size = UDim2.new(0.34, -14, 0, 16),
			text = t("lobby.hostPrefix", {name = tostring(entry.hostDisplayName or "-")}),
			font = Fonts.SemiBold,
			textSize = 10,
			textColor = Colors.TextMuted,
		})

		UITheme.createLabel(row, {
			position = UDim2.new(0.34, 6, 0, 0),
			size = UDim2.new(0.20, -8, 1, 0),
			text = mapDisplayName(entry.map),
			font = Fonts.SemiBold,
			textSize = 12,
			textColor = Colors.Cyan,
		})

		UITheme.createLabel(row, {
			position = UDim2.new(0.54, 6, 0, 0),
			size = UDim2.new(0.13, -8, 1, 0),
			text = Localization.modeName(entry.mode or "Standard"),
			font = Fonts.SemiBold,
			textSize = 11,
			textColor = Colors.TextMuted,
		})

		local occ = tonumber(entry.occupied) or 0
		local maxP = tonumber(entry.maxPlayers) or 8
		UITheme.createBadge(row, {
			anchorPoint = Vector2.new(0.5, 0.5),
			position = UDim2.new(0.725, 0, 0.5, 0),
			size = UDim2.fromOffset(54, 22),
			text = string.format("%d/%d", occ, maxP),
			color = if occ >= maxP then Colors.Crimson else Colors.Cyan,
			textSize = 11,
		})

		local locked = (entry.hasPassword == true or entry.passwordPresent == true)
		UITheme.createBadge(row, {
			anchorPoint = Vector2.new(0.5, 0.5),
			position = UDim2.new(0.83, 0, 0.5, 0),
			size = UDim2.fromOffset(56, 22),
			text = locked and t("lobby.locked") or t("lobby.open"),
			color = locked and Colors.Amber or Colors.Emerald,
			textSize = 10,
		})

		local rowJoin = button(row, "QuickJoin", t("lobby.quickJoin"), UDim2.new(0.94, 0, 0.5, 0), UDim2.fromOffset(54, 30), function()
			selectRoomEntry(entry)
			if locked then
				passwordOverlay.Visible = true
				passwordInput.Text = ""
			else
				RoomAction:FireServer({type = "Join", id = entry.id, password = ""})
			end
		end, "primary")
		rowJoin.AnchorPoint = Vector2.new(0.5, 0.5)
		rowJoin.TextSize = 11

		row.MouseEnter:Connect(function()
			if selectedRoomId ~= entry.id then
				row.BackgroundColor3 = Colors.RowHover
			end
		end)
		row.MouseLeave:Connect(function()
			if selectedRoomId ~= entry.id then
				row.BackgroundColor3 = index % 2 == 0 and Colors.RowAlt or Colors.RowBase
			end
		end)
		row.Activated:Connect(function()
			selectRoomEntry(entry)
			renderRoomRows(currentRoomsCache)
		end)
	end

	if roomCountBadge then
		UITheme.setBadgeTone(roomCountBadge, t("lobby.roomCount", {count = roomCount}), roomCount > 0 and Colors.Cyan or Colors.TextMuted)
	end
	emptyState.Visible = roomCount == 0
end

RoomUpdate.OnClientEvent:Connect(function(state)
	if typeof(state) ~= "table" then return end
	local hasError = typeof(state.error) == "string" and state.error ~= ""
	local isPopupError = state.type == "RoomError" or (hasError and typeof(state.rooms) ~= "table")
	if hasError then
		showRoomError(state.error, state.action, isPopupError)
	elseif typeof(state.rooms) == "table" and not selectedRoomId and lastRoomErrorState then
		lastRoomErrorState = false
		roomName.Text = t("lobby.noRoomSelected")
		showDefaultBriefing()
	end
	if typeof(state.rooms) ~= "table" then
		return
	end
	if not hasError then
		emptyStateTitle.Text = t("lobby.emptyTitle")
		emptyStateDesc.Text = t("lobby.emptyDesc")
	end
	currentRoomsCache = state.rooms
	renderRoomRows(state.rooms)
end)

-- ============================================================================
-- PRE-MATCH WAITING ROOM OVERHAUL (Tactical Deployment Briefing)
-- ============================================================================
local waitingModal = UITheme.createModal(lobby, {
	name = "WaitingRoom",
	title = t("waiting.title"),
	size = UDim2.fromOffset(920, 620),
	accentColor = Colors.Cyan,
	headerHeight = 52,
	footerHeight = 64,
	zIndex = 30,
})
local waiting = waitingModal.backdrop

local waitingModeBadge = UITheme.createBadge(waitingModal.header, {
	name = "WaitingMode",
	anchorPoint = Vector2.new(1, 0.5),
	position = UDim2.new(1, -56, 0.5, 0),
	size = UDim2.fromOffset(260, 26),
	text = t("waiting.modeMapBadge", {mode = "4:4", map = mapDisplayName("LostCanyon")}),
	color = Colors.Amber,
	textSize = 11,
})
local waitingModeLabel = waitingModeBadge

-- Left Column (~58%): Team & Slot Deployment Grid + Team/Race Controls
local waitingLeft = Instance.new("Frame")
waitingLeft.Name = "WaitingLeft"
waitingLeft.Position = UDim2.fromOffset(0, 0)
waitingLeft.Size = UDim2.new(0.58, -8, 1, 0)
waitingLeft.BackgroundTransparency = 1
waitingLeft.Parent = waitingModal.body

local slotFrame = UITheme.createPanel(waitingLeft, {
	name = "SlotList",
	position = UDim2.fromOffset(0, 0),
	size = UDim2.new(1, 0, 1, -110),
	backgroundColor = Colors.Void,
	strokeColor = Colors.BevelRim,
	clipsDescendants = true,
})
local slotScroll = Instance.new("ScrollingFrame")
slotScroll.Name = "SlotScroll"
slotScroll.Position = UDim2.fromOffset(6, 6)
slotScroll.Size = UDim2.new(1, -12, 1, -12)
slotScroll.BackgroundTransparency = 1
slotScroll.BorderSizePixel = 0
slotScroll.ScrollBarThickness = 4
slotScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
slotScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
slotScroll.Parent = slotFrame
Instance.new("UIListLayout", slotScroll).Padding = UDim.new(0, 5)

local slotLabels = {}
for index = 1, 8 do
	local row = UITheme.createPanel(slotScroll, {
		name = "Slot" .. tostring(index),
		size = UDim2.new(1, -4, 0, 44),
		backgroundColor = Colors.RowBase,
		strokeColor = Colors.BevelRim,
		cornerRadius = 4,
		gradient = false,
		layoutOrder = index,
	})

	local teamStrip = Instance.new("Frame")
	teamStrip.Name = "TeamAccent"
	teamStrip.Position = UDim2.fromOffset(2, 4)
	teamStrip.Size = UDim2.new(0, 4, 1, -8)
	teamStrip.BackgroundColor3 = index <= 4 and Colors.Team1 or Colors.Team2
	teamStrip.BorderSizePixel = 0
	teamStrip.Parent = row
	Instance.new("UICorner", teamStrip).CornerRadius = UDim.new(0, 2)

	local slotNum = UITheme.createLabel(row, {
		position = UDim2.fromOffset(12, 0),
		size = UDim2.fromOffset(24, 44),
		text = string.format("0%d", index),
		font = Fonts.Mono,
		textSize = 12,
		textColor = Colors.TextMuted,
	})
	slotNum.TextXAlignment = Enum.TextXAlignment.Center

	local text = UITheme.createLabel(row, {
		name = "SlotText",
		position = UDim2.fromOffset(40, 2),
		size = UDim2.new(1, -206, 0, 22),
		text = t("waiting.emptySlot"),
		font = Fonts.Heading,
		textSize = 13,
		textColor = Colors.TextPrimary,
	})

	local subText = UITheme.createLabel(row, {
		name = "SlotSub",
		position = UDim2.fromOffset(40, 23),
		size = UDim2.new(1, -206, 0, 17),
		text = t("waiting.awaitingSlot"),
		font = Fonts.SemiBold,
		textSize = 10,
		textColor = Colors.TextMuted,
	})

	local readyBadge = UITheme.createBadge(row, {
		name = "ReadyBadge",
		anchorPoint = Vector2.new(1, 0.5),
		position = UDim2.new(1, -74, 0.5, 0),
		size = UDim2.fromOffset(78, 22),
		text = t("waiting.badgeStandby"),
		color = Colors.TextDim,
		textSize = 10,
	})

	local kick = button(row, "Kick", t("waiting.kick"), UDim2.new(1, -8, 0.5, 0), UDim2.fromOffset(58, 30), function() end, "danger")
	kick.AnchorPoint = Vector2.new(1, 0.5)
	kick.TextSize = 11
	kick.Visible = false
	kick.Activated:Connect(function()
		local targetUserId = kick:GetAttribute("TargetUserId")
		local waitingRoomId = waiting:GetAttribute("RoomId")
		if typeof(targetUserId) == "number" and waitingRoomId then
			RoomAction:FireServer({type = "Kick", id = waitingRoomId, targetUserId = targetUserId})
		end
	end)

	slotLabels[index] = {
		row = row,
		teamStrip = teamStrip,
		text = text,
		subText = subText,
		readyBadge = readyBadge,
		kick = kick,
	}
end

-- Deployment Team & Faction Controls below slots
local deployControls = UITheme.createPanel(waitingLeft, {
	name = "DeployControls",
	anchorPoint = Vector2.new(0, 1),
	position = UDim2.new(0, 0, 1, 0),
	size = UDim2.new(1, 0, 0, 102),
	backgroundColor = Colors.SteelDark,
	strokeColor = Colors.BevelRim,
})

local raceLabel = UITheme.createLabel(deployControls, {
	name = "RaceChoices",
	position = UDim2.fromOffset(10, 6),
	size = UDim2.new(1, -20, 0, 18),
	text = t("waiting.raceChoices"),
	font = Fonts.SemiBold,
	textSize = 10,
	textColor = Colors.TextMuted,
})

local team1Btn = button(deployControls, "Team1", t("waiting.team1"), UDim2.fromOffset(10, 30), UDim2.fromOffset(102, 52), function()
	local waitingRoomId = waiting:GetAttribute("RoomId")
	if waitingRoomId then RoomAction:FireServer({type = "SetTeam", id = waitingRoomId, team = 1}) end
end, "primary")

local team2Btn = button(deployControls, "Team2", t("waiting.team2Cycle"), UDim2.fromOffset(118, 30), UDim2.fromOffset(124, 52), function()
	local waitingRoomId = waiting:GetAttribute("RoomId")
	if waitingRoomId then
		if waiting:GetAttribute("Mode") == "FFA" then
			local currentTeam = waiting:GetAttribute("SelfTeam") or 1
			local nextTeam = currentTeam >= 8 and 1 or currentTeam + 1
			waiting:SetAttribute("SelfTeam", nextTeam)
			RoomAction:FireServer({type = "SetTeam", id = waitingRoomId, team = nextTeam})
		else
			RoomAction:FireServer({type = "SetTeam", id = waitingRoomId, team = 2})
		end
	end
end, "secondary")

local selectTerraBtn = button(deployControls, "SelectTerra", t("waiting.selectTerra"), UDim2.fromOffset(248, 30), UDim2.new(1, -258, 0, 52), function()
	local waitingRoomId = waiting:GetAttribute("RoomId")
	if waitingRoomId then RoomAction:FireServer({type = "SetRace", id = waitingRoomId, race = "Terra Federation"}) end
end, "primary")

-- Right Column (~42%): 2D Map Preview + Host Controls + Room Chat
local waitingRight = Instance.new("Frame")
waitingRight.Name = "WaitingRight"
waitingRight.Position = UDim2.new(0.58, 8, 0, 0)
waitingRight.Size = UDim2.new(0.42, -8, 1, 0)
waitingRight.BackgroundTransparency = 1
waitingRight.Parent = waitingModal.body

local waitingMapPreview = UITheme.createPanel(waitingRight, {
	name = "WaitingMapPreview",
	position = UDim2.fromOffset(0, 0),
	size = UDim2.new(1, 0, 0, 210),
	backgroundColor = Colors.Void,
	strokeColor = Colors.BevelBright,
	gradient = false,
	clipsDescendants = true,
})
UITheme.renderMapPreview(waitingMapPreview, resolveMapModule("LostCanyon"))

local waitingSummaryBar = UITheme.createPanel(waitingRight, {
	name = "WaitingSummary",
	position = UDim2.fromOffset(0, 218),
	size = UDim2.new(1, 0, 0, 54),
	backgroundColor = Colors.SteelDark,
})
local waitingReadySummary = UITheme.createLabel(waitingSummaryBar, {
	position = UDim2.fromOffset(10, 4),
	size = UDim2.new(1, -20, 0, 18),
	text = t("waiting.deployStatus", {ready = 0, occupied = 0}),
	font = Fonts.SemiBold,
	textSize = 11,
	textColor = Colors.Cyan,
})

local hostMap = button(waitingSummaryBar, "HostMap", t("waiting.hostMap", {map = mapDisplayName("LostCanyon")}), UDim2.fromOffset(10, 24), UDim2.new(0.54, -14, 0, 24), function()
	local waitingRoomId = waiting:GetAttribute("RoomId")
	if waitingRoomId then
		local mapCycle = {"LostCanyon", "FastInfinite", "Plains2v2"}
		local nextMap = "LostCanyon"
		for index, mapId in mapCycle do
			if mapId == waiting:GetAttribute("Map") then nextMap = mapCycle[index + 1] or mapCycle[1]; break end
		end
		RoomAction:FireServer({type = "ChangeMap", id = waitingRoomId, map = nextMap})
	end
end, "secondary")
hostMap.TextSize = 11
hostMap.Visible = false

local hostMode = button(waitingSummaryBar, "HostMode", t("waiting.hostMode", {mode = "4:4"}), UDim2.new(0.54, 4, 0, 24), UDim2.new(0.46, -14, 0, 24), function()
	local waitingRoomId = waiting:GetAttribute("RoomId")
	if waitingRoomId then
		local modes = if waiting:GetAttribute("Map") == "Plains2v2"
			then {"2:2"}
			else {"1:1", "2:2", "3:3", "4:4", "FFA"}
		local current = waiting:GetAttribute("Mode") or "4:4"
		local nextMode = "1:1"
		for index, mode in modes do
			if mode == current then nextMode = modes[index + 1] or modes[1]; break end
		end
		RoomAction:FireServer({type = "ChangeMode", id = waitingRoomId, mode = nextMode})
	end
end, "secondary")
hostMode.TextSize = 11
hostMode.Visible = false

-- Integrated Waiting Room Chat
local waitingChatPanel = UITheme.createPanel(waitingRight, {
	name = "WaitingChatPanel",
	position = UDim2.fromOffset(0, 280),
	size = UDim2.new(1, 0, 1, -280),
	backgroundColor = Colors.Void,
})
local waitingChatLog = Instance.new("ScrollingFrame")
waitingChatLog.Name = "WaitingChatLog"
waitingChatLog.Position = UDim2.fromOffset(8, 8)
waitingChatLog.Size = UDim2.new(1, -16, 1, -56)
waitingChatLog.BackgroundTransparency = 1
waitingChatLog.BorderSizePixel = 0
waitingChatLog.ScrollBarThickness = 4
waitingChatLog.AutomaticCanvasSize = Enum.AutomaticSize.Y
waitingChatLog.CanvasSize = UDim2.new(0, 0, 0, 0)
waitingChatLog.Parent = waitingChatPanel
Instance.new("UIListLayout", waitingChatLog).Padding = UDim.new(0, 2)

local waitingChatBox = UITheme.createTextBox(waitingChatPanel, {
	name = "WaitingChatInput",
	anchorPoint = Vector2.new(0, 1),
	position = UDim2.new(0, 8, 1, -8),
	size = UDim2.new(1, -16, 0, 38),
	placeholder = t("waiting.chatConnecting"),
	textEditable = false,
})
waitingChatBox.FocusLost:Connect(function(enterPressed)
	if enterPressed and waitingChatBox.Text ~= "" and generalChannel then
		generalChannel:SendAsync(waitingChatBox.Text)
		waitingChatBox.Text = ""
	end
end)

-- Waiting Room Footer Controls
local closeWaitingBtn = button(waitingModal.footer, "CloseWaiting", t("waiting.leave"), UDim2.new(0, 16, 0.5, 0), UDim2.fromOffset(142, 46), function()
	waiting.Visible = false
end, "secondary")
closeWaitingBtn.AnchorPoint = Vector2.new(0, 0.5)

local waitingReadyText = false
local readyButton: TextButton
readyButton = button(waitingModal.footer, "Ready", t("waiting.ready"), UDim2.new(1, -248, 0.5, 0), UDim2.fromOffset(152, 46), function()
	local waitingRoomId = waiting:GetAttribute("RoomId")
	local ready = not (waiting:GetAttribute("Ready") == true)
	waiting:SetAttribute("Ready", ready)
	waitingReadyText = ready
	readyButton.Text = ready and t("waiting.readyDone") or t("waiting.ready")
	UITheme.styleButton(readyButton, ready and "success" or "primary")
	if waitingRoomId then RoomAction:FireServer({type = "SetReady", id = waitingRoomId, ready = ready}) end
end, "primary")
readyButton.AnchorPoint = Vector2.new(1, 0.5)

local hostStart = button(waitingModal.footer, "HostStart", t("waiting.startMatch"), UDim2.new(1, -16, 0.5, 0), UDim2.fromOffset(220, 46), function()
	local waitingRoomId = waiting:GetAttribute("RoomId")
	if waitingRoomId then RoomAction:FireServer({type = "Start", id = waitingRoomId}) end
end, "amber")
hostStart.AnchorPoint = Vector2.new(1, 0.5)
hostStart.TextSize = 15
hostStart.Visible = false

-- TextChatService Non-Blocking Channel Discovery
local function refreshChatStatusText()
	if generalChannel then
		chatBox.PlaceholderText = t("lobby.chatInputPlaceholder")
		waitingChatBox.PlaceholderText = t("waiting.chatPlaceholder")
		if chatStatusBadge then
			UITheme.setBadgeTone(chatStatusBadge, t("lobby.chatConnectedBadge"), Colors.Emerald)
		end
	elseif chatUnavailable then
		chatBox.PlaceholderText = t("lobby.chatUnavailablePlaceholder")
		waitingChatBox.PlaceholderText = t("waiting.chatUnavailable")
		if chatStatusBadge then
			UITheme.setBadgeTone(chatStatusBadge, t("lobby.chatUnavailableBadge"), Colors.Crimson)
		end
	else
		chatBox.PlaceholderText = t("lobby.chatConnectingPlaceholder")
		waitingChatBox.PlaceholderText = t("waiting.chatConnecting")
		if chatStatusBadge then
			UITheme.setBadgeTone(chatStatusBadge, t("lobby.chatConnectingBadge"), Colors.Amber)
		end
	end
end

local function bindGeneralChannel(channel: TextChannel)
	if generalChannel == channel then return end
	generalChannel = channel
	chatUnavailable = false
	chatBox.TextEditable = true
	waitingChatBox.TextEditable = true
	refreshChatStatusText()
	channel.MessageReceived:Connect(function(message)
		appendChatMessage(chatLog, message)
		appendChatMessage(waitingChatLog, message)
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
		if child.Name == "TextChannels" then
			watchTextChannels(child)
		end
	end)
end
task.delay(8, function()
	if not generalChannel then
		chatUnavailable = true
		refreshChatStatusText()
		warn("Starfall chat unavailable: TextChatService.TextChannels.RBXGeneral was not ready after 8 seconds")
	end
end)

local lastWaitingState: any = nil

local function applyWaitingRoom(state)
	if typeof(state.waitingRoom) ~= "table" then
		waiting.Visible = false
		lastWaitingState = nil
		return
	end
	lastWaitingState = state
	local waitingRoom = state.waitingRoom
	waiting.Visible = true
	waiting:SetAttribute("RoomId", waitingRoom.roomId)
	waiting:SetAttribute("Map", waitingRoom.map)
	waiting:SetAttribute("Mode", waitingRoom.mode)

	local mapDisp = mapDisplayName(waitingRoom.map)
	local modeDisp = Localization.modeName(waitingRoom.mode)
	UITheme.setBadgeTone(waitingModeLabel, t("waiting.modeMapBadge", {mode = modeDisp, map = mapDisp}), Colors.Amber)
	hostMap.Text = t("waiting.hostMap", {map = mapDisp})
	hostMode.Text = t("waiting.hostMode", {mode = modeDisp})
	UITheme.renderMapPreview(waitingMapPreview, resolveMapModule(waitingRoom.map))

	local isHost = waitingRoom.hostUserId == player.UserId
	hostMap.Visible = isHost
	hostMode.Visible = isHost
	hostStart.Visible = isHost

	local occupiedCount = 0
	local readyCount = 0
	for index = 1, 8 do
		local slot = waitingRoom.slots and waitingRoom.slots[index]
		local slotView = slotLabels[index]
		slotView.kick.Text = t("waiting.kick")
		if typeof(slot) == "table" and slot.state ~= "empty" then
			occupiedCount += 1
			if slot.ready then readyCount += 1 end
			local isSlotHost = slot.userId == waitingRoom.hostUserId
			local hostMark = isSlotHost and t("waiting.hostTag") or ""
			local teamNum = tonumber(slot.team) or 1
			local slotDisplayName = if slot.state == "ai" then t("waiting.aiCommander") else tostring(slot.name or t("lobby.chatCommanderFallback"))
			slotView.teamStrip.BackgroundColor3 = teamNum == 1 and Colors.Team1 or Colors.Team2
			slotView.text.Text = slotDisplayName .. hostMark
			slotView.text.TextColor3 = Colors.TextPrimary
			slotView.subText.Text = t("waiting.slotSub", {
				race = Localization.factionName(slot.race or "Terra Federation"),
				team = t("waiting.teamLabel", {num = teamNum}),
			})
			UITheme.setBadgeTone(slotView.readyBadge, slot.ready and t("waiting.badgeReady") or t("waiting.badgeStandby"), slot.ready and Colors.Emerald or Colors.Amber)
			slotView.kick.Visible = isHost and slot.userId ~= player.UserId
			slotView.kick:SetAttribute("TargetUserId", slot.userId)
			if slot.userId == player.UserId then
				waiting:SetAttribute("Ready", slot.ready == true)
				waiting:SetAttribute("SelfTeam", teamNum)
				readyButton.Text = slot.ready and t("waiting.readyDone") or t("waiting.ready")
				UITheme.styleButton(readyButton, slot.ready and "success" or "primary")
			end
		elseif typeof(slot) == "table" and slot.state == "closed" then
			slotView.teamStrip.BackgroundColor3 = Colors.BevelRim
			slotView.text.Text = t("waiting.closedSlot")
			slotView.text.TextColor3 = Colors.TextDim
			slotView.subText.Text = t("waiting.awaitingSlot")
			UITheme.setBadgeTone(slotView.readyBadge, t("waiting.closedSlot"), Colors.TextDim)
			slotView.kick.Visible = false
		else
			slotView.teamStrip.BackgroundColor3 = Colors.BevelRim
			slotView.text.Text = t("waiting.emptySlot")
			slotView.text.TextColor3 = Colors.TextDim
			slotView.subText.Text = t("waiting.awaitingSlot")
			UITheme.setBadgeTone(slotView.readyBadge, t("waiting.badgeEmpty"), Colors.TextDim)
			slotView.kick.Visible = false
		end
	end
	waitingReadySummary.Text = t("waiting.deployStatus", {ready = readyCount, occupied = occupiedCount})
end

RoomUpdate.OnClientEvent:Connect(function(state)
	if typeof(state) == "table" and typeof(state.waitingRoom) == "table" then
		applyWaitingRoom(state)
	elseif typeof(state) == "table" and state.type == "MatchStarting" then
		waitingModeLabel.Text = t("waiting.matchStarting")
		hostStart.Text = t("waiting.launching")
	elseif typeof(state) == "table" and state.type == "Kicked" then
		waiting.Visible = false
		waitingModeLabel.Text = t("waiting.kicked")
	end
end)

LobbyRefresh:FireServer({query = "", emptyOnly = false})

-- ============================================================================
-- IN-GAME RTS TACTICAL HUD OVERHAUL (Classic StarCraft 3-Part Console)
-- ============================================================================
local matchUi = Instance.new("Frame")
matchUi.Name = "MatchInterface"
matchUi.Position = UDim2.fromScale(0, 0)
matchUi.Size = UDim2.fromScale(1, 1)
matchUi.BackgroundTransparency = 1
matchUi.BorderSizePixel = 0
matchUi.Visible = false
matchUi.ZIndex = 40
matchUi.Parent = ui

-- Top-Left Compact Tactical Match Pill (Map Name, Match Timer MM:SS, Mode)
local matchInfoPill = UITheme.createPanel(matchUi, {
	name = "MatchInfoPill",
	position = UDim2.fromOffset(14, 52),
	size = UDim2.fromOffset(264, 42),
	backgroundColor = Colors.Slate,
	accentColor = Colors.Cyan,
	zIndex = 42,
})
local matchMapLabel = UITheme.createLabel(matchInfoPill, {
	name = "MatchMapName",
	position = UDim2.fromOffset(12, 4),
	size = UDim2.new(1, -110, 0, 18),
	text = mapDisplayName("LostCanyon"),
	font = Fonts.Heading,
	textSize = 13,
	textColor = Colors.TextPrimary,
})
local matchModePill = UITheme.createLabel(matchInfoPill, {
	name = "MatchModeTag",
	position = UDim2.fromOffset(12, 22),
	size = UDim2.new(1, -110, 0, 15),
	text = t("hud.modePill", {mode = "4:4"}),
	font = Fonts.SemiBold,
	textSize = 10,
	textColor = Colors.TextMuted,
})
local matchTimerLabel = UITheme.createBadge(matchInfoPill, {
	name = "MatchTimer",
	anchorPoint = Vector2.new(1, 0.5),
	position = UDim2.new(1, -10, 0.5, 0),
	size = UDim2.fromOffset(66, 26),
	text = "00:00",
	color = Colors.Cyan,
	textSize = 13,
})
matchTimerLabel.Font = Fonts.Mono

-- Top-Center Notification / Telemetry Banner (PanFeedback)
local panBanner = UITheme.createPanel(matchUi, {
	name = "PanBanner",
	anchorPoint = Vector2.new(0.5, 0),
	position = UDim2.new(0.5, 0, 0, 52),
	size = UDim2.fromOffset(320, 34),
	backgroundColor = Colors.Void,
	backgroundTransparency = 0.18,
	strokeColor = Colors.BevelRim,
	zIndex = 43,
})
local panFeedback = UITheme.createLabel(panBanner, {
	name = "PanFeedback",
	position = UDim2.fromOffset(10, 0),
	size = UDim2.new(1, -20, 1, 0),
	text = t("hud.commandOnline"),
	font = Fonts.SemiBold,
	textSize = 12,
	textColor = Colors.Cyan,
	xAlign = Enum.TextXAlignment.Center,
})

-- Top-Right Classic StarCraft Resource & Supply Bar + Surrender/Menu
local resourcesPanel = UITheme.createPanel(matchUi, {
	name = "Resources",
	anchorPoint = Vector2.new(1, 0),
	position = UDim2.new(1, -14, 0, 52),
	size = UDim2.fromOffset(486, 42),
	backgroundColor = Colors.Slate,
	accentColor = Colors.Amber,
	zIndex = 42,
})

local function makeResourceChip(xOffset: number, width: number, emblemKind: string, labelKey: string, initVal: string, color: Color3)
	local chip = Instance.new("Frame")
	chip.Position = UDim2.fromOffset(xOffset, 5)
	chip.Size = UDim2.fromOffset(width, 32)
	chip.BackgroundColor3 = Colors.Void
	chip.BorderSizePixel = 0
	chip.Parent = resourcesPanel
	Instance.new("UICorner", chip).CornerRadius = UDim.new(0, 4)
	local st = Instance.new("UIStroke")
	st.Color = Colors.BevelRim
	st.Thickness = 1
	st.Parent = chip

	local iconBox = Instance.new("Frame")
	iconBox.AnchorPoint = Vector2.new(0, 0.5)
	iconBox.Position = UDim2.new(0, 5, 0.5, 0)
	iconBox.Size = UDim2.fromOffset(18, 18)
	iconBox.BackgroundTransparency = 1
	iconBox.Parent = chip
	UITheme.createEmblem(iconBox, emblemKind, color)

	local cap = UITheme.createLabel(chip, {
		position = UDim2.fromOffset(26, 2),
		size = UDim2.new(1, -30, 0, 11),
		text = t(labelKey),
		font = Fonts.SemiBold,
		textSize = 9,
		textColor = Colors.TextMuted,
		xAlign = Enum.TextXAlignment.Right,
	})
	local val = UITheme.createLabel(chip, {
		position = UDim2.fromOffset(26, 13),
		size = UDim2.new(1, -30, 0, 17),
		text = initVal,
		font = Fonts.Mono,
		textSize = 13,
		textColor = color,
		xAlign = Enum.TextXAlignment.Right,
	})
	return val, st, cap
end

local mineralValLabel, _, mineralCapLabel = makeResourceChip(8, 96, "Minerals", "hud.minerals", "500", Colors.Cyan)
local gasValLabel, _, gasCapLabel = makeResourceChip(110, 88, "Gas", "hud.gas", "150", Colors.Emerald)
local supplyValLabel, supplyStroke, supplyCapLabel = makeResourceChip(204, 112, "Supply", "hud.supply", "0/200", Colors.TextPrimary)

-- Hidden summary label for compatibility diagnostics
local resourceLabel = UITheme.createLabel(resourcesPanel, {
	name = "ResourceText",
	size = UDim2.fromOffset(1, 1),
	text = t("hud.resourceSummary", {mineral = 500, gas = 150, supply = 0, max = 200}),
})
resourceLabel.Visible = false

local surrenderButton = button(resourcesPanel, "Surrender", t("hud.surrender"), UDim2.new(1, -78, 0.5, 0), UDim2.fromOffset(76, 30), function()
	fireMatchAction({type = "Surrender"})
end, "danger")
surrenderButton.AnchorPoint = Vector2.new(1, 0.5)
surrenderButton.TextSize = 11

local menuToggleButton = button(resourcesPanel, "MatchMenuBtn", t("hud.menu"), UDim2.new(1, -8, 0.5, 0), UDim2.fromOffset(62, 30), function()
	settingsModal.backdrop.Visible = true
end, "secondary")
menuToggleButton.AnchorPoint = Vector2.new(1, 0.5)
menuToggleButton.TextSize = 11

-- Selection Box Marquee
local selectionBox = Instance.new("Frame")
selectionBox.Name = "SelectionBox"
selectionBox.Position = UDim2.fromOffset(0, 0)
selectionBox.Size = UDim2.fromOffset(1, 1)
selectionBox.BackgroundColor3 = Colors.Cyan
selectionBox.BackgroundTransparency = 0.78
selectionBox.BorderSizePixel = 0
selectionBox.Visible = false
selectionBox.ZIndex = 44
selectionBox.Parent = matchUi
local selBoxStroke = Instance.new("UIStroke")
selBoxStroke.Color = Colors.Cyan
selBoxStroke.Thickness = 1.5
selBoxStroke.Parent = selectionBox

-- ============================================================================
-- BOTTOM 3-SECTION TERRAN METALLIC CONSOLE (Minimap | Unit Wireframe | 3x3 Command Card)
-- ============================================================================
local bottomConsole = UITheme.createPanel(matchUi, {
	name = "BottomConsole",
	anchorPoint = Vector2.new(0.5, 1),
	position = UDim2.new(0.5, 0, 1, -8),
	size = UDim2.new(1, -16, 0, 198),
	backgroundColor = Colors.Slate,
	gradTop = Color3.fromHex("#182538"),
	gradBot = Color3.fromHex("#090F1A"),
	strokeColor = Colors.BevelBright,
	strokeThickness = 1.5,
	accentColor = Colors.Cyan,
	brackets = true,
	zIndex = 41,
})

-- Match runtime state
local cameraPosition = Vector2.new(0, 0)
local cameraZoom = 1
local mapSize = 220
local activeMapMetadata: any = resolveMapModule("LostCanyon")
local matchClockStart = 0
local selectedEntities: {BasePart} = {}
local gestureOwner = nil
local attackMode = false
local moveMode = false
local selectMode = false
local boxSelecting = false
local boxStart = Vector2.zero
local deviceMode = "pc"
local touchPoints: {[InputObject]: Vector2} = {}
local touchStarts: {[InputObject]: Vector2} = {}
local pinchDistance = nil
local minimapDragging = false
local matchCamera = workspace.CurrentCamera
local lastProductionQueueId: string? = nil
local selectedBuilding = "terra-command-center"

local function activeTouchCount()
	local count = 0
	for _ in touchPoints do count += 1 end
	return count
end

local function raycastPoint(screenPosition: Vector2)
	local ray = matchCamera:ViewportPointToRay(screenPosition.X, screenPosition.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local matchFolder = workspace:FindFirstChild("StarfallMatch")
	if not matchFolder then
		return ray.Origin
	end
	params.FilterDescendantsInstances = {matchFolder}
	local hit = workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
	if hit then
		return hit.Position
	end
	return ray.Origin + ray.Direction.Unit * 100
end

local function clampCamera()
	local clamped = CommandSystem.clampMapPosition(Vector3.new(cameraPosition.X, 0, cameraPosition.Y), mapSize)
	cameraPosition = Vector2.new(clamped.X, clamped.Z)
end

-- SECTION 1 (LEFT): TACTICAL MINIMAP
local minimap = UITheme.createPanel(bottomConsole, {
	name = "Minimap",
	position = UDim2.fromOffset(8, 8),
	size = UDim2.fromOffset(182, 182),
	backgroundColor = Colors.Void,
	strokeColor = Colors.BevelBright,
	clipsDescendants = true,
	zIndex = 42,
})

local minimapHeader = Instance.new("Frame")
minimapHeader.Name = "MinimapHeader"
minimapHeader.Size = UDim2.new(1, 0, 0, 22)
minimapHeader.BackgroundColor3 = Colors.SteelDark
minimapHeader.BorderSizePixel = 0
minimapHeader.ZIndex = 43
minimapHeader.Parent = minimap

local minimapTitleLabel = UITheme.createLabel(minimapHeader, {
	name = "MinimapLabel",
	position = UDim2.fromOffset(8, 0),
	size = UDim2.new(1, -56, 1, 0),
	text = t("hud.minimapTitle"),
	font = Fonts.SemiBold,
	textSize = 10,
	textColor = Colors.Cyan,
	zIndex = 44,
})

local pingBtn = button(minimapHeader, "MinimapPing", t("hud.ping"), UDim2.new(1, -4, 0.5, 0), UDim2.fromOffset(42, 16), function()
	local pos = Vector3.new(cameraPosition.X, 0, cameraPosition.Y)
	fireMatchAction({type = "Ping", position = pos})
end, "primary")
pingBtn.AnchorPoint = Vector2.new(1, 0.5)
pingBtn.TextSize = 9
pingBtn.ZIndex = 45

local minimapCanvas = Instance.new("Frame")
minimapCanvas.Name = "MinimapCanvas"
minimapCanvas.Position = UDim2.fromOffset(2, 24)
minimapCanvas.Size = UDim2.new(1, -4, 1, -26)
minimapCanvas.BackgroundColor3 = Color3.fromHex("#09131C")
minimapCanvas.BorderSizePixel = 0
minimapCanvas.ClipsDescendants = true
minimapCanvas.Active = true
minimapCanvas.ZIndex = 43
minimapCanvas.Parent = minimap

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
	local w = activeMapMetadata and activeMapMetadata.MapSize and tonumber(activeMapMetadata.MapSize.Width) or mapSize
	local l = activeMapMetadata and activeMapMetadata.MapSize and tonumber(activeMapMetadata.MapSize.Length) or mapSize
	cameraPosition = Vector2.new((u - 0.5) * w, (v - 0.5) * l)
	clampCamera()
end

minimapCanvas.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		minimapDragging = true
		panCameraFromMinimap(Vector2.new(input.Position.X, input.Position.Y))
	end
end)
minimapCanvas.InputChanged:Connect(function(input)
	if minimapDragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
		panCameraFromMinimap(Vector2.new(input.Position.X, input.Position.Y))
	end
end)
minimapCanvas.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		minimapDragging = false
	end
end)

-- SECTION 2 (CENTER): UNIT / BUILDING TACTICAL STATUS & WIREFRAME PANEL
local selectionPanel = UITheme.createPanel(bottomConsole, {
	name = "SelectionPanel",
	position = UDim2.fromOffset(198, 8),
	size = UDim2.new(1, -468, 1, -16),
	backgroundColor = Colors.Void,
	strokeColor = Colors.BevelRim,
	clipsDescendants = true,
	zIndex = 42,
})

local function hpColorForRatio(ratio: number): Color3
	if ratio > 0.65 then
		return Colors.Emerald
	elseif ratio > 0.30 then
		return Colors.Amber
	end
	return Colors.Crimson
end

local refreshSelectionPanel: () -> ()

refreshSelectionPanel = function()
	clearListItems(selectionPanel)

	-- Prune destroyed entities
	for i = #selectedEntities, 1, -1 do
		if not selectedEntities[i] or not selectedEntities[i].Parent then
			table.remove(selectedEntities, i)
		end
	end

	local count = #selectedEntities
	if count == 0 then
		-- Standby Terran insignia + controls legend
		local standbyBox = Instance.new("Frame")
		standbyBox.AnchorPoint = Vector2.new(0, 0.5)
		standbyBox.Position = UDim2.new(0, 18, 0.5, 0)
		standbyBox.Size = UDim2.fromOffset(66, 66)
		standbyBox.BackgroundTransparency = 1
		standbyBox.Parent = selectionPanel
		UITheme.createEmblem(standbyBox, "TerranFederation", Colors.Cyan)

		UITheme.createLabel(selectionPanel, {
			position = UDim2.fromOffset(98, 36),
			size = UDim2.new(1, -112, 0, 22),
			text = t("hud.standbyTitle"),
			font = Fonts.Heading,
			textSize = 14,
			textColor = Colors.Cyan,
		})
		local legendText = if deviceMode == "pc"
			then t("hud.standbyPc")
			else t("hud.standbyTouch")
		UITheme.createLabel(selectionPanel, {
			position = UDim2.fromOffset(98, 64),
			size = UDim2.new(1, -112, 0, 74),
			text = legendText,
			font = Fonts.Body,
			textSize = 11,
			textColor = Colors.TextMuted,
			wrapped = true,
			yAlign = Enum.TextYAlignment.Top,
		})
		return
	end

	if count == 1 then
		local entity = selectedEntities[1]
		local kind = tostring(entity:GetAttribute("Kind") or entity.Name)
		local unitId = entity:GetAttribute("UnitId")
		local isBuilding = entity:GetAttribute("Building") == true
		local hp = tonumber(entity:GetAttribute("Health")) or 0
		local maxHp = math.max(1, tonumber(entity:GetAttribute("MaxHealth")) or 100)
		local ratio = math.clamp(hp / maxHp, 0, 1)
		local hpCol = hpColorForRatio(ratio)

		local unitSpec = if type(unitId) == "string" then TerraUnits.get(unitId) else TerraUnits.getByName(kind)
		local buildingSpec = if isBuilding and type(unitId) == "string" then TerraEconomy.getBuilding(unitId) else nil

		-- Left Portrait / Wireframe Box
		local portraitFrame = UITheme.createPanel(selectionPanel, {
			name = "PortraitBox",
			position = UDim2.fromOffset(12, 12),
			size = UDim2.fromOffset(112, 156),
			backgroundColor = Colors.SteelDark,
			strokeColor = hpCol,
			strokeThickness = 1.5,
		})
		local emblemInner = Instance.new("Frame")
		emblemInner.Position = UDim2.fromOffset(6, 6)
		emblemInner.Size = UDim2.new(1, -12, 0, 108)
		emblemInner.BackgroundTransparency = 1
		emblemInner.Parent = portraitFrame
		UITheme.createEmblem(emblemInner, tostring(unitId or kind), hpCol)

		-- HP Bar under wireframe
		local hpBarBg = Instance.new("Frame")
		hpBarBg.Position = UDim2.fromOffset(8, 120)
		hpBarBg.Size = UDim2.new(1, -16, 0, 10)
		hpBarBg.BackgroundColor3 = Colors.Void
		hpBarBg.BorderSizePixel = 0
		hpBarBg.Parent = portraitFrame
		Instance.new("UICorner", hpBarBg).CornerRadius = UDim.new(0, 3)

		local hpFill = Instance.new("Frame")
		hpFill.Size = UDim2.fromScale(ratio, 1)
		hpFill.BackgroundColor3 = hpCol
		hpFill.BorderSizePixel = 0
		hpFill.Parent = hpBarBg
		Instance.new("UICorner", hpFill).CornerRadius = UDim.new(0, 3)

		UITheme.createLabel(portraitFrame, {
			position = UDim2.fromOffset(6, 134),
			size = UDim2.new(1, -12, 0, 16),
			text = string.format("%d / %d HP", math.floor(hp), math.floor(maxHp)),
			font = Fonts.Mono,
			textSize = 11,
			textColor = hpCol,
			xAlign = Enum.TextXAlignment.Center,
		})

		-- Right Tactical Info
		local displayKindName = if isBuilding
			then Localization.buildingName(unitId or kind)
			else Localization.unitName(unitId or kind)
		UITheme.createLabel(selectionPanel, {
			position = UDim2.fromOffset(138, 12),
			size = UDim2.new(1, -150, 0, 24),
			text = displayKindName,
			font = Fonts.Display,
			textSize = 17,
			textColor = Colors.TextPrimary,
		})

		local classTag = if isBuilding
			then t("hud.structureTag")
			elseif unitSpec then t("hud.unitTag", {
				unitType = Localization.unitTypeName(unitSpec.UnitType or "Ground"),
				armor = Localization.armorClassName(unitSpec.ArmorClass or "Light"),
			})
			else t("hud.unitTagSimple")
		UITheme.createLabel(selectionPanel, {
			position = UDim2.fromOffset(138, 36),
			size = UDim2.new(1, -150, 0, 16),
			text = classTag,
			font = Fonts.SemiBold,
			textSize = 10,
			textColor = Colors.Cyan,
		})

		-- Stat Chips
		local statRow = Instance.new("Frame")
		statRow.Position = UDim2.fromOffset(138, 58)
		statRow.Size = UDim2.new(1, -150, 0, 42)
		statRow.BackgroundTransparency = 1
		statRow.Parent = selectionPanel
		local statLayout = Instance.new("UIListLayout", statRow)
		statLayout.FillDirection = Enum.FillDirection.Horizontal
		statLayout.Padding = UDim.new(0, 6)

		local function statChip(k: string, v: string)
			local c = UITheme.createPanel(statRow, {
				size = UDim2.fromOffset(66, 40),
				backgroundColor = Colors.SteelDark,
				cornerRadius = 4,
			})
			UITheme.createLabel(c, {
				position = UDim2.fromOffset(4, 3),
				size = UDim2.new(1, -8, 0, 13),
				text = k,
				font = Fonts.SemiBold,
				textSize = 9,
				textColor = Colors.TextMuted,
				xAlign = Enum.TextXAlignment.Center,
			})
			UITheme.createLabel(c, {
				position = UDim2.fromOffset(4, 17),
				size = UDim2.new(1, -8, 0, 18),
				text = v,
				font = Fonts.Heading,
				textSize = 13,
				textColor = Colors.TextPrimary,
				xAlign = Enum.TextXAlignment.Center,
			})
		end

		if unitSpec then
			statChip(t("hud.statAtk"), tostring(unitSpec.Attack))
			statChip(t("hud.statArm"), tostring(unitSpec.Defense))
			statChip(t("hud.statRng"), tostring(unitSpec.AttackRange))
			statChip(t("hud.statSpd"), tostring(unitSpec.MoveSpeed))
		elseif buildingSpec then
			statChip(t("hud.statArm"), "20")
			statChip(t("hud.statSup"), "+" .. tostring(buildingSpec.Supply or 0))
			statChip(t("hud.statCost"), tostring(buildingSpec.Cost))
			statChip(t("hud.statTime"), tostring(buildingSpec.BuildTime) .. "s")
		else
			statChip(t("hud.statArm"), "20")
			statChip(t("hud.statStatus"), t("hud.statusActive"))
		end

		-- Current Order & Active Progress Bar
		local cmdState = tostring(entity:GetAttribute("CommandState") or "standby")
		if entity:GetAttribute("Gathering") == true then
			cmdState = "gathering"
		end
		UITheme.createBadge(selectionPanel, {
			position = UDim2.fromOffset(138, 108),
			size = UDim2.fromOffset(180, 22),
			text = t("hud.orderBadge", {order = Localization.statusName(cmdState)}),
			color = Colors.Amber,
			textSize = 10,
		})

		local prodActive = entity:GetAttribute("ProductionActive") == true
		local prodProgress = tonumber(entity:GetAttribute("ProductionProgress"))
		local buildProgress = tonumber(entity:GetAttribute("ConstructionProgress"))
		local queueSize = tonumber(entity:GetAttribute("ProductionQueueSize")) or 0

		if prodActive or (buildProgress and buildProgress > 0 and buildProgress < 1) then
			local pct = math.clamp(prodActive and (prodProgress or 0) or (buildProgress or 0), 0, 1)
			local progLabel = prodActive
				and t("hud.trainingProgress", {pct = math.floor(pct * 100), queue = math.max(1, queueSize)})
				or t("hud.buildingProgress", {pct = math.floor(pct * 100)})
			UITheme.createLabel(selectionPanel, {
				position = UDim2.fromOffset(138, 136),
				size = UDim2.new(1, -150, 0, 14),
				text = progLabel,
				font = Fonts.SemiBold,
				textSize = 10,
				textColor = Colors.Cyan,
			})
			local barBg = Instance.new("Frame")
			barBg.Position = UDim2.fromOffset(138, 152)
			barBg.Size = UDim2.new(1, -154, 0, 10)
			barBg.BackgroundColor3 = Colors.SteelDark
			barBg.BorderSizePixel = 0
			barBg.Parent = selectionPanel
			Instance.new("UICorner", barBg).CornerRadius = UDim.new(0, 3)

			local barFill = Instance.new("Frame")
			barFill.Size = UDim2.fromScale(pct, 1)
			barFill.BackgroundColor3 = Colors.Cyan
			barFill.BorderSizePixel = 0
			barFill.Parent = barBg
			Instance.new("UICorner", barFill).CornerRadius = UDim.new(0, 3)
		end
		return
	end

	-- Multi-Selection Tactical Tile Grid (2 - 12 units)
	UITheme.createLabel(selectionPanel, {
		position = UDim2.fromOffset(12, 8),
		size = UDim2.new(1, -24, 0, 18),
		text = t("hud.squadSelected", {count = count}),
		font = Fonts.SemiBold,
		textSize = 11,
		textColor = Colors.Cyan,
	})

	local grid = Instance.new("Frame")
	grid.Position = UDim2.fromOffset(12, 30)
	grid.Size = UDim2.new(1, -24, 1, -38)
	grid.BackgroundTransparency = 1
	grid.Parent = selectionPanel
	local gl = Instance.new("UIGridLayout", grid)
	gl.CellSize = UDim2.fromOffset(64, 64)
	gl.CellPadding = UDim2.fromOffset(6, 6)

	for _, entity in selectedEntities do
		local kind = tostring(entity:GetAttribute("Kind") or entity.Name)
		local unitId = entity:GetAttribute("UnitId")
		local hp = tonumber(entity:GetAttribute("Health")) or 0
		local maxHp = math.max(1, tonumber(entity:GetAttribute("MaxHealth")) or 100)
		local ratio = math.clamp(hp / maxHp, 0, 1)
		local hpCol = hpColorForRatio(ratio)

		local tile = Instance.new("TextButton")
		tile.Name = "UnitTile"
		tile.BackgroundColor3 = Colors.SteelDark
		tile.BorderSizePixel = 0
		tile.AutoButtonColor = false
		tile.Text = ""
		tile.Parent = grid
		Instance.new("UICorner", tile).CornerRadius = UDim.new(0, 4)
		local ts = Instance.new("UIStroke")
		ts.Color = hpCol
		ts.Thickness = 1.2
		ts.Parent = tile

		local iconSlot = Instance.new("Frame")
		iconSlot.Position = UDim2.fromOffset(6, 4)
		iconSlot.Size = UDim2.new(1, -12, 0, 44)
		iconSlot.BackgroundTransparency = 1
		iconSlot.Parent = tile
		UITheme.createEmblem(iconSlot, tostring(unitId or kind), hpCol)

		local tileBar = Instance.new("Frame")
		tileBar.Position = UDim2.fromOffset(5, 52)
		tileBar.Size = UDim2.new(1, -10, 0, 6)
		tileBar.BackgroundColor3 = Colors.Void
		tileBar.BorderSizePixel = 0
		tileBar.Parent = tile
		local tileFill = Instance.new("Frame")
		tileFill.Size = UDim2.fromScale(ratio, 1)
		tileFill.BackgroundColor3 = hpCol
		tileFill.BorderSizePixel = 0
		tileFill.Parent = tileBar

		tile.Activated:Connect(function()
			table.clear(selectedEntities)
			table.insert(selectedEntities, entity)
			refreshSelectionPanel()
		end)
	end
end

-- SECTION 3 (RIGHT): CLASSIC 3x3 COMMAND CARD DOCK (Main CMD | BuildChoices | BarracksChoices)
local commandCardDock = UITheme.createPanel(bottomConsole, {
	name = "CommandCardDock",
	anchorPoint = Vector2.new(1, 0),
	position = UDim2.new(1, -8, 0, 8),
	size = UDim2.fromOffset(258, 182),
	backgroundColor = Colors.Void,
	strokeColor = Colors.BevelBright,
	zIndex = 42,
})

local activeCardTab = "CMD"
local tabHeader = Instance.new("Frame")
tabHeader.Name = "CommandCardTabs"
tabHeader.Position = UDim2.fromOffset(4, 4)
tabHeader.Size = UDim2.new(1, -8, 0, 22)
tabHeader.BackgroundTransparency = 1
tabHeader.ZIndex = 43
tabHeader.Parent = commandCardDock

local commandMenu = Instance.new("Frame")
commandMenu.Name = "CommandMenu"
commandMenu.Position = UDim2.fromOffset(4, 28)
commandMenu.Size = UDim2.new(1, -8, 0, 132)
commandMenu.BackgroundTransparency = 1
commandMenu.ZIndex = 43
commandMenu.Parent = commandCardDock

local buildChoices = Instance.new("Frame")
buildChoices.Name = "BuildChoices"
buildChoices.Position = UDim2.fromOffset(4, 28)
buildChoices.Size = UDim2.new(1, -8, 0, 132)
buildChoices.BackgroundTransparency = 1
buildChoices.Visible = false
buildChoices.ZIndex = 43
buildChoices.Parent = commandCardDock

local barracksChoices = Instance.new("Frame")
barracksChoices.Name = "BarracksChoices"
barracksChoices.Position = UDim2.fromOffset(4, 28)
barracksChoices.Size = UDim2.new(1, -8, 0, 132)
barracksChoices.BackgroundTransparency = 1
barracksChoices.Visible = false
barracksChoices.ZIndex = 43
barracksChoices.Parent = commandCardDock

local commandTooltip = UITheme.createLabel(commandCardDock, {
	name = "CommandTooltip",
	anchorPoint = Vector2.new(0, 1),
	position = UDim2.new(0, 6, 1, -2),
	size = UDim2.new(1, -12, 0, 18),
	text = t("cmd.tooltipDefault"),
	font = Fonts.SemiBold,
	textSize = 10,
	textColor = Colors.Amber,
	zIndex = 44,
})

local tabCmdBtn: TextButton
local tabBuildBtn: TextButton
local tabTrainBtn: TextButton

local function setCommandTab(tabName: string)
	activeCardTab = tabName
	commandMenu.Visible = tabName == "CMD"
	buildChoices.Visible = tabName == "BUILD"
	barracksChoices.Visible = tabName == "TRAIN"
	UITheme.setButtonActive(tabCmdBtn, tabName == "CMD", "primary", "ghost")
	UITheme.setButtonActive(tabBuildBtn, tabName == "BUILD", "amber", "ghost")
	UITheme.setButtonActive(tabTrainBtn, tabName == "TRAIN", "primary", "ghost")
end

tabCmdBtn = button(tabHeader, "TabCMD", t("cmd.tabCmd"), UDim2.fromScale(0, 0), UDim2.new(0.32, 0, 1, 0), function()
	setCommandTab("CMD")
	commandTooltip.Text = t("cmd.tabCmdTip")
end, "primary")
tabCmdBtn.TextSize = 11

tabBuildBtn = button(tabHeader, "TabBUILD", t("cmd.tabBuild"), UDim2.fromScale(0.34, 0), UDim2.new(0.32, 0, 1, 0), function()
	setCommandTab("BUILD")
	commandTooltip.Text = t("cmd.tabBuildTip")
end, "ghost")
tabBuildBtn.TextSize = 11

tabTrainBtn = button(tabHeader, "TabTRAIN", t("cmd.tabTrain"), UDim2.fromScale(0.68, 0), UDim2.new(0.32, 0, 1, 0), function()
	setCommandTab("TRAIN")
	commandTooltip.Text = t("cmd.tabTrainTip")
end, "ghost")
tabTrainBtn.TextSize = 11

-- 3x3 slot position calculator (col 0..2, row 0..2)
local function slotPos(col: number, row: number): UDim2
	return UDim2.fromOffset(col * 83, row * 45)
end
local SLOT_SIZE = UDim2.fromOffset(79, 41)

local function commandButton(name: string, text: string, col: number, row: number, callback, style: string?, hotkey: string?, tooltipKey: string?): TextButton
	local control = UITheme.createButton(commandMenu, {
		name = name,
		text = text,
		position = slotPos(col, row),
		size = SLOT_SIZE,
		style = style or "secondary",
		hotkey = hotkey,
		textSize = 11,
		wrapped = true,
		zIndex = 44,
		onClick = callback,
	})
	if tooltipKey then
		control.MouseEnter:Connect(function()
			commandTooltip.Text = t(tooltipKey)
		end)
	end
	return control
end

-- Main 3x3 Command Grid
local moveButton: TextButton
moveButton = commandButton("Move", t("cmd.move"), 0, 0, function()
	moveMode = not moveMode
	attackMode = false
	moveButton.Text = moveMode and t("cmd.moveActive") or t("cmd.move")
	UITheme.setButtonActive(moveButton, moveMode, "primary", "secondary")
end, "secondary", "M", "cmd.moveTip")

local stopButton = commandButton("Stop", t("cmd.stop"), 1, 0, function()
	local position = raycastPoint(workspace.CurrentCamera.ViewportSize * 0.5)
	fireMatchAction({type = "Stop", entities = selectedEntities, position = position})
	attackMode = false
	moveMode = false
	moveButton.Text = t("cmd.move")
	UITheme.setButtonActive(moveButton, false, "primary", "secondary")
end, "secondary", "S", "cmd.stopTip")

local defendButton = commandButton("Defend", t("cmd.defend"), 2, 0, function()
	local position = raycastPoint(workspace.CurrentCamera.ViewportSize * 0.5)
	fireMatchAction({type = "Defend", entities = selectedEntities, position = position})
	attackMode = false
	moveMode = false
end, "secondary", "D", "cmd.defendTip")

local attackButton: TextButton
attackButton = commandButton("Attack", t("cmd.attack"), 0, 1, function()
	attackMode = not attackMode
	moveMode = false
	attackButton.Text = attackMode and t("cmd.attackActive") or t("cmd.attack")
	UITheme.setButtonActive(attackButton, attackMode, "danger", "secondary")
end, "secondary", "A", "cmd.attackTip")

local patrolButton = commandButton("Patrol", t("cmd.patrol"), 1, 1, function()
	local position = raycastPoint(workspace.CurrentCamera.ViewportSize * 0.5)
	fireMatchAction({type = "Patrol", target = position, entities = selectedEntities})
end, "secondary", "P", "cmd.patrolTip")

local gatherButton = commandButton("GatherCmd", t("cmd.gather"), 2, 1, function()
	local matchFolder = workspace:FindFirstChild("StarfallMatch")
	local nearestMineral: BasePart? = nil
	local nearestDist = math.huge
	local refPos = if #selectedEntities > 0 then selectedEntities[1].Position else Vector3.new(cameraPosition.X, 0, cameraPosition.Y)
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
		fireMatchAction({type = "Gather", position = nearestMineral.Position, entities = selectedEntities})
		panFeedback.Text = t("match.gatheringFeedback")
	else
		panFeedback.Text = t("match.noMineralPatch")
	end
end, "secondary", "G", "cmd.gatherTip")

local produceButton = commandButton("Produce", t("cmd.worker"), 0, 2, function()
	fireMatchAction({type = "Produce", unit = "terra-worker", entities = selectedEntities})
end, "primary", "Q", "cmd.workerTip")

local buildButton = commandButton("Build", t("cmd.build"), 1, 2, function()
	local position = raycastPoint(workspace.CurrentCamera.ViewportSize * 0.5)
	fireMatchAction({type = "Build", building = selectedBuilding, entities = selectedEntities, position = position})
end, "amber", "E", "cmd.buildTip")

local cancelProductionButton = commandButton("CancelProduction", t("cmd.cancel"), 2, 2, function()
	if lastProductionQueueId then
		fireMatchAction({type = "CancelProduction", queueId = lastProductionQueueId, entities = selectedEntities})
	end
end, "danger", "C", "cmd.cancelTip")

-- BuildChoices 3x3 Sub-Grid
local commandChoice: TextButton
local barracksChoice: TextButton
commandChoice = button(buildChoices, "CommandCenterChoice", Localization.buildingShort("terra-command-center", true), slotPos(0, 0), SLOT_SIZE, function()
	selectedBuilding = "terra-command-center"
	commandChoice.Text = Localization.buildingShort("terra-command-center", true)
	barracksChoice.Text = Localization.buildingShort("terra-barracks", false)
	UITheme.setButtonActive(commandChoice, true, "amber", "secondary")
	UITheme.setButtonActive(barracksChoice, false, "amber", "secondary")
	panFeedback.Text = t("match.buildChoice", {building = Localization.buildingName("terra-command-center")})
	commandTooltip.Text = t("cmd.buildCcTip")
end, "amber", "1")
commandChoice.TextSize = 10
commandChoice.TextWrapped = true

barracksChoice = button(buildChoices, "BarracksChoice", Localization.buildingShort("terra-barracks", false), slotPos(1, 0), SLOT_SIZE, function()
	selectedBuilding = "terra-barracks"
	commandChoice.Text = Localization.buildingShort("terra-command-center", false)
	barracksChoice.Text = Localization.buildingShort("terra-barracks", true)
	UITheme.setButtonActive(commandChoice, false, "amber", "secondary")
	UITheme.setButtonActive(barracksChoice, true, "amber", "secondary")
	panFeedback.Text = t("match.buildChoice", {building = Localization.buildingName("terra-barracks")})
	commandTooltip.Text = t("cmd.buildBarTip")
end, "secondary", "2")
barracksChoice.TextSize = 10
barracksChoice.TextWrapped = true

local placeBuildBtn = button(buildChoices, "PlaceSelectedBuild", t("cmd.deploy"), slotPos(2, 0), SLOT_SIZE, function()
	local position = raycastPoint(workspace.CurrentCamera.ViewportSize * 0.5)
	fireMatchAction({type = "Build", building = selectedBuilding, entities = selectedEntities, position = position})
end, "success", "E")
placeBuildBtn.TextSize = 11

local backFromBuildBtn = button(buildChoices, "BuildBack", t("cmd.back"), slotPos(2, 2), SLOT_SIZE, function()
	setCommandTab("CMD")
end, "ghost", "ESC")
backFromBuildBtn.TextSize = 11

-- BarracksChoices (Train / Produce 3x3 Sub-Grid)
local trainSpecs = {
	{"terra-worker", 0, 0, "cmd.trainWorkerTip", "1"},
	{"terra-assault-infantry", 1, 0, "cmd.trainMarineTip", "2"},
	{"terra-heavy-infantry", 2, 0, "cmd.trainHeavyTip", "3"},
	{"terra-recon-vehicle", 0, 1, "cmd.trainReconTip", "4"},
	{"terra-tank", 1, 1, "cmd.trainTankTip", "5"},
	{"terra-fighter-aircraft", 2, 1, "cmd.trainFighterTip", "6"},
}
local trainButtons: {{unitId: string, button: TextButton}} = {}
for _, spec in trainSpecs do
	local unitId = spec[1]
	local col = spec[2]
	local row = spec[3]
	local tipKey = spec[4]
	local hk = spec[5]
	local control = button(barracksChoices, "Barracks_" .. unitId, Localization.unitShort(unitId), slotPos(col, row), SLOT_SIZE, function()
		fireMatchAction({type = "Produce", unit = unitId, entities = selectedEntities})
	end, "primary", hk)
	control.TextSize = 10
	control.TextWrapped = true
	control.MouseEnter:Connect(function()
		commandTooltip.Text = t(tipKey)
	end)
	table.insert(trainButtons, {unitId = unitId, button = control})
end

local trainCancelBtn = button(barracksChoices, "TrainCancel", t("cmd.cancel"), slotPos(1, 2), SLOT_SIZE, function()
	if lastProductionQueueId then
		fireMatchAction({type = "CancelProduction", queueId = lastProductionQueueId, entities = selectedEntities})
	end
end, "danger", "C")
trainCancelBtn.TextSize = 11

local backFromTrainBtn = button(barracksChoices, "TrainBack", t("cmd.back"), slotPos(2, 2), SLOT_SIZE, function()
	setCommandTab("CMD")
end, "ghost", "ESC")
backFromTrainBtn.TextSize = 11

-- ============================================================================
-- PHONE CAMERA VIRTUAL PAD (LeftVirtualPad, 52px controls, zero overlap)
-- ============================================================================
local leftPad = UITheme.createPanel(matchUi, {
	name = "LeftVirtualPad",
	anchorPoint = Vector2.new(0, 1),
	position = UDim2.new(0, 12, 1, -214),
	size = UDim2.fromOffset(172, 172),
	backgroundColor = Colors.Slate,
	backgroundTransparency = 0.15,
	strokeColor = Colors.Cyan,
	zIndex = 42,
})
leftPad.Visible = false

local padState = {forward = false, back = false, left = false, right = false}
local function padButton(name: string, text: string, position: UDim2)
	local control = button(leftPad, name, text, position, UDim2.fromOffset(52, 52), function() end, "secondary")
	control.ZIndex = 43
	control.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			padState[name] = true
			UITheme.setButtonActive(control, true, "primary", "secondary")
		end
	end)
	control.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			padState[name] = false
			UITheme.setButtonActive(control, false, "primary", "secondary")
		end
	end)
end
padButton("forward", "^", UDim2.fromOffset(60, 6))
padButton("left", "<", UDim2.fromOffset(6, 60))
padButton("back", "V", UDim2.fromOffset(60, 114))
padButton("right", ">", UDim2.fromOffset(114, 60))

-- Match End Tactical Debrief Modal
local matchEndModal = UITheme.createModal(matchUi, {
	name = "MatchEndOverlay",
	title = t("match.completeTitle"),
	size = UDim2.fromOffset(440, 240),
	accentColor = Colors.Amber,
	zIndex = 55,
})
local matchEndHeading = UITheme.createLabel(matchEndModal.body, {
	position = UDim2.fromOffset(0, 10),
	size = UDim2.new(1, 0, 0, 34),
	text = t("match.victory"),
	font = Fonts.Display,
	textSize = 28,
	textColor = Colors.Cyan,
	xAlign = Enum.TextXAlignment.Center,
})
local matchEndDetails = UITheme.createLabel(matchEndModal.body, {
	position = UDim2.fromOffset(0, 52),
	size = UDim2.new(1, 0, 0, 44),
	text = t("match.endDetails", {elapsed = "00:00", reason = "-"}),
	font = Fonts.SemiBold,
	textSize = 13,
	textColor = Colors.TextMuted,
	xAlign = Enum.TextXAlignment.Center,
	wrapped = true,
})
local matchEndReturn = button(matchEndModal.footer, "ReturnToLobby", t("match.dismiss"), UDim2.new(0.5, 0, 0.5, 0), UDim2.fromOffset(168, 42), function()
	matchEndModal.backdrop.Visible = false
end, "primary")
matchEndReturn.AnchorPoint = Vector2.new(0.5, 0.5)

-- ============================================================================
-- CLIENT 3D FX (Glowing Selection Rings & Combat Hit Flashes)
-- ============================================================================
local clientFxFolder = workspace:FindFirstChild("StarfallClientFX")
if not clientFxFolder then
	clientFxFolder = Instance.new("Folder")
	clientFxFolder.Name = "StarfallClientFX"
	clientFxFolder.Parent = workspace
end

local selectionRingPool: {Part} = {}

local function getSelectionRing(index: number): Part
	local ring = selectionRingPool[index]
	if ring and ring.Parent then
		return ring
	end
	ring = Instance.new("Part")
	ring.Name = "SelectionRing_" .. tostring(index)
	ring.Shape = Enum.PartType.Cylinder
	ring.Material = Enum.Material.Neon
	ring.Color = Colors.Cyan
	ring.Transparency = 0.35
	ring.Anchored = true
	ring.CanCollide = false
	ring.CanQuery = false
	ring.CanTouch = false
	ring.CastShadow = false
	ring.Parent = clientFxFolder
	selectionRingPool[index] = ring
	return ring
end

local function updateSelectionRings()
	local visibleCount = 0
	if matchUi.Visible then
		for _, entity in selectedEntities do
			if entity and entity.Parent then
				visibleCount += 1
				local ring = getSelectionRing(visibleCount)
				local isBuilding = entity:GetAttribute("Building") == true
				local radius = isBuilding and 13.5 or 4.8
				ring.Size = Vector3.new(0.18, radius, radius)
				ring.CFrame = CFrame.new(entity.Position.X, 0.25, entity.Position.Z) * CFrame.Angles(0, 0, math.rad(90))
				ring.Transparency = 0.35
			end
		end
	end
	for i = visibleCount + 1, #selectionRingPool do
		local ring = selectionRingPool[i]
		if ring and ring.Parent then
			ring.Transparency = 1
		end
	end
end

local function spawnCombatFlash(pos: Vector3, isDeath: boolean)
	if not combatFxEnabled then return end
	local burst = Instance.new("Part")
	burst.Name = "CombatSpark"
	burst.Shape = Enum.PartType.Ball
	burst.Material = Enum.Material.Neon
	burst.Color = isDeath and Colors.Amber or Colors.Crimson
	burst.Size = isDeath and Vector3.new(4.2, 4.2, 4.2) or Vector3.new(1.8, 1.8, 1.8)
	burst.Transparency = 0.2
	burst.Anchored = true
	burst.CanCollide = false
	burst.CanQuery = false
	burst.CanTouch = false
	burst.Position = pos
	burst.Parent = clientFxFolder
	task.delay(isDeath and 0.28 or 0.14, function()
		if burst and burst.Parent then
			burst:Destroy()
		end
	end)
end

-- ============================================================================
-- CAMERA, INPUT, SELECTION & MINIMAP LIVE REFRESH
-- ============================================================================
local cameraKeys = {
	[Enum.KeyCode.W] = "forward",
	[Enum.KeyCode.Up] = "forward",
	[Enum.KeyCode.S] = "back",
	[Enum.KeyCode.Down] = "back",
	[Enum.KeyCode.A] = "left",
	[Enum.KeyCode.Left] = "left",
	[Enum.KeyCode.D] = "right",
	[Enum.KeyCode.Right] = "right",
}

local function getTopSafeOffset(): number
	local inset = GuiService:GetGuiInset()
	return math.clamp(inset.Y, 0, 64)
end

local function setDeviceLayout()
	local viewport = workspace.CurrentCamera.ViewportSize
	deviceMode = CommandSystem.detectDevice(viewport.X, viewport.Y, UserInputService.TouchEnabled)
	local topSafe = getTopSafeOffset() + 8

	leftPad.Visible = deviceMode == "phone"
	matchInfoPill.Position = UDim2.fromOffset(12, topSafe)
	panBanner.Position = UDim2.new(0.5, 0, 0, topSafe)
	resourcesPanel.Position = UDim2.new(1, -12, 0, topSafe)

	if deviceMode == "phone" then
		matchInfoPill.Visible = false
		panBanner.Size = UDim2.fromOffset(math.min(260, viewport.X - 24), 28)
		panBanner.Position = UDim2.new(0.5, 0, 0, topSafe + 46)
		resourcesPanel.Size = UDim2.new(1, -24, 0, 42)
		bottomConsole.Size = UDim2.new(1, -12, 0, 192)
		minimap.Visible = viewport.X >= 410
		minimap.Size = UDim2.fromOffset(128, 176)
		commandCardDock.Size = UDim2.fromOffset(258, 176)
		selectionPanel.Visible = viewport.X >= 580
		selectionPanel.Position = UDim2.fromOffset(142, 8)
		selectionPanel.Size = UDim2.new(1, -412, 1, -16)
		leftPad.Position = UDim2.new(0, 10, 1, -208)
		panFeedback.Text = t("hud.phoneHint")
	elseif deviceMode == "tablet" then
		matchInfoPill.Visible = true
		minimap.Visible = true
		panBanner.Size = UDim2.fromOffset(270, 32)
		resourcesPanel.Size = UDim2.fromOffset(466, 42)
		bottomConsole.Size = UDim2.new(1, -16, 0, 192)
		minimap.Size = UDim2.fromOffset(162, 176)
		commandCardDock.Size = UDim2.fromOffset(258, 176)
		selectionPanel.Visible = true
		selectionPanel.Position = UDim2.fromOffset(178, 8)
		selectionPanel.Size = UDim2.new(1, -450, 1, -16)
		panFeedback.Text = t("hud.tabletHint")
	else
		matchInfoPill.Visible = true
		minimap.Visible = true
		panBanner.Size = UDim2.fromOffset(320, 34)
		resourcesPanel.Size = UDim2.fromOffset(486, 42)
		bottomConsole.Size = UDim2.new(1, -16, 0, 198)
		minimap.Size = UDim2.fromOffset(182, 182)
		commandCardDock.Size = UDim2.fromOffset(258, 182)
		selectionPanel.Visible = true
		selectionPanel.Position = UDim2.fromOffset(198, 8)
		selectionPanel.Size = UDim2.new(1, -472, 1, -16)
		panFeedback.Text = t("hud.pcHint")
	end
	refreshSelectionPanel()
end

local function applyCamera()
	local zoomDistance = 78 / cameraZoom
	local cameraHeight = 78 / cameraZoom
	matchCamera.CameraType = Enum.CameraType.Scriptable
	matchCamera.CFrame = CFrame.lookAt(
		Vector3.new(cameraPosition.X, cameraHeight, cameraPosition.Y + zoomDistance),
		Vector3.new(cameraPosition.X, 0, cameraPosition.Y)
	)
	matchCamera.FieldOfView = 60
end

local function hitEntity(screenPosition: Vector2)
	local position = raycastPoint(screenPosition)
	local nearest = nil
	local nearestDistance = 7
	local matchFolder = workspace:FindFirstChild("StarfallMatch")
	if matchFolder then
		for _, candidate in matchFolder:GetChildren() do
			if candidate:IsA("BasePart") and (candidate.Position - position).Magnitude < nearestDistance then
				nearestDistance = (candidate.Position - position).Magnitude
				nearest = candidate
			end
		end
	end
	return nearest
end

local function clearSelection()
	table.clear(selectedEntities)
	refreshSelectionPanel()
end

local function selectEntity(entity: BasePart?)
	if not entity or entity:GetAttribute("Owner") ~= player.UserId then
		if attackMode then
			fireMatchAction({
				type = "Attack",
				target = entity and entity.Position or raycastPoint(workspace.CurrentCamera.ViewportSize * 0.5),
				targetInstance = entity,
				entities = selectedEntities,
			})
		else
			clearSelection()
		end
		return
	end
	table.clear(selectedEntities)
	table.insert(selectedEntities, entity)
	local kind = entity:GetAttribute("Kind")
	if kind == "Barracks" then
		setCommandTab("TRAIN")
	elseif kind == "Worker" then
		setCommandTab("CMD")
	end
	refreshSelectionPanel()
end

local function issueAtPosition(screenPosition: Vector2)
	local position = raycastPoint(screenPosition)
	if attackMode then
		local target = hitEntity(screenPosition)
		fireMatchAction({
			type = "Attack",
			target = target and target.Position or position,
			targetInstance = target,
			entities = selectedEntities,
		})
		attackMode = false
		attackButton.Text = t("cmd.attack")
		UITheme.setButtonActive(attackButton, false, "danger", "secondary")
	elseif moveMode then
		fireMatchAction({type = "Move", position = position, entities = selectedEntities})
		moveMode = false
		moveButton.Text = t("cmd.move")
		UITheme.setButtonActive(moveButton, false, "primary", "secondary")
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if not matchUi.Visible then return end
	if processed then return end
	if input.KeyCode == Enum.KeyCode.A then
		attackMode = not attackMode
		moveMode = false
		attackButton.Text = attackMode and t("cmd.attackActive") or t("cmd.attack")
		UITheme.setButtonActive(attackButton, attackMode, "danger", "secondary")
	elseif input.KeyCode == Enum.KeyCode.M then
		moveMode = not moveMode
		attackMode = false
		moveButton.Text = moveMode and t("cmd.moveActive") or t("cmd.move")
		UITheme.setButtonActive(moveButton, moveMode, "primary", "secondary")
	elseif input.KeyCode == Enum.KeyCode.S then
		local position = raycastPoint(workspace.CurrentCamera.ViewportSize * 0.5)
		fireMatchAction({type = "Stop", entities = selectedEntities, position = position})
	elseif input.KeyCode == Enum.KeyCode.D then
		local position = raycastPoint(workspace.CurrentCamera.ViewportSize * 0.5)
		fireMatchAction({type = "Defend", entities = selectedEntities, position = position})
	elseif input.KeyCode == Enum.KeyCode.P then
		local position = raycastPoint(workspace.CurrentCamera.ViewportSize * 0.5)
		fireMatchAction({type = "Patrol", target = position, entities = selectedEntities})
	elseif input.KeyCode == Enum.KeyCode.Q then
		fireMatchAction({type = "Produce", unit = "terra-worker", entities = selectedEntities})
	elseif input.KeyCode == Enum.KeyCode.E then
		local position = raycastPoint(workspace.CurrentCamera.ViewportSize * 0.5)
		fireMatchAction({type = "Build", building = selectedBuilding, entities = selectedEntities, position = position})
	elseif input.KeyCode == Enum.KeyCode.B then
		setCommandTab("BUILD")
	elseif input.KeyCode == Enum.KeyCode.T then
		setCommandTab("TRAIN")
	elseif input.KeyCode == Enum.KeyCode.Escape then
		setCommandTab("CMD")
		attackMode = false
		moveMode = false
		attackButton.Text = t("cmd.attack")
		moveButton.Text = t("cmd.move")
		UITheme.setButtonActive(attackButton, false, "danger", "secondary")
		UITheme.setButtonActive(moveButton, false, "primary", "secondary")
	elseif input.KeyCode == Enum.KeyCode.Space then
		fireMatchAction({type = "Ping", position = Vector3.new(cameraPosition.X, 0, cameraPosition.Y)})
	elseif input.UserInputType == Enum.UserInputType.MouseButton1 then
		boxStart = Vector2.new(input.Position.X, input.Position.Y)
		boxSelecting = true
		selectionBox.Visible = true
		selectionBox.Position = UDim2.fromOffset(boxStart.X, boxStart.Y)
		selectionBox.Size = UDim2.fromOffset(1, 1)
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
		if attackMode then
			issueAtPosition(Vector2.new(input.Position.X, input.Position.Y))
		else
			local position = raycastPoint(Vector2.new(input.Position.X, input.Position.Y))
			local matchFolder = workspace:FindFirstChild("StarfallMatch")
			local resourceTarget = nil
			if matchFolder then
				for _, candidate in matchFolder:GetChildren() do
					if candidate:IsA("BasePart") and candidate:GetAttribute("Resource") == "Minerals"
						and (candidate.Position - position).Magnitude < 14 then
						resourceTarget = candidate
						break
					end
				end
			end
			if resourceTarget then
				fireMatchAction({type = "Gather", position = resourceTarget.Position, entities = selectedEntities})
				panFeedback.Text = t("match.gatheringFeedback")
			else
				fireMatchAction({type = "Move", position = position, entities = selectedEntities})
			end
		end
	elseif input.UserInputType == Enum.UserInputType.Touch then
		touchPoints[input] = input.Position
		touchStarts[input] = input.Position
		local ok, owner = CommandSystem.beginGesture(gestureOwner, activeTouchCount() >= 2 and "pinch" or "pending")
		if ok then gestureOwner = owner end
	end
end)

UserInputService.InputChanged:Connect(function(input, _processed)
	if not matchUi.Visible then return end
	if input.UserInputType == Enum.UserInputType.MouseWheel then
		cameraZoom = CommandSystem.clampZoom(cameraZoom + input.Position.Z * 0.08)
	elseif boxSelecting and input.UserInputType == Enum.UserInputType.MouseMovement then
		local current = input.Position
		local minimum = Vector2.new(math.min(boxStart.X, current.X), math.min(boxStart.Y, current.Y))
		local maximum = Vector2.new(math.max(boxStart.X, current.X), math.max(boxStart.Y, current.Y))
		selectionBox.Position = UDim2.fromOffset(minimum.X, minimum.Y)
		selectionBox.Size = UDim2.fromOffset(maximum.X - minimum.X, maximum.Y - minimum.Y)
	elseif input.UserInputType == Enum.UserInputType.Touch then
		touchPoints[input] = input.Position
		if activeTouchCount() >= 2 then
			local points = {}
			for _, position in touchPoints do table.insert(points, position) end
			if #points >= 2 then
				local distance = (points[1] - points[2]).Magnitude
				if pinchDistance then
					cameraZoom = CommandSystem.clampZoom(cameraZoom + (distance - pinchDistance) / 240)
				end
				pinchDistance = distance
				gestureOwner = "pinch"
			end
		elseif gestureOwner == "pending" then
			local start = touchStarts[input]
			if start then
				local distance = (input.Position - start).Magnitude
				if distance >= 14 then
					local entity = hitEntity(start)
					if entity or moveMode or attackMode or selectMode then
						gestureOwner = "selection"
					else
						gestureOwner = "pan"
					end
				end
			end
		elseif gestureOwner == "pan" or gestureOwner == "selection" then
			if gestureOwner == "pan" then
				local delta = input.Delta
				cameraPosition += Vector2.new(-delta.X * 0.08 / cameraZoom, delta.Y * 0.08 / cameraZoom)
				clampCamera()
			end
		end
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 and boxSelecting then
		boxSelecting = false
		selectionBox.Visible = false
		local dragSize = selectionBox.Size
		if dragSize.X.Offset > 8 or dragSize.Y.Offset > 8 then
			table.clear(selectedEntities)
			for x = 0.1, 0.9, 0.2 do
				for y = 0.1, 0.9, 0.2 do
					local screen = Vector2.new(selectionBox.AbsolutePosition.X + selectionBox.AbsoluteSize.X * x, selectionBox.AbsolutePosition.Y + selectionBox.AbsoluteSize.Y * y)
					local entity = hitEntity(screen)
					if entity and entity:GetAttribute("Owner") == player.UserId and #selectedEntities < 12 then
						local duplicate = false
						for _, selected in selectedEntities do
							if selected == entity then duplicate = true; break end
						end
						if not duplicate then table.insert(selectedEntities, entity) end
					end
				end
			end
			refreshSelectionPanel()
		else
			selectEntity(hitEntity(input.Position))
		end
	elseif input.UserInputType == Enum.UserInputType.Touch then
		touchPoints[input] = nil
		touchStarts[input] = nil
		if gestureOwner == "pinch" then
			pinchDistance = nil
		elseif gestureOwner == "selection" then
			if not moveMode and not attackMode then
				selectEntity(hitEntity(input.Position))
			else
				issueAtPosition(input.Position)
			end
		elseif gestureOwner == "pending" then
			if not moveMode and not attackMode then
				selectEntity(hitEntity(input.Position))
			else
				issueAtPosition(input.Position)
			end
		end
		if activeTouchCount() == 0 then
			gestureOwner = nil
		end
	end
end)

-- Live Minimap & HUD Periodic Updater (throttled every 0.18s)
local hudRefreshAccumulator = 0

local function refreshMinimapEntities()
	clearListItems(minimapEntityLayer)
	local w = activeMapMetadata and activeMapMetadata.MapSize and tonumber(activeMapMetadata.MapSize.Width) or mapSize
	local l = activeMapMetadata and activeMapMetadata.MapSize and tonumber(activeMapMetadata.MapSize.Length) or mapSize

	local matchFolder = workspace:FindFirstChild("StarfallMatch")
	if matchFolder then
		for _, child in matchFolder:GetChildren() do
			if child:IsA("BasePart") and child:GetAttribute("Owner") ~= nil then
				local u = math.clamp((child.Position.X + w * 0.5) / w, 0, 1)
				local v = math.clamp((child.Position.Z + l * 0.5) / l, 0, 1)
				local isFriendly = child:GetAttribute("Owner") == player.UserId
				local isBuilding = child:GetAttribute("Building") == true
				local blip = Instance.new("Frame")
				blip.AnchorPoint = Vector2.new(0.5, 0.5)
				blip.Position = UDim2.fromScale(u, v)
				blip.Size = isBuilding and UDim2.fromOffset(7, 7) or UDim2.fromOffset(4, 4)
				blip.BackgroundColor3 = isFriendly and Colors.Cyan or Colors.Crimson
				blip.BorderSizePixel = 0
				blip.ZIndex = 45
				blip.Parent = minimapEntityLayer
			end
		end
	end

	local cu = math.clamp((cameraPosition.X + w * 0.5) / w, 0, 1)
	local cv = math.clamp((cameraPosition.Y + l * 0.5) / l, 0, 1)
	minimapCameraRect.Position = UDim2.fromScale(cu, cv)
	local viewScale = math.clamp(0.32 / cameraZoom, 0.12, 0.65)
	minimapCameraRect.Size = UDim2.fromScale(viewScale, viewScale * 0.78)
end

RunService.RenderStepped:Connect(function(delta)
	if not matchUi.Visible then return end
	local movement = Vector2.zero
	local mouse = UserInputService:GetMouseLocation()
	local viewport = workspace.CurrentCamera.ViewportSize
	if deviceMode == "pc" and edgeScrollEnabled then
		if mouse.X <= 18 then movement -= Vector2.new(1, 0) end
		if mouse.X >= viewport.X - 18 then movement += Vector2.new(1, 0) end
		if mouse.Y <= 18 then movement -= Vector2.new(0, 1) end
		if mouse.Y >= viewport.Y - 18 then movement += Vector2.new(0, 1) end
	end
	for code, actionName in cameraKeys do
		if UserInputService:IsKeyDown(code) then
			padState[actionName] = true
		elseif deviceMode ~= "phone" then
			padState[actionName] = false
		end
	end
	if padState.left then movement -= Vector2.new(1, 0) end
	if padState.right then movement += Vector2.new(1, 0) end
	if padState.forward then movement -= Vector2.new(0, 1) end
	if padState.back then movement += Vector2.new(0, 1) end
	if movement.Magnitude > 0 then
		cameraPosition += movement.Unit * 34 * delta / cameraZoom
		clampCamera()
	end
	applyCamera()
	updateSelectionRings()

	hudRefreshAccumulator += delta
	if hudRefreshAccumulator >= 0.18 then
		hudRefreshAccumulator = 0
		if matchClockStart > 0 then
			matchTimerLabel.Text = formatClock(os.clock() - matchClockStart)
		end
		refreshMinimapEntities()
		if #selectedEntities > 0 then
			refreshSelectionPanel()
		end
	end
end)

MatchUpdate.OnClientEvent:Connect(function(update)
	if typeof(update) ~= "table" then return end
	if update.type == "Snapshot" then
		if Synchronization.isStale(clientSnapshotSequence, update.sequence) then
			return
		end
		clientSnapshotSequence = update.sequence
		if update.delta == true then
			if typeof(authoritativeSnapshot) ~= "table" then
				return
			end
			for key, unit in update.unitsChanged or {} do
				authoritativeSnapshot.units[key] = unit
			end
			for _, key in update.unitsRemoved or {} do
				authoritativeSnapshot.units[key] = nil
			end
			authoritativeSnapshot.room = update.room or authoritativeSnapshot.room
			authoritativeSnapshot.resources = update.resources or authoritativeSnapshot.resources
		else
			authoritativeSnapshot = update.snapshot
		end
	elseif update.type == "Started" then
		lobby.Visible = false
		waiting.Visible = false
		matchEndModal.backdrop.Visible = false
		matchUi.Visible = true
		matchClockStart = os.clock()

		local mapData = update.mapData
		activeMapMetadata = if typeof(mapData) == "table" then mapData else resolveMapModule(update.map)
		mapSize = typeof(activeMapMetadata) == "table" and typeof(activeMapMetadata.MapSize) == "table"
			and tonumber(activeMapMetadata.MapSize.Width) or 220

		matchMapLabel.Text = mapDisplayName(activeMapMetadata and activeMapMetadata.MapId or update.map or "LostCanyon")
		matchModePill.Text = t("hud.modePill", {mode = Localization.modeName(update.mode or "4:4")})
		UITheme.renderMapPreview(minimapTerrainLayer, activeMapMetadata, {showFooter = false, showSpawns = false})

		cameraPosition = Vector2.new(0, 0)
		cameraZoom = 1
		setDeviceLayout()
		applyCamera()
		refreshMinimapEntities()
	elseif update.type == "Resources" then
		local minVal = tonumber(update.mineral) or 0
		local gasVal = tonumber(update.gas) or 0
		local supVal = tonumber(update.supply) or 0
		local maxSup = tonumber(update.maxSupply) or 200
		mineralValLabel.Text = tostring(minVal)
		gasValLabel.Text = tostring(gasVal)
		supplyValLabel.Text = string.format("%d/%d", supVal, maxSup)
		local capped = supVal >= maxSup
		supplyValLabel.TextColor3 = capped and Colors.Crimson or Colors.TextPrimary
		supplyStroke.Color = capped and Colors.Crimson or Colors.BevelRim
		resourceLabel.Text = t("hud.resourceSummary", {mineral = minVal, gas = gasVal, supply = supVal, max = maxSup})
	elseif update.type == "Ping" then
		panFeedback.Text = t("match.pingFeedback")
		if typeof(update.position) == "Vector3" then
			spawnCombatFlash(update.position + Vector3.new(0, 2, 0), true)
		end
	elseif update.type == "Rejected" then
		panFeedback.TextColor3 = Colors.Crimson
		panFeedback.Text = Localization.localizeServerReason(update.reason or t("match.commandRejected"))
	elseif update.type == "Gathered" then
		panFeedback.TextColor3 = Colors.Cyan
		panFeedback.Text = t("match.mineralsExtracted", {amount = update.amount or 8})
	elseif update.type == "ProductionStarted" then
		lastProductionQueueId = typeof(update.queueId) == "string" and update.queueId or nil
		panFeedback.TextColor3 = Colors.Cyan
		panFeedback.Text = t("match.trainingStarted", {seconds = update.buildTime or 3})
	elseif update.type == "ProductionCancelled" then
		panFeedback.TextColor3 = Colors.Amber
		panFeedback.Text = t("match.productionCancelled")
	elseif update.type == "Produced" then
		panFeedback.TextColor3 = Colors.Emerald
		panFeedback.Text = t("match.unitDeployed", {unit = Localization.unitName(update.unit or "terra-worker")})
	elseif update.type == "ConstructionStarted" then
		panFeedback.TextColor3 = Colors.Amber
		panFeedback.Text = t("match.constructionStarted", {seconds = update.buildTime or 6})
	elseif update.type == "ConstructionProgress" then
		panFeedback.TextColor3 = Colors.Cyan
		panFeedback.Text = t("match.constructionProgress", {pct = math.floor((update.progress or 0) * 100)})
	elseif update.type == "ConstructionCompleted" then
		panFeedback.TextColor3 = Colors.Emerald
		panFeedback.Text = t("match.constructionCompleted")
	elseif update.type == "ConstructionCancelled" then
		panFeedback.TextColor3 = Colors.Amber
		panFeedback.Text = t("match.constructionCancelled")
	elseif update.type == "Victory" then
		panFeedback.TextColor3 = Colors.Amber
		panFeedback.Text = t("match.winnerBanner", {winner = tostring(update.winner or "")})
	elseif update.type == "CombatEffects" then
		local fxList = update.effects or {}
		panFeedback.TextColor3 = Colors.Amber
		panFeedback.Text = t("match.combatHits", {count = #fxList})
		for _, fx in fxList do
			if typeof(fx) == "table" and typeof(fx.position) == "Vector3" then
				spawnCombatFlash(fx.position, fx.effect == "Death")
			end
		end
	elseif update.type == "MatchEnd" then
		local isWin = update.outcome == "Victory"
		local isDraw = update.outcome == "Draw"
		local outcomeText = if isWin then t("match.victory") elseif isDraw then t("match.draw") else t("match.defeat")
		local elapsedStr = formatClock(tonumber(update.elapsed) or 0)
		panFeedback.TextColor3 = isWin and Colors.Emerald or (isDraw and Colors.Amber or Colors.Crimson)
		panFeedback.Text = outcomeText .. "  |  " .. elapsedStr
		matchEndHeading.Text = outcomeText
		matchEndHeading.TextColor3 = isWin and Colors.Cyan or (isDraw and Colors.Amber or Colors.Crimson)
		matchEndDetails.Text = t("match.endDetails", {
			elapsed = elapsedStr,
			reason = Localization.localizeServerReason(update.reason or "ObjectiveDestroyed"),
		})
		matchEndModal.backdrop.Visible = true
	end
end)

-- ============================================================================
-- LIVE LANGUAGE SWITCH REFRESH (Korean <-> English)
-- ============================================================================
local function refreshLocalizedText()
	-- Header
	logoTitle.Text = t("app.title")
	logoSubtitle.Text = t("app.subtitle")
	statusText.Text = t("header.online")
	playerSubLabel.Text = t("header.commanderPrefix", {name = player.Name})
	profile.Text = t("header.profile")
	settings.Text = t("header.settings")
	mapAdminToggle.Text = t("header.adminMaps")

	-- Profile & Settings Modals
	profileModal.titleLabel.Text = t("profile.title")
	profileSubtitleLabel.Text = t("profile.subtitle", {name = player.Name})
	profileRankBadge.Text = t("profile.rankBadge")
	profileSummaryLabel.Text = t("profile.summary")
	closeProfBtn.Text = t("modal.close")

	settingsModal.titleLabel.Text = t("settings.title")
	settingsLangLabel.Text = t("settings.language")
	settingsLangBtn.Text = t("settings.languageValue")
	settingsEdgeLabel.Text = t("settings.edgeScroll")
	edgeBtn.Text = edgeScrollEnabled and t("settings.enabled") or t("settings.disabled")
	settingsFxLabel.Text = t("settings.combatFx")
	fxBtn.Text = combatFxEnabled and t("settings.enabled") or t("settings.disabled")
	settingsControlsHeader.Text = t("settings.controlsHeader")
	settingsControlsBody.Text = t("settings.controlsBody")
	closeSetBtn.Text = t("modal.done")

	-- Admin Map Modal
	mapAdminModal.titleLabel.Text = t("admin.title")
	mapIdBox.PlaceholderText = t("admin.mapIdPlaceholder")
	mapNameBox.PlaceholderText = t("admin.mapNamePlaceholder")
	mapDescription.PlaceholderText = t("admin.mapDescPlaceholder")
	for key, btn in adminButtons do
		btn.Text = t(key)
	end
	closeAdminBtn.Text = t("modal.close")

	-- Lobby Browser & Briefing & Social & Chat
	if roomsHeaderTitle then roomsHeaderTitle.Text = t("lobby.roomsHeader") end
	search.PlaceholderText = t("lobby.searchPlaceholder")
	emptyFilter.Text = emptyOnly and t("lobby.emptyOnly") or t("lobby.allRooms")
	refresh.Text = t("lobby.refresh")
	for key, lbl in columnLabels do
		lbl.Text = t(key)
	end
	emptyStateTitle.Text = t("lobby.emptyTitle")
	emptyStateDesc.Text = t("lobby.emptyDesc")
	emptyCreateCta.Text = t("lobby.emptyCreateCta")

	if briefingHeaderTitle then briefingHeaderTitle.Text = t("lobby.briefingHeader") end
	join.Text = t("lobby.joinRoom")
	leave.Text = t("lobby.leaveRoom")
	createRoomBtn.Text = t("lobby.createRoom")
	if selectedRoomEntry then
		selectRoomEntry(selectedRoomEntry)
	else
		roomName.Text = t("lobby.noRoomSelected")
		showDefaultBriefing()
	end
	renderRoomRows(currentRoomsCache)

	if socialHeaderTitle then socialHeaderTitle.Text = t("lobby.socialHeader") end
	refreshSocial()

	if chatHeaderTitle then chatHeaderTitle.Text = t("lobby.chatHeader") end
	chatSendBtn.Text = t("lobby.chatSend")
	refreshChatStatusText()

	-- Create Room, Password & Room Error Modals
	createModal.titleLabel.Text = t("create.title")
	createPreviewTitle.Text = t("create.mapPreview")
	createNameLabel.Text = t("create.roomNameLabel")
	createName.PlaceholderText = t("create.roomNamePlaceholder")
	createVisCapLabel.Text = t("create.visibilityCapacityLabel")
	visibilityButton.Text = createVisibility == "public" and t("create.public") or t("create.private")
	maxButton.Text = t("create.maxPlayersBtn", {count = createMax})
	createMapModeLabel.Text = t("create.mapModeLabel")
	mapButton.Text = mapDisplayName(createMap)
	modeButton.Text = Localization.modeName(createMode)
	createPasswordLabel.Text = t("create.passwordLabel")
	syncCreatePasswordField()
	UITheme.renderMapPreview(createPreviewBox, resolveMapModule(createMap))
	cancelCreateButton.Text = t("modal.cancel")
	confirmCreateButton.Text = t("create.confirm")

	passwordModal.titleLabel.Text = t("password.title")
	passwordInput.PlaceholderText = t("password.placeholder")
	cancelPasswordButton.Text = t("modal.cancel")
	confirmPasswordButton.Text = t("password.confirm")

	roomErrorModal.titleLabel.Text = t("roomError.title")
	roomErrorClose.Text = t("modal.close")

	-- Waiting Room
	waitingModal.titleLabel.Text = t("waiting.title")
	raceLabel.Text = t("waiting.raceChoices")
	team1Btn.Text = t("waiting.team1")
	team2Btn.Text = t("waiting.team2Cycle")
	selectTerraBtn.Text = t("waiting.selectTerra")
	closeWaitingBtn.Text = t("waiting.leave")
	readyButton.Text = waiting:GetAttribute("Ready") == true and t("waiting.readyDone") or t("waiting.ready")
	hostStart.Text = t("waiting.startMatch")
	if lastWaitingState then
		applyWaitingRoom(lastWaitingState)
	end

	-- In-Game HUD & Command Card
	mineralCapLabel.Text = t("hud.minerals")
	gasCapLabel.Text = t("hud.gas")
	supplyCapLabel.Text = t("hud.supply")
	surrenderButton.Text = t("hud.surrender")
	menuToggleButton.Text = t("hud.menu")
	minimapTitleLabel.Text = t("hud.minimapTitle")
	pingBtn.Text = t("hud.ping")
	tabCmdBtn.Text = t("cmd.tabCmd")
	tabBuildBtn.Text = t("cmd.tabBuild")
	tabTrainBtn.Text = t("cmd.tabTrain")
	commandTooltip.Text = t("cmd.tooltipDefault")
	moveButton.Text = moveMode and t("cmd.moveActive") or t("cmd.move")
	stopButton.Text = t("cmd.stop")
	defendButton.Text = t("cmd.defend")
	attackButton.Text = attackMode and t("cmd.attackActive") or t("cmd.attack")
	patrolButton.Text = t("cmd.patrol")
	gatherButton.Text = t("cmd.gather")
	produceButton.Text = t("cmd.worker")
	buildButton.Text = t("cmd.build")
	cancelProductionButton.Text = t("cmd.cancel")
	commandChoice.Text = Localization.buildingShort("terra-command-center", selectedBuilding == "terra-command-center")
	barracksChoice.Text = Localization.buildingShort("terra-barracks", selectedBuilding == "terra-barracks")
	placeBuildBtn.Text = t("cmd.deploy")
	backFromBuildBtn.Text = t("cmd.back")
	for _, entry in trainButtons do
		entry.button.Text = Localization.unitShort(entry.unitId)
	end
	trainCancelBtn.Text = t("cmd.cancel")
	backFromTrainBtn.Text = t("cmd.back")
	matchEndModal.titleLabel.Text = t("match.completeTitle")
	matchEndReturn.Text = t("match.dismiss")
	refreshSelectionPanel()
end

Localization.onLanguageChanged(refreshLocalizedText)

-- ============================================================================
-- RESPONSIVE LAYOUT (PC / TABLET / PHONE — NATIVE VIEWPORT SIZING)
-- ============================================================================
local function applyResponsiveLayout()
	local viewport = workspace.CurrentCamera.ViewportSize
	local topSafe = getTopSafeOffset()
	local headerHeight = 72 + topSafe

	topBar.Size = UDim2.new(1, 0, 0, headerHeight)
	headerContent.Position = UDim2.fromOffset(0, topSafe)
	headerContent.Size = UDim2.new(1, 0, 0, 72)

	if viewport.X < 740 then
		-- Compact Phone Layout
		createPreviewBox.Visible = viewport.X >= 620
		createFormLeft.Size = viewport.X >= 620 and UDim2.new(0.56, -8, 1, 0) or UDim2.fromScale(1, 1)
		statusDot.Visible = false
		statusText.Visible = false
		logoSubtitle.Visible = false
		logoTitle.TextSize = 16
		logoTitle.Position = UDim2.fromOffset(62, 22)
		playerCard.Visible = false
		settings.Position = UDim2.new(1, -10, 0.5, 0)
		settings.Size = UDim2.fromOffset(76, 36)
		profile.Position = UDim2.new(1, -92, 0.5, 0)
		profile.Size = UDim2.fromOffset(76, 36)
		mapAdminToggle.Position = UDim2.new(1, -174, 0.5, 0)
		mapAdminToggle.Size = UDim2.fromOffset(88, 36)

		createModal.dialog.Size = UDim2.new(1, -20, 0, 400)
		passwordModal.dialog.Size = UDim2.new(1, -20, 0, 200)
		settingsModal.dialog.Size = UDim2.new(1, -20, 0, 400)
		roomErrorModal.dialog.Size = UDim2.new(1, -20, 0, 270)
		waitingModal.dialog.Size = UDim2.new(1, -16, 1, -20)
		mapAdminModal.dialog.Size = UDim2.new(1, -20, 0, 480)

		local contentTop = headerHeight + 8
		local chatH = 148
		local availH = math.max(260, viewport.Y - contentTop - chatH - 22)
		local topH = math.floor(availH * 0.52)
		local midH = availH - topH - 8

		left.Position = UDim2.fromOffset(8, contentTop)
		left.Size = UDim2.new(1, -16, 0, topH)
		center.Position = UDim2.fromOffset(8, contentTop + topH + 8)
		center.Size = UDim2.new(1, -16, 0, midH)
		right.Visible = false
		bottom.Position = UDim2.new(0, 8, 1, -8)
		bottom.Size = UDim2.new(1, -16, 0, chatH)
	elseif viewport.X < 1120 then
		-- Tablet Layout
		createPreviewBox.Visible = true
		createFormLeft.Size = UDim2.new(0.56, -8, 1, 0)
		statusDot.Visible = false
		statusText.Visible = false
		logoSubtitle.Visible = true
		logoTitle.TextSize = 20
		logoTitle.Position = UDim2.fromOffset(70, 12)
		playerCard.Visible = true
		playerCard.Position = UDim2.new(1, -236, 0.5, 0)
		settings.Position = UDim2.new(1, -12, 0.5, 0)
		settings.Size = UDim2.fromOffset(100, 40)
		profile.Position = UDim2.new(1, -120, 0.5, 0)
		profile.Size = UDim2.fromOffset(104, 40)
		mapAdminToggle.Position = UDim2.new(1, -436, 0.5, 0)
		mapAdminToggle.Size = UDim2.fromOffset(112, 40)

		createModal.dialog.Size = UDim2.fromOffset(600, 410)
		passwordModal.dialog.Size = UDim2.fromOffset(420, 210)
		settingsModal.dialog.Size = UDim2.fromOffset(520, 420)
		roomErrorModal.dialog.Size = UDim2.fromOffset(520, 286)
		waitingModal.dialog.Size = UDim2.new(1, -32, 0, 580)
		mapAdminModal.dialog.Size = UDim2.fromOffset(620, 510)

		local contentTop = headerHeight + 10
		local chatH = 166
		local bodyH = math.max(300, viewport.Y - contentTop - chatH - 26)
		local briefingH = math.floor(bodyH * 0.68)

		left.Position = UDim2.fromOffset(12, contentTop)
		left.Size = UDim2.new(0.58, -16, 0, bodyH)
		center.Position = UDim2.new(0.58, 4, 0, contentTop)
		center.Size = UDim2.new(0.42, -16, 0, briefingH)
		right.Visible = true
		right.Position = UDim2.new(0.58, 4, 0, contentTop + briefingH + 8)
		right.Size = UDim2.new(0.42, -16, 0, bodyH - briefingH - 8)
		bottom.Position = UDim2.new(0, 12, 1, -10)
		bottom.Size = UDim2.new(1, -24, 0, chatH)
	else
		-- Full Desktop Battle.net SF Console Layout (~63% Browser / ~37% Briefing+Personnel / ~24% Chat)
		createPreviewBox.Visible = true
		createFormLeft.Size = UDim2.new(0.56, -8, 1, 0)
		statusDot.Visible = true
		statusText.Visible = true
		logoSubtitle.Visible = true
		logoTitle.TextSize = 22
		logoTitle.Position = UDim2.fromOffset(70, 12)
		playerCard.Visible = true
		playerCard.Position = UDim2.new(1, -244, 0.5, 0)
		settings.Position = UDim2.new(1, -12, 0.5, 0)
		settings.Size = UDim2.fromOffset(104, 42)
		profile.Position = UDim2.new(1, -124, 0.5, 0)
		profile.Size = UDim2.fromOffset(108, 42)
		mapAdminToggle.Position = UDim2.new(1, -444, 0.5, 0)
		mapAdminToggle.Size = UDim2.fromOffset(118, 42)

		createModal.dialog.Size = UDim2.fromOffset(640, 420)
		passwordModal.dialog.Size = UDim2.fromOffset(420, 210)
		settingsModal.dialog.Size = UDim2.fromOffset(520, 420)
		roomErrorModal.dialog.Size = UDim2.fromOffset(540, 286)
		waitingModal.dialog.Size = UDim2.fromOffset(920, 620)
		mapAdminModal.dialog.Size = UDim2.fromOffset(640, 520)

		local contentTop = headerHeight + 12
		local chatH = math.clamp(math.floor(viewport.Y * 0.24), 156, 210)
		local bodyH = math.max(320, viewport.Y - contentTop - chatH - 28)
		local briefingH = math.floor(bodyH * 0.67)

		left.Position = UDim2.fromOffset(14, contentTop)
		left.Size = UDim2.new(0.63, -20, 0, bodyH)
		center.Position = UDim2.new(0.63, 4, 0, contentTop)
		center.Size = UDim2.new(0.37, -18, 0, briefingH)
		right.Visible = true
		right.Position = UDim2.new(0.63, 4, 0, contentTop + briefingH + 10)
		right.Size = UDim2.new(0.37, -18, 0, bodyH - briefingH - 10)
		bottom.Position = UDim2.new(0, 14, 1, -12)
		bottom.Size = UDim2.new(1, -28, 0, chatH)
	end
end

workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	setDeviceLayout()
	applyResponsiveLayout()
end)

setDeviceLayout()
applyResponsiveLayout()
