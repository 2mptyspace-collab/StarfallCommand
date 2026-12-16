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

-- Guaranteed Korean Hangul-capable Roblox fonts only (never use non-Hangul sci-fi/mono fonts!)
UITheme.Fonts = table.freeze({
	Display = Enum.Font.GothamBold,
	Heading = Enum.Font.GothamBold,
	SemiBold = Enum.Font.GothamMedium,
	Body = Enum.Font.Gotham,
	Mono = Enum.Font.SourceSansSemibold,
})

local BUTTON_STYLES = {
	-- Classic heavy-beveled dark iron/bronze Battle.net sidebar button
	bnetNav = {
		bg = Color3.fromHex("#2B2520"),
		bgHover = Color3.fromHex("#3D3630"),
		bgDown = Color3.fromHex("#1B1612"),
		stroke = Color3.fromHex("#7D6B57"),
		strokeHover = Color3.fromHex("#A89680"),
		text = Color3.fromHex("#F5ECD8"),
		textHover = Color3.fromHex("#FFFFFF"),
	},
	-- Pitch-black recessed with crisp border & Battle.net glowing green text
	crimsonGreen = {
		bg = Color3.fromHex("#0D0E12"),
		bgHover = Color3.fromHex("#182026"),
		bgDown = Color3.fromHex("#08090C"),
		stroke = Color3.fromHex("#3F4C5A"),
		strokeHover = Color3.fromHex("#64788C"),
		text = Color3.fromHex("#4ADE80"),
		textHover = Color3.fromHex("#86EFAC"),
	},
	-- Pitch-black recessed with crisp border & bright crisp white text
	crimson = {
		bg = Color3.fromHex("#14171E"),
		bgHover = Color3.fromHex("#222834"),
		bgDown = Color3.fromHex("#0C0E13"),
		stroke = Color3.fromHex("#4B5563"),
		strokeHover = Color3.fromHex("#7A8699"),
		text = Color3.fromHex("#F3F4F6"),
		textHover = Color3.fromHex("#FFFFFF"),
	},
	-- Industrial dark steel primary CTA
	primary = {
		bg = Color3.fromHex("#1F2633"),
		bgHover = Color3.fromHex("#2E384B"),
		bgDown = Color3.fromHex("#141922"),
		stroke = Color3.fromHex("#64748B"),
		strokeHover = Color3.fromHex("#94A3B8"),
		text = Color3.fromHex("#FFFFFF"),
		textHover = Color3.fromHex("#FEF3C7"),
	},
	-- Weathered bronze-amber military confirmation
	amber = {
		bg = Color3.fromHex("#3B280C"),
		bgHover = Color3.fromHex("#573B12"),
		bgDown = Color3.fromHex("#261A08"),
		stroke = Color3.fromHex("#D4941E"),
		strokeHover = Color3.fromHex("#FACC15"),
		text = Color3.fromHex("#FEF3C7"),
		textHover = Color3.fromHex("#FDE047"),
	},
	-- Brushed gunmetal steel secondary control
	secondary = {
		bg = Color3.fromHex("#20242C"),
		bgHover = Color3.fromHex("#2E3440"),
		bgDown = Color3.fromHex("#14171D"),
		stroke = Color3.fromHex("#665B4E"),
		strokeHover = Color3.fromHex("#94A3B8"),
		text = Color3.fromHex("#E5E7EB"),
		textHover = Color3.fromHex("#FFFFFF"),
	},
	-- Dark obsidian with luminous emerald trim
	success = {
		bg = Color3.fromHex("#0D2B1B"),
		bgHover = Color3.fromHex("#144229"),
		bgDown = Color3.fromHex("#081C11"),
		stroke = Color3.fromHex("#22C55E"),
		strokeHover = Color3.fromHex("#4ADE80"),
		text = Color3.fromHex("#A7F3D0"),
		textHover = Color3.fromHex("#ECFDF5"),
	},
	-- Deep alert crimson (no glowing red hover outline)
	danger = {
		bg = Color3.fromHex("#471217"),
		bgHover = Color3.fromHex("#5E1B22"),
		bgDown = Color3.fromHex("#2E0B0E"),
		stroke = Color3.fromHex("#7F2B32"),
		strokeHover = Color3.fromHex("#A1464E"),
		text = Color3.fromHex("#FEE2E2"),
		textHover = Color3.fromHex("#FFFFFF"),
	},
	-- Recessed dark terminal ghost button
	ghost = {
		bg = Color3.fromHex("#111318"),
		bgHover = Color3.fromHex("#1D212B"),
		bgDown = Color3.fromHex("#090A0D"),
		stroke = Color3.fromHex("#374151"),
		strokeHover = Color3.fromHex("#6B7280"),
		text = Color3.fromHex("#D1D5DB"),
		textHover = Color3.fromHex("#F9FAFB"),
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

-- Crisp riveted corner bolts (4x4 metallic square studs, lightweight without per-rivet UIStroke)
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
		stud.Active = false
		stud.ZIndex = 1
		stud.Parent = parent
	end
end

-- Lightweight industrial black/yellow hazard accent bar (zero rotated/clipped child spam)
function UITheme.createHazardStripeBar(parent: Instance, opts: {[string]: any}?)
	local options = opts or {}
	local bar = Instance.new("Frame")
	bar.Name = options.name or "HazardStripeBar"
	bar.AnchorPoint = options.anchorPoint or Vector2.zero
	bar.Position = options.position or UDim2.fromOffset(0, 0)
	bar.Size = options.size or UDim2.new(0, 120, 0, 6)
	bar.BackgroundColor3 = Color3.fromHex("#18191D")
	bar.BorderSizePixel = 0
	bar.Active = false
	bar.ZIndex = options.zIndex or 1
	bar.Parent = parent

	-- 3 crisp non-rotated hazard blocks preserve the industrial trim with minimal draw calls
	local segCount = 3
	for i = 0, segCount - 1 do
		local block = Instance.new("Frame")
		block.Name = "HazardSeg" .. tostring(i + 1)
		block.Position = UDim2.new(i * 0.34 + 0.02, 0, 0, 1)
		block.Size = UDim2.new(0.24, 0, 1, -2)
		block.BackgroundColor3 = UITheme.Colors.HazardYellow
		block.BackgroundTransparency = 0.2
		block.BorderSizePixel = 0
		block.Active = false
		block.ZIndex = 1
		block.Parent = bar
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
		h.Active = false
		h.ZIndex = 1
		h.Parent = parent

		local v = Instance.new("Frame")
		v.Name = "BracketV" .. tostring(index)
		v.Position = UDim2.new(c.px, c.vx, c.py, c.vy)
		v.Size = UDim2.fromOffset(thick, len)
		v.BackgroundColor3 = bracketColor
		v.BackgroundTransparency = 0.15
		v.BorderSizePixel = 0
		v.Active = false
		v.ZIndex = 1
		v.Parent = parent
	end
end

-- StarCraft Remastered Industrial Gunmetal Armor Outer Frame
function UITheme.createArmorFrame(parent: Instance, opts: {[string]: any})
	local battleNetFrameId = if opts.useFrameArt ~= false then AssetCatalog.getBattleNetFrame() else nil
	local hasFrameArt = battleNetFrameId ~= nil

	local frame = Instance.new("Frame")
	frame.Name = opts.name or "ArmorFrame"
	frame.AnchorPoint = opts.anchorPoint or Vector2.zero
	frame.Position = opts.position or UDim2.new()
	frame.Size = opts.size or UDim2.fromScale(1, 1)
	-- Pure white base when using procedural UIGradient; sleek translucent dark interior when sf_BattleNetFrame is active
	frame.BackgroundColor3 = if hasFrameArt then (opts.backgroundColor or Color3.fromRGB(9, 11, 15)) else Color3.new(1, 1, 1)
	frame.BackgroundTransparency = if opts.backgroundTransparency ~= nil then opts.backgroundTransparency else (if hasFrameArt then 0.32 else 0)
	frame.BorderSizePixel = 0
	frame.Active = opts.active == true
	frame.ClipsDescendants = if opts.clipsDescendants ~= nil then opts.clipsDescendants == true else hasFrameArt
	if opts.zIndex then
		frame.ZIndex = opts.zIndex
	end
	if opts.visible ~= nil then
		frame.Visible = opts.visible
	end
	frame.Parent = parent

	if hasFrameArt then
		local frameArt = Instance.new("ImageLabel")
		frameArt.Name = "ArmorFrameArt"
		frameArt.AnchorPoint = Vector2.new(0.5, 0.5)
		frameArt.Position = UDim2.fromScale(0.5, 0.5)
		frameArt.Size = UDim2.fromScale(1.06, 1.06)
		frameArt.BackgroundTransparency = 1
		frameArt.BorderSizePixel = 0
		frameArt.Image = battleNetFrameId :: string
		frameArt.ScaleType = Enum.ScaleType.Stretch
		frameArt.Active = false
		frameArt.ZIndex = 1
		frameArt.Parent = frame

		local padX = opts.contentInsetX or opts.contentInset or 18
		local padY = opts.contentInsetY or opts.contentInset or 16
		local scaleX = opts.contentInsetScaleX or 0.015
		local scaleY = opts.contentInsetScaleY or 0.015
		local content = Instance.new("Frame")
		content.Name = "ArmorContent"
		content.Position = UDim2.new(scaleX, padX, scaleY, padY)
		content.Size = UDim2.new(1 - scaleX * 2, -padX * 2, 1 - scaleY * 2, -padY * 2)
		content.BackgroundTransparency = 1
		content.BorderSizePixel = 0
		content.ClipsDescendants = true
		content.Active = false
		content.ZIndex = 2
		content.Parent = frame
		return frame, content
	end

	addCorner(frame, opts.cornerRadius or 2)
	addStroke(frame, opts.strokeColor or UITheme.Colors.BronzeLight, opts.strokeThickness or 2, 0)
	addMetallicGradient(frame, opts.gradTop or Color3.fromHex("#252932"), opts.gradBot or Color3.fromHex("#12151B"))

	-- Brushed top bronze bevel lip (ZIndex = 1 so content at ZIndex >= 2 is always on top)
	local topTrim = Instance.new("Frame")
	topTrim.Name = "ArmorTopBevel"
	topTrim.Position = UDim2.fromOffset(0, 0)
	topTrim.Size = UDim2.new(1, 0, 0, 2)
	topTrim.BackgroundColor3 = UITheme.Colors.BronzeLight
	topTrim.BackgroundTransparency = 0.15
	topTrim.BorderSizePixel = 0
	topTrim.Active = false
	topTrim.ZIndex = 1
	topTrim.Parent = frame

	if opts.hazardStripes ~= false then
		UITheme.createHazardStripeBar(frame, {
			name = "HazardLeft",
			position = UDim2.fromOffset(14, 3),
			size = UDim2.fromOffset(118, 7),
			stripeCount = 10,
			zIndex = 1,
		})
		UITheme.createHazardStripeBar(frame, {
			name = "HazardRight",
			anchorPoint = Vector2.new(1, 0),
			position = UDim2.new(1, -14, 0, 3),
			size = UDim2.fromOffset(118, 7),
			stripeCount = 10,
			zIndex = 1,
		})
	end

	if opts.rivets ~= false then
		UITheme.addRivets(frame, UITheme.Colors.Rivet, 5)
	end

	return frame, frame
end

-- Crisp aspect-ratio-independent dark translucent console with uniform 1px crimson border & clean inner padding
function UITheme.createCrimsonConsole(parent: Instance, opts: {[string]: any})
	local useContentWrapper = opts.useFrameArt ~= false

	local console = Instance.new("Frame")
	console.Name = opts.name or "CrimsonConsole"
	console.AnchorPoint = opts.anchorPoint or Vector2.zero
	console.Position = opts.position or UDim2.new()
	console.Size = opts.size or UDim2.fromOffset(240, 160)
	console.BackgroundColor3 = opts.backgroundColor or Color3.fromHex("#06080E")
	console.BackgroundTransparency = if opts.backgroundTransparency ~= nil then opts.backgroundTransparency else 0.16
	console.BorderSizePixel = 0
	console.Active = opts.active == true
	console.ClipsDescendants = opts.clipsDescendants ~= false
	console.ZIndex = opts.zIndex or 2
	if opts.layoutOrder then
		console.LayoutOrder = opts.layoutOrder
	end
	console.Parent = parent

	addCorner(console, opts.cornerRadius or 2)
	addStroke(
		console,
		opts.strokeColor or Color3.fromHex("#991B1B"),
		opts.strokeThickness or 1,
		opts.strokeTransparency or 0
	)

	if opts.topGlow then
		local glow = Instance.new("Frame")
		glow.Name = "CrimsonTopGlow"
		glow.Position = UDim2.fromOffset(1, 0)
		glow.Size = UDim2.new(1, -2, 0, 1)
		glow.BackgroundColor3 = UITheme.Colors.CrimsonBright
		glow.BackgroundTransparency = 0.45
		glow.BorderSizePixel = 0
		glow.Active = false
		glow.ZIndex = 1
		glow.Parent = console
	end

	if useContentWrapper then
		local padX = opts.contentInsetX or opts.contentInset or 12
		local padY = opts.contentInsetY or opts.contentInset or 12
		local content = Instance.new("Frame")
		content.Name = "ConsoleContent"
		content.Position = UDim2.fromScale(0, 0)
		content.Size = UDim2.fromScale(1, 1)
		content.BackgroundTransparency = 1
		content.BorderSizePixel = 0
		content.ClipsDescendants = true
		content.Active = false
		content.ZIndex = 2
		content.Parent = console

		local contentPad = Instance.new("UIPadding")
		contentPad.Name = "ConsolePadding"
		contentPad.PaddingLeft = UDim.new(0, padX)
		contentPad.PaddingRight = UDim.new(0, padX)
		contentPad.PaddingTop = UDim.new(0, padY)
		contentPad.PaddingBottom = UDim.new(0, padY)
		contentPad.Parent = content
		return console, content
	end

	return console, console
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
	holder.Active = false
	if options.zIndex then
		holder.ZIndex = options.zIndex
	end
	holder.Parent = parent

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
		seg.Active = false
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
	btn.AutomaticSize = Enum.AutomaticSize.None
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

	local glyphText = opts.glyph or ""
	local captionText = opts.label or ""
	local hasCustomIcon = type(opts.assetId) == "string" and opts.assetId ~= ""

	-- Full-bleed circular 2D artwork filling the glowing medallion edge-to-edge (Iron Marines style)
	local iconImg: ImageLabel? = nil
	if hasCustomIcon then
		local img = Instance.new("ImageLabel")
		img.Name = "MedallionIcon"
		img.AnchorPoint = Vector2.new(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.Size = UDim2.new(1, -4, 1, -4)
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.Image = opts.assetId
		img.ImageColor3 = opts.iconTint or Color3.new(1, 1, 1)
		img.ScaleType = Enum.ScaleType.Crop
		img.Active = false
		img.ZIndex = 2
		img.Parent = btn
		local iconCircle = Instance.new("UICorner")
		iconCircle.CornerRadius = UDim.new(1, 0)
		iconCircle.Parent = img
		iconImg = img
	end

	-- Inner luminous tactical ring (transparent fill when custom 2D artwork is present so artwork shines edge-to-edge)
	local innerRing = Instance.new("Frame")
	innerRing.Name = "InnerGlow"
	innerRing.AnchorPoint = Vector2.new(0.5, 0.5)
	innerRing.Position = UDim2.fromScale(0.5, 0.5)
	innerRing.Size = UDim2.new(1, -4, 1, -4)
	innerRing.BackgroundColor3 = ringColor:Lerp(UITheme.Colors.Void, 0.78)
	innerRing.BackgroundTransparency = if hasCustomIcon then 1 else 0
	innerRing.BorderSizePixel = 0
	innerRing.ClipsDescendants = true
	innerRing.Active = false
	innerRing.ZIndex = 3
	innerRing.Parent = btn
	local innerCorner = Instance.new("UICorner")
	innerCorner.CornerRadius = UDim.new(1, 0)
	innerCorner.Parent = innerRing
	addStroke(innerRing, ringColor, 1, hasCustomIcon and 0.35 or 0.45)

	local glyphLabel = UITheme.createLabel(innerRing, {
		name = "Glyph",
		position = UDim2.fromOffset(0, captionText ~= "" and 4 or 0),
		size = UDim2.new(1, 0, captionText ~= "" and 0.52 or 1, 0),
		text = if hasCustomIcon then "" else glyphText,
		font = UITheme.Fonts.Display,
		textSize = opts.glyphSize or (captionText ~= "" and 15 or 18),
		textColor = opts.textColor or ringColor:Lerp(Color3.new(1, 1, 1), 0.55),
		xAlign = Enum.TextXAlignment.Center,
		yAlign = Enum.TextYAlignment.Center,
		zIndex = 3,
	})
	glyphLabel.Visible = not hasCustomIcon

	local capLabel = UITheme.createLabel(innerRing, {
		name = "Caption",
		anchorPoint = Vector2.new(0.5, 1),
		position = UDim2.new(0.5, 0, 1, hasCustomIcon and -2 or -5),
		size = UDim2.new(hasCustomIcon and 0.94 or 1, hasCustomIcon and 0 or -4, 0, hasCustomIcon and 13 or 14),
		backgroundColor = if hasCustomIcon then Color3.fromRGB(4, 6, 10) else nil,
		backgroundTransparency = if hasCustomIcon then 0.35 else 1,
		text = captionText,
		font = UITheme.Fonts.Heading,
		textSize = opts.labelSize or (hasCustomIcon and 8 or 9),
		textColor = UITheme.Colors.TextPrimary,
		xAlign = Enum.TextXAlignment.Center,
		yAlign = Enum.TextYAlignment.Center,
		zIndex = 4,
	})
	capLabel.TextTruncate = Enum.TextTruncate.AtEnd
	if hasCustomIcon then
		addCorner(capLabel, 3)
	end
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
		if iconImg then
			iconImg.ImageColor3 = (opts.iconTint or Color3.new(1, 1, 1)):Lerp(Color3.fromRGB(215, 225, 240), 0.35)
		else
			innerRing.BackgroundColor3 = ringColor:Lerp(UITheme.Colors.Void, 0.55)
		end
	end)
	btn.MouseButton1Up:Connect(function()
		stroke.Thickness = opts.strokeThickness or 2.5
		if iconImg then
			iconImg.ImageColor3 = opts.iconTint or Color3.new(1, 1, 1)
		else
			innerRing.BackgroundColor3 = ringColor:Lerp(UITheme.Colors.Void, 0.84)
		end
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
	panel.BackgroundColor3 = if opts.gradient ~= false then Color3.new(1, 1, 1) else (opts.backgroundColor or UITheme.Colors.Slate)
	panel.BackgroundTransparency = opts.backgroundTransparency or 0
	panel.BorderSizePixel = 0
	panel.Active = opts.active == true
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
		local topColor = opts.gradTop or Color3.fromHex("#232730")
		local botColor = opts.gradBot or Color3.fromHex("#11141A")
		addMetallicGradient(panel, topColor, botColor)
	end

	if opts.accentColor then
		local accent = Instance.new("Frame")
		accent.Name = "TopAccent"
		accent.Position = UDim2.fromOffset(1, 0)
		accent.Size = UDim2.new(1, -2, 0, 2)
		accent.BackgroundColor3 = opts.accentColor
		accent.BorderSizePixel = 0
		accent.Active = false
		accent.ZIndex = 1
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
	lbl.Active = false
	lbl.Text = opts.text or ""
	lbl.TextTransparency = 0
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
	lbl.ZIndex = opts.zIndex or 2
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
	holder.Active = false
	holder.ZIndex = opts.zIndex or 2
	holder.Parent = parent

	local pipColor = opts.pipColor or UITheme.Colors.CrimsonBright
	local pip = Instance.new("Frame")
	pip.Name = "StatusPip"
	pip.AnchorPoint = Vector2.new(0, 0.5)
	pip.Position = UDim2.new(0, 10, 0.5, 0)
	pip.Size = UDim2.fromOffset(4, 12)
	pip.BackgroundColor3 = pipColor
	pip.BorderSizePixel = 0
	pip.Active = false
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
	badge.Active = false
	badge.Text = opts.text or "STATUS"
	badge.TextTransparency = 0
	badge.TextColor3 = opts.textColor or accent:Lerp(Color3.new(1, 1, 1), 0.3)
	badge.Font = UITheme.Fonts.Heading
	badge.TextSize = opts.textSize or 12
	badge.TextXAlignment = Enum.TextXAlignment.Center
	badge.TextYAlignment = Enum.TextYAlignment.Center
	badge.ZIndex = opts.zIndex or 2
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

local METAL_COLOR_NORMAL = Color3.fromRGB(220, 222, 230)
local METAL_COLOR_HOVER = Color3.fromRGB(255, 255, 255)
local METAL_COLOR_PRESS = Color3.fromRGB(180, 184, 194)
local METAL_COLOR_ACTIVE = Color3.fromRGB(246, 248, 255)
local METAL_TEXT_HOVER = Color3.fromRGB(255, 255, 255)

local function metalTintForStyle(styleName: string): Color3
	if styleName == "danger" then
		return Color3.fromRGB(238, 196, 200)
	elseif styleName == "primary" then
		return Color3.fromRGB(238, 240, 248)
	elseif styleName == "amber" then
		return Color3.fromRGB(246, 230, 196)
	elseif styleName == "success" then
		return Color3.fromRGB(205, 240, 218)
	elseif styleName == "ghost" then
		return Color3.fromRGB(188, 192, 204)
	end
	return METAL_COLOR_NORMAL
end

function UITheme.styleButton(btn: TextButton, styleName: string?)
	local resolvedStyle = styleName or "secondary"
	local spec = BUTTON_STYLES[resolvedStyle] or BUTTON_STYLES.secondary
	btn:SetAttribute("ThemeStyle", resolvedStyle)
	local usesOverlayCaption = btn:GetAttribute("UseCaptionOverlay") == true
	local usesMetalArt = btn:GetAttribute("UseMetalArt") == true
	if usesMetalArt then
		btn.BackgroundTransparency = 1
		local bgImage = btn:FindFirstChild("BgImage")
		if bgImage and bgImage:IsA("ImageLabel") then
			bgImage.ImageColor3 = if btn:GetAttribute("ThemeActive") == true
				then METAL_COLOR_ACTIVE
				else metalTintForStyle(resolvedStyle)
		end
	else
		btn.BackgroundColor3 = spec.bg
	end
	btn.TextTransparency = if (usesOverlayCaption or usesMetalArt) then 1 else 0
	btn.TextColor3 = spec.text
	local caption = btn:FindFirstChild("SlotCaption")
	if caption and caption:IsA("TextLabel") then
		caption.TextColor3 = spec.text
	end
	local buttonLabel = btn:FindFirstChild("ButtonLabel")
	if buttonLabel and buttonLabel:IsA("TextLabel") then
		buttonLabel.TextColor3 = spec.text
	end
	local stroke = btn:FindFirstChildOfClass("UIStroke")
	if stroke and not usesMetalArt then
		stroke.Color = spec.stroke
		stroke.Transparency = 0
	end
end

function UITheme.setButtonActive(btn: TextButton, active: boolean, activeStyle: string?, inactiveStyle: string?)
	btn:SetAttribute("ThemeActive", active)
	UITheme.styleButton(btn, active and (activeStyle or "primary") or (inactiveStyle or "secondary"))
	if btn:GetAttribute("UseMetalArt") ~= true then
		local stroke = btn:FindFirstChildOfClass("UIStroke")
		if stroke then
			stroke.Thickness = active and 1.6 or 1
		end
	end
end

function UITheme.createButton(parent: Instance, opts: {[string]: any}): TextButton
	local styleName = opts.style or "secondary"
	local spec = BUTTON_STYLES[styleName] or BUTTON_STYLES.secondary
	-- Keep sf_MetalButtonNormal geometry strictly constant across Normal/Hover/Press
	-- (never swap bgImage.Image to MetalButtonHover and NEVER add a red hover UIStroke!)
	local normalImg = if opts.useMetalArt ~= false then AssetCatalog.getMetalButtonNormal() else nil
	local useMetalArt = normalImg ~= nil

	local btn = Instance.new("TextButton")
	btn.Name = opts.name or "Button"
	btn.AnchorPoint = opts.anchorPoint or Vector2.zero
	btn.Position = opts.position or UDim2.new()
	btn.Size = opts.size or UDim2.fromOffset(140, 40)
	btn.AutomaticSize = Enum.AutomaticSize.None
	btn.BackgroundColor3 = spec.bg
	btn.BackgroundTransparency = if useMetalArt then 1 else 0
	btn.BorderSizePixel = 0
	btn.AutoButtonColor = false
	btn.Text = opts.text or "BUTTON"
	-- When sf_MetalButtonNormal is active, keep native TextButton text invisible and render synced ButtonLabel at ZIndex = 2
	-- on top of BgImage (ZIndex = 1) so ZIndexBehavior.Sibling never occludes button text while preserving btn.Text = ... compatibility.
	btn.TextTransparency = if useMetalArt then 1 else 0
	btn.TextColor3 = opts.textColor or spec.text
	btn.Font = opts.font or UITheme.Fonts.Heading
	btn.TextSize = opts.textSize or 14
	btn.TextWrapped = opts.wrapped == true
	btn.TextXAlignment = opts.xAlign or Enum.TextXAlignment.Center
	btn.TextYAlignment = opts.yAlign or Enum.TextYAlignment.Center
	btn.ZIndex = opts.zIndex or 2
	if opts.layoutOrder then
		btn.LayoutOrder = opts.layoutOrder
	end
	btn:SetAttribute("ThemeStyle", styleName)
	btn:SetAttribute("UseMetalArt", useMetalArt)
	btn.Parent = parent

	local radius = opts.cornerRadius ~= nil and opts.cornerRadius or 2
	addCorner(btn, radius)
	local baseStrokeThickness = opts.strokeThickness or 1
	local stroke: UIStroke? = nil
	if not useMetalArt then
		stroke = addStroke(btn, opts.strokeColor or spec.stroke, baseStrokeThickness, opts.strokeTransparency or 0)
	end
	-- Never attach UIGradient directly to TextButton: in Roblox, UIGradient multiplies TextColor3 and darkens text!

	local bgImage: ImageLabel? = nil
	local buttonLabel: TextLabel? = nil
	if useMetalArt then
		local img = Instance.new("ImageLabel")
		img.Name = "BgImage"
		img.Position = UDim2.fromScale(0, 0)
		img.Size = UDim2.fromScale(1, 1)
		img.AutomaticSize = Enum.AutomaticSize.None
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.Image = normalImg :: string
		img.ImageColor3 = metalTintForStyle(styleName)
		img.ScaleType = Enum.ScaleType.Stretch
		img.Active = false
		img.ZIndex = 1
		img.Parent = btn
		bgImage = img

		local fgLabel = Instance.new("TextLabel")
		fgLabel.Name = "ButtonLabel"
		fgLabel.AnchorPoint = Vector2.new(0.5, 0.5)
		fgLabel.Position = UDim2.fromScale(0.5, 0.5)
		fgLabel.Size = UDim2.new(1, -16, 1, -6)
		fgLabel.AutomaticSize = Enum.AutomaticSize.None
		fgLabel.BackgroundTransparency = 1
		fgLabel.BorderSizePixel = 0
		fgLabel.Active = false
		fgLabel.Text = btn.Text
		fgLabel.TextTransparency = 0
		fgLabel.TextColor3 = btn.TextColor3
		fgLabel.Font = btn.Font
		fgLabel.TextSize = btn.TextSize
		fgLabel.TextWrapped = btn.TextWrapped
		fgLabel.TextXAlignment = btn.TextXAlignment
		fgLabel.TextYAlignment = btn.TextYAlignment
		fgLabel.TextTruncate = Enum.TextTruncate.AtEnd
		fgLabel.ZIndex = 2
		fgLabel.Parent = btn
		buttonLabel = fgLabel

		btn:GetPropertyChangedSignal("Text"):Connect(function()
			fgLabel.Text = btn.Text
		end)
		btn:GetPropertyChangedSignal("TextColor3"):Connect(function()
			fgLabel.TextColor3 = btn.TextColor3
		end)
		btn:GetPropertyChangedSignal("TextSize"):Connect(function()
			fgLabel.TextSize = btn.TextSize
		end)
		btn:GetPropertyChangedSignal("TextXAlignment"):Connect(function()
			fgLabel.TextXAlignment = btn.TextXAlignment
		end)
		btn:GetPropertyChangedSignal("TextYAlignment"):Connect(function()
			fgLabel.TextYAlignment = btn.TextYAlignment
		end)
		btn:GetPropertyChangedSignal("TextWrapped"):Connect(function()
			fgLabel.TextWrapped = btn.TextWrapped
		end)
		btn:GetPropertyChangedSignal("Font"):Connect(function()
			fgLabel.Font = btn.Font
		end)
	else
		-- Classic heavy bevel top sheen for metallic industrial feel without tinting button text
		local sheen = Instance.new("Frame")
		sheen.Name = "BevelTop"
		sheen.Position = UDim2.fromOffset(1, 1)
		sheen.Size = UDim2.new(1, -2, 0, 2)
		sheen.BackgroundColor3 = styleName == "bnetNav" and Color3.fromHex("#9E886F") or Color3.new(1, 1, 1)
		sheen.BackgroundTransparency = styleName == "bnetNav" and 0.45 or 0.86
		sheen.BorderSizePixel = 0
		sheen.Active = false
		sheen.ZIndex = 1
		sheen.Parent = btn

		if styleName == "bnetNav" then
			local leftGlow = Instance.new("Frame")
			leftGlow.Name = "SideAccent"
			leftGlow.Position = UDim2.fromOffset(0, 3)
			leftGlow.Size = UDim2.new(0, 3, 1, -6)
			leftGlow.BackgroundColor3 = UITheme.Colors.BronzeLight
			leftGlow.BorderSizePixel = 0
			leftGlow.Active = false
			leftGlow.ZIndex = 1
			leftGlow.Parent = btn
		end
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
		pill.TextTransparency = 0
		pill.TextColor3 = UITheme.Colors.Amber
		pill.Font = UITheme.Fonts.Mono
		pill.TextSize = 11
		pill.Active = false
		pill.ZIndex = 3
		pill.Parent = btn
		addCorner(pill, 2)
		addStroke(pill, UITheme.Colors.BronzeLight, 1, 0.35)
	end

	local function currentStyleKey(): string
		return tostring(btn:GetAttribute("ThemeStyle") or styleName)
	end

	local function currentSpec()
		return BUTTON_STYLES[currentStyleKey()] or spec
	end

	local isHovered = false

	local function applyHoverVisual()
		local s = currentSpec()
		if bgImage then
			-- Clean subtle brightness lift only (ZERO red hover UIStroke!)
			bgImage.ImageColor3 = METAL_COLOR_HOVER
			if buttonLabel then
				buttonLabel.TextColor3 = s.textHover or METAL_TEXT_HOVER
			end
		else
			btn.BackgroundColor3 = s.bgHover
			if stroke then
				stroke.Color = opts.strokeColor or s.strokeHover
			end
			if s.textHover and not opts.textColor then
				btn.TextColor3 = s.textHover
			end
		end
	end

	local function applyNormalVisual()
		local s = currentSpec()
		local isActive = btn:GetAttribute("ThemeActive") == true
		if bgImage then
			bgImage.ImageColor3 = if isActive then METAL_COLOR_ACTIVE else metalTintForStyle(currentStyleKey())
			if buttonLabel then
				buttonLabel.TextColor3 = btn.TextColor3
			end
		else
			btn.BackgroundColor3 = s.bg
			if stroke then
				stroke.Color = opts.strokeColor or s.stroke
				stroke.Thickness = if isActive then 1.6 else baseStrokeThickness
			end
			if not opts.textColor then
				btn.TextColor3 = s.text
			end
		end
	end

	btn.MouseEnter:Connect(function()
		isHovered = true
		applyHoverVisual()
	end)
	btn.MouseLeave:Connect(function()
		isHovered = false
		applyNormalVisual()
	end)
	btn.MouseButton1Down:Connect(function()
		local s = currentSpec()
		if bgImage then
			bgImage.ImageColor3 = METAL_COLOR_PRESS
			if buttonLabel then
				buttonLabel.TextColor3 = METAL_TEXT_HOVER
			end
		else
			btn.BackgroundColor3 = s.bgDown
		end
	end)
	btn.MouseButton1Up:Connect(function()
		if isHovered then
			applyHoverVisual()
		else
			applyNormalVisual()
		end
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
	box.TextTransparency = 0
	box.PlaceholderText = opts.placeholder or ""
	box.PlaceholderColor3 = Color3.fromHex("#9CA3AF")
	box.TextColor3 = opts.textColor or UITheme.Colors.TextPrimary
	box.Font = opts.font or UITheme.Fonts.Body
	box.TextSize = opts.textSize or 14
	box.TextXAlignment = opts.xAlign or Enum.TextXAlignment.Left
	box.TextYAlignment = opts.yAlign or Enum.TextYAlignment.Center
	box.ClearTextOnFocus = opts.clearTextOnFocus == true
	box.MultiLine = opts.multiLine == true
	box.TextWrapped = opts.wrapped == true
	box.ClipsDescendants = true
	box.TextTruncate = Enum.TextTruncate.None
	if opts.textEditable ~= nil then
		box.TextEditable = opts.textEditable
	end
	box.ZIndex = opts.zIndex or 2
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
	backdrop.ClipsDescendants = true
	backdrop.Active = true
	backdrop.Visible = false
	backdrop.ZIndex = opts.zIndex or 25
	backdrop.Parent = parent

	-- Enforce topbar-safe viewport bounds so no modal ever overflows above or outside the screen
	local safePadding = Instance.new("UIPadding")
	safePadding.Name = "ModalSafePadding"
	safePadding.PaddingTop = UDim.new(0, opts.safeTop or 52)
	safePadding.PaddingBottom = UDim.new(0, 14)
	safePadding.PaddingLeft = UDim.new(0, 14)
	safePadding.PaddingRight = UDim.new(0, 14)
	safePadding.Parent = backdrop

	local requestedSize = opts.size or UDim2.fromOffset(540, 400)
	local maxW = if typeof(opts.maxSize) == "Vector2" then opts.maxSize.X
		elseif requestedSize.X.Offset > 0 then requestedSize.X.Offset
		else 540
	local maxH = if typeof(opts.maxSize) == "Vector2" then opts.maxSize.Y
		elseif requestedSize.Y.Offset > 0 then requestedSize.Y.Offset
		else 400
	local minW = if typeof(opts.minSize) == "Vector2" then opts.minSize.X else math.min(280, maxW)
	local minH = if typeof(opts.minSize) == "Vector2" then opts.minSize.Y else math.min(180, maxH)
	local scaleSize = opts.scaleSize or UDim2.fromScale(0.92, 0.90)

	local dialog = Instance.new("Frame")
	dialog.Name = opts.dialogName or "Dialog"
	dialog.AnchorPoint = Vector2.new(0.5, 0.5)
	dialog.Position = UDim2.fromScale(0.5, 0.5)
	dialog.Size = scaleSize
	dialog.BackgroundColor3 = Color3.fromHex("#080B11")
	dialog.BackgroundTransparency = if opts.dialogTransparency ~= nil then math.min(opts.dialogTransparency, 0.14) else 0.08
	dialog.BorderSizePixel = 0
	dialog.ClipsDescendants = true
	dialog.Active = true
	dialog.ZIndex = 2
	dialog.Parent = backdrop
	addCorner(dialog, 3)
	addStroke(dialog, Color3.fromHex("#991B1B"), 1, 0)

	local dialogContent = Instance.new("Frame")
	dialogContent.Name = "DialogContent"
	dialogContent.Position = UDim2.fromScale(0, 0)
	dialogContent.Size = UDim2.fromScale(1, 1)
	dialogContent.BackgroundTransparency = 1
	dialogContent.BorderSizePixel = 0
	dialogContent.ClipsDescendants = true
	dialogContent.Active = false
	dialogContent.ZIndex = 2
	dialogContent.Parent = dialog
	local dialogPad = Instance.new("UIPadding")
	dialogPad.Name = "DialogPadding"
	dialogPad.PaddingLeft = UDim.new(0, 14)
	dialogPad.PaddingRight = UDim.new(0, 14)
	dialogPad.PaddingTop = UDim.new(0, 12)
	dialogPad.PaddingBottom = UDim.new(0, 12)
	dialogPad.Parent = dialogContent

	local sizeConstraint = Instance.new("UISizeConstraint")
	sizeConstraint.Name = "ModalSizeConstraint"
	sizeConstraint.MaxSize = Vector2.new(maxW, maxH)
	sizeConstraint.MinSize = Vector2.new(minW, minH)
	sizeConstraint.Parent = dialog

	local headerHeight = opts.headerHeight or 44
	local footerHeight = opts.footerHeight or 56
	local innerHeaderH = math.max(32, headerHeight - 8)
	local innerFooterH = math.max(44, footerHeight - 8)

	local header = Instance.new("Frame")
	header.Name = "Header"
	header.Position = UDim2.fromOffset(0, 0)
	header.Size = UDim2.new(1, 0, 0, innerHeaderH)
	header.BackgroundColor3 = UITheme.Colors.SteelDark
	header.BackgroundTransparency = 0.25
	header.BorderSizePixel = 0
	header.ClipsDescendants = true
	header.Active = false
	header.ZIndex = 3
	header.Parent = dialogContent

	local pip = Instance.new("Frame")
	pip.Name = "HeaderPip"
	pip.AnchorPoint = Vector2.new(0, 0.5)
	pip.Position = UDim2.new(0, 12, 0.5, 0)
	pip.Size = UDim2.fromOffset(4, 14)
	pip.BackgroundColor3 = opts.accentColor or UITheme.Colors.CrimsonBright
	pip.BorderSizePixel = 0
	pip.Active = false
	pip.ZIndex = 4
	pip.Parent = header

	local titleLabel = UITheme.createLabel(header, {
		name = opts.titleName or "Title",
		position = UDim2.fromOffset(24, 0),
		size = UDim2.new(1, -76, 1, 0),
		text = opts.title or Localization.t("modal.defaultTitle"),
		font = UITheme.Fonts.Heading,
		textSize = 15,
		textColor = opts.titleColor or UITheme.Colors.IceBlue,
		wrapped = true,
		zIndex = 4,
	})

	local closeButton = UITheme.createButton(header, {
		name = "HeaderClose",
		anchorPoint = Vector2.new(1, 0.5),
		position = UDim2.new(1, -8, 0.5, 0),
		size = UDim2.fromOffset(30, 26),
		text = "X",
		style = "crimson",
		textSize = 13,
		zIndex = 4,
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
	headerRule.Active = false
	headerRule.ZIndex = 4
	headerRule.Parent = header

	local bodyTopY = innerHeaderH + 6
	local bodyReserveY = innerHeaderH + innerFooterH + 12

	local body: GuiObject
	if opts.scrollableBody == true then
		local scrollBody = Instance.new("ScrollingFrame")
		scrollBody.Name = "Body"
		scrollBody.Position = UDim2.fromOffset(0, bodyTopY)
		scrollBody.Size = UDim2.new(1, 0, 1, -bodyReserveY)
		scrollBody.BackgroundTransparency = 1
		scrollBody.BorderSizePixel = 0
		scrollBody.ClipsDescendants = true
		scrollBody.ScrollBarThickness = 5
		scrollBody.ScrollBarImageColor3 = UITheme.Colors.CrimsonBorder
		scrollBody.AutomaticCanvasSize = Enum.AutomaticSize.Y
		scrollBody.CanvasSize = UDim2.new(0, 0, 0, 0)
		scrollBody.ZIndex = 3
		scrollBody.Parent = dialogContent
		body = scrollBody
	else
		local frameBody = Instance.new("Frame")
		frameBody.Name = "Body"
		frameBody.Position = UDim2.fromOffset(0, bodyTopY)
		frameBody.Size = UDim2.new(1, 0, 1, -bodyReserveY)
		frameBody.BackgroundTransparency = 1
		frameBody.BorderSizePixel = 0
		frameBody.ClipsDescendants = true
		frameBody.Active = false
		frameBody.ZIndex = 3
		frameBody.Parent = dialogContent
		body = frameBody
	end

	local footer = Instance.new("Frame")
	footer.Name = "Footer"
	footer.AnchorPoint = Vector2.new(0, 1)
	footer.Position = UDim2.new(0, 0, 1, 0)
	footer.Size = UDim2.new(1, 0, 0, innerFooterH)
	footer.BackgroundColor3 = UITheme.Colors.Void
	footer.BackgroundTransparency = 0.22
	footer.BorderSizePixel = 0
	footer.ClipsDescendants = true
	footer.Active = false
	footer.ZIndex = 3
	footer.Parent = dialogContent

	local footerRule = Instance.new("Frame")
	footerRule.Position = UDim2.fromOffset(0, 0)
	footerRule.Size = UDim2.new(1, 0, 0, 1)
	footerRule.BackgroundColor3 = UITheme.Colors.CrimsonBorder
	footerRule.BorderSizePixel = 0
	footerRule.Active = false
	footerRule.Parent = footer

	return {
		backdrop = backdrop,
		safePadding = safePadding,
		dialog = dialog,
		dialogContent = dialogContent,
		sizeConstraint = sizeConstraint,
		header = header,
		titleLabel = titleLabel,
		closeButton = closeButton,
		body = body,
		footer = footer,
	}
end

-- Industrial Gunmetal / Weathered Iron Bulkhead Background (lightweight, low-overdraw)
function UITheme.createAtmosphericBackdrop(parent: Instance)
	local bg = Instance.new("Frame")
	bg.Name = "AtmosphericBackdrop"
	bg.Position = UDim2.fromScale(0, 0)
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.new(1, 1, 1)
	bg.BorderSizePixel = 0
	bg.Active = false
	bg.ZIndex = 0
	bg.Parent = parent

	local grad = Instance.new("UIGradient")
	grad.Rotation = 120
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHex("#191B20")),
		ColorSequenceKeypoint.new(0.45, Color3.fromHex("#111317")),
		ColorSequenceKeypoint.new(0.78, Color3.fromHex("#181412")),
		ColorSequenceKeypoint.new(1, Color3.fromHex("#0B0C0F")),
	})
	grad.Parent = bg

	-- Full-bleed custom 2D space/planet lobby backdrop when provided in AssetCatalog,
	-- topped with a clean semi-transparent dark scrim so artwork shines while crimson consoles stay razor-sharp.
	local backdropId = AssetCatalog.getBackdrop()
	if backdropId then
		local bgImg = Instance.new("ImageLabel")
		bgImg.Name = "Asset_LobbyBackdrop"
		bgImg.Position = UDim2.fromScale(0, 0)
		bgImg.Size = UDim2.fromScale(1, 1)
		bgImg.BackgroundTransparency = 1
		bgImg.BorderSizePixel = 0
		bgImg.Active = false
		bgImg.Image = backdropId
		bgImg.ImageTransparency = 0
		bgImg.ScaleType = Enum.ScaleType.Crop
		bgImg.ZIndex = 0
		bgImg.Parent = bg

		local scrim = Instance.new("Frame")
		scrim.Name = "BackdropScrim"
		scrim.Position = UDim2.fromScale(0, 0)
		scrim.Size = UDim2.fromScale(1, 1)
		scrim.BackgroundColor3 = Color3.fromRGB(5, 7, 11)
		scrim.BackgroundTransparency = 0.58
		scrim.BorderSizePixel = 0
		scrim.Active = false
		scrim.ZIndex = 1
		scrim.Parent = bg
	end

	-- Two lightweight horizontal bulkhead seams (replaces 11 full-screen alpha grid lines to prevent Studio cursor lag)
	for i = 1, 2 do
		local hLine = Instance.new("Frame")
		hLine.Name = "BulkheadSeam" .. tostring(i)
		hLine.Position = UDim2.fromScale(0, i * 0.34)
		hLine.Size = UDim2.new(1, 0, 0, 1)
		hLine.BackgroundColor3 = UITheme.Colors.Bronze
		hLine.BackgroundTransparency = backdropId and 0.88 or 0.78
		hLine.BorderSizePixel = 0
		hLine.Active = false
		hLine.ZIndex = 2
		hLine.Parent = bg
	end

	-- Subtle 1px crimson-rust industrial horizon seam under header
	local horizon = Instance.new("Frame")
	horizon.Name = "HorizonGlow"
	horizon.Position = UDim2.new(0, 0, 0, 74)
	horizon.Size = UDim2.new(1, 0, 0, 1)
	horizon.BackgroundColor3 = UITheme.Colors.CrimsonBorder
	horizon.BackgroundTransparency = 0.45
	horizon.BorderSizePixel = 0
	horizon.Active = false
	horizon.ZIndex = 2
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
	holder.Active = false
	holder.ZIndex = 2
	holder.Parent = parent

	local categoryMap = {
		TerranFederation = {"Emblems", "TerranFederationEmblem"},
		Minerals = {"ResourceIcons", "Minerals"},
		Gas = {"ResourceIcons", "Gas"},
		Supply = {"ResourceIcons", "Supply"},
		RankCommander = {"RankBadges", "Commander"},
		["Worker"] = {"UnitPortraits", "Worker"},
		["terra-worker"] = {"UnitPortraits", "terra-worker"},
		["Marine"] = {"UnitPortraits", "Marine"},
		["terra-assault-infantry"] = {"UnitPortraits", "terra-assault-infantry"},
		["terra-heavy-infantry"] = {"UnitPortraits", "terra-heavy-infantry"},
		["SiegeTank"] = {"UnitPortraits", "SiegeTank"},
		["terra-recon-vehicle"] = {"UnitPortraits", "terra-recon-vehicle"},
		["terra-tank"] = {"UnitPortraits", "terra-tank"},
		["Valkyrie"] = {"UnitPortraits", "Valkyrie"},
		["terra-fighter-aircraft"] = {"UnitPortraits", "terra-fighter-aircraft"},
		["Dropship"] = {"UnitPortraits", "Dropship"},
		["terra-dropship"] = {"UnitPortraits", "terra-dropship"},
		["Battlecruiser"] = {"UnitPortraits", "Battlecruiser"},
		["terra-battlecruiser"] = {"UnitPortraits", "terra-battlecruiser"},
		["CommandCenter"] = {"BuildingIcons", "CommandCenter"},
		["terra-command-center"] = {"BuildingIcons", "terra-command-center"},
		["SupplyDepot"] = {"BuildingIcons", "SupplyDepot"},
		["terra-supply-depot"] = {"BuildingIcons", "terra-supply-depot"},
		["Barracks"] = {"BuildingIcons", "Barracks"},
		["terra-barracks"] = {"BuildingIcons", "terra-barracks"},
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
		AssetCatalog.applyOrFallback(holder, mapped[1], mapped[2], buildFallback, {
			ScaleType = Enum.ScaleType.Fit,
			BackgroundTransparency = 1,
			ZIndex = 2,
		})
	else
		buildFallback(holder)
	end

	return holder
end

-- Tactical 2D Procedural Map Preview Renderer (cached by map+options+locale to avoid redundant rebuilds)
function UITheme.renderMapPreview(container: Instance, mapModule: any, opts: {[string]: any}?)
	local options = opts or {}
	local showFooter = options.showFooter ~= false
	local showSpawns = options.showSpawns ~= false
	local mapKey = if typeof(mapModule) == "table" then tostring(mapModule.MapId or mapModule.MapName or "map") else "nil"
	local cacheKey = string.format("%s|%s|%s|%s", mapKey, tostring(showFooter), tostring(showSpawns), Localization.getLanguage())
	local existingViewport = container:FindFirstChild("MapPreviewViewport")
	if options.force ~= true and existingViewport and container:GetAttribute("RenderedMapPreviewKey") == cacheKey then
		return existingViewport
	end
	container:SetAttribute("RenderedMapPreviewKey", cacheKey)

	for _, child in container:GetChildren() do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end

	local viewport = Instance.new("Frame")
	viewport.Name = "MapPreviewViewport"
	viewport.Position = UDim2.fromScale(0, 0)
	viewport.Size = UDim2.fromScale(1, 1)
	viewport.BackgroundColor3 = Color3.fromHex("#09100E")
	viewport.BorderSizePixel = 0
	viewport.Active = false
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

	local isJungleTemple = mapModule.TerrainType == "JungleTemple" or mapModule.Terrain == "JungleTemple"
	local terrainHex = mapModule.MinimapData and mapModule.MinimapData.TerrainColor
	local baseTerrain = if isJungleTemple then Color3.fromHex("#23421C") else Color3.fromHex("#1F2A1F")
	if type(terrainHex) == "string" then
		local ok, parsed = pcall(Color3.fromHex, terrainHex)
		if ok and typeof(parsed) == "Color3" then
			baseTerrain = if isJungleTemple then parsed:Lerp(Color3.fromHex("#122410"), 0.22) else parsed:Lerp(Color3.fromHex("#0E1410"), 0.46)
		end
	end
	viewport.BackgroundColor3 = baseTerrain

	-- Subtle tactical radar coordinate crosshairs (lightweight 2 lines, Active = false)
	local gx = Instance.new("Frame")
	gx.Position = UDim2.fromScale(0.5, 0)
	gx.Size = UDim2.new(0, 1, 1, 0)
	gx.BackgroundColor3 = UITheme.Colors.EmeraldBright
	gx.BackgroundTransparency = 0.88
	gx.BorderSizePixel = 0
	gx.Active = false
	gx.ZIndex = 2
	gx.Parent = viewport

	local gy = Instance.new("Frame")
	gy.Position = UDim2.fromScale(0, 0.5)
	gy.Size = UDim2.new(1, 0, 0, 1)
	gy.BackgroundColor3 = UITheme.Colors.EmeraldBright
	gy.BackgroundTransparency = 0.88
	gy.BorderSizePixel = 0
	gy.Active = false
	gy.ZIndex = 2
	gy.Parent = viewport

	local function toUV(x: number, z: number): (number, number)
		return math.clamp((x + width * 0.5) / width, 0, 1),
			math.clamp((z + length * 0.5) / length, 0, 1)
	end

	-- Authentic StarCraft 1 Jungle World 64x64 run-length-merged TerrainGrid minimap rendering
	local hasTerrainGrid = typeof(mapModule.TerrainGrid) == "table" and #mapModule.TerrainGrid > 0
	if hasTerrainGrid then
		local grid = mapModule.TerrainGrid
		local rows = #grid
		local cols = #tostring(grid[1] or "")
		if cols > 0 then
			local jungleColors: {[string]: Color3} = {
				W = Color3.fromHex("#0B2A52"), -- Deep navy-blue Jungle water channel
				D = Color3.fromHex("#52462D"), -- Warm earthy Jungle dirt clearing / path
				T = Color3.fromHex("#5D6857"), -- Ancient Temple stone plaza
				X = Color3.fromHex("#7D8A70"), -- Central Temple high sanctum
				H = Color3.fromHex("#5C703B"), -- Warm olive high-ground main base / ridge
				I = Color3.fromHex("#6E634A"), -- Rocky high-ground island expansion
				R = Color3.fromHex("#AD9D75"), -- Bright tan ramp bridge
				C = Color3.fromHex("#192116"), -- Dark cliff rim
				K = Color3.fromHex("#363E31"), -- Ruined temple wall
			}
			local rowH = 1 / rows
			local colW = 1 / cols
			for r = 1, rows do
				local rowStr = tostring(grid[r] or "")
				local c = 1
				while c <= cols do
					local ch = string.sub(rowStr, c, c)
					local runEnd = c
					while runEnd < cols and string.sub(rowStr, runEnd + 1, runEnd + 1) == ch do
						runEnd += 1
					end
					local spanColor = jungleColors[ch]
					if spanColor then
						local span = Instance.new("Frame")
						span.Name = if ch == "W"
							then "JungleWaterSpan"
							elseif ch == "R" then "TerrainRamp"
							elseif ch == "I" then "IslandPlateau"
							else "TerrainSpan"
						span.Position = UDim2.fromScale((c - 1) * colW, (r - 1) * rowH)
						span.Size = UDim2.fromScale((runEnd - c + 1) * colW + 0.002, rowH + 0.002)
						span.BackgroundColor3 = spanColor
						span.BorderSizePixel = 0
						span.Active = false
						span.ZIndex = if ch == "R" then 3 else 2
						span.Parent = viewport
					end
					c = runEnd + 1
				end
			end
			-- Subtle cyan Xel'Naga shrine core marker over CentralTemple
			if typeof(mapModule.HighGroundAreas) == "table" then
				for _, area in mapModule.HighGroundAreas do
					if typeof(area) == "table" and area.Kind == "CentralTemple" then
						local cx = ((tonumber(area.XMin) or 0) + (tonumber(area.XMax) or 0)) * 0.5
						local cz = ((tonumber(area.ZMin) or 0) + (tonumber(area.ZMax) or 0)) * 0.5
						local u, v = toUV(cx, cz)
						local ring = Instance.new("Frame")
						ring.Name = "TempleCenterGlyph"
						ring.AnchorPoint = Vector2.new(0.5, 0.5)
						ring.Position = UDim2.fromScale(u, v)
						ring.Size = UDim2.fromScale(0.06, 0.06)
						ring.BackgroundColor3 = UITheme.Colors.Cyan
						ring.BackgroundTransparency = 0.45
						ring.BorderSizePixel = 0
						ring.Active = false
						ring.ZIndex = 3
						ring.Parent = viewport
						addCorner(ring, 99)
						addStroke(ring, UITheme.Colors.Cyan, 1, 0.2)
					end
				end
			end
		end
	end

	if not hasTerrainGrid and typeof(mapModule.ImpassableAreas) == "table" then
		for _, area in mapModule.ImpassableAreas do
			if typeof(area) == "table" then
				local xMin = tonumber(area.XMin) or 0
				local xMax = tonumber(area.XMax) or 0
				local zMin = tonumber(area.ZMin) or 0
				local zMax = tonumber(area.ZMax) or 0
				local u, v = toUV((xMin + xMax) * 0.5, (zMin + zMax) * 0.5)
				local wScale = math.clamp(math.abs(xMax - xMin) / width, 0.03, 1)
				local lScale = math.clamp(math.abs(zMax - zMin) / length, 0.03, 1)
				local isChasm = area.Kind == "Chasm"
				local block = Instance.new("Frame")
				block.Name = if isChasm then "AbyssalChasm" else "Impassable"
				block.AnchorPoint = Vector2.new(0.5, 0.5)
				block.Position = UDim2.fromScale(u, v)
				block.Size = UDim2.fromScale(wScale, lScale)
				block.BackgroundColor3 = if isChasm then Color3.fromHex("#0D2645") else Color3.fromHex("#2F2B26")
				block.BorderSizePixel = 0
				block.Active = false
				block.ZIndex = if isChasm then 2 else 3
				block.Parent = viewport
			end
		end
	end

	-- High-ground plateaus (non-TerrainGrid maps)
	if not hasTerrainGrid and typeof(mapModule.HighGroundAreas) == "table" then
		for _, area in mapModule.HighGroundAreas do
			if typeof(area) == "table" then
				local xMin = tonumber(area.XMin) or 0
				local xMax = tonumber(area.XMax) or 0
				local zMin = tonumber(area.ZMin) or 0
				local zMax = tonumber(area.ZMax) or 0
				local u, v = toUV((xMin + xMax) * 0.5, (zMin + zMax) * 0.5)
				local wScale = math.clamp(math.abs(xMax - xMin) / width, 0.04, 1)
				local lScale = math.clamp(math.abs(zMax - zMin) / length, 0.04, 1)
				local plate = Instance.new("Frame")
				plate.Name = if area.Kind == "Island" then "IslandPlateau" elseif area.Kind == "CentralTemple" then "CentralTemplePlateau" else "HighGroundPlateau"
				plate.AnchorPoint = Vector2.new(0.5, 0.5)
				plate.Position = UDim2.fromScale(u, v)
				plate.Size = UDim2.fromScale(wScale, lScale)
				plate.BackgroundColor3 = if area.Kind == "CentralTemple"
					then Color3.fromHex("#847966")
					elseif area.Kind == "Island" then Color3.fromHex("#736B5D")
					else Color3.fromHex("#7A7060")
				plate.BorderSizePixel = 0
				plate.Active = false
				plate.ZIndex = 2
				plate.Parent = viewport
				addStroke(plate, Color3.fromHex("#B8AA92"), 1, 0.55)

				if area.Kind == "CentralTemple" then
					local ring = Instance.new("Frame")
					ring.Name = "TempleCenterGlyph"
					ring.AnchorPoint = Vector2.new(0.5, 0.5)
					ring.Position = UDim2.fromScale(0.5, 0.5)
					ring.Size = UDim2.fromScale(0.32, 0.32)
					ring.BackgroundColor3 = UITheme.Colors.Cyan
					ring.BackgroundTransparency = 0.62
					ring.BorderSizePixel = 0
					ring.Active = false
					ring.ZIndex = 3
					ring.Parent = plate
					addCorner(ring, 99)
					addStroke(ring, UITheme.Colors.Cyan, 1, 0.25)
				end
			end
		end
	end

	if not hasTerrainGrid and typeof(mapModule.NeutralAreas) == "table" then
		for _, area in mapModule.NeutralAreas do
			if typeof(area) == "table" and typeof(area.Position) == "table" and area.Name ~= "CentralTemple" then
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
				plate.Active = false
				plate.ZIndex = 2
				plate.Parent = viewport
			end
		end
	end

	if not hasTerrainGrid and typeof(mapModule.Obstacles) == "table" then
		for _, obs in mapModule.Obstacles do
			if typeof(obs) == "table" and typeof(obs.Position) == "table" and typeof(obs.Size) == "table" then
				local u, v = toUV(tonumber(obs.Position.X) or 0, tonumber(obs.Position.Z) or 0)
				local wScale = math.clamp((tonumber(obs.Size.X) or 10) / width, 0.02, 1)
				local lScale = math.clamp((tonumber(obs.Size.Z) or 10) / length, 0.02, 1)
				local ridge = Instance.new("Frame")
				ridge.Name = "ObstacleRidge"
				ridge.AnchorPoint = Vector2.new(0.5, 0.5)
				ridge.Position = UDim2.fromScale(u, v)
				ridge.Size = UDim2.fromScale(wScale, lScale)
				ridge.BackgroundColor3 = Color3.fromHex("#3A342D")
				ridge.BorderSizePixel = 0
				ridge.Active = false
				ridge.ZIndex = 3
				ridge.Parent = viewport
			end
		end
	end

	-- Sloped ramps (non-TerrainGrid maps)
	if not hasTerrainGrid and typeof(mapModule.Ramps) == "table" then
		for _, ramp in mapModule.Ramps do
			if typeof(ramp) == "table" then
				local xMin = tonumber(ramp.XMin) or 0
				local xMax = tonumber(ramp.XMax) or 0
				local zMin = tonumber(ramp.ZMin) or 0
				local zMax = tonumber(ramp.ZMax) or 0
				local u, v = toUV((xMin + xMax) * 0.5, (zMin + zMax) * 0.5)
				local wScale = math.clamp(math.abs(xMax - xMin) / width, 0.03, 1)
				local lScale = math.clamp(math.abs(zMax - zMin) / length, 0.03, 1)
				local rampFrame = Instance.new("Frame")
				rampFrame.Name = "TerrainRamp"
				rampFrame.AnchorPoint = Vector2.new(0.5, 0.5)
				rampFrame.Position = UDim2.fromScale(u, v)
				rampFrame.Size = UDim2.fromScale(wScale, lScale)
				rampFrame.BackgroundColor3 = Color3.fromHex("#B6A88F")
				rampFrame.BorderSizePixel = 0
				rampFrame.Active = false
				rampFrame.ZIndex = 3
				rampFrame.Parent = viewport
			end
		end
	end

	-- Glowing cyan mineral clusters (crisp 3px dots for 104-patch authentic StarCraft crescents)
	if typeof(mapModule.MineralNodes) == "table" then
		local dotDim = if #mapModule.MineralNodes > 80 then 3 elseif #mapModule.MineralNodes > 20 then 4 else 6
		for _, node in mapModule.MineralNodes do
			if typeof(node) == "table" and typeof(node.Position) == "table" then
				local u, v = toUV(tonumber(node.Position.X) or 0, tonumber(node.Position.Z) or 0)
				local dot = Instance.new("Frame")
				dot.Name = "MineralDot"
				dot.AnchorPoint = Vector2.new(0.5, 0.5)
				dot.Position = UDim2.fromScale(u, v)
				dot.Size = UDim2.fromOffset(dotDim, dotDim)
				dot.BackgroundColor3 = Color3.fromHex("#38E8FF")
				dot.BorderSizePixel = 0
				dot.Active = false
				dot.ZIndex = 4
				dot.Parent = viewport
			end
		end
	end

	-- Gas vents (bright StarCraft emerald markers)
	if typeof(mapModule.GasNodes) == "table" then
		local gasDim = if #mapModule.GasNodes > 6 then 5 else 6
		for _, node in mapModule.GasNodes do
			if typeof(node) == "table" and typeof(node.Position) == "table" then
				local u, v = toUV(tonumber(node.Position.X) or 0, tonumber(node.Position.Z) or 0)
				local dot = Instance.new("Frame")
				dot.Name = "GasDot"
				dot.AnchorPoint = Vector2.new(0.5, 0.5)
				dot.Position = UDim2.fromScale(u, v)
				dot.Size = UDim2.fromOffset(gasDim, gasDim)
				dot.BackgroundColor3 = Color3.fromHex("#22E568")
				dot.BorderSizePixel = 0
				dot.Active = false
				dot.ZIndex = 4
				dot.Parent = viewport
				addCorner(dot, 3)
			end
		end
	end

	if showSpawns and typeof(mapModule.StartLocations) == "table" then
		for index, spawn in mapModule.StartLocations do
			if typeof(spawn) == "table" and typeof(spawn.Position) == "table" then
				local spawnX = (tonumber(spawn.Position.X) or 0) + (if hasTerrainGrid then 7 else 0)
				local u, v = toUV(spawnX, tonumber(spawn.Position.Z) or 0)
				local teamColor = if spawn.Team == 1 then UITheme.Colors.Team1 else UITheme.Colors.Team2
				local marker = Instance.new("TextLabel")
				marker.Name = "SpawnMarker" .. tostring(index)
				marker.AnchorPoint = Vector2.new(0.5, 0.5)
				marker.Position = UDim2.fromScale(u, v)
				marker.Size = UDim2.fromOffset(15, 15)
				marker.BackgroundColor3 = if isJungleTemple then Color3.fromHex("#1E241C") else teamColor:Lerp(UITheme.Colors.Void, 0.35)
				marker.BorderSizePixel = 0
				marker.Active = false
				marker.Text = tostring(index)
				marker.TextColor3 = Color3.fromHex("#FFF7D6")
				marker.Font = UITheme.Fonts.Mono
				marker.TextSize = 10
				marker.ZIndex = 5
				marker.Parent = viewport
				addCorner(marker, 2)
				addStroke(marker, if isJungleTemple then Color3.fromHex("#FACC15") else teamColor, 1.3, 0)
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
		footerBar.Active = false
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

-- Classic StarCraft Green/Yellow/Red Wireframe Display (uses AssetCatalog Wireframe with HP tint, or geometric Terran wireframe fallback)
function UITheme.createWireframe(parent: Instance, entityKey: string, tintColor: Color3, compact: boolean?)
	local holder = Instance.new("Frame")
	holder.Name = "Wireframe_" .. entityKey
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundColor3 = Color3.fromHex("#040906")
	holder.BackgroundTransparency = 0.08
	holder.BorderSizePixel = 0
	holder.ClipsDescendants = true
	holder.Active = false
	holder.Parent = parent

	local wireAssetId = AssetCatalog.getUnitWireframe(entityKey) or AssetCatalog.getBuildingWireframe(entityKey)
	local function buildGeometricWireframe(target: Instance)
		local function boxPart(px: number, py: number, sx: number, sy: number, filled: boolean?)
			local p = Instance.new("Frame")
			p.AnchorPoint = Vector2.new(0.5, 0.5)
			p.Position = UDim2.fromScale(px, py)
			p.Size = UDim2.fromScale(sx, sy)
			p.BackgroundColor3 = tintColor
			p.BackgroundTransparency = if filled then 0.65 else 0.88
			p.BorderSizePixel = 0
			p.Active = false
			p.Parent = target
			addStroke(p, tintColor, compact and 1 or 1.4, 0.1)
			return p
		end

		local unitKey = AssetCatalog.resolveUnitKey(entityKey)
		local bldKey = AssetCatalog.resolveBuildingKey(entityKey)
		if unitKey == "Worker" then
			boxPart(0.5, 0.52, 0.44, 0.42, true)
			boxPart(0.24, 0.34, 0.18, 0.32, false)
			boxPart(0.76, 0.34, 0.18, 0.32, false)
			boxPart(0.5, 0.80, 0.56, 0.16, false)
		elseif unitKey == "Marine" then
			boxPart(0.5, 0.24, 0.24, 0.20, true)
			boxPart(0.5, 0.52, 0.42, 0.34, true)
			boxPart(0.22, 0.46, 0.18, 0.22, false)
			boxPart(0.78, 0.46, 0.18, 0.22, false)
			boxPart(0.38, 0.82, 0.16, 0.24, false)
			boxPart(0.62, 0.82, 0.16, 0.24, false)
		elseif unitKey == "SiegeTank" then
			boxPart(0.22, 0.58, 0.18, 0.56, false)
			boxPart(0.78, 0.58, 0.18, 0.56, false)
			boxPart(0.5, 0.56, 0.42, 0.46, true)
			boxPart(0.5, 0.24, 0.12, 0.36, true)
		elseif unitKey == "Valkyrie" or unitKey == "Dropship" or unitKey == "Battlecruiser" then
			boxPart(0.5, 0.48, 0.24, 0.68, true)
			boxPart(0.24, 0.56, 0.34, 0.22, false)
			boxPart(0.76, 0.56, 0.34, 0.22, false)
			boxPart(0.5, 0.20, 0.46, 0.14, false)
		elseif bldKey == "CommandCenter" then
			boxPart(0.5, 0.52, 0.68, 0.60, true)
			boxPart(0.5, 0.50, 0.34, 0.34, false)
			boxPart(0.22, 0.24, 0.18, 0.18, false)
			boxPart(0.78, 0.24, 0.18, 0.18, false)
			boxPart(0.22, 0.78, 0.18, 0.18, false)
			boxPart(0.78, 0.78, 0.18, 0.18, false)
		elseif bldKey == "Barracks" then
			boxPart(0.5, 0.52, 0.68, 0.56, true)
			boxPart(0.5, 0.74, 0.32, 0.22, false)
			boxPart(0.22, 0.30, 0.16, 0.30, false)
			boxPart(0.78, 0.30, 0.16, 0.30, false)
		elseif bldKey == "SupplyDepot" then
			boxPart(0.5, 0.52, 0.62, 0.54, true)
			boxPart(0.5, 0.52, 0.34, 0.26, false)
		else
			boxPart(0.5, 0.5, 0.56, 0.56, true)
		end

		if not compact then
			local scan = Instance.new("Frame")
			scan.Position = UDim2.fromScale(0, 0.5)
			scan.Size = UDim2.new(1, 0, 0, 1)
			scan.BackgroundColor3 = tintColor
			scan.BackgroundTransparency = 0.75
			scan.BorderSizePixel = 0
			scan.Active = false
			scan.Parent = target
		end
		return target
	end

	local inset = compact and 2 or 6
	local wireScaleType = if compact then Enum.ScaleType.Crop else Enum.ScaleType.Fit
	AssetCatalog.applyImageOrFallback(holder, wireAssetId, entityKey .. "_Wire", buildGeometricWireframe, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -inset, 1, -inset),
		BackgroundTransparency = 1,
		ImageColor3 = tintColor,
		ScaleType = wireScaleType,
		ZIndex = 2,
	})
	if wireAssetId and not compact then
		local scan = Instance.new("Frame")
		scan.Position = UDim2.fromScale(0, 0.5)
		scan.Size = UDim2.new(1, 0, 0, 1)
		scan.BackgroundColor3 = tintColor
		scan.BackgroundTransparency = 0.86
		scan.BorderSizePixel = 0
		scan.Active = false
		scan.ZIndex = 3
		scan.Parent = holder
	end
	return holder
end

-- Classic StarCraft Terran CRT Comms Portrait (uses AssetCatalog UnitPortrait / BuildingIcon when uploaded)
function UITheme.createPortrait(parent: Instance, entityKey: string, accentColor: Color3)
	local holder = Instance.new("Frame")
	holder.Name = "Portrait_" .. entityKey
	holder.Size = UDim2.fromScale(1, 1)
	holder.BackgroundColor3 = Color3.fromHex("#050B08")
	holder.BorderSizePixel = 0
	holder.ClipsDescendants = true
	holder.Active = false
	holder.Parent = parent

	local portraitId = AssetCatalog.getUnitPortrait(entityKey)
		or AssetCatalog.getBuildingIcon(entityKey)
		or AssetCatalog.getUnitIcon(entityKey)

	local function buildFallbackPortrait(target: Instance)
		local visorBg = Instance.new("Frame")
		visorBg.AnchorPoint = Vector2.new(0.5, 0.5)
		visorBg.Position = UDim2.fromScale(0.5, 0.44)
		visorBg.Size = UDim2.fromScale(0.58, 0.54)
		visorBg.BackgroundColor3 = Color3.fromHex("#182228")
		visorBg.BorderSizePixel = 0
		visorBg.Active = false
		visorBg.Parent = target
		addCorner(visorBg, 6)
		addStroke(visorBg, accentColor, 1.2, 0.25)

		local visorGlow = Instance.new("Frame")
		visorGlow.AnchorPoint = Vector2.new(0.5, 0.5)
		visorGlow.Position = UDim2.fromScale(0.5, 0.44)
		visorGlow.Size = UDim2.fromScale(0.72, 0.26)
		visorGlow.BackgroundColor3 = UITheme.Colors.Cyan
		visorGlow.BackgroundTransparency = 0.25
		visorGlow.BorderSizePixel = 0
		visorGlow.Active = false
		visorGlow.Parent = visorBg
		addCorner(visorGlow, 2)

		local shoulders = Instance.new("Frame")
		shoulders.AnchorPoint = Vector2.new(0.5, 1)
		shoulders.Position = UDim2.fromScale(0.5, 0.98)
		shoulders.Size = UDim2.fromScale(0.84, 0.28)
		shoulders.BackgroundColor3 = Color3.fromHex("#1F262E")
		shoulders.BorderSizePixel = 0
		shoulders.Active = false
		shoulders.Parent = target
		addCorner(shoulders, 4)
		addStroke(shoulders, UITheme.Colors.BronzeLight, 1, 0.35)

		for i = 1, 3 do
			local scan = Instance.new("Frame")
			scan.Position = UDim2.fromScale(0, i * 0.24)
			scan.Size = UDim2.new(1, 0, 0, 1)
			scan.BackgroundColor3 = UITheme.Colors.EmeraldBright
			scan.BackgroundTransparency = 0.85
			scan.BorderSizePixel = 0
			scan.Active = false
			scan.Parent = target
		end

		local tag = AssetCatalog.resolveUnitKey(entityKey) or AssetCatalog.resolveBuildingKey(entityKey) or "CMD"
		UITheme.createLabel(target, {
			name = "CommsTag",
			anchorPoint = Vector2.new(0.5, 1),
			position = UDim2.new(0.5, 0, 1, -2),
			size = UDim2.new(1, -4, 0, 13),
			text = string.upper(string.sub(tag, 1, 6)),
			font = UITheme.Fonts.Mono,
			textSize = 9,
			textColor = UITheme.Colors.EmeraldBright,
			xAlign = Enum.TextXAlignment.Center,
		})
		return target
	end

	AssetCatalog.applyImageOrFallback(holder, portraitId, entityKey .. "_Portrait", buildFallbackPortrait, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, -4, 1, -4),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Crop,
		ZIndex = 2,
	})
	if portraitId then
		local crtFooter = Instance.new("Frame")
		crtFooter.Name = "PortraitCommsBar"
		crtFooter.AnchorPoint = Vector2.new(0, 1)
		crtFooter.Position = UDim2.fromScale(0, 1)
		crtFooter.Size = UDim2.new(1, 0, 0, 16)
		crtFooter.BackgroundColor3 = Color3.fromRGB(4, 6, 10)
		crtFooter.BackgroundTransparency = 0.35
		crtFooter.BorderSizePixel = 0
		crtFooter.Active = false
		crtFooter.ZIndex = 3
		crtFooter.Parent = holder

		local led = Instance.new("Frame")
		led.Name = "CommsLed"
		led.AnchorPoint = Vector2.new(0, 0.5)
		led.Position = UDim2.new(0, 5, 0.5, 0)
		led.Size = UDim2.fromOffset(5, 5)
		led.BackgroundColor3 = accentColor
		led.BorderSizePixel = 0
		led.Active = false
		led.ZIndex = 4
		led.Parent = crtFooter
		addCorner(led, 3)

		local tag = AssetCatalog.resolveUnitKey(entityKey) or AssetCatalog.resolveBuildingKey(entityKey) or "CMD"
		UITheme.createLabel(crtFooter, {
			name = "CommsTag",
			position = UDim2.fromOffset(13, 0),
			size = UDim2.new(1, -16, 1, 0),
			text = string.upper(string.sub(tag, 1, 8)),
			font = UITheme.Fonts.Mono,
			textSize = 9,
			textColor = UITheme.Colors.EmeraldBright,
			xAlign = Enum.TextXAlignment.Center,
			zIndex = 4,
		})
	end
	return holder
end

-- Classic StarCraft 3x3 Command Card Slot with full-bleed 2D tile art, corner hotkey pill & translucent caption strip
function UITheme.createCommandSlot(parent: Instance, opts: {[string]: any}): TextButton
	local hasIcon = type(opts.assetId) == "string" and opts.assetId ~= ""
	local cornerRadius = opts.cornerRadius ~= nil and opts.cornerRadius or 2
	local btn = UITheme.createButton(parent, {
		name = opts.name or "CommandSlot",
		text = opts.text or "",
		position = opts.position or UDim2.new(),
		size = opts.size or UDim2.fromOffset(80, 40),
		style = opts.style or "crimson",
		hotkey = opts.hotkey,
		cornerRadius = cornerRadius,
		textSize = if hasIcon then math.min(opts.textSize or 10, 10) else (opts.textSize or 11),
		wrapped = true,
		useMetalArt = not hasIcon,
		zIndex = opts.zIndex or 44,
		layoutOrder = opts.layoutOrder,
		onClick = opts.onClick,
	})
	btn.ClipsDescendants = true
	if hasIcon then
		btn:SetAttribute("UseCaptionOverlay", true)
		btn.TextTransparency = 1

		-- Full-bleed tile artwork filling 100% of the command slot cell
		local iconImg = Instance.new("ImageLabel")
		iconImg.Name = "CommandIcon"
		iconImg.AnchorPoint = Vector2.new(0.5, 0.5)
		iconImg.Position = UDim2.fromScale(0.5, 0.5)
		iconImg.Size = UDim2.new(1, -2, 1, -2)
		iconImg.BackgroundTransparency = 1
		iconImg.BorderSizePixel = 0
		iconImg.Image = opts.assetId
		iconImg.ImageColor3 = opts.iconTint or Color3.new(1, 1, 1)
		iconImg.ScaleType = Enum.ScaleType.Crop
		iconImg.Active = false
		iconImg.ZIndex = 2
		iconImg.Parent = btn
		addCorner(iconImg, math.max(1, cornerRadius))

		-- Crisp tiny top-left corner hotkey pill above the artwork
		local hotkeyPill = btn:FindFirstChild("HotkeyPill")
		if hotkeyPill and hotkeyPill:IsA("TextLabel") then
			hotkeyPill.AnchorPoint = Vector2.new(0, 0)
			hotkeyPill.Position = UDim2.fromOffset(2, 2)
			hotkeyPill.Size = UDim2.fromOffset(15, 12)
			hotkeyPill.BackgroundColor3 = Color3.fromRGB(4, 6, 10)
			hotkeyPill.BackgroundTransparency = 0.25
			hotkeyPill.TextSize = 8
			hotkeyPill.ZIndex = 5
		end

		-- Sleek translucent dark bottom caption strip so artwork fills 100% of the tile cleanly
		local captionStrip = UITheme.createLabel(btn, {
			name = "SlotCaption",
			position = UDim2.new(0, 0, 1, -13),
			size = UDim2.new(1, 0, 0, 13),
			backgroundColor = Color3.fromRGB(4, 6, 10),
			backgroundTransparency = 0.35,
			text = btn.Text,
			font = UITheme.Fonts.Heading,
			textSize = math.min(opts.textSize or 9, 9),
			textColor = btn.TextColor3,
			xAlign = Enum.TextXAlignment.Center,
			yAlign = Enum.TextYAlignment.Center,
			zIndex = 4,
		})
		captionStrip.TextTruncate = Enum.TextTruncate.AtEnd
		captionStrip.Active = false
		btn:GetPropertyChangedSignal("Text"):Connect(function()
			captionStrip.Text = btn.Text
		end)
		btn:GetPropertyChangedSignal("TextColor3"):Connect(function()
			captionStrip.TextColor3 = btn.TextColor3
		end)
	elseif type(opts.glyph) == "string" and opts.glyph ~= "" then
		local glyphLbl = UITheme.createLabel(btn, {
			name = "SlotGlyph",
			anchorPoint = Vector2.new(0, 0.5),
			position = UDim2.new(0, 4, 0.5, 0),
			size = UDim2.fromOffset(18, 22),
			text = opts.glyph,
			font = UITheme.Fonts.Heading,
			textSize = 13,
			textColor = opts.glyphColor or UITheme.Colors.EmeraldBright,
			xAlign = Enum.TextXAlignment.Center,
			zIndex = 3,
		})
		glyphLbl.Active = false
	end
	return btn
end

return table.freeze(UITheme)
