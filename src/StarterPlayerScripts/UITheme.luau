-- Terran Federation SF Command Console UI Theme & Reusable Builders
-- Classic StarCraft / Battle.net inspired original aesthetic.
-- Strict rule: Native responsive viewport layout only (no full-screen scale wrapper).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetCatalog = require(Shared:WaitForChild("AssetCatalog"))
local Localization = require(Shared:WaitForChild("Localization"))

local UITheme = {}

UITheme.Colors = table.freeze({
	Void = Color3.fromHex("#070B12"),
	Slate = Color3.fromHex("#0E1522"),
	Steel = Color3.fromHex("#182334"),
	SteelDark = Color3.fromHex("#111A29"),
	SteelLight = Color3.fromHex("#22324A"),
	BevelRim = Color3.fromHex("#2D4361"),
	BevelBright = Color3.fromHex("#466791"),
	Cyan = Color3.fromHex("#38BDF8"),
	CyanDim = Color3.fromHex("#0E4A6E"),
	Amber = Color3.fromHex("#F59E0B"),
	AmberDim = Color3.fromHex("#784808"),
	Emerald = Color3.fromHex("#10B981"),
	EmeraldDim = Color3.fromHex("#0B4F3B"),
	Crimson = Color3.fromHex("#EF4444"),
	CrimsonDim = Color3.fromHex("#6E1D1D"),
	TextPrimary = Color3.fromHex("#E2E8F0"),
	TextMuted = Color3.fromHex("#94A3B8"),
	TextDim = Color3.fromHex("#64748B"),
	Team1 = Color3.fromHex("#38BDF8"),
	Team2 = Color3.fromHex("#F97316"),
	TeamNeutral = Color3.fromHex("#94A3B8"),
	RowAlt = Color3.fromHex("#121C2D"),
	RowBase = Color3.fromHex("#0D1523"),
	RowHover = Color3.fromHex("#1B2A42"),
	RowSelected = Color3.fromHex("#17314D"),
})

UITheme.Fonts = table.freeze({
	Display = Enum.Font.GothamBlack,
	Heading = Enum.Font.GothamBold,
	SemiBold = Enum.Font.GothamSemibold,
	Body = Enum.Font.Gotham,
	Mono = Enum.Font.RobotoMono,
})

local BUTTON_STYLES = {
	primary = {
		bg = Color3.fromHex("#14496E"),
		bgHover = Color3.fromHex("#1B6191"),
		bgDown = Color3.fromHex("#0E3652"),
		stroke = Color3.fromHex("#38BDF8"),
		strokeHover = Color3.fromHex("#7DD3FC"),
		text = Color3.fromHex("#F0F9FF"),
		gradTop = Color3.fromHex("#1F6E9E"),
		gradBot = Color3.fromHex("#0D3450"),
	},
	amber = {
		bg = Color3.fromHex("#9A5B06"),
		bgHover = Color3.fromHex("#C2780A"),
		bgDown = Color3.fromHex("#784404"),
		stroke = Color3.fromHex("#F59E0B"),
		strokeHover = Color3.fromHex("#FCD34D"),
		text = Color3.fromHex("#FFFBEB"),
		gradTop = Color3.fromHex("#C97B0C"),
		gradBot = Color3.fromHex("#7D4705"),
	},
	secondary = {
		bg = Color3.fromHex("#182334"),
		bgHover = Color3.fromHex("#22324A"),
		bgDown = Color3.fromHex("#111A29"),
		stroke = Color3.fromHex("#2D4361"),
		strokeHover = Color3.fromHex("#4F74A6"),
		text = Color3.fromHex("#E2E8F0"),
		gradTop = Color3.fromHex("#223248"),
		gradBot = Color3.fromHex("#121B29"),
	},
	success = {
		bg = Color3.fromHex("#0D5A42"),
		bgHover = Color3.fromHex("#127A5A"),
		bgDown = Color3.fromHex("#094130"),
		stroke = Color3.fromHex("#10B981"),
		strokeHover = Color3.fromHex("#34D399"),
		text = Color3.fromHex("#ECFDF5"),
		gradTop = Color3.fromHex("#158260"),
		gradBot = Color3.fromHex("#094331"),
	},
	danger = {
		bg = Color3.fromHex("#7A1F24"),
		bgHover = Color3.fromHex("#9E282E"),
		bgDown = Color3.fromHex("#591519"),
		stroke = Color3.fromHex("#EF4444"),
		strokeHover = Color3.fromHex("#F87171"),
		text = Color3.fromHex("#FEF2F2"),
		gradTop = Color3.fromHex("#9C272D"),
		gradBot = Color3.fromHex("#5E161A"),
	},
	ghost = {
		bg = Color3.fromHex("#0E1522"),
		bgHover = Color3.fromHex("#182334"),
		bgDown = Color3.fromHex("#070B12"),
		stroke = Color3.fromHex("#23344D"),
		strokeHover = Color3.fromHex("#38BDF8"),
		text = Color3.fromHex("#94A3B8"),
		gradTop = Color3.fromHex("#151F30"),
		gradBot = Color3.fromHex("#0B111C"),
	},
}

local function addCorner(parent: Instance, radius: number)
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, radius)
	corner.Parent = parent
	return corner
end

local function addStroke(parent: Instance, color: Color3, thickness: number?, transparency: number?)
	local stroke = Instance.new("UIStroke")
	stroke.Color = color
	stroke.Thickness = thickness or 1
	stroke.Transparency = transparency or 0
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = parent
	return stroke
end

local function addMetallicGradient(parent: Instance, topColor: Color3, bottomColor: Color3)
	local gradient = Instance.new("UIGradient")
	gradient.Rotation = 90
	gradient.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, topColor),
		ColorSequenceKeypoint.new(0.45, topColor:Lerp(bottomColor, 0.55)),
		ColorSequenceKeypoint.new(1, bottomColor),
	})
	gradient.Parent = parent
	return gradient
end

function UITheme.addCornerBrackets(parent: Instance, color: Color3?, length: number?, thickness: number?)
	local bracketColor = color or UITheme.Colors.Cyan
	local len = length or 10
	local thick = thickness or 2
	local corners = {
		{ax = 0, ay = 0, px = 0, py = 0, hx = 0, hy = 0, vx = 0, vy = 0},
		{ax = 1, ay = 0, px = 1, py = 0, hx = -len, hy = 0, vx = -thick, vy = 0},
		{ax = 0, ay = 1, px = 0, py = 1, hx = 0, hy = -thick, vx = 0, vy = -len},
		{ax = 1, ay = 1, px = 1, py = 1, hx = -len, hy = -thick, vx = -thick, vy = -len},
	}
	for index, c in corners do
		local h = Instance.new("Frame")
		h.Name = "BracketH" .. tostring(index)
		h.Position = UDim2.new(c.px, c.hx, c.py, c.hy)
		h.Size = UDim2.fromOffset(len, thick)
		h.BackgroundColor3 = bracketColor
		h.BackgroundTransparency = 0.25
		h.BorderSizePixel = 0
		h.ZIndex = 4
		h.Parent = parent

		local v = Instance.new("Frame")
		v.Name = "BracketV" .. tostring(index)
		v.Position = UDim2.new(c.px, c.vx, c.py, c.vy)
		v.Size = UDim2.fromOffset(thick, len)
		v.BackgroundColor3 = bracketColor
		v.BackgroundTransparency = 0.25
		v.BorderSizePixel = 0
		v.ZIndex = 4
		v.Parent = parent
	end
end

function UITheme.createPanel(parent: Instance, opts: {[string]: any})
	local panel = Instance.new("Frame")
	panel.Name = opts.name or "Panel"
	panel.AnchorPoint = opts.anchorPoint or Vector2.zero
	panel.Position = opts.position or UDim2.new()
	panel.Size = opts.size or UDim2.fromOffset(200, 120)
	panel.BackgroundColor3 = opts.backgroundColor or UITheme.Colors.Slate
	panel.BackgroundTransparency = opts.backgroundTransparency or 0
	panel.BorderSizePixel = 0
	panel.ClipsDescendants = opts.clipsDescendants == true
	if opts.zIndex then
		panel.ZIndex = opts.zIndex
	end
	if opts.layoutOrder then
		panel.LayoutOrder = opts.layoutOrder
	end
	panel.Parent = parent

	addCorner(panel, opts.cornerRadius or 5)
	addStroke(panel, opts.strokeColor or UITheme.Colors.BevelRim, opts.strokeThickness or 1, opts.strokeTransparency or 0)

	if opts.gradient ~= false then
		local topColor = opts.gradTop or Color3.fromHex("#182438")
		local botColor = opts.gradBot or Color3.fromHex("#0B111C")
		addMetallicGradient(panel, topColor, botColor)
	end

	if opts.accentColor then
		local accent = Instance.new("Frame")
		accent.Name = "TopAccent"
		accent.Position = UDim2.fromOffset(1, 0)
		accent.Size = UDim2.new(1, -2, 0, 2)
		accent.BackgroundColor3 = opts.accentColor
		accent.BorderSizePixel = 0
		accent.ZIndex = 3
		accent.Parent = panel
	end

	if opts.brackets then
		UITheme.addCornerBrackets(panel, opts.bracketColor or opts.accentColor or UITheme.Colors.Cyan, opts.bracketLength or 9, 2)
	end

	return panel
end

function UITheme.createLabel(parent: Instance, opts: {[string]: any})
	local lbl = Instance.new("TextLabel")
	lbl.Name = opts.name or "Label"
	lbl.AnchorPoint = opts.anchorPoint or Vector2.zero
	lbl.Position = opts.position or UDim2.new()
	lbl.Size = opts.size or UDim2.new(1, 0, 0, 22)
	lbl.BackgroundTransparency = opts.backgroundTransparency ~= nil and opts.backgroundTransparency or 1
	if opts.backgroundColor then
		lbl.BackgroundColor3 = opts.backgroundColor
	end
	lbl.BorderSizePixel = 0
	lbl.Text = opts.text or ""
	lbl.TextColor3 = opts.textColor or UITheme.Colors.TextPrimary
	lbl.Font = opts.font or UITheme.Fonts.Heading
	lbl.TextSize = opts.textSize or 14
	lbl.TextXAlignment = opts.xAlign or Enum.TextXAlignment.Left
	lbl.TextYAlignment = opts.yAlign or Enum.TextYAlignment.Center
	lbl.TextWrapped = opts.wrapped == true
	lbl.RichText = opts.richText == true
	if opts.automaticSize then
		lbl.AutomaticSize = opts.automaticSize
	end
	if opts.zIndex then
		lbl.ZIndex = opts.zIndex
	end
	if opts.layoutOrder then
		lbl.LayoutOrder = opts.layoutOrder
	end
	lbl.Parent = parent
	return lbl
end

function UITheme.createSectionHeader(parent: Instance, opts: {[string]: any})
	local height = opts.height or 34
	local holder = Instance.new("Frame")
	holder.Name = opts.name or "SectionHeader"
	holder.Position = opts.position or UDim2.fromOffset(0, 0)
	holder.Size = opts.size or UDim2.new(1, 0, 0, height)
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	if opts.zIndex then
		holder.ZIndex = opts.zIndex
	end
	holder.Parent = parent

	local pipColor = opts.pipColor or UITheme.Colors.Cyan
	local pip = Instance.new("Frame")
	pip.Name = "StatusPip"
	pip.AnchorPoint = Vector2.new(0, 0.5)
	pip.Position = UDim2.new(0, 12, 0.5, 0)
	pip.Size = UDim2.fromOffset(7, 7)
	pip.BackgroundColor3 = pipColor
	pip.BorderSizePixel = 0
	pip.Rotation = 45
	pip.Parent = holder

	local title = UITheme.createLabel(holder, {
		name = opts.titleName or "Title",
		position = UDim2.fromOffset(26, 0),
		size = UDim2.new(1, -130, 1, -2),
		text = opts.title or "SECTION",
		font = UITheme.Fonts.Heading,
		textSize = opts.textSize or 13,
		textColor = opts.titleColor or UITheme.Colors.TextPrimary,
	})

	local rightBadge = nil
	if opts.badgeText then
		rightBadge = UITheme.createBadge(holder, {
			name = opts.badgeName or "HeaderBadge",
			anchorPoint = Vector2.new(1, 0.5),
			position = UDim2.new(1, -10, 0.5, 0),
			size = opts.badgeSize or UDim2.fromOffset(96, 20),
			text = opts.badgeText,
			color = opts.badgeColor or UITheme.Colors.Cyan,
		})
	end

	local rule = Instance.new("Frame")
	rule.Name = "Divider"
	rule.AnchorPoint = Vector2.new(0, 1)
	rule.Position = UDim2.new(0, 10, 1, 0)
	rule.Size = UDim2.new(1, -20, 0, 1)
	rule.BackgroundColor3 = UITheme.Colors.BevelRim
	rule.BackgroundTransparency = 0.25
	rule.BorderSizePixel = 0
	rule.Parent = holder

	return holder, title, rightBadge
end

function UITheme.createBadge(parent: Instance, opts: {[string]: any})
	local accent = opts.color or UITheme.Colors.Cyan
	local badge = Instance.new("TextLabel")
	badge.Name = opts.name or "Badge"
	badge.AnchorPoint = opts.anchorPoint or Vector2.zero
	badge.Position = opts.position or UDim2.new()
	badge.Size = opts.size or UDim2.fromOffset(82, 22)
	badge.BackgroundColor3 = opts.bgColor or accent:Lerp(UITheme.Colors.Void, 0.78)
	badge.BorderSizePixel = 0
	badge.Text = opts.text or "STATUS"
	badge.TextColor3 = opts.textColor or accent:Lerp(Color3.new(1, 1, 1), 0.35)
	badge.Font = UITheme.Fonts.Heading
	badge.TextSize = opts.textSize or 11
	badge.TextXAlignment = Enum.TextXAlignment.Center
	badge.TextYAlignment = Enum.TextYAlignment.Center
	if opts.zIndex then
		badge.ZIndex = opts.zIndex
	end
	if opts.layoutOrder then
		badge.LayoutOrder = opts.layoutOrder
	end
	badge.Parent = parent
	addCorner(badge, 4)
	addStroke(badge, accent, 1, 0.35)
	return badge
end

function UITheme.setBadgeTone(badge: TextLabel, text: string, accent: Color3)
	badge.Text = text
	badge.BackgroundColor3 = accent:Lerp(UITheme.Colors.Void, 0.78)
	badge.TextColor3 = accent:Lerp(Color3.new(1, 1, 1), 0.35)
	local stroke = badge:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = accent
	end
end

function UITheme.styleButton(btn: TextButton, styleName: string?)
	local spec = BUTTON_STYLES[styleName or "secondary"] or BUTTON_STYLES.secondary
	btn:SetAttribute("ThemeStyle", styleName or "secondary")
	btn.BackgroundColor3 = spec.bg
	btn.TextColor3 = spec.text
	local stroke = btn:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Color = spec.stroke
	end
	local grad = btn:FindFirstChildOfClass("UIGradient")
	if grad then
		grad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, spec.gradTop),
			ColorSequenceKeypoint.new(1, spec.gradBot),
		})
	end
end

function UITheme.setButtonActive(btn: TextButton, active: boolean, activeStyle: string?, inactiveStyle: string?)
	btn:SetAttribute("ThemeActive", active)
	UITheme.styleButton(btn, active and (activeStyle or "primary") or (inactiveStyle or "secondary"))
	local stroke = btn:FindFirstChildOfClass("UIStroke")
	if stroke then
		stroke.Thickness = active and 2 or 1
	end
end

function UITheme.createButton(parent: Instance, opts: {[string]: any}): TextButton
	local styleName = opts.style or "secondary"
	local spec = BUTTON_STYLES[styleName] or BUTTON_STYLES.secondary

	local btn = Instance.new("TextButton")
	btn.Name = opts.name or "Button"
	btn.AnchorPoint = opts.anchorPoint or Vector2.zero
	btn.Position = opts.position or UDim2.new()
	btn.Size = opts.size or UDim2.fromOffset(140, 42)
	btn.BackgroundColor3 = spec.bg
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.Text = opts.text or "BUTTON"
	btn.TextColor3 = spec.text
	btn.Font = opts.font or UITheme.Fonts.Heading
	btn.TextSize = opts.textSize or 13
	btn.TextWrapped = opts.wrapped == true
	if opts.zIndex then
		btn.ZIndex = opts.zIndex
	end
	if opts.layoutOrder then
		btn.LayoutOrder = opts.layoutOrder
	end
	btn:SetAttribute("ThemeStyle", styleName)
	btn.Parent = parent

	addCorner(btn, opts.cornerRadius or 5)
	local stroke = addStroke(btn, spec.stroke, opts.strokeThickness or 1, 0)
	addMetallicGradient(btn, spec.gradTop, spec.gradBot)

	if opts.hotkey and opts.hotkey ~= "" then
		local pill = Instance.new("TextLabel")
		pill.Name = "HotkeyPill"
		pill.AnchorPoint = Vector2.new(1, 0)
		pill.Position = UDim2.new(1, -3, 0, 3)
		pill.Size = UDim2.fromOffset(18, 16)
		pill.BackgroundColor3 = UITheme.Colors.Void
		pill.BackgroundTransparency = 0.2
		pill.BorderSizePixel = 0
		pill.Text = opts.hotkey
		pill.TextColor3 = UITheme.Colors.Amber
		pill.Font = UITheme.Fonts.Mono
		pill.TextSize = 10
		pill.ZIndex = (opts.zIndex or 1) + 2
		pill.Parent = btn
		addCorner(pill, 3)
		addStroke(pill, UITheme.Colors.BevelRim, 1, 0.25)
	end

	local function currentSpec()
		local s = btn:GetAttribute("ThemeStyle")
		return BUTTON_STYLES[tostring(s or styleName)] or spec
	end

	btn.MouseEnter:Connect(function()
		local s = currentSpec()
		btn.BackgroundColor3 = s.bgHover
		stroke.Color = s.strokeHover
	end)
	btn.MouseLeave:Connect(function()
		local s = currentSpec()
		btn.BackgroundColor3 = s.bg
		stroke.Color = s.stroke
	end)
	btn.MouseButton1Down:Connect(function()
		local s = currentSpec()
		btn.BackgroundColor3 = s.bgDown
	end)
	btn.MouseButton1Up:Connect(function()
		local s = currentSpec()
		btn.BackgroundColor3 = s.bgHover
	end)

	if opts.onClick then
		btn.Activated:Connect(opts.onClick)
	end

	return btn
end

function UITheme.createTextBox(parent: Instance, opts: {[string]: any}): TextBox
	local box = Instance.new("TextBox")
	box.Name = opts.name or "Input"
	box.AnchorPoint = opts.anchorPoint or Vector2.zero
	box.Position = opts.position or UDim2.new()
	box.Size = opts.size or UDim2.new(1, 0, 0, 38)
	box.BackgroundColor3 = opts.backgroundColor or UITheme.Colors.Void
	box.BorderSizePixel = 0
	box.Text = opts.text or ""
	box.PlaceholderText = opts.placeholder or ""
	box.PlaceholderColor3 = UITheme.Colors.TextDim
	box.TextColor3 = opts.textColor or UITheme.Colors.TextPrimary
	box.Font = opts.font or UITheme.Fonts.Body
	box.TextSize = opts.textSize or 14
	box.TextXAlignment = opts.xAlign or Enum.TextXAlignment.Left
	box.TextYAlignment = opts.yAlign or Enum.TextYAlignment.Center
	box.ClearTextOnFocus = opts.clearTextOnFocus == true
	box.MultiLine = opts.multiLine == true
	box.TextWrapped = opts.wrapped == true
	if opts.textEditable ~= nil then
		box.TextEditable = opts.textEditable
	end
	if opts.zIndex then
		box.ZIndex = opts.zIndex
	end
	box.Parent = parent

	addCorner(box, opts.cornerRadius or 5)
	local stroke = addStroke(box, UITheme.Colors.BevelRim, 1, 0)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, opts.multiLine and 8 or 0)
	pad.PaddingBottom = UDim.new(0, opts.multiLine and 8 or 0)
	pad.Parent = box

	box.Focused:Connect(function()
		stroke.Color = UITheme.Colors.Cyan
		stroke.Thickness = 1.5
	end)
	box.FocusLost:Connect(function()
		stroke.Color = UITheme.Colors.BevelRim
		stroke.Thickness = 1
	end)

	return box
end

function UITheme.createModal(parent: Instance, opts: {[string]: any})
	local backdrop = Instance.new("Frame")
	backdrop.Name = opts.name or "ModalOverlay"
	backdrop.Position = UDim2.fromScale(0, 0)
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = UITheme.Colors.Void
	backdrop.BackgroundTransparency = 0.35
	backdrop.BorderSizePixel = 0
	backdrop.Active = true
	backdrop.Visible = false
	backdrop.ZIndex = opts.zIndex or 25
	backdrop.Parent = parent

	local dialog = UITheme.createPanel(backdrop, {
		name = opts.dialogName or "Dialog",
		anchorPoint = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.5),
		size = opts.size or UDim2.fromOffset(540, 400),
		backgroundColor = UITheme.Colors.Slate,
		strokeColor = opts.accentColor or UITheme.Colors.BevelBright,
		strokeThickness = 1.5,
		accentColor = opts.accentColor or UITheme.Colors.Cyan,
		brackets = true,
		bracketColor = opts.accentColor or UITheme.Colors.Cyan,
		clipsDescendants = true,
	})
	dialog.Active = true

	local headerHeight = opts.headerHeight or 48
	local footerHeight = opts.footerHeight or 62

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Position = UDim2.fromOffset(0, 2)
	header.Size = UDim2.new(1, 0, 0, headerHeight)
	header.BackgroundColor3 = UITheme.Colors.SteelDark
	header.BorderSizePixel = 0
	header.Parent = dialog

	local pip = Instance.new("Frame")
	pip.Name = "HeaderPip"
	pip.AnchorPoint = Vector2.new(0, 0.5)
	pip.Position = UDim2.new(0, 16, 0.5, 0)
	pip.Size = UDim2.fromOffset(8, 8)
	pip.Rotation = 45
	pip.BackgroundColor3 = opts.accentColor or UITheme.Colors.Cyan
	pip.BorderSizePixel = 0
	pip.Parent = header

	local titleLabel = UITheme.createLabel(header, {
		name = opts.titleName or "Title",
		position = UDim2.fromOffset(34, 0),
		size = UDim2.new(1, -90, 1, 0),
		text = opts.title or Localization.t("modal.defaultTitle"),
		font = UITheme.Fonts.Heading,
		textSize = 16,
		textColor = opts.titleColor or UITheme.Colors.TextPrimary,
		wrapped = true,
	})

	local closeButton = UITheme.createButton(header, {
		name = "HeaderClose",
		anchorPoint = Vector2.new(1, 0.5),
		position = UDim2.new(1, -12, 0.5, 0),
		size = UDim2.fromOffset(32, 30),
		text = "X",
		style = "ghost",
		textSize = 13,
		onClick = function()
			backdrop.Visible = false
			if opts.onClose then
				opts.onClose()
			end
		end,
	})

	local headerRule = Instance.new("Frame")
	headerRule.AnchorPoint = Vector2.new(0, 1)
	headerRule.Position = UDim2.new(0, 0, 1, 0)
	headerRule.Size = UDim2.new(1, 0, 0, 1)
	headerRule.BackgroundColor3 = UITheme.Colors.BevelRim
	headerRule.BorderSizePixel = 0
	headerRule.Parent = header

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.Position = UDim2.fromOffset(16, headerHeight + 12)
	body.Size = UDim2.new(1, -32, 1, -(headerHeight + footerHeight + 22))
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.Parent = dialog

	local footer = Instance.new("Frame")
	footer.Name = "Footer"
	footer.AnchorPoint = Vector2.new(0, 1)
	footer.Position = UDim2.new(0, 0, 1, 0)
	footer.Size = UDim2.new(1, 0, 0, footerHeight)
	footer.BackgroundColor3 = UITheme.Colors.Void
	footer.BackgroundTransparency = 0.25
	footer.BorderSizePixel = 0
	footer.Parent = dialog

	local footerRule = Instance.new("Frame")
	footerRule.Position = UDim2.fromOffset(0, 0)
	footerRule.Size = UDim2.new(1, 0, 0, 1)
	footerRule.BackgroundColor3 = UITheme.Colors.BevelRim
	footerRule.BorderSizePixel = 0
	footerRule.Parent = footer

	return {
		backdrop = backdrop,
		dialog = dialog,
		header = header,
		titleLabel = titleLabel,
		closeButton = closeButton,
		body = body,
		footer = footer,
	}
end

function UITheme.createAtmosphericBackdrop(parent: Instance)
	local bg = Instance.new("Frame")
	bg.Name = "AtmosphericBackdrop"
	bg.Position = UDim2.fromScale(0, 0)
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = UITheme.Colors.Void
	bg.BorderSizePixel = 0
	bg.ZIndex = 0
	bg.Parent = parent

	local grad = Instance.new("UIGradient")
	grad.Rotation = 115
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#050911")),
		ColorSequenceKeypoint.new(0.45, Color3.fromHex("#0A1324")),
		ColorSequenceKeypoint.new(0.75, Color3.fromHex("#0C192E")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#060A12")),
	})
	grad.Parent = bg

	-- Optional custom 2D lobby backdrop image if provided by owner in AssetCatalog
	AssetCatalog.applyOrFallback(bg, "Backdrop", "LobbyBackdrop", nil, {
		ScaleType = Enum.ScaleType.Crop,
		ImageTransparency = 0.42,
		ZIndex = 0,
	})

	-- Subtle tactical grid overlay
	local grid = Instance.new("Frame")
	grid.Name = "TacticalGrid"
	grid.Size = UDim2.fromScale(1, 1)
	grid.BackgroundTransparency = 1
	grid.ZIndex = 1
	grid.Parent = bg

	for i = 1, 9 do
		local vLine = Instance.new("Frame")
		vLine.Position = UDim2.fromScale(i * 0.1, 0)
		vLine.Size = UDim2.new(0, 1, 1, 0)
		vLine.BackgroundColor3 = UITheme.Colors.Cyan
		vLine.BackgroundTransparency = 0.94
		vLine.BorderSizePixel = 0
		vLine.Parent = grid
	end
	for i = 1, 5 do
		local hLine = Instance.new("Frame")
		hLine.Position = UDim2.fromScale(0, i * 0.166)
		hLine.Size = UDim2.new(1, 0, 0, 1)
		hLine.BackgroundColor3 = UITheme.Colors.Cyan
		hLine.BackgroundTransparency = 0.94
		hLine.BorderSizePixel = 0
		hLine.Parent = grid
	end

	-- Subtle orbital horizon accent band
	local horizon = Instance.new("Frame")
	horizon.Name = "HorizonGlow"
	horizon.Position = UDim2.new(0, 0, 0, 74)
	horizon.Size = UDim2.new(1, 0, 0, 2)
	horizon.BackgroundColor3 = UITheme.Colors.Cyan
	horizon.BackgroundTransparency = 0.72
	horizon.BorderSizePixel = 0
	horizon.ZIndex = 1
	horizon.Parent = bg

	return bg
end

function UITheme.createEmblem(parent: Instance, kind: string, accentColor: Color3?)
	local color = accentColor or UITheme.Colors.Cyan
	local holder = Instance.new("Frame")
	holder.Name = "Emblem_" .. kind
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundTransparency = 1
	holder.BorderSizePixel = 0
	holder.Parent = parent

	local categoryMap = {
		TerranFederation = {"Emblems", "TerranFederationEmblem"},
		Minerals = {"ResourceIcons", "Minerals"},
		Gas = {"ResourceIcons", "Gas"},
		Supply = {"ResourceIcons", "Supply"},
		RankCommander = {"RankBadges", "Commander"},
		["terra-worker"] = {"UnitPortraits", "terra-worker"},
		["terra-assault-infantry"] = {"UnitPortraits", "terra-assault-infantry"},
		["terra-heavy-infantry"] = {"UnitPortraits", "terra-heavy-infantry"},
		["terra-recon-vehicle"] = {"UnitPortraits", "terra-recon-vehicle"},
		["terra-tank"] = {"UnitPortraits", "terra-tank"},
		["terra-fighter-aircraft"] = {"UnitPortraits", "terra-fighter-aircraft"},
		["terra-command-center"] = {"BuildingPortraits", "terra-command-center"},
		["terra-barracks"] = {"BuildingPortraits", "terra-barracks"},
	}

	local mapped = categoryMap[kind]
	local function buildFallback(target: Instance)
		if kind == "TerranFederation" then
			-- Crisp geometric shield + twin wing chevrons + core star
			local outer = Instance.new("Frame")
			outer.AnchorPoint = Vector2.new(0.5, 0.5)
			outer.Position = UDim2.fromScale(0.5, 0.5)
			outer.Size = UDim2.fromScale(0.76, 0.76)
			outer.Rotation = 45
			outer.BackgroundColor3 = UITheme.Colors.Steel
			outer.BorderSizePixel = 0
			outer.Parent = target
			addCorner(outer, 4)
			addStroke(outer, color, 2, 0)

			local wingL = Instance.new("Frame")
			wingL.AnchorPoint = Vector2.new(0.5, 0.5)
			wingL.Position = UDim2.fromScale(0.24, 0.48)
			wingL.Size = UDim2.fromScale(0.32, 0.14)
			wingL.Rotation = -22
			wingL.BackgroundColor3 = color
			wingL.BorderSizePixel = 0
			wingL.Parent = target

			local wingR = Instance.new("Frame")
			wingR.AnchorPoint = Vector2.new(0.5, 0.5)
			wingR.Position = UDim2.fromScale(0.76, 0.48)
			wingR.Size = UDim2.fromScale(0.32, 0.14)
			wingR.Rotation = 22
			wingR.BackgroundColor3 = color
			wingR.BorderSizePixel = 0
			wingR.Parent = target

			local core = Instance.new("Frame")
			core.AnchorPoint = Vector2.new(0.5, 0.5)
			core.Position = UDim2.fromScale(0.5, 0.5)
			core.Size = UDim2.fromScale(0.28, 0.28)
			core.Rotation = 45
			core.BackgroundColor3 = UITheme.Colors.Amber
			core.BorderSizePixel = 0
			core.Parent = target
			addStroke(core, Color3.new(1, 1, 1), 1, 0.3)
		elseif kind == "Minerals" then
			-- Twin faceted cyan crystal shards
			local shard1 = Instance.new("Frame")
			shard1.AnchorPoint = Vector2.new(0.5, 0.5)
			shard1.Position = UDim2.fromScale(0.42, 0.52)
			shard1.Size = UDim2.fromScale(0.34, 0.72)
			shard1.Rotation = -14
			shard1.BackgroundColor3 = UITheme.Colors.Cyan
			shard1.BorderSizePixel = 0
			shard1.Parent = target
			addCorner(shard1, 2)

			local shard2 = Instance.new("Frame")
			shard2.AnchorPoint = Vector2.new(0.5, 0.5)
			shard2.Position = UDim2.fromScale(0.66, 0.58)
			shard2.Size = UDim2.fromScale(0.28, 0.56)
			shard2.Rotation = 16
			shard2.BackgroundColor3 = Color3.fromHex("#7DD3FC")
			shard2.BorderSizePixel = 0
			shard2.Parent = target
			addCorner(shard2, 2)
		elseif kind == "Gas" then
			-- Pressurized emerald canister
			local body = Instance.new("Frame")
			body.AnchorPoint = Vector2.new(0.5, 0.5)
			body.Position = UDim2.fromScale(0.5, 0.54)
			body.Size = UDim2.fromScale(0.58, 0.68)
			body.BackgroundColor3 = UITheme.Colors.Emerald
			body.BorderSizePixel = 0
			body.Parent = target
			addCorner(body, 4)
			addStroke(body, Color3.fromHex("#6EE7B7"), 1, 0.2)

			local cap = Instance.new("Frame")
			cap.AnchorPoint = Vector2.new(0.5, 0.5)
			cap.Position = UDim2.fromScale(0.5, 0.18)
			cap.Size = UDim2.fromScale(0.36, 0.16)
			cap.BackgroundColor3 = UITheme.Colors.TextMuted
			cap.BorderSizePixel = 0
			cap.Parent = target
			addCorner(cap, 2)
		elseif kind == "Supply" then
			-- Terran tactical helmet / logistics dome
			local dome = Instance.new("Frame")
			dome.AnchorPoint = Vector2.new(0.5, 0.5)
			dome.Position = UDim2.fromScale(0.5, 0.44)
			dome.Size = UDim2.fromScale(0.68, 0.56)
			dome.BackgroundColor3 = UITheme.Colors.TextPrimary
			dome.BorderSizePixel = 0
			dome.Parent = target
			addCorner(dome, 6)

			local visor = Instance.new("Frame")
			visor.AnchorPoint = Vector2.new(0.5, 0.5)
			visor.Position = UDim2.fromScale(0.5, 0.52)
			visor.Size = UDim2.fromScale(0.46, 0.2)
			visor.BackgroundColor3 = UITheme.Colors.Cyan
			visor.BorderSizePixel = 0
			visor.Parent = target
			addCorner(visor, 2)

			local chin = Instance.new("Frame")
			chin.AnchorPoint = Vector2.new(0.5, 0.5)
			chin.Position = UDim2.fromScale(0.5, 0.78)
			chin.Size = UDim2.fromScale(0.44, 0.18)
			chin.BackgroundColor3 = UITheme.Colors.TextMuted
			chin.BorderSizePixel = 0
			chin.Parent = target
			addCorner(chin, 2)
		elseif kind == "Radar" then
			local ring1 = Instance.new("Frame")
			ring1.AnchorPoint = Vector2.new(0.5, 0.5)
			ring1.Position = UDim2.fromScale(0.5, 0.5)
			ring1.Size = UDim2.fromScale(0.86, 0.86)
			ring1.BackgroundColor3 = UITheme.Colors.Void
			ring1.BackgroundTransparency = 0.2
			ring1.BorderSizePixel = 0
			ring1.Parent = target
			addCorner(ring1, 999)
			addStroke(ring1, color, 1.5, 0.15)

			local ring2 = Instance.new("Frame")
			ring2.AnchorPoint = Vector2.new(0.5, 0.5)
			ring2.Position = UDim2.fromScale(0.5, 0.5)
			ring2.Size = UDim2.fromScale(0.5, 0.5)
			ring2.BackgroundTransparency = 1
			ring2.BorderSizePixel = 0
			ring2.Parent = target
			addCorner(ring2, 999)
			addStroke(ring2, color, 1, 0.45)

			local sweep = Instance.new("Frame")
			sweep.AnchorPoint = Vector2.new(0, 0.5)
			sweep.Position = UDim2.fromScale(0.5, 0.5)
			sweep.Size = UDim2.fromScale(0.42, 0.05)
			sweep.Rotation = -35
			sweep.BackgroundColor3 = color
			sweep.BorderSizePixel = 0
			sweep.Parent = target

			local dot = Instance.new("Frame")
			dot.AnchorPoint = Vector2.new(0.5, 0.5)
			dot.Position = UDim2.fromScale(0.5, 0.5)
			dot.Size = UDim2.fromScale(0.14, 0.14)
			dot.BackgroundColor3 = UITheme.Colors.Amber
			dot.BorderSizePixel = 0
			dot.Parent = target
			addCorner(dot, 999)
		else
			-- Tactical wireframe unit/building silhouette emblem
			local frameBox = Instance.new("Frame")
			frameBox.AnchorPoint = Vector2.new(0.5, 0.5)
			frameBox.Position = UDim2.fromScale(0.5, 0.5)
			frameBox.Size = UDim2.fromScale(0.84, 0.84)
			frameBox.BackgroundColor3 = UITheme.Colors.Void
			frameBox.BackgroundTransparency = 0.25
			frameBox.BorderSizePixel = 0
			frameBox.Parent = target
			addCorner(frameBox, 4)
			addStroke(frameBox, color, 1.5, 0.15)

			local glyph = "UNIT"
			if kind == "terra-worker" or kind == "Worker" then
				glyph = "SCV"
			elseif kind == "terra-assault-infantry" or kind == "Assault Infantry" then
				glyph = "INF"
			elseif kind == "terra-heavy-infantry" or kind == "Heavy Infantry" then
				glyph = "HVY"
			elseif kind == "terra-recon-vehicle" or kind == "Recon Vehicle" then
				glyph = "RCN"
			elseif kind == "terra-tank" or kind == "Tank" then
				glyph = "TNK"
			elseif kind == "terra-fighter-aircraft" or kind == "Fighter Aircraft" then
				glyph = "AIR"
			elseif kind == "terra-command-center" or kind == "Command Center" then
				glyph = "CMD"
			elseif kind == "terra-barracks" or kind == "Barracks" then
				glyph = "BRK"
			elseif kind == "ConstructionSite" then
				glyph = "BLD"
			elseif kind == "RankCommander" then
				glyph = "★"
			end

			-- Geometric wireframe silhouette bar inside
			local barTop = Instance.new("Frame")
			barTop.AnchorPoint = Vector2.new(0.5, 0)
			barTop.Position = UDim2.fromScale(0.5, 0.16)
			barTop.Size = UDim2.fromScale(0.58, 0.08)
			barTop.BackgroundColor3 = color
			barTop.BackgroundTransparency = 0.25
			barTop.BorderSizePixel = 0
			barTop.Parent = frameBox

			local barBot = Instance.new("Frame")
			barBot.AnchorPoint = Vector2.new(0.5, 1)
			barBot.Position = UDim2.fromScale(0.5, 0.86)
			barBot.Size = UDim2.fromScale(0.42, 0.08)
			barBot.BackgroundColor3 = color
			barBot.BackgroundTransparency = 0.45
			barBot.BorderSizePixel = 0
			barBot.Parent = frameBox

			UITheme.createLabel(frameBox, {
				name = "WireframeGlyph",
				size = UDim2.fromScale(1, 1),
				text = glyph,
				font = UITheme.Fonts.Mono,
				textSize = 15,
				textColor = color,
				xAlign = Enum.TextXAlignment.Center,
				yAlign = Enum.TextYAlignment.Center,
			})
		end
		return target
	end

	if mapped then
		AssetCatalog.applyOrFallback(holder, mapped[1], mapped[2], buildFallback)
	else
		buildFallback(holder)
	end

	return holder
end

-- Tactical 2D Procedural Map Preview Renderer
-- Renders terrain elevation/impassable blocks, obstacle ridges, neutral zones, mineral crystal dots,
-- gas vents, and team spawn markers inside a crisp dark framed radar viewport.
function UITheme.renderMapPreview(container: Instance, mapModule: any, opts: {[string]: any}?)
	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local options = opts or {}
	local showFooter = options.showFooter ~= false
	local showSpawns = options.showSpawns ~= false

	local viewport = Instance.new("Frame")
	viewport.Name = "MapPreviewViewport"
	viewport.Position = UDim2.fromScale(0, 0)
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.BackgroundColor3 = Color3.fromHex("#09131C")
	viewport.BorderSizePixel = 0
	viewport.ClipsDescendants = true
	viewport.Parent = container
	addCorner(viewport, 4)

	if typeof(mapModule) ~= "table" then
		local emptyRadar = Instance.new("Frame")
		emptyRadar.AnchorPoint = Vector2.new(0.5, 0.5)
		emptyRadar.Position = UDim2.fromScale(0.5, 0.46)
		emptyRadar.Size = UDim2.fromOffset(64, 64)
		emptyRadar.BackgroundTransparency = 1
		emptyRadar.Parent = viewport
		UITheme.createEmblem(emptyRadar, "Radar", UITheme.Colors.Cyan)
		UITheme.createLabel(viewport, {
			anchorPoint = Vector2.new(0.5, 0),
			position = UDim2.new(0.5, 0, 0.68, 0),
			size = UDim2.new(1, -16, 0, 24),
			text = Localization.t("mapPreview.standby"),
			font = UITheme.Fonts.SemiBold,
			textSize = 11,
			textColor = UITheme.Colors.TextMuted,
			xAlign = Enum.TextXAlignment.Center,
			wrapped = true,
		})
		return viewport
	end

	-- Optional custom map preview image underneath tactical telemetry markers
	if type(mapModule.MapId) == "string" then
		AssetCatalog.applyOrFallback(viewport, "MapPreviews", mapModule.MapId, nil, {
			ScaleType = Enum.ScaleType.Crop,
			ImageTransparency = 0.25,
			ZIndex = 1,
		})
	end

	local mapSize = mapModule.MapSize or {Width = 220, Length = 220}
	local width = math.max(16, tonumber(mapSize.Width) or 220)
	local length = math.max(16, tonumber(mapSize.Length) or 220)

	-- Base terrain color blended into tactical dark radar palette
	local terrainHex = mapModule.MinimapData and mapModule.MinimapData.TerrainColor
	local baseTerrain = Color3.fromHex("#182B26")
	if type(terrainHex) == "string" then
		local ok, parsed = pcall(Color3.fromHex, terrainHex)
		if ok and typeof(parsed) == "Color3" then
			baseTerrain = parsed:Lerp(Color3.fromHex("#09131C"), 0.48)
		end
	end
	viewport.BackgroundColor3 = baseTerrain

	-- Tactical radar coordinate grid
	for i = 1, 3 do
		local gx = Instance.new("Frame")
		gx.Position = UDim2.fromScale(i * 0.25, 0)
		gx.Size = UDim2.new(0, 1, 1, 0)
		gx.BackgroundColor3 = UITheme.Colors.Cyan
		gx.BackgroundTransparency = 0.86
		gx.BorderSizePixel = 0
		gx.ZIndex = 2
		gx.Parent = viewport

		local gy = Instance.new("Frame")
		gy.Position = UDim2.fromScale(0, i * 0.25)
		gy.Size = UDim2.new(1, 0, 0, 1)
		gy.BackgroundColor3 = UITheme.Colors.Cyan
		gy.BackgroundTransparency = 0.86
		gy.BorderSizePixel = 0
		gy.ZIndex = 2
		gy.Parent = viewport
	end

	local function toUV(x: number, z: number): (number, number)
		return math.clamp((x + width * 0.5) / width, 0, 1),
			math.clamp((z + length * 0.5) / length, 0, 1)
	end

	-- Neutral contested zones
	if typeof(mapModule.NeutralAreas) == "table" then
		for _, area in mapModule.NeutralAreas do
			if typeof(area) == "table" and typeof(area.Position) == "table" then
				local u, v = toUV(tonumber(area.Position.X) or 0, tonumber(area.Position.Z) or 0)
				local wScale = math.clamp((tonumber(area.Width) or 30) / width, 0.04, 1)
				local lScale = math.clamp((tonumber(area.Length) or 30) / length, 0.04, 1)
				local plate = Instance.new("Frame")
				plate.Name = "NeutralZone"
				plate.AnchorPoint = Vector2.new(0.5, 0.5)
				plate.Position = UDim2.fromScale(u, v)
				plate.Size = UDim2.fromScale(wScale, lScale)
				plate.BackgroundColor3 = Color3.fromHex("#28403A")
				plate.BackgroundTransparency = 0.35
				plate.BorderSizePixel = 0
				plate.ZIndex = 2
				plate.Parent = viewport
				addStroke(plate, UITheme.Colors.Cyan, 1, 0.65)
			end
		end
	end

	-- Impassable elevated areas
	if typeof(mapModule.ImpassableAreas) == "table" then
		for _, area in mapModule.ImpassableAreas do
			if typeof(area) == "table" then
				local xMin = tonumber(area.XMin) or 0
				local xMax = tonumber(area.XMax) or 0
				local zMin = tonumber(area.ZMin) or 0
				local zMax = tonumber(area.ZMax) or 0
				local u, v = toUV((xMin + xMax) * 0.5, (zMin + zMax) * 0.5)
				local wScale = math.clamp(math.abs(xMax - xMin) / width, 0.03, 1)
				local lScale = math.clamp(math.abs(zMax - zMin) / length, 0.03, 1)
				local block = Instance.new("Frame")
				block.Name = "Impassable"
				block.AnchorPoint = Vector2.new(0.5, 0.5)
				block.Position = UDim2.fromScale(u, v)
				block.Size = UDim2.fromScale(wScale, lScale)
				block.BackgroundColor3 = Color3.fromHex("#374151")
				block.BorderSizePixel = 0
				block.ZIndex = 3
				block.Parent = viewport
				addCorner(block, 2)
				addStroke(block, Color3.fromHex("#64748B"), 1, 0.25)
			end
		end
	end

	-- Ridges / Obstacles
	if typeof(mapModule.Obstacles) == "table" then
		for _, obs in mapModule.Obstacles do
			if typeof(obs) == "table" and typeof(obs.Position) == "table" and typeof(obs.Size) == "table" then
				local u, v = toUV(tonumber(obs.Position.X) or 0, tonumber(obs.Position.Z) or 0)
				local wScale = math.clamp((tonumber(obs.Size.X) or 10) / width, 0.03, 1)
				local lScale = math.clamp((tonumber(obs.Size.Z) or 10) / length, 0.03, 1)
				local ridge = Instance.new("Frame")
				ridge.Name = "ObstacleRidge"
				ridge.AnchorPoint = Vector2.new(0.5, 0.5)
				ridge.Position = UDim2.fromScale(u, v)
				ridge.Size = UDim2.fromScale(wScale, lScale)
				ridge.BackgroundColor3 = Color3.fromHex("#4B5563")
				ridge.BorderSizePixel = 0
				ridge.ZIndex = 3
				ridge.Parent = viewport
				addCorner(ridge, 2)
				addStroke(ridge, Color3.fromHex("#94A3B8"), 1, 0.35)
			end
		end
	end

	-- Mineral crystal patches (glowing cyan diamonds)
	if typeof(mapModule.MineralNodes) == "table" then
		for _, node in mapModule.MineralNodes do
			if typeof(node) == "table" and typeof(node.Position) == "table" then
				local u, v = toUV(tonumber(node.Position.X) or 0, tonumber(node.Position.Z) or 0)
				local dot = Instance.new("Frame")
				dot.Name = "MineralDot"
				dot.AnchorPoint = Vector2.new(0.5, 0.5)
				dot.Position = UDim2.fromScale(u, v)
				dot.Size = UDim2.fromOffset(6, 6)
				dot.Rotation = 45
				dot.BackgroundColor3 = UITheme.Colors.Cyan
				dot.BorderSizePixel = 0
				dot.ZIndex = 4
				dot.Parent = viewport
				addStroke(dot, Color3.fromHex("#BAE6FD"), 1, 0.25)
			end
		end
	end

	-- Gas vents (glowing emerald circles)
	if typeof(mapModule.GasNodes) == "table" then
		for _, node in mapModule.GasNodes do
			if typeof(node) == "table" and typeof(node.Position) == "table" then
				local u, v = toUV(tonumber(node.Position.X) or 0, tonumber(node.Position.Z) or 0)
				local dot = Instance.new("Frame")
				dot.Name = "GasDot"
				dot.AnchorPoint = Vector2.new(0.5, 0.5)
				dot.Position = UDim2.fromScale(u, v)
				dot.Size = UDim2.fromOffset(7, 7)
				dot.BackgroundColor3 = UITheme.Colors.Emerald
				dot.BorderSizePixel = 0
				dot.ZIndex = 4
				dot.Parent = viewport
				addCorner(dot, 999)
				addStroke(dot, Color3.fromHex("#A7F3D0"), 1, 0.25)
			end
		end
	end

	-- Player spawn pads
	if showSpawns and typeof(mapModule.StartLocations) == "table" then
		for index, spawn in mapModule.StartLocations do
			if typeof(spawn) == "table" and typeof(spawn.Position) == "table" then
				local u, v = toUV(tonumber(spawn.Position.X) or 0, tonumber(spawn.Position.Z) or 0)
				local teamColor = if spawn.Team == 1 then UITheme.Colors.Team1 else UITheme.Colors.Team2
				local marker = Instance.new("TextLabel")
				marker.Name = "SpawnMarker" .. tostring(index)
				marker.AnchorPoint = Vector2.new(0.5, 0.5)
				marker.Position = UDim2.fromScale(u, v)
				marker.Size = UDim2.fromOffset(16, 16)
				marker.BackgroundColor3 = teamColor:Lerp(UITheme.Colors.Void, 0.35)
				marker.BorderSizePixel = 0
				marker.Text = tostring(index)
				marker.TextColor3 = Color3.new(1, 1, 1)
				marker.Font = UITheme.Fonts.Mono
				marker.TextSize = 10
				marker.ZIndex = 5
				marker.Parent = viewport
				addCorner(marker, 999)
				addStroke(marker, teamColor, 1.5, 0)
			end
		end
	end

	if showFooter then
		local footerBar = Instance.new("Frame")
		footerBar.Name = "MapPreviewMeta"
		footerBar.AnchorPoint = Vector2.new(0, 1)
		footerBar.Position = UDim2.new(0, 0, 1, 0)
		footerBar.Size = UDim2.new(1, 0, 0, 24)
		footerBar.BackgroundColor3 = UITheme.Colors.Void
		footerBar.BackgroundTransparency = 0.2
		footerBar.BorderSizePixel = 0
		footerBar.ZIndex = 6
		footerBar.Parent = viewport

		local metaText = Localization.t("mapPreview.meta", {
			name = Localization.mapName(mapModule.MapId or mapModule.MapName),
			w = width,
			l = length,
			max = tonumber(mapModule.MaxPlayers) or 8,
		})
		UITheme.createLabel(footerBar, {
			position = UDim2.fromOffset(8, 0),
			size = UDim2.new(1, -16, 1, 0),
			text = metaText,
			font = UITheme.Fonts.SemiBold,
			textSize = 11,
			textColor = UITheme.Colors.Cyan,
			zIndex = 7,
		})
	end

	return viewport
end

return table.freeze(UITheme)
