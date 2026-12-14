-- Terran Federation Battle.net Industrial Armor & Crimson Console UI Theme
-- StarCraft Remastered Battle.net + Iron Marines mobile HUD inspired original aesthetic.
-- Strict rule: Native responsive viewport layout only (never use full-screen scaling wrappers).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local AssetCatalog = require(Shared:WaitForChild("AssetCatalog"))
local Localization = require(Shared:WaitForChild("Localization"))

local UITheme = {}

UITheme.Colors = table.freeze({
	-- Pitch-black recessed console & gunmetal armor plating
	Void = Color3.fromHex("#050608"),
	Slate = Color3.fromHex("#101216"),
	Steel = Color3.fromHex("#1B1E24"),
	SteelDark = Color3.fromHex("#121418"),
	SteelLight = Color3.fromHex("#282C34"),

	-- Weathered bronze/rust metallic trim & rivets
	Bronze = Color3.fromHex("#3B352E"),
	BronzeLight = Color3.fromHex("#554A3E"),
	BevelRim = Color3.fromHex("#4A4239"),
	BevelBright = Color3.fromHex("#6D5E4F"),
	Rivet = Color3.fromHex("#7D7367"),

	-- Razor-sharp glowing crimson-red console borders
	CrimsonBorder = Color3.fromHex("#8F1D1D"),
	CrimsonBright = Color3.fromHex("#D93838"),
	Crimson = Color3.fromHex("#EF4444"),
	CrimsonDim = Color3.fromHex("#5C1414"),
	CrimsonSoft = Color3.fromHex("#F87171"),

	-- Battle.net typography & status accents
	IceBlue = Color3.fromHex("#A5B8D9"),
	Cyan = Color3.fromHex("#38BDF8"),
	CyanDim = Color3.fromHex("#0E4A6E"),
	BnetSelectCyan = Color3.fromHex("#00E5FF"),
	Amber = Color3.fromHex("#FACC15"),
	AmberDim = Color3.fromHex("#785510"),
	HazardYellow = Color3.fromHex("#D4A017"),
	Emerald = Color3.fromHex("#22C55E"),
	EmeraldBright = Color3.fromHex("#4ADE80"),
	EmeraldDim = Color3.fromHex("#0D3B22"),

	TextPrimary = Color3.fromHex("#E5E7EB"),
	TextMuted = Color3.fromHex("#9CA3AF"),
	TextDim = Color3.fromHex("#6B7280"),

	Team1 = Color3.fromHex("#38BDF8"),
	Team2 = Color3.fromHex("#F97316"),
	TeamNeutral = Color3.fromHex("#9CA3AF"),

	-- Console row states (obsidian + crimson highlight)
	RowAlt = Color3.fromHex("#0A0C0F"),
	RowBase = Color3.fromHex("#050608"),
	RowHover = Color3.fromHex("#1A0D0F"),
	RowSelected = Color3.fromHex("#291013"),
})

UITheme.Fonts = table.freeze({
	Display = Enum.Font.GothamBlack,
	Heading = Enum.Font.GothamBold,
	SemiBold = Enum.Font.GothamSemibold,
	Body = Enum.Font.Gotham,
	Mono = Enum.Font.RobotoMono,
})

local BUTTON_STYLES = {
	-- Classic heavy-beveled dark iron/bronze Battle.net sidebar button
	bnetNav = {
		bg = Color3.fromHex("#241F1B"),
		bgHover = Color3.fromHex("#36281F"),
		bgDown = Color3.fromHex("#171310"),
		stroke = Color3.fromHex("#665646"),
		strokeHover = Color3.fromHex("#D93838"),
		text = Color3.fromHex("#F3E8D2"),
		textHover = Color3.fromHex("#FACC15"),
		gradTop = Color3.fromHex("#393129"),
		gradBot = Color3.fromHex("#181411"),
	},
	-- Pitch-black recessed with razor-sharp 1px crimson border & Battle.net glowing green text
	crimsonGreen = {
		bg = Color3.fromHex("#060506"),
		bgHover = Color3.fromHex("#1E090B"),
		bgDown = Color3.fromHex("#120506"),
		stroke = Color3.fromHex("#8F1D1D"),
		strokeHover = Color3.fromHex("#D93838"),
		text = Color3.fromHex("#4ADE80"),
		textHover = Color3.fromHex("#86EFAC"),
		gradTop = Color3.fromHex("#11090A"),
		gradBot = Color3.fromHex("#050405"),
	},
	-- Pitch-black recessed with 1px crimson border & ice/white text
	crimson = {
		bg = Color3.fromHex("#070608"),
		bgHover = Color3.fromHex("#1F0A0C"),
		bgDown = Color3.fromHex("#120607"),
		stroke = Color3.fromHex("#8F1D1D"),
		strokeHover = Color3.fromHex("#D93838"),
		text = Color3.fromHex("#E5E7EB"),
		textHover = Color3.fromHex("#FFFFFF"),
		gradTop = Color3.fromHex("#140B0C"),
		gradBot = Color3.fromHex("#060506"),
	},
	-- Industrial dark crimson-steel primary CTA (zero flat blue!)
	primary = {
		bg = Color3.fromHex("#1E0D10"),
		bgHover = Color3.fromHex("#331216"),
		bgDown = Color3.fromHex("#14080A"),
		stroke = Color3.fromHex("#B32424"),
		strokeHover = Color3.fromHex("#E04545"),
		text = Color3.fromHex("#F3F4F6"),
		textHover = Color3.fromHex("#FFFFFF"),
		gradTop = Color3.fromHex("#2B1215"),
		gradBot = Color3.fromHex("#100708"),
	},
	-- Weathered bronze-amber military confirmation
	amber = {
		bg = Color3.fromHex("#33230A"),
		bgHover = Color3.fromHex("#4D340E"),
		bgDown = Color3.fromHex("#211606"),
		stroke = Color3.fromHex("#B47B17"),
		strokeHover = Color3.fromHex("#FACC15"),
		text = Color3.fromHex("#FEF3C7"),
		textHover = Color3.fromHex("#FDE047"),
		gradTop = Color3.fromHex("#4A3310"),
		gradBot = Color3.fromHex("#1F1405"),
	},
	-- Brushed gunmetal steel secondary control
	secondary = {
		bg = Color3.fromHex("#181A1F"),
		bgHover = Color3.fromHex("#252830"),
		bgDown = Color3.fromHex("#0E1014"),
		stroke = Color3.fromHex("#554A3E"),
		strokeHover = Color3.fromHex("#D93838"),
		text = Color3.fromHex("#D1D5DB"),
		textHover = Color3.fromHex("#F9FAFB"),
		gradTop = Color3.fromHex("#24272F"),
		gradBot = Color3.fromHex("#111317"),
	},
	-- Dark obsidian with luminous emerald trim
	success = {
		bg = Color3.fromHex("#092114"),
		bgHover = Color3.fromHex("#0F3621"),
		bgDown = Color3.fromHex("#05140C"),
		stroke = Color3.fromHex("#22C55E"),
		strokeHover = Color3.fromHex("#4ADE80"),
		text = Color3.fromHex("#86EFAC"),
		textHover = Color3.fromHex("#DCFCE7"),
		gradTop = Color3.fromHex("#103622"),
		gradBot = Color3.fromHex("#06170E"),
	},
	-- Deep alert crimson
	danger = {
		bg = Color3.fromHex("#3D0E12"),
		bgHover = Color3.fromHex("#591319"),
		bgDown = Color3.fromHex("#26080B"),
		stroke = Color3.fromHex("#DC2626"),
		strokeHover = Color3.fromHex("#F87171"),
		text = Color3.fromHex("#FEE2E2"),
		textHover = Color3.fromHex("#FFFFFF"),
		gradTop = Color3.fromHex("#521318"),
		gradBot = Color3.fromHex("#24080A"),
	},
	-- Recessed dark terminal ghost button
	ghost = {
		bg = Color3.fromHex("#07080A"),
		bgHover = Color3.fromHex("#190C0E"),
		bgDown = Color3.fromHex("#040506"),
		stroke = Color3.fromHex("#4A1E1E"),
		strokeHover = Color3.fromHex("#D93838"),
		text = Color3.fromHex("#9CA3AF"),
		textHover = Color3.fromHex("#E5E7EB"),
		gradTop = Color3.fromHex("#101216"),
		gradBot = Color3.fromHex("#050608"),
	},
}

local function addCorner(parent: Instance, radius: number)
	if radius <= 0 then
		return nil
	end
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

-- Crisp riveted corner bolts (4x4 metallic square studs)
function UITheme.addRivets(parent: Instance, color: Color3?, inset: number?)
	local rivetColor = color or UITheme.Colors.Rivet
	local pad = inset or 5
	local positions = {
		{ax = 0, ay = 0, px = 0, py = 0, ox = pad, oy = pad},
		{ax = 1, ay = 0, px = 1, py = 0, ox = -pad, oy = pad},
		{ax = 0, ay = 1, px = 0, py = 1, ox = pad, oy = -pad},
		{ax = 1, ay = 1, px = 1, py = 1, ox = -pad, oy = -pad},
	}
	for index, pos in positions do
		local stud = Instance.new("Frame")
		stud.Name = "Rivet" .. tostring(index)
		stud.AnchorPoint = Vector2.new(pos.ax, pos.ay)
		stud.Position = UDim2.new(pos.px, pos.ox, pos.py, pos.oy)
		stud.Size = UDim2.fromOffset(4, 4)
		stud.BackgroundColor3 = rivetColor
		stud.BorderSizePixel = 0
		stud.ZIndex = 6
		stud.Parent = parent
		addStroke(stud, UITheme.Colors.Void, 1, 0.15)
	end
end

-- Angled black/yellow industrial hazard-stripe accent bar along upper armor bevels
function UITheme.createHazardStripeBar(parent: Instance, opts: {[string]: any}?)
	local options = opts or {}
	local bar = Instance.new("Frame")
	bar.Name = options.name or "HazardStripeBar"
	bar.AnchorPoint = options.anchorPoint or Vector2.zero
	bar.Position = options.position or UDim2.fromOffset(0, 0)
	bar.Size = options.size or UDim2.new(0, 140, 0, 8)
	bar.BackgroundColor3 = Color3.fromHex("#141518")
	bar.BorderSizePixel = 0
	bar.ClipsDescendants = true
	bar.ZIndex = options.zIndex or 5
	bar.Parent = parent
	addStroke(bar, UITheme.Colors.Bronze, 1, 0.2)

	local stripeCount = options.stripeCount or 12
	local stripeSpacing = options.stripeSpacing or 14
	for i = -1, stripeCount do
		local stripe = Instance.new("Frame")
		stripe.Name = "HazardDiag" .. tostring(i)
		stripe.AnchorPoint = Vector2.new(0.5, 0.5)
		stripe.Position = UDim2.new(0, i * stripeSpacing, 0.5, 0)
		stripe.Size = UDim2.fromOffset(6, 26)
		stripe.Rotation = 38
		stripe.BackgroundColor3 = UITheme.Colors.HazardYellow
		stripe.BackgroundTransparency = 0.18
		stripe.BorderSizePixel = 0
		stripe.ZIndex = (options.zIndex or 5) + 1
		stripe.Parent = bar
	end

	return bar
end

function UITheme.addCornerBrackets(parent: Instance, color: Color3?, length: number?, thickness: number?)
	local bracketColor = color or UITheme.Colors.BronzeLight
	local len = length or 10
	local thick = thickness or 2
	local corners = {
		{px = 0, py = 0, hx = 0, hy = 0, vx = 0, vy = 0},
		{px = 1, py = 0, hx = -len, hy = 0, vx = -thick, vy = 0},
		{px = 0, py = 1, hx = 0, hy = -thick, vx = 0, vy = -len},
		{px = 1, py = 1, hx = -len, hy = -thick, vx = -thick, vy = -len},
	}
	for index, c in corners do
		local h = Instance.new("Frame")
		h.Name = "BracketH" .. tostring(index)
		h.Position = UDim2.new(c.px, c.hx, c.py, c.hy)
		h.Size = UDim2.fromOffset(len, thick)
		h.BackgroundColor3 = bracketColor
		h.BackgroundTransparency = 0.15
		h.BorderSizePixel = 0
		h.ZIndex = 5
		h.Parent = parent

		local v = Instance.new("Frame")
		v.Name = "BracketV" .. tostring(index)
		v.Position = UDim2.new(c.px, c.vx, c.py, c.vy)
		v.Size = UDim2.fromOffset(thick, len)
		v.BackgroundColor3 = bracketColor
		v.BackgroundTransparency = 0.15
		v.BorderSizePixel = 0
		v.ZIndex = 5
		v.Parent = parent
	end
end

-- StarCraft Remastered Industrial Gunmetal Armor Outer Frame
function UITheme.createArmorFrame(parent: Instance, opts: {[string]: any})
	local frame = Instance.new("Frame")
	frame.Name = opts.name or "ArmorFrame"
	frame.AnchorPoint = opts.anchorPoint or Vector2.zero
	frame.Position = opts.position or UDim2.new()
	frame.Size = opts.size or UDim2.fromScale(1, 1)
	frame.BackgroundColor3 = opts.backgroundColor or UITheme.Colors.Steel
	frame.BackgroundTransparency = opts.backgroundTransparency or 0
	frame.BorderSizePixel = 0
	frame.ClipsDescendants = opts.clipsDescendants == true
	if opts.zIndex then
		frame.ZIndex = opts.zIndex
	end
	if opts.visible ~= nil then
		frame.Visible = opts.visible
	end
	frame.Parent = parent

	addCorner(frame, opts.cornerRadius or 2)
	addStroke(frame, opts.strokeColor or UITheme.Colors.BronzeLight, opts.strokeThickness or 2, 0)
	addMetallicGradient(frame, opts.gradTop or Color3.fromHex("#1F232A"), opts.gradBot or Color3.fromHex("#0F1115"))

	-- Brushed top bronze bevel lip
	local topTrim = Instance.new("Frame")
	topTrim.Name = "ArmorTopBevel"
	topTrim.Position = UDim2.fromOffset(0, 0)
	topTrim.Size = UDim2.new(1, 0, 0, 2)
	topTrim.BackgroundColor3 = UITheme.Colors.BronzeLight
	topTrim.BackgroundTransparency = 0.15
	topTrim.BorderSizePixel = 0
	topTrim.ZIndex = (opts.zIndex or 2) + 1
	topTrim.Parent = frame

	if opts.hazardStripes ~= false then
		UITheme.createHazardStripeBar(frame, {
			name = "HazardLeft",
			position = UDim2.fromOffset(14, 3),
			size = UDim2.fromOffset(118, 7),
			stripeCount = 10,
			zIndex = (opts.zIndex or 2) + 2,
		})
		UITheme.createHazardStripeBar(frame, {
			name = "HazardRight",
			anchorPoint = Vector2.new(1, 0),
			position = UDim2.new(1, -14, 0, 3),
			size = UDim2.fromOffset(118, 7),
			stripeCount = 10,
			zIndex = (opts.zIndex or 2) + 2,
		})
	end

	if opts.rivets ~= false then
		UITheme.addRivets(frame, UITheme.Colors.Rivet, 5)
	end

	return frame
end

-- Pitch-black recessed console viewport with razor-sharp 1px glowing crimson-red border
function UITheme.createCrimsonConsole(parent: Instance, opts: {[string]: any})
	local console = Instance.new("Frame")
	console.Name = opts.name or "CrimsonConsole"
	console.AnchorPoint = opts.anchorPoint or Vector2.zero
	console.Position = opts.position or UDim2.new()
	console.Size = opts.size or UDim2.fromOffset(240, 160)
	console.BackgroundColor3 = opts.backgroundColor or UITheme.Colors.Void
	console.BackgroundTransparency = opts.backgroundTransparency or 0
	console.BorderSizePixel = 0
	console.ClipsDescendants = opts.clipsDescendants ~= false
	if opts.zIndex then
		console.ZIndex = opts.zIndex
	end
	if opts.layoutOrder then
		console.LayoutOrder = opts.layoutOrder
	end
	console.Parent = parent

	addCorner(console, opts.cornerRadius or 2)
	addStroke(console, opts.strokeColor or UITheme.Colors.CrimsonBorder, opts.strokeThickness or 1, 0)

	if opts.topGlow then
		local glow = Instance.new("Frame")
		glow.Name = "CrimsonTopGlow"
		glow.Position = UDim2.fromOffset(1, 0)
		glow.Size = UDim2.new(1, -2, 0, 1)
		glow.BackgroundColor3 = UITheme.Colors.CrimsonBright
		glow.BackgroundTransparency = 0.35
		glow.BorderSizePixel = 0
		glow.ZIndex = (opts.zIndex or 2) + 1
		glow.Parent = console
	end

	return console
end

-- 5-bar glowing green Battle.net ping meter
function UITheme.createPingMeter(parent: Instance, bars: number?, opts: {[string]: any}?)
	local options = opts or {}
	local activeBars = math.clamp(tonumber(bars) or 5, 1, 5)
	local barW = options.barWidth or 5
	local barH = options.barHeight or 12
	local gap = options.gap or 2
	local totalW = (barW * 5) + (gap * 4) + 4

	local holder = Instance.new("Frame")
	holder.Name = options.name or "PingMeter"
	holder.AnchorPoint = options.anchorPoint or Vector2.new(0.5, 0.5)
	holder.Position = options.position or UDim2.fromScale(0.5, 0.5)
	holder.Size = UDim2.fromOffset(totalW, barH + 4)
	holder.BackgroundColor3 = Color3.fromHex("#040905")
	holder.BorderSizePixel = 0
	if options.zIndex then
		holder.ZIndex = options.zIndex
	end
	holder.Parent = parent
	addStroke(holder, Color3.fromHex("#194D28"), 1, 0.25)

	local litColor = if activeBars >= 4
		then UITheme.Colors.EmeraldBright
		elseif activeBars >= 2 then UITheme.Colors.Amber
		else UITheme.Colors.Crimson

	for i = 1, 5 do
		local seg = Instance.new("Frame")
		seg.Name = "PingBar" .. tostring(i)
		seg.Position = UDim2.fromOffset(2 + (i - 1) * (barW + gap), 2)
		seg.Size = UDim2.fromOffset(barW, barH)
		seg.BackgroundColor3 = i <= activeBars and litColor or Color3.fromHex("#142419")
		seg.BorderSizePixel = 0
		if options.zIndex then
			seg.ZIndex = options.zIndex + 1
		end
		seg.Parent = holder
	end

	return holder
end

-- Iron Marines Style Circular Glowing Mobile Tactical Medallion
-- NOTE: True circular CornerRadius = UDim.new(1, 0) is used ONLY on mobile circular HUD medallions!
function UITheme.createMobileMedallion(parent: Instance, opts: {[string]: any}): TextButton
	local diameter = opts.diameter or 56
	local ringColor = opts.ringColor or UITheme.Colors.Cyan

	local btn = Instance.new("TextButton")
	btn.Name = opts.name or "MobileMedallion"
	btn.AnchorPoint = opts.anchorPoint or Vector2.zero
	btn.Position = opts.position or UDim2.new()
	btn.Size = UDim2.fromOffset(diameter, diameter)
	btn.BackgroundColor3 = opts.bgColor or Color3.fromHex("#0B1624")
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.Text = ""
	if opts.zIndex then
		btn.ZIndex = opts.zIndex
	end
	if opts.layoutOrder then
		btn.LayoutOrder = opts.layoutOrder
	end
	btn.Parent = parent

	local circle = Instance.new("UICorner")
	circle.CornerRadius = UDim.new(1, 0)
	circle.Parent = btn

	local stroke = addStroke(btn, ringColor, opts.strokeThickness or 2.5, 0)
	addMetallicGradient(btn, ringColor:Lerp(Color3.fromHex("#0A1320"), 0.72), Color3.fromHex("#060B12"))

	-- Inner luminous tactical ring
	local innerRing = Instance.new("Frame")
	innerRing.Name = "InnerGlow"
	innerRing.AnchorPoint = Vector2.new(0.5, 0.5)
	innerRing.Position = UDim2.fromScale(0.5, 0.5)
	innerRing.Size = UDim2.new(1, -8, 1, -8)
	innerRing.BackgroundColor3 = ringColor:Lerp(UITheme.Colors.Void, 0.84)
	innerRing.BorderSizePixel = 0
	innerRing.ZIndex = (opts.zIndex or 45) + 1
	innerRing.Parent = btn
	local innerCorner = Instance.new("UICorner")
	innerCorner.CornerRadius = UDim.new(1, 0)
	innerCorner.Parent = innerRing
	addStroke(innerRing, ringColor, 1, 0.45)

	local glyphText = opts.glyph or ""
	local captionText = opts.label or ""
	local glyphLabel = UITheme.createLabel(innerRing, {
		name = "Glyph",
		position = UDim2.fromOffset(0, captionText ~= "" and 4 or 0),
		size = UDim2.new(1, 0, captionText ~= "" and 0.52 or 1, 0),
		text = glyphText,
		font = UITheme.Fonts.Display,
		textSize = opts.glyphSize or (captionText ~= "" and 15 or 18),
		textColor = opts.textColor or ringColor:Lerp(Color3.new(1, 1, 1), 0.55),
		xAlign = Enum.TextXAlignment.Center,
		yAlign = Enum.TextYAlignment.Center,
		zIndex = (opts.zIndex or 45) + 2,
	})

	local capLabel = UITheme.createLabel(innerRing, {
		name = "Caption",
		anchorPoint = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 1, -5),
		size = UDim2.new(1, -4, 0, 14),
		text = captionText,
		font = UITheme.Fonts.Heading,
		textSize = opts.labelSize or 9,
		textColor = UITheme.Colors.TextPrimary,
		xAlign = Enum.TextXAlignment.Center,
		yAlign = Enum.TextYAlignment.Center,
		zIndex = (opts.zIndex or 45) + 2,
	})
	capLabel.Visible = captionText ~= ""

	-- Optional top cost badge (e.g. "50", "175")
	if opts.cost and opts.cost ~= "" then
		local costPill = Instance.new("TextLabel")
		costPill.Name = "CostBadge"
		costPill.AnchorPoint = Vector2.new(0.5, 0)
		costPill.Position = UDim2.new(0.5, 0, 0, -8)
		costPill.Size = UDim2.fromOffset(34, 15)
		costPill.BackgroundColor3 = Color3.fromHex("#090E16")
		costPill.BorderSizePixel = 0
		costPill.Text = tostring(opts.cost)
		costPill.TextColor3 = UITheme.Colors.Amber
		costPill.Font = UITheme.Fonts.Mono
		costPill.TextSize = 10
		costPill.ZIndex = (opts.zIndex or 45) + 4
		costPill.Parent = btn
		addCorner(costPill, 3)
		addStroke(costPill, UITheme.Colors.Amber, 1, 0.25)
	end

	-- Optional bottom count/hotkey badge
	if opts.subBadge and opts.subBadge ~= "" then
		local subPill = Instance.new("TextLabel")
		subPill.Name = "SubBadge"
		subPill.AnchorPoint = Vector2.new(0.5, 1)
		subPill.Position = UDim2.new(0.5, 0, 1, 6)
		subPill.Size = UDim2.fromOffset(26, 14)
		subPill.BackgroundColor3 = Color3.fromHex("#0A1624")
		subPill.BorderSizePixel = 0
		subPill.Text = tostring(opts.subBadge)
		subPill.TextColor3 = UITheme.Colors.TextPrimary
		subPill.Font = UITheme.Fonts.Mono
		subPill.TextSize = 9
		subPill.ZIndex = (opts.zIndex or 45) + 4
		subPill.Parent = btn
		addCorner(subPill, 3)
		addStroke(subPill, ringColor, 1, 0.2)
	end

	btn:SetAttribute("RingColorHex", ringColor:ToHex())

	btn.MouseButton1Down:Connect(function()
		stroke.Thickness = 3.5
		innerRing.BackgroundColor3 = ringColor:Lerp(UITheme.Colors.Void, 0.55)
	end)
	btn.MouseButton1Up:Connect(function()
		stroke.Thickness = opts.strokeThickness or 2.5
		innerRing.BackgroundColor3 = ringColor:Lerp(UITheme.Colors.Void, 0.84)
	end)

	if opts.onClick then
		btn.Activated:Connect(opts.onClick)
	end

	return btn, capLabel, glyphLabel, stroke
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

	addCorner(panel, opts.cornerRadius ~= nil and opts.cornerRadius or 2)
	addStroke(panel, opts.strokeColor or UITheme.Colors.BevelRim, opts.strokeThickness or 1, opts.strokeTransparency or 0)

	if opts.gradient ~= false then
		local topColor = opts.gradTop or Color3.fromHex("#1B1E24")
		local botColor = opts.gradBot or Color3.fromHex("#0D0F13")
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

	if opts.rivets then
		UITheme.addRivets(panel, UITheme.Colors.Rivet, 5)
	end

	if opts.brackets then
		UITheme.addCornerBrackets(panel, opts.bracketColor or opts.accentColor or UITheme.Colors.BronzeLight, opts.bracketLength or 9, 2)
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
	local height = opts.height or 32
	local holder = Instance.new("Frame")
	holder.Name = opts.name or "SectionHeader"
	holder.Position = opts.position or UDim2.fromOffset(0, 0)
	holder.Size = opts.size or UDim2.new(1, 0, 0, height)
	holder.BackgroundColor3 = Color3.fromHex("#131519")
	holder.BackgroundTransparency = opts.transparent and 1 or 0.15
	holder.BorderSizePixel = 0
	if opts.zIndex then
		holder.ZIndex = opts.zIndex
	end
	holder.Parent = parent

	local pipColor = opts.pipColor or UITheme.Colors.CrimsonBright
	local pip = Instance.new("Frame")
	pip.Name = "StatusPip"
	pip.AnchorPoint = Vector2.new(0, 0.5)
	pip.Position = UDim2.new(0, 10, 0.5, 0)
	pip.Size = UDim2.fromOffset(6, 6)
	pip.BackgroundColor3 = pipColor
	pip.BorderSizePixel = 0
	pip.Rotation = 45
	pip.Parent = holder

	local title = UITheme.createLabel(holder, {
		name = opts.titleName or "Title",
		position = UDim2.fromOffset(22, 0),
		size = UDim2.new(1, -130, 1, -2),
		text = opts.title or "SECTION",
		font = UITheme.Fonts.Heading,
		textSize = opts.textSize or 13,
		textColor = opts.titleColor or UITheme.Colors.IceBlue,
	})

	local rightBadge = nil
	if opts.badgeText then
		rightBadge = UITheme.createBadge(holder, {
			name = opts.badgeName or "HeaderBadge",
			anchorPoint = Vector2.new(1, 0.5),
			position = UDim2.new(1, -10, 0.5, 0),
			size = opts.badgeSize or UDim2.fromOffset(96, 20),
			text = opts.badgeText,
			color = opts.badgeColor or UITheme.Colors.CrimsonBright,
		})
	end

	local rule = Instance.new("Frame")
	rule.Name = "Divider"
	rule.AnchorPoint = Vector2.new(0, 1)
	rule.Position = UDim2.new(0, 0, 1, 0)
	rule.Size = UDim2.new(1, 0, 0, 1)
	rule.BackgroundColor3 = UITheme.Colors.CrimsonBorder
	rule.BackgroundTransparency = 0.2
	rule.BorderSizePixel = 0
	rule.Parent = holder

	return holder, title, rightBadge
end

function UITheme.createBadge(parent: Instance, opts: {[string]: any})
	local accent = opts.color or UITheme.Colors.CrimsonBright
	local badge = Instance.new("TextLabel")
	badge.Name = opts.name or "Badge"
	badge.AnchorPoint = opts.anchorPoint or Vector2.zero
	badge.Position = opts.position or UDim2.new()
	badge.Size = opts.size or UDim2.fromOffset(82, 20)
	badge.BackgroundColor3 = opts.bgColor or accent:Lerp(UITheme.Colors.Void, 0.82)
	badge.BorderSizePixel = 0
	badge.Text = opts.text or "STATUS"
	badge.TextColor3 = opts.textColor or accent:Lerp(Color3.new(1, 1, 1), 0.3)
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
	addCorner(badge, 2)
	addStroke(badge, accent, 1, 0.25)
	return badge
end

function UITheme.setBadgeTone(badge: TextLabel, text: string, accent: Color3)
	badge.Text = text
	badge.BackgroundColor3 = accent:Lerp(UITheme.Colors.Void, 0.82)
	badge.TextColor3 = accent:Lerp(Color3.new(1, 1, 1), 0.3)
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
		stroke.Thickness = active and 1.8 or 1
	end
end

function UITheme.createButton(parent: Instance, opts: {[string]: any}): TextButton
	local styleName = opts.style or "secondary"
	local spec = BUTTON_STYLES[styleName] or BUTTON_STYLES.secondary

	local btn = Instance.new("TextButton")
	btn.Name = opts.name or "Button"
	btn.AnchorPoint = opts.anchorPoint or Vector2.zero
	btn.Position = opts.position or UDim2.new()
	btn.Size = opts.size or UDim2.fromOffset(140, 40)
	btn.BackgroundColor3 = spec.bg
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.Text = opts.text or "BUTTON"
	btn.TextColor3 = opts.textColor or spec.text
	btn.Font = opts.font or UITheme.Fonts.Heading
	btn.TextSize = opts.textSize or 13
	btn.TextWrapped = opts.wrapped == true
	if opts.xAlign then
		btn.TextXAlignment = opts.xAlign
	end
	if opts.zIndex then
		btn.ZIndex = opts.zIndex
	end
	if opts.layoutOrder then
		btn.LayoutOrder = opts.layoutOrder
	end
	btn:SetAttribute("ThemeStyle", styleName)
	btn.Parent = parent

	local radius = opts.cornerRadius ~= nil and opts.cornerRadius or 2
	addCorner(btn, radius)
	local stroke = addStroke(btn, opts.strokeColor or spec.stroke, opts.strokeThickness or 1, 0)
	addMetallicGradient(btn, spec.gradTop, spec.gradBot)

	-- Classic heavy bevel inner highlight for Battle.net sidebar nav buttons
	if styleName == "bnetNav" then
		local topBevel = Instance.new("Frame")
		topBevel.Name = "BevelTop"
		topBevel.Position = UDim2.fromOffset(1, 1)
		topBevel.Size = UDim2.new(1, -2, 0, 2)
		topBevel.BackgroundColor3 = Color3.fromHex("#7D6B57")
		topBevel.BackgroundTransparency = 0.35
		topBevel.BorderSizePixel = 0
		topBevel.ZIndex = (opts.zIndex or 1) + 1
		topBevel.Parent = btn

		local leftGlow = Instance.new("Frame")
		leftGlow.Name = "SideAccent"
		leftGlow.Position = UDim2.fromOffset(0, 3)
		leftGlow.Size = UDim2.new(0, 3, 1, -6)
		leftGlow.BackgroundColor3 = UITheme.Colors.CrimsonBorder
		leftGlow.BorderSizePixel = 0
		leftGlow.ZIndex = (opts.zIndex or 1) + 1
		leftGlow.Parent = btn
	end

	if opts.hotkey and opts.hotkey ~= "" then
		local pill = Instance.new("TextLabel")
		pill.Name = "HotkeyPill"
		pill.AnchorPoint = Vector2.new(1, 0)
		pill.Position = UDim2.new(1, -3, 0, 3)
		pill.Size = UDim2.fromOffset(18, 15)
		pill.BackgroundColor3 = UITheme.Colors.Void
		pill.BackgroundTransparency = 0.15
		pill.BorderSizePixel = 0
		pill.Text = opts.hotkey
		pill.TextColor3 = UITheme.Colors.Amber
		pill.Font = UITheme.Fonts.Mono
		pill.TextSize = 10
		pill.ZIndex = (opts.zIndex or 1) + 2
		pill.Parent = btn
		addCorner(pill, 2)
		addStroke(pill, UITheme.Colors.CrimsonBorder, 1, 0.25)
	end

	local function currentSpec()
		local s = btn:GetAttribute("ThemeStyle")
		return BUTTON_STYLES[tostring(s or styleName)] or spec
	end

	btn.MouseEnter:Connect(function()
		local s = currentSpec()
		btn.BackgroundColor3 = s.bgHover
		stroke.Color = s.strokeHover
		if s.textHover and not opts.textColor then
			btn.TextColor3 = s.textHover
		end
	end)
	btn.MouseLeave:Connect(function()
		local s = currentSpec()
		btn.BackgroundColor3 = s.bg
		stroke.Color = opts.strokeColor or s.stroke
		if not opts.textColor then
			btn.TextColor3 = s.text
		end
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
	box.Size = opts.size or UDim2.new(1, 0, 0, 36)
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

	addCorner(box, opts.cornerRadius ~= nil and opts.cornerRadius or 2)
	local normalStrokeColor = opts.strokeColor or UITheme.Colors.CrimsonBorder
	local stroke = addStroke(box, normalStrokeColor, 1, 0)

	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 10)
	pad.PaddingRight = UDim.new(0, 10)
	pad.PaddingTop = UDim.new(0, opts.multiLine and 8 or 0)
	pad.PaddingBottom = UDim.new(0, opts.multiLine and 8 or 0)
	pad.Parent = box

	box.Focused:Connect(function()
		stroke.Color = UITheme.Colors.CrimsonBright
		stroke.Thickness = 1.5
	end)
	box.FocusLost:Connect(function()
		stroke.Color = normalStrokeColor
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

	local dialog = UITheme.createArmorFrame(backdrop, {
		name = opts.dialogName or "Dialog",
		anchorPoint = Vector2.new(0.5, 0.5),
		position = UDim2.fromScale(0.5, 0.5),
		size = opts.size or UDim2.fromOffset(540, 400),
		strokeColor = opts.accentColor or UITheme.Colors.BronzeLight,
		strokeThickness = 2,
		clipsDescendants = true,
		hazardStripes = true,
		rivets = true,
	})
	dialog.Active = true

	local headerHeight = opts.headerHeight or 48
	local footerHeight = opts.footerHeight or 58

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Position = UDim2.fromOffset(0, 10)
	header.Size = UDim2.new(1, 0, 0, headerHeight - 8)
	header.BackgroundColor3 = UITheme.Colors.SteelDark
	header.BackgroundTransparency = 0.25
	header.BorderSizePixel = 0
	header.Parent = dialog

	local pip = Instance.new("Frame")
	pip.Name = "HeaderPip"
	pip.AnchorPoint = Vector2.new(0, 0.5)
	pip.Position = UDim2.new(0, 16, 0.5, 0)
	pip.Size = UDim2.fromOffset(7, 7)
	pip.Rotation = 45
	pip.BackgroundColor3 = opts.accentColor or UITheme.Colors.CrimsonBright
	pip.BorderSizePixel = 0
	pip.Parent = header

	local titleLabel = UITheme.createLabel(header, {
		name = opts.titleName or "Title",
		position = UDim2.fromOffset(32, 0),
		size = UDim2.new(1, -90, 1, 0),
		text = opts.title or Localization.t("modal.defaultTitle"),
		font = UITheme.Fonts.Heading,
		textSize = 16,
		textColor = opts.titleColor or UITheme.Colors.IceBlue,
		wrapped = true,
	})

	local closeButton = UITheme.createButton(header, {
		name = "HeaderClose",
		anchorPoint = Vector2.new(1, 0.5),
		position = UDim2.new(1, -12, 0.5, 0),
		size = UDim2.fromOffset(30, 28),
		text = "X",
		style = "crimson",
		textSize = 12,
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
	headerRule.BackgroundColor3 = UITheme.Colors.CrimsonBorder
	headerRule.BorderSizePixel = 0
	headerRule.Parent = header

	local body = Instance.new("Frame")
	body.Name = "Body"
	body.Position = UDim2.fromOffset(16, headerHeight + 10)
	body.Size = UDim2.new(1, -32, 1, -(headerHeight + footerHeight + 20))
	body.BackgroundTransparency = 1
	body.BorderSizePixel = 0
	body.Parent = dialog

	local footer = Instance.new("Frame")
	footer.Name = "Footer"
	footer.AnchorPoint = Vector2.new(0, 1)
	footer.Position = UDim2.new(0, 0, 1, 0)
	footer.Size = UDim2.new(1, 0, 0, footerHeight)
	footer.BackgroundColor3 = UITheme.Colors.Void
	footer.BackgroundTransparency = 0.2
	footer.BorderSizePixel = 0
	footer.Parent = dialog

	local footerRule = Instance.new("Frame")
	footerRule.Position = UDim2.fromOffset(0, 0)
	footerRule.Size = UDim2.new(1, 0, 0, 1)
	footerRule.BackgroundColor3 = UITheme.Colors.CrimsonBorder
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

-- Industrial Gunmetal / Weathered Iron Bulkhead Background (Battle.net Remastered tone)
function UITheme.createAtmosphericBackdrop(parent: Instance)
	local bg = Instance.new("Frame")
	bg.Name = "AtmosphericBackdrop"
	bg.Position = UDim2.fromScale(0, 0)
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = UITheme.Colors.Slate
	bg.BorderSizePixel = 0
	bg.ZIndex = 0
	bg.Parent = parent

	local grad = Instance.new("UIGradient")
	grad.Rotation = 120
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#191B20")),
		ColorSequenceKeypoint.new(0.42, Color3.fromHex("#111317")),
		ColorSequenceKeypoint.new(0.74, Color3.fromHex("#191411")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#0B0C0F")),
	})
	grad.Parent = bg

	-- Optional custom 2D lobby backdrop image if provided by owner in AssetCatalog
	AssetCatalog.applyOrFallback(bg, "Backdrop", "LobbyBackdrop", nil, {
		ScaleType = Enum.ScaleType.Crop,
		ImageTransparency = 0.45,
		ZIndex = 0,
	})

	-- Brushed bulkhead armor plate seams
	local grid = Instance.new("Frame")
	grid.Name = "ArmorPlateGrid"
	grid.Size = UDim2.fromScale(1, 1)
	grid.BackgroundTransparency = 1
	grid.ZIndex = 1
	grid.Parent = bg

	for i = 1, 7 do
		local vLine = Instance.new("Frame")
		vLine.Position = UDim2.fromScale(i * 0.125, 0)
		vLine.Size = UDim2.new(0, 1, 1, 0)
		vLine.BackgroundColor3 = UITheme.Colors.Bronze
		vLine.BackgroundTransparency = 0.72
		vLine.BorderSizePixel = 0
		vLine.Parent = grid
	end
	for i = 1, 4 do
		local hLine = Instance.new("Frame")
		hLine.Position = UDim2.fromScale(0, i * 0.2)
		hLine.Size = UDim2.new(1, 0, 0, 1)
		hLine.BackgroundColor3 = UITheme.Colors.Bronze
		hLine.BackgroundTransparency = 0.75
		hLine.BorderSizePixel = 0
		hLine.Parent = grid
	end

	-- Subtle crimson-rust industrial horizon band
	local horizon = Instance.new("Frame")
	horizon.Name = "HorizonGlow"
	horizon.Position = UDim2.new(0, 0, 0, 74)
	horizon.Size = UDim2.new(1, 0, 0, 2)
	horizon.BackgroundColor3 = UITheme.Colors.CrimsonBorder
	horizon.BackgroundTransparency = 0.4
	horizon.BorderSizePixel = 0
	horizon.ZIndex = 1
	horizon.Parent = bg

	return bg
end

function UITheme.createEmblem(parent: Instance, kind: string, accentColor: Color3?)
	local color = accentColor or UITheme.Colors.Amber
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
			local outer = Instance.new("Frame")
			outer.AnchorPoint = Vector2.new(0.5, 0.5)
			outer.Position = UDim2.fromScale(0.5, 0.5)
			outer.Size = UDim2.fromScale(0.74, 0.74)
			outer.Rotation = 45
			outer.BackgroundColor3 = UITheme.Colors.Steel
			outer.BorderSizePixel = 0
			outer.Parent = target
			addCorner(outer, 2)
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
			core.BackgroundColor3 = UITheme.Colors.CrimsonBright
			core.BorderSizePixel = 0
			core.Parent = target
			addStroke(core, Color3.new(1, 1, 1), 1, 0.3)
		elseif kind == "Minerals" then
			local shard1 = Instance.new("Frame")
			shard1.AnchorPoint = Vector2.new(0.5, 0.5)
			shard1.Position = UDim2.fromScale(0.42, 0.52)
			shard1.Size = UDim2.fromScale(0.34, 0.72)
			shard1.Rotation = -14
			shard1.BackgroundColor3 = UITheme.Colors.Cyan
			shard1.BorderSizePixel = 0
			shard1.Parent = target
			addCorner(shard1, 1)

			local shard2 = Instance.new("Frame")
			shard2.AnchorPoint = Vector2.new(0.5, 0.5)
			shard2.Position = UDim2.fromScale(0.66, 0.58)
			shard2.Size = UDim2.fromScale(0.28, 0.56)
			shard2.Rotation = 16
			shard2.BackgroundColor3 = Color3.fromHex("#7DD3FC")
			shard2.BorderSizePixel = 0
			shard2.Parent = target
			addCorner(shard2, 1)
		elseif kind == "Gas" then
			local body = Instance.new("Frame")
			body.AnchorPoint = Vector2.new(0.5, 0.5)
			body.Position = UDim2.fromScale(0.5, 0.54)
			body.Size = UDim2.fromScale(0.58, 0.68)
			body.BackgroundColor3 = UITheme.Colors.Emerald
			body.BorderSizePixel = 0
			body.Parent = target
			addCorner(body, 2)
			addStroke(body, Color3.fromHex("#86EFAC"), 1, 0.2)

			local cap = Instance.new("Frame")
			cap.AnchorPoint = Vector2.new(0.5, 0.5)
			cap.Position = UDim2.fromScale(0.5, 0.18)
			cap.Size = UDim2.fromScale(0.36, 0.16)
			cap.BackgroundColor3 = UITheme.Colors.TextMuted
			cap.BorderSizePixel = 0
			cap.Parent = target
		elseif kind == "Supply" then
			local dome = Instance.new("Frame")
			dome.AnchorPoint = Vector2.new(0.5, 0.5)
			dome.Position = UDim2.fromScale(0.5, 0.44)
			dome.Size = UDim2.fromScale(0.68, 0.56)
			dome.BackgroundColor3 = UITheme.Colors.TextPrimary
			dome.BorderSizePixel = 0
			dome.Parent = target
			addCorner(dome, 3)

			local visor = Instance.new("Frame")
			visor.AnchorPoint = Vector2.new(0.5, 0.5)
			visor.Position = UDim2.fromScale(0.5, 0.52)
			visor.Size = UDim2.fromScale(0.46, 0.2)
			visor.BackgroundColor3 = UITheme.Colors.Amber
			visor.BorderSizePixel = 0
			visor.Parent = target

			local chin = Instance.new("Frame")
			chin.AnchorPoint = Vector2.new(0.5, 0.5)
			chin.Position = UDim2.fromScale(0.5, 0.78)
			chin.Size = UDim2.fromScale(0.44, 0.18)
			chin.BackgroundColor3 = UITheme.Colors.TextMuted
			chin.BorderSizePixel = 0
			chin.Parent = target
		elseif kind == "Radar" then
			local ring1 = Instance.new("Frame")
			ring1.AnchorPoint = Vector2.new(0.5, 0.5)
			ring1.Position = UDim2.fromScale(0.5, 0.5)
			ring1.Size = UDim2.fromScale(0.86, 0.86)
			ring1.BackgroundColor3 = UITheme.Colors.Void
			ring1.BackgroundTransparency = 0.15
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
			dot.BackgroundColor3 = UITheme.Colors.CrimsonBright
			dot.BorderSizePixel = 0
			dot.Parent = target
			addCorner(dot, 999)
		else
			local frameBox = Instance.new("Frame")
			frameBox.AnchorPoint = Vector2.new(0.5, 0.5)
			frameBox.Position = UDim2.fromScale(0.5, 0.5)
			frameBox.Size = UDim2.fromScale(0.86, 0.86)
			frameBox.BackgroundColor3 = UITheme.Colors.Void
			frameBox.BackgroundTransparency = 0.2
			frameBox.BorderSizePixel = 0
			frameBox.Parent = target
			addCorner(frameBox, 2)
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
				textSize = 14,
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
	viewport.BackgroundColor3 = Color3.fromHex("#09100E")
	viewport.BorderSizePixel = 0
	viewport.ClipsDescendants = true
	viewport.Parent = container
	addCorner(viewport, 2)

	if typeof(mapModule) ~= "table" then
		local emptyRadar = Instance.new("Frame")
		emptyRadar.AnchorPoint = Vector2.new(0.5, 0.5)
		emptyRadar.Position = UDim2.fromScale(0.5, 0.46)
		emptyRadar.Size = UDim2.fromOffset(60, 60)
		emptyRadar.BackgroundTransparency = 1
		emptyRadar.Parent = viewport
		UITheme.createEmblem(emptyRadar, "Radar", UITheme.Colors.EmeraldBright)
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

	local terrainHex = mapModule.MinimapData and mapModule.MinimapData.TerrainColor
	local baseTerrain = Color3.fromHex("#1F2A1F")
	if type(terrainHex) == "string" then
		local ok, parsed = pcall(Color3.fromHex, terrainHex)
		if ok and typeof(parsed) == "Color3" then
			baseTerrain = parsed:Lerp(Color3.fromHex("#0E1410"), 0.46)
		end
	end
	viewport.BackgroundColor3 = baseTerrain

	-- Subtle tactical radar coordinate grid
	for i = 1, 3 do
		local gx = Instance.new("Frame")
		gx.Position = UDim2.fromScale(i * 0.25, 0)
		gx.Size = UDim2.new(0, 1, 1, 0)
		gx.BackgroundColor3 = UITheme.Colors.EmeraldBright
		gx.BackgroundTransparency = 0.88
		gx.BorderSizePixel = 0
		gx.ZIndex = 2
		gx.Parent = viewport

		local gy = Instance.new("Frame")
		gy.Position = UDim2.fromScale(0, i * 0.25)
		gy.Size = UDim2.new(1, 0, 0, 1)
		gy.BackgroundColor3 = UITheme.Colors.EmeraldBright
		gy.BackgroundTransparency = 0.88
		gy.BorderSizePixel = 0
		gy.ZIndex = 2
		gy.Parent = viewport
	end

	local function toUV(x: number, z: number): (number, number)
		return math.clamp((x + width * 0.5) / width, 0, 1),
			math.clamp((z + length * 0.5) / length, 0, 1)
	end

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
				plate.BackgroundColor3 = Color3.fromHex("#3B3427")
				plate.BackgroundTransparency = 0.35
				plate.BorderSizePixel = 0
				plate.ZIndex = 2
				plate.Parent = viewport
				addStroke(plate, UITheme.Colors.BronzeLight, 1, 0.5)
			end
		end
	end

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
				block.BackgroundColor3 = Color3.fromHex("#2F2B26")
				block.BorderSizePixel = 0
				block.ZIndex = 3
				block.Parent = viewport
				addStroke(block, Color3.fromHex("#5C5349"), 1, 0.25)
			end
		end
	end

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
				ridge.BackgroundColor3 = Color3.fromHex("#4A443C")
				ridge.BorderSizePixel = 0
				ridge.ZIndex = 3
				ridge.Parent = viewport
				addStroke(ridge, Color3.fromHex("#7D7366"), 1, 0.35)
			end
		end
	end

	-- Glowing cyan mineral clusters (classic StarCraft minimap mineral color!)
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
				dot.Size = UDim2.fromOffset(6, 6)
				dot.BackgroundColor3 = UITheme.Colors.EmeraldBright
				dot.BorderSizePixel = 0
				dot.ZIndex = 4
				dot.Parent = viewport
				addCorner(dot, 999)
				addStroke(dot, Color3.fromHex("#BBF7D0"), 1, 0.25)
			end
		end
	end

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
				addCorner(marker, 2)
				addStroke(marker, teamColor, 1.5, 0)
			end
		end
	end

	if showFooter then
		local footerBar = Instance.new("Frame")
		footerBar.Name = "MapPreviewMeta"
		footerBar.AnchorPoint = Vector2.new(0, 1)
		footerBar.Position = UDim2.new(0, 0, 1, 0)
		footerBar.Size = UDim2.new(1, 0, 0, 22)
		footerBar.BackgroundColor3 = UITheme.Colors.Void
		footerBar.BackgroundTransparency = 0.18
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
			textColor = UITheme.Colors.IceBlue,
			zIndex = 7,
		})
	end

	return viewport
end

return table.freeze(UITheme)
