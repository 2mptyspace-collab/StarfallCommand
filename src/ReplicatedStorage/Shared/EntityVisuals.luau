-- Multi-part 3D SF Silhouette Visual Builder for Starfall Command Units & Buildings.
-- Keeps root BasePart hitbox, attributes, and server collision/pathing contracts 100% intact.
-- All decorative sub-parts are welded via WeldConstraint inside a `Visuals` folder under the root part.

local EntityVisuals = {}

local STEEL_DARK = Color3.fromRGB(38, 46, 58)
local STEEL_MID = Color3.fromRGB(72, 86, 104)
local STEEL_LIGHT = Color3.fromRGB(118, 134, 152)
local VISOR_CYAN = Color3.fromRGB(56, 189, 248)
local AMBER_GLOW = Color3.fromRGB(245, 158, 11)
local EMERALD_GLOW = Color3.fromRGB(16, 185, 129)
local TEAM1_ACCENT = Color3.fromRGB(56, 189, 248)
local TEAM2_ACCENT = Color3.fromRGB(249, 115, 22)

local function addSubPart(
	root: BasePart,
	folder: Folder,
	name: string,
	size: Vector3,
	offsetCFrame: CFrame,
	color: Color3,
	material: Enum.Material?,
	shape: Enum.PartType?,
	transparency: number?
): Part
	local sub = Instance.new("Part")
	sub.Name = name
	sub.Size = size
	sub.Color = color
	sub.Material = material or Enum.Material.Metal
	sub.Shape = shape or Enum.PartType.Block
	sub.Transparency = transparency or 0
	sub.Anchored = false
	sub.CanCollide = false
	sub.CanQuery = true
	sub.CanTouch = false
	sub.Massless = true
	sub.TopSurface = Enum.SurfaceType.Smooth
	sub.BottomSurface = Enum.SurfaceType.Smooth
	sub.CFrame = root.CFrame * offsetCFrame
	sub.Parent = folder

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = root
	weld.Part1 = sub
	weld.Parent = sub
	return sub
end

local function teamAccent(team: number?, ai: boolean?, fallbackColor: Color3, customColor: Color3?): Color3
	if typeof(customColor) == "Color3" then
		return customColor
	end
	if team == 1 then
		return TEAM1_ACCENT
	elseif team == 2 then
		return TEAM2_ACCENT
	elseif ai then
		return Color3.fromRGB(239, 68, 68)
	end
	return fallbackColor
end

function EntityVisuals.decorateEntity(root: BasePart, kind: string, team: number?, ai: boolean?, fallbackColor: Color3?, customColor: Color3?)
	local existing = root:FindFirstChild("Visuals")
	if existing then
		existing:Destroy()
	end

	local accent = teamAccent(team, ai, fallbackColor or TEAM1_ACCENT, customColor)
	local folder = Instance.new("Folder")
	folder.Name = "Visuals"
	folder.Parent = root

	-- Root part remains the authoritative hitbox/raycast/selection target.
	root.Transparency = 1
	root.CastShadow = false

	if kind == "Command Center" or kind == "Command" then
		-- Heavy stepped octagonal Terran orbital command hub
		addSubPart(root, folder, "BasePad", Vector3.new(11.6, 1.2, 11.6), CFrame.new(0, -1.9, 0), STEEL_DARK, Enum.Material.DiamondPlate)
		addSubPart(root, folder, "MainHull", Vector3.new(9.2, 2.8, 9.2), CFrame.new(0, 0.1, 0), STEEL_MID, Enum.Material.Metal)
		addSubPart(root, folder, "UpperDeck", Vector3.new(6.8, 1.3, 6.8), CFrame.new(0, 2.1, 0), STEEL_LIGHT, Enum.Material.Metal)
		-- Glowing central orbital command dome
		addSubPart(root, folder, "CommandDome", Vector3.new(3.8, 2.2, 3.8), CFrame.new(0, 3.2, 0), VISOR_CYAN, Enum.Material.Neon, Enum.PartType.Ball, 0.15)
		-- Front bay door & light strip
		addSubPart(root, folder, "BayDoor", Vector3.new(3.6, 2.2, 0.6), CFrame.new(0, -0.3, -4.65), STEEL_DARK, Enum.Material.Metal)
		addSubPart(root, folder, "BayBeacon", Vector3.new(3.0, 0.35, 0.7), CFrame.new(0, 1.0, -4.7), accent, Enum.Material.Neon)
		-- 4 corner armor pylons with team accents
		for _, sx in {-1, 1} do
			for _, sz in {-1, 1} do
				addSubPart(root, folder, "Pylon", Vector3.new(2.0, 3.4, 2.0), CFrame.new(sx * 4.5, -0.2, sz * 4.5), STEEL_DARK, Enum.Material.Metal)
				addSubPart(root, folder, "PylonCap", Vector3.new(1.5, 0.45, 1.5), CFrame.new(sx * 4.5, 1.7, sz * 4.5), accent, Enum.Material.Neon)
			end
		end
		-- Comms antenna mast + radar dish
		addSubPart(root, folder, "AntennaMast", Vector3.new(0.45, 3.8, 0.45), CFrame.new(2.4, 4.1, 2.2), STEEL_LIGHT, Enum.Material.Metal)
		addSubPart(root, folder, "RadarDish", Vector3.new(0.35, 2.0, 2.0), CFrame.new(2.4, 5.9, 2.2) * CFrame.Angles(0, 0, math.rad(72)), accent, Enum.Material.Metal, Enum.PartType.Cylinder)
	elseif kind == "Barracks" then
		-- Reinforced infantry deployment bay
		addSubPart(root, folder, "Foundation", Vector3.new(10.0, 1.0, 10.0), CFrame.new(0, -2.0, 0), STEEL_DARK, Enum.Material.DiamondPlate)
		addSubPart(root, folder, "BayBody", Vector3.new(8.8, 3.2, 8.2), CFrame.new(0, 0.1, 0), STEEL_MID, Enum.Material.Metal)
		addSubPart(root, folder, "RoofArmor", Vector3.new(7.4, 1.0, 6.8), CFrame.new(0, 2.1, 0), STEEL_LIGHT, Enum.Material.Metal)
		-- Glowing recruit deployment gate
		addSubPart(root, folder, "GateFrame", Vector3.new(4.2, 2.6, 0.8), CFrame.new(0, -0.2, -4.1), STEEL_DARK, Enum.Material.Metal)
		addSubPart(root, folder, "GateGlow", Vector3.new(3.2, 0.5, 0.85), CFrame.new(0, 0.9, -4.15), AMBER_GLOW, Enum.Material.Neon)
		-- Side team armor ribs
		for _, sx in {-1, 1} do
			addSubPart(root, folder, "SideRib", Vector3.new(1.2, 2.8, 6.4), CFrame.new(sx * 4.5, 0.0, 0), STEEL_DARK, Enum.Material.Metal)
			addSubPart(root, folder, "TeamStripe", Vector3.new(1.3, 0.55, 5.4), CFrame.new(sx * 4.5, 1.3, 0), accent, Enum.Material.Neon)
		end
		-- Roof beacon spire
		addSubPart(root, folder, "Spire", Vector3.new(0.6, 2.4, 0.6), CFrame.new(-2.2, 3.6, 1.6), STEEL_LIGHT, Enum.Material.Metal)
		addSubPart(root, folder, "Beacon", Vector3.new(0.85, 0.85, 0.85), CFrame.new(-2.2, 5.0, 1.6), accent, Enum.Material.Neon, Enum.PartType.Ball)
	elseif kind == "Supply Depot" then
		-- Compact armored Terran supply bunker with glowing energy conduits
		addSubPart(root, folder, "BasePad", Vector3.new(8.0, 0.9, 8.0), CFrame.new(0, -1.5, 0), STEEL_DARK, Enum.Material.DiamondPlate)
		addSubPart(root, folder, "CoreBody", Vector3.new(6.8, 2.2, 6.8), CFrame.new(0, 0.0, 0), STEEL_MID, Enum.Material.Metal)
		addSubPart(root, folder, "RoofCap", Vector3.new(5.4, 0.8, 5.4), CFrame.new(0, 1.4, 0), STEEL_LIGHT, Enum.Material.Metal)
		addSubPart(root, folder, "SupplyCell", Vector3.new(2.8, 0.6, 2.8), CFrame.new(0, 1.9, 0), accent, Enum.Material.Neon)
		for _, sx in {-1, 1} do
			addSubPart(root, folder, "Trim", Vector3.new(0.8, 1.8, 5.6), CFrame.new(sx * 3.4, 0.1, 0), accent, Enum.Material.Metal)
		end
	elseif kind == "ConstructionSite" then
		local s = root.Size
		addSubPart(root, folder, "Pad", Vector3.new(s.X, 0.6, s.Z), CFrame.new(0, -s.Y * 0.5 + 0.3, 0), STEEL_DARK, Enum.Material.DiamondPlate)
		addSubPart(root, folder, "HoloCore", Vector3.new(s.X * 0.72, s.Y * 0.78, s.Z * 0.72), CFrame.new(0, 0, 0), VISOR_CYAN, Enum.Material.ForceField, nil, 0.35)
		for _, sx in {-1, 1} do
			for _, sz in {-1, 1} do
				addSubPart(root, folder, "ScaffoldPost", Vector3.new(0.65, s.Y, 0.65), CFrame.new(sx * (s.X * 0.44), 0, sz * (s.Z * 0.44)), STEEL_MID, Enum.Material.Metal)
				addSubPart(root, folder, "HazardLight", Vector3.new(0.8, 0.5, 0.8), CFrame.new(sx * (s.X * 0.44), s.Y * 0.52, sz * (s.Z * 0.44)), AMBER_GLOW, Enum.Material.Neon)
			end
		end
	elseif kind == "Worker" then
		-- Compact industrial SCV utility mech
		addSubPart(root, folder, "Chassis", Vector3.new(2.4, 2.0, 2.6), CFrame.new(0, -0.4, 0), STEEL_MID, Enum.Material.Metal)
		addSubPart(root, folder, "TopPlate", Vector3.new(2.2, 0.55, 2.2), CFrame.new(0, 0.85, 0.1), accent, Enum.Material.Metal)
		addSubPart(root, folder, "CabVisor", Vector3.new(1.5, 0.85, 0.6), CFrame.new(0, 0.2, -1.2), VISOR_CYAN, Enum.Material.Neon)
		-- Twin front mining prongs + carried resource crystal (hidden until worker carries Minerals/Gas)
		addSubPart(root, folder, "ArmLeft", Vector3.new(0.45, 0.55, 1.5), CFrame.new(-1.1, -0.5, -1.6), AMBER_GLOW, Enum.Material.Metal)
		addSubPart(root, folder, "ArmRight", Vector3.new(0.45, 0.55, 1.5), CFrame.new(1.1, -0.5, -1.6), AMBER_GLOW, Enum.Material.Metal)
		addSubPart(root, folder, "CarryCargo", Vector3.new(1.15, 1.15, 1.15), CFrame.new(0, -0.35, -2.1) * CFrame.Angles(math.rad(18), math.rad(32), 0), VISOR_CYAN, Enum.Material.Neon, nil, 1)
		-- Rear thruster pack
		addSubPart(root, folder, "ThrusterPack", Vector3.new(1.6, 1.3, 0.7), CFrame.new(0, -0.2, 1.5), STEEL_DARK, Enum.Material.Metal)
		addSubPart(root, folder, "ThrusterGlow", Vector3.new(1.1, 0.4, 0.35), CFrame.new(0, -0.6, 1.85), VISOR_CYAN, Enum.Material.Neon)
	elseif kind == "Assault Infantry" then
		-- Terran power-armor marine silhouette
		addSubPart(root, folder, "LegL", Vector3.new(0.75, 1.6, 0.85), CFrame.new(-0.55, -1.4, 0), STEEL_DARK, Enum.Material.Metal)
		addSubPart(root, folder, "LegR", Vector3.new(0.75, 1.6, 0.85), CFrame.new(0.55, -1.4, 0), STEEL_DARK, Enum.Material.Metal)
		addSubPart(root, folder, "Torso", Vector3.new(1.8, 1.7, 1.3), CFrame.new(0, 0.1, 0), STEEL_MID, Enum.Material.Metal)
		addSubPart(root, folder, "PauldronL", Vector3.new(0.85, 0.95, 1.2), CFrame.new(-1.25, 0.55, 0), accent, Enum.Material.Metal)
		addSubPart(root, folder, "PauldronR", Vector3.new(0.85, 0.95, 1.2), CFrame.new(1.25, 0.55, 0), accent, Enum.Material.Metal)
		addSubPart(root, folder, "Helmet", Vector3.new(1.1, 1.0, 1.1), CFrame.new(0, 1.4, 0), STEEL_LIGHT, Enum.Material.Metal, Enum.PartType.Ball)
		addSubPart(root, folder, "Visor", Vector3.new(0.8, 0.35, 0.45), CFrame.new(0, 1.42, -0.45), VISOR_CYAN, Enum.Material.Neon)
		addSubPart(root, folder, "Rifle", Vector3.new(0.35, 0.45, 2.2), CFrame.new(0.9, 0.1, -1.2), STEEL_DARK, Enum.Material.Metal)
	elseif kind == "Heavy Infantry" then
		-- Heavy armored exo-trooper with twin cannons
		addSubPart(root, folder, "LegL", Vector3.new(1.0, 1.7, 1.1), CFrame.new(-0.75, -1.35, 0), STEEL_DARK, Enum.Material.DiamondPlate)
		addSubPart(root, folder, "LegR", Vector3.new(1.0, 1.7, 1.1), CFrame.new(0.75, -1.35, 0), STEEL_DARK, Enum.Material.DiamondPlate)
		addSubPart(root, folder, "ExoTorso", Vector3.new(2.5, 2.1, 1.8), CFrame.new(0, 0.35, 0), STEEL_MID, Enum.Material.Metal)
		addSubPart(root, folder, "ShieldL", Vector3.new(0.95, 1.4, 1.6), CFrame.new(-1.65, 0.65, 0), accent, Enum.Material.Metal)
		addSubPart(root, folder, "ShieldR", Vector3.new(0.95, 1.4, 1.6), CFrame.new(1.65, 0.65, 0), accent, Enum.Material.Metal)
		addSubPart(root, folder, "CoreGlow", Vector3.new(0.85, 0.85, 0.4), CFrame.new(0, 0.45, -0.9), AMBER_GLOW, Enum.Material.Neon)
		addSubPart(root, folder, "CannonL", Vector3.new(0.55, 0.55, 2.1), CFrame.new(-1.65, 0.25, -1.2), STEEL_DARK, Enum.Material.Metal)
		addSubPart(root, folder, "CannonR", Vector3.new(0.55, 0.55, 2.1), CFrame.new(1.65, 0.25, -1.2), STEEL_DARK, Enum.Material.Metal)
		addSubPart(root, folder, "Helmet", Vector3.new(1.2, 1.0, 1.2), CFrame.new(0, 1.7, 0), STEEL_LIGHT, Enum.Material.Metal)
	elseif kind == "Recon Vehicle" then
		-- Sleek fast hover/scout buggy
		addSubPart(root, folder, "Hull", Vector3.new(2.6, 1.0, 4.0), CFrame.new(0, -0.9, 0), STEEL_MID, Enum.Material.Metal)
		addSubPart(root, folder, "Nose", Vector3.new(1.9, 0.75, 1.4), CFrame.new(0, -1.0, -2.3), accent, Enum.Material.Metal)
		addSubPart(root, folder, "Canopy", Vector3.new(1.6, 0.85, 1.8), CFrame.new(0, -0.1, -0.2), VISOR_CYAN, Enum.Material.Glass, nil, 0.2)
		addSubPart(root, folder, "FinL", Vector3.new(0.35, 1.1, 1.6), CFrame.new(-1.35, -0.3, 1.2), accent, Enum.Material.Metal)
		addSubPart(root, folder, "FinR", Vector3.new(0.35, 1.1, 1.6), CFrame.new(1.35, -0.3, 1.2), accent, Enum.Material.Metal)
		addSubPart(root, folder, "Thruster", Vector3.new(1.8, 0.45, 0.4), CFrame.new(0, -0.9, 2.1), VISOR_CYAN, Enum.Material.Neon)
	elseif kind == "Tank" or kind == "Siege Tank" then
		-- Heavy armored siege battle tank with deployable Siege Mode stabilizer legs
		addSubPart(root, folder, "TreadL", Vector3.new(1.0, 1.3, 4.4), CFrame.new(-1.7, -1.3, 0), STEEL_DARK, Enum.Material.DiamondPlate)
		addSubPart(root, folder, "TreadR", Vector3.new(1.0, 1.3, 4.4), CFrame.new(1.7, -1.3, 0), STEEL_DARK, Enum.Material.DiamondPlate)
		addSubPart(root, folder, "Hull", Vector3.new(2.9, 1.4, 3.8), CFrame.new(0, -1.0, 0), STEEL_MID, Enum.Material.Metal)
		addSubPart(root, folder, "Turret", Vector3.new(2.3, 1.2, 2.5), CFrame.new(0, 0.35, 0.1), accent, Enum.Material.Metal)
		addSubPart(root, folder, "TurretTrim", Vector3.new(1.5, 0.35, 1.6), CFrame.new(0, 1.05, 0.2), STEEL_LIGHT, Enum.Material.Metal)
		addSubPart(root, folder, "CannonBarrel", Vector3.new(0.55, 0.55, 3.8), CFrame.new(0, 0.45, -2.6), STEEL_DARK, Enum.Material.Metal)
		addSubPart(root, folder, "MuzzleTip", Vector3.new(0.75, 0.75, 0.55), CFrame.new(0, 0.45, -4.5), AMBER_GLOW, Enum.Material.Neon)
		-- Siege Mode visual stabilizers (hidden in Tank Mode, revealed when SiegeMode == true)
		addSubPart(root, folder, "SiegeOutriggerL", Vector3.new(1.4, 0.7, 1.2), CFrame.new(-2.8, -1.5, 0), AMBER_GLOW, Enum.Material.Metal, nil, 1)
		addSubPart(root, folder, "SiegeOutriggerR", Vector3.new(1.4, 0.7, 1.2), CFrame.new(2.8, -1.5, 0), AMBER_GLOW, Enum.Material.Metal, nil, 1)
		addSubPart(root, folder, "SiegeBarrelExt", Vector3.new(0.82, 0.82, 2.6), CFrame.new(0, 0.7, -5.0), AMBER_GLOW, Enum.Material.Neon, nil, 1)
	elseif kind == "Dropship" then
		-- Twin-thruster Terran tactical troop transport
		addSubPart(root, folder, "Fuselage", Vector3.new(2.6, 1.4, 4.8), CFrame.new(0, 0, 0), STEEL_MID, Enum.Material.Metal)
		addSubPart(root, folder, "Cockpit", Vector3.new(1.8, 0.85, 1.4), CFrame.new(0, 0.35, -2.2), VISOR_CYAN, Enum.Material.Neon, nil, 0.2)
		addSubPart(root, folder, "PodL", Vector3.new(1.1, 1.0, 3.2), CFrame.new(-1.8, -0.1, 0.4), accent, Enum.Material.Metal)
		addSubPart(root, folder, "PodR", Vector3.new(1.1, 1.0, 3.2), CFrame.new(1.8, -0.1, 0.4), accent, Enum.Material.Metal)
		addSubPart(root, folder, "EngineGlowL", Vector3.new(0.75, 0.65, 0.5), CFrame.new(-1.8, -0.1, 2.15), VISOR_CYAN, Enum.Material.Neon)
		addSubPart(root, folder, "EngineGlowR", Vector3.new(0.75, 0.65, 0.5), CFrame.new(1.8, -0.1, 2.15), VISOR_CYAN, Enum.Material.Neon)
	elseif kind == "Fighter Aircraft" or kind == "Valkyrie" then
		-- Swept-wing tactical anti-air Valkyrie frigate
		addSubPart(root, folder, "Fuselage", Vector3.new(1.6, 0.9, 5.0), CFrame.new(0, 0, 0), STEEL_LIGHT, Enum.Material.Metal)
		addSubPart(root, folder, "Cockpit", Vector3.new(1.1, 0.65, 1.8), CFrame.new(0, 0.55, -0.7), VISOR_CYAN, Enum.Material.Neon, nil, 0.2)
		addSubPart(root, folder, "WingL", Vector3.new(3.2, 0.28, 2.0), CFrame.new(-2.1, -0.05, 0.5) * CFrame.Angles(0, math.rad(16), 0), accent, Enum.Material.Metal)
		addSubPart(root, folder, "WingR", Vector3.new(3.2, 0.28, 2.0), CFrame.new(2.1, -0.05, 0.5) * CFrame.Angles(0, math.rad(-16), 0), accent, Enum.Material.Metal)
		addSubPart(root, folder, "AfterburnerL", Vector3.new(0.55, 0.55, 0.8), CFrame.new(-0.55, -0.05, 2.65), VISOR_CYAN, Enum.Material.Neon)
		addSubPart(root, folder, "AfterburnerR", Vector3.new(0.55, 0.55, 0.8), CFrame.new(0.55, -0.05, 2.65), VISOR_CYAN, Enum.Material.Neon)
	elseif kind == "Battlecruiser" then
		-- Iconic hammerhead Terran capital starship
		addSubPart(root, folder, "Hammerhead", Vector3.new(4.8, 1.5, 2.2), CFrame.new(0, 0.2, -2.5), STEEL_LIGHT, Enum.Material.Metal)
		addSubPart(root, folder, "BridgeCore", Vector3.new(1.8, 0.7, 1.2), CFrame.new(0, 1.15, -2.4), AMBER_GLOW, Enum.Material.Neon)
		addSubPart(root, folder, "Spine", Vector3.new(2.2, 1.4, 5.2), CFrame.new(0, 0, 0.8), STEEL_MID, Enum.Material.Metal)
		addSubPart(root, folder, "WingPort", Vector3.new(2.4, 0.9, 3.0), CFrame.new(-2.2, -0.1, 1.6), accent, Enum.Material.Metal)
		addSubPart(root, folder, "WingStarboard", Vector3.new(2.4, 0.9, 3.0), CFrame.new(2.2, -0.1, 1.6), accent, Enum.Material.Metal)
		addSubPart(root, folder, "ReactorGlow", Vector3.new(1.6, 0.8, 0.6), CFrame.new(0, 0, 3.6), VISOR_CYAN, Enum.Material.Neon)
	else
		-- Generic armored Terran unit fallback
		addSubPart(root, folder, "Body", root.Size * 0.88, CFrame.new(0, 0, 0), STEEL_MID, Enum.Material.Metal)
		addSubPart(root, folder, "Accent", Vector3.new(root.Size.X * 0.92, 0.45, root.Size.Z * 0.92), CFrame.new(0, root.Size.Y * 0.3, 0), accent, Enum.Material.Neon)
	end

	return folder
end

function EntityVisuals.setSiegeVisual(root: BasePart, sieged: boolean)
	local folder = root:FindFirstChild("Visuals")
	if not folder then return end
	local targetTrans = if sieged then 0 else 1
	for _, partName in {"SiegeOutriggerL", "SiegeOutriggerR", "SiegeBarrelExt"} do
		local sub = folder:FindFirstChild(partName)
		if sub and sub:IsA("BasePart") then
			sub.Transparency = targetTrans
		end
	end
end

function EntityVisuals.setCarryVisual(root: BasePart, resourceKind: string?)
	local folder = root:FindFirstChild("Visuals")
	if not folder then return end
	local cargo = folder:FindFirstChild("CarryCargo")
	if not cargo or not cargo:IsA("BasePart") then return end
	if resourceKind == "Minerals" then
		cargo.Color = VISOR_CYAN
		cargo.Transparency = 0.08
	elseif resourceKind == "Gas" then
		cargo.Color = EMERALD_GLOW
		cargo.Transparency = 0.08
	else
		cargo.Transparency = 1
	end
end

function EntityVisuals.attachHealthBar(root: BasePart, isBuilding: boolean, team: number?, ai: boolean?, fallbackColor: Color3?, customColor: Color3?)
	local existing = root:FindFirstChild("HealthBar")
	if existing then
		existing:Destroy()
	end

	local bill = Instance.new("BillboardGui")
	bill.Name = "HealthBar"
	bill.AlwaysOnTop = true
	bill.Size = if isBuilding then UDim2.fromOffset(74, 9) else UDim2.fromOffset(46, 7)
	bill.StudsOffset = if isBuilding then Vector3.new(0, 5.8, 0) else Vector3.new(0, 3.5, 0)
	bill.MaxDistance = 240
	bill.Adornee = root
	bill.Parent = root

	local frame = Instance.new("Frame")
	frame.Name = "BarFrame"
	frame.Size = UDim2.fromScale(1, 1)
	frame.Position = UDim2.fromScale(0, 0)
	frame.BackgroundColor3 = Color3.fromRGB(6, 10, 14)
	frame.BorderSizePixel = 0
	frame.ClipsDescendants = true
	frame.Parent = bill

	local stroke = Instance.new("UIStroke")
	stroke.Color = if typeof(customColor) == "Color3" then customColor:Lerp(Color3.fromRGB(20, 26, 34), 0.35) else Color3.fromRGB(28, 38, 48)
	stroke.Thickness = 1
	stroke.Parent = frame

	-- Classic StarCraft bright-green full health fill (transitions to amber/crimson as HP drops)
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BackgroundColor3 = Color3.fromRGB(34, 197, 94)
	fill.BorderSizePixel = 0
	fill.ZIndex = 1
	fill.Parent = frame

	-- Crisp segmented StarCraft health bar notches (4 ticks for units, 6 for buildings)
	local segmentCount = if isBuilding then 6 else 4
	for i = 1, segmentCount - 1 do
		local notch = Instance.new("Frame")
		notch.Name = "Seg" .. tostring(i)
		notch.Position = UDim2.fromScale(i / segmentCount, 0)
		notch.Size = UDim2.new(0, 1, 1, 0)
		notch.BackgroundColor3 = Color3.fromRGB(5, 8, 12)
		notch.BackgroundTransparency = 0.25
		notch.BorderSizePixel = 0
		notch.ZIndex = 2
		notch.Parent = frame
	end

	return bill
end

return table.freeze(EntityVisuals)
