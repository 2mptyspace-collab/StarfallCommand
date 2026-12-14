local Lighting = game:GetService("Lighting")

local MapRenderer = {}

local function makePart(parent, name, size, position, color, material, canCollide)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material or Enum.Material.Slate
	part.Anchored = true
	part.CanCollide = if canCollide == nil then true else canCollide
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function makeDecorPart(parent, name, size, cframe, color, material, shape, transparency)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material or Enum.Material.Metal
	part.Shape = shape or Enum.PartType.Block
	part.Transparency = transparency or 0
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function applyTacticalLighting(terrainType: string?)
	pcall(function()
		Lighting.GlobalShadows = true
		Lighting.Brightness = 2.35
		Lighting.ClockTime = 14.4
		Lighting.GeographicLatitude = 36
		Lighting.ShadowSoftness = 0.25
		if terrainType == "Canyon" then
			Lighting.Ambient = Color3.fromRGB(38, 46, 62)
			Lighting.OutdoorAmbient = Color3.fromRGB(78, 86, 102)
		else
			Lighting.Ambient = Color3.fromRGB(34, 48, 64)
			Lighting.OutdoorAmbient = Color3.fromRGB(68, 90, 108)
		end

		local atmo = Lighting:FindFirstChild("StarfallAtmosphere")
		if not atmo or not atmo:IsA("Atmosphere") then
			atmo = Instance.new("Atmosphere")
			atmo.Name = "StarfallAtmosphere"
			atmo.Parent = Lighting
		end
		(atmo :: Atmosphere).Density = 0.22
		(atmo :: Atmosphere).Offset = 0.15
		(atmo :: Atmosphere).Color = Color3.fromRGB(145, 180, 215)
		(atmo :: Atmosphere).Decay = Color3.fromRGB(48, 66, 94)
		(atmo :: Atmosphere).Glare = 0.15
		(atmo :: Atmosphere).Haze = 0.8

		local bloom = Lighting:FindFirstChild("StarfallBloom")
		if not bloom or not bloom:IsA("BloomEffect") then
			bloom = Instance.new("BloomEffect")
			bloom.Name = "StarfallBloom"
			bloom.Parent = Lighting
		end
		(bloom :: BloomEffect).Intensity = 0.42
		(bloom :: BloomEffect).Size = 18
		(bloom :: BloomEffect).Threshold = 1.05

		local cc = Lighting:FindFirstChild("StarfallColorCorrection")
		if not cc or not cc:IsA("ColorCorrectionEffect") then
			cc = Instance.new("ColorCorrectionEffect")
			cc.Name = "StarfallColorCorrection"
			cc.Parent = Lighting
		end
		(cc :: ColorCorrectionEffect).Contrast = 0.08
		(cc :: ColorCorrectionEffect).Saturation = 0.06
		(cc :: ColorCorrectionEffect).TintColor = Color3.fromRGB(246, 250, 255)
	end)
end

local function decorateMineralPatch(mineral: Part)
	mineral.Material = Enum.Material.Slate
	mineral.Color = Color3.fromRGB(32, 46, 58)
	local crystals = Instance.new("Folder")
	crystals.Name = "CrystalCluster"
	crystals.Parent = mineral

	local shards = {
		{pos = Vector3.new(-2.2, 1.8, -0.8), size = Vector3.new(1.3, 3.4, 1.3), rot = Vector3.new(14, 12, -18), col = Color3.fromRGB(56, 189, 248)},
		{pos = Vector3.new(-0.4, 2.3, 0.5), size = Vector3.new(1.5, 4.2, 1.5), rot = Vector3.new(-10, 28, -8), col = Color3.fromRGB(103, 232, 249)},
		{pos = Vector3.new(1.5, 2.0, -0.6), size = Vector3.new(1.4, 3.6, 1.4), rot = Vector3.new(12, -20, 16), col = Color3.fromRGB(56, 189, 248)},
		{pos = Vector3.new(2.6, 1.4, 0.9), size = Vector3.new(1.1, 2.6, 1.1), rot = Vector3.new(-16, 40, 22), col = Color3.fromRGB(14, 165, 233)},
		{pos = Vector3.new(-1.2, 1.3, 1.4), size = Vector3.new(1.1, 2.4, 1.1), rot = Vector3.new(-20, -14, -12), col = Color3.fromRGB(125, 211, 252)},
	}
	for i, s in shards do
		local cf = CFrame.new(mineral.Position + s.pos)
			* CFrame.Angles(math.rad(s.rot.X), math.rad(s.rot.Y), math.rad(s.rot.Z))
		makeDecorPart(crystals, "Shard" .. tostring(i), s.size, cf, s.col, Enum.Material.Neon, Enum.PartType.Block, 0.12)
	end
end

local function decorateGasVent(gas: Part)
	gas.Material = Enum.Material.Basalt
	gas.Color = Color3.fromRGB(36, 44, 42)
	local ventFolder = Instance.new("Folder")
	ventFolder.Name = "GeyserDetails"
	ventFolder.Parent = gas

	-- Dark armored extraction collar + glowing emerald core
	makeDecorPart(ventFolder, "Collar", Vector3.new(6.8, 1.2, 6.8), CFrame.new(gas.Position + Vector3.new(0, 0.4, 0)), Color3.fromRGB(48, 58, 66), Enum.Material.DiamondPlate)
	local core = makeDecorPart(ventFolder, "GasCore", Vector3.new(2.0, 3.6, 3.6), CFrame.new(gas.Position + Vector3.new(0, 1.1, 0)) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(16, 185, 129), Enum.Material.Neon, Enum.PartType.Cylinder, 0.08)

	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "GasPlume"
	emitter.Color = ColorSequence.new(Color3.fromRGB(16, 185, 129), Color3.fromRGB(110, 231, 183))
	emitter.Lifetime = NumberRange.new(1.2, 2.0)
	emitter.Rate = 8
	emitter.Speed = NumberRange.new(2.5, 4.5)
	emitter.SpreadAngle = Vector2.new(18, 18)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.2),
		NumberSequenceKeypoint.new(1, 3.2),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Parent = core
end

function MapRenderer.renderWorld(parent, mapModule)
	if typeof(parent) ~= "Instance" or typeof(mapModule) ~= "table" then
		error("MapRenderer requires a parent and validated map data")
	end

	applyTacticalLighting(mapModule.Terrain)

	local size = mapModule.MapSize
	local terrainType = tostring(mapModule.Terrain or "Plain")
	local groundColor = if terrainType == "Canyon"
		then Color3.fromRGB(58, 64, 62)
		elseif terrainType == "Plains" then Color3.fromRGB(48, 68, 60)
		else Color3.fromRGB(46, 64, 58)
	local groundMaterial = if terrainType == "Canyon" then Enum.Material.Slate else Enum.Material.Concrete

	makePart(parent, "Ground", Vector3.new(size.Width, 2, size.Length), Vector3.new(0, -1, 0), groundColor, groundMaterial, true)

	-- Tactical armored sector boundary rim (outside playable coordinates)
	local borderFolder = Instance.new("Folder")
	borderFolder.Name = "SectorBorder"
	borderFolder.Parent = parent
	local halfW = size.Width * 0.5
	local halfL = size.Length * 0.5
	local borderColor = Color3.fromRGB(24, 34, 48)
	makeDecorPart(borderFolder, "NorthRim", Vector3.new(size.Width + 12, 3, 6), CFrame.new(0, 0.2, -halfL - 3), borderColor, Enum.Material.Metal)
	makeDecorPart(borderFolder, "SouthRim", Vector3.new(size.Width + 12, 3, 6), CFrame.new(0, 0.2, halfL + 3), borderColor, Enum.Material.Metal)
	makeDecorPart(borderFolder, "WestRim", Vector3.new(6, 3, size.Length), CFrame.new(-halfW - 3, 0.2, 0), borderColor, Enum.Material.Metal)
	makeDecorPart(borderFolder, "EastRim", Vector3.new(6, 3, size.Length), CFrame.new(halfW + 3, 0.2, 0), borderColor, Enum.Material.Metal)

	-- Elevated impassable plateaus (if defined)
	if typeof(mapModule.ImpassableAreas) == "table" then
		for idx, area in mapModule.ImpassableAreas do
			local w = math.max(2, (tonumber(area.XMax) or 0) - (tonumber(area.XMin) or 0))
			local l = math.max(2, (tonumber(area.ZMax) or 0) - (tonumber(area.ZMin) or 0))
			local h = math.max(4, tonumber(area.Height) or 6)
			local cx = ((tonumber(area.XMin) or 0) + (tonumber(area.XMax) or 0)) * 0.5
			local cz = ((tonumber(area.ZMin) or 0) + (tonumber(area.ZMax) or 0)) * 0.5
			local rock = makePart(parent, "ImpassablePlateau_" .. tostring(idx), Vector3.new(w, h, l), Vector3.new(cx, h * 0.5, cz), Color3.fromRGB(64, 68, 74), Enum.Material.Basalt, true)
			makeDecorPart(rock, "PlateauCap", Vector3.new(math.max(1, w - 2), 0.7, math.max(1, l - 2)), CFrame.new(cx, h + 0.35, cz), Color3.fromRGB(92, 100, 110), Enum.Material.Slate)
		end
	end

	-- High-contrast ridges & obstacles with beveled plateau caps
	for _, obstacle in mapModule.Obstacles do
		local position = obstacle.Position
		local dimensions = obstacle.Size
		local ridge = makePart(
			parent,
			obstacle.Name or "Obstacle",
			Vector3.new(dimensions.X, dimensions.Y, dimensions.Z),
			Vector3.new(position.X, position.Y, position.Z),
			Color3.fromRGB(78, 82, 86),
			Enum.Material.Basalt,
			true
		)
		local topY = position.Y + dimensions.Y * 0.5
		makeDecorPart(
			ridge,
			"RidgeCap",
			Vector3.new(math.max(2, dimensions.X - 2.4), 0.8, math.max(2, dimensions.Z - 2.4)),
			CFrame.new(position.X, topY + 0.35, position.Z),
			Color3.fromRGB(108, 114, 122),
			Enum.Material.Slate
		)
		makeDecorPart(
			ridge,
			"RidgeTrim",
			Vector3.new(dimensions.X + 0.6, 0.35, dimensions.Z + 0.6),
			CFrame.new(position.X, position.Y - dimensions.Y * 0.5 + 0.4, position.Z),
			Color3.fromRGB(42, 52, 64),
			Enum.Material.Metal
		)
	end

	-- Upgraded Mineral Crystal Patches
	for index, node in mapModule.MineralNodes do
		local position = node.Position
		local mineral = makePart(parent, "MineralField", Vector3.new(8, 2, 6), Vector3.new(position.X, position.Y, position.Z), Color3.fromRGB(55, 190, 210), Enum.Material.Slate, true)
		mineral:SetAttribute("Resource", "Minerals")
		mineral:SetAttribute("Stock", tonumber(node.Amount) or 1000)
		mineral:SetAttribute("NodeId", "mineral-" .. tostring(index))
		decorateMineralPatch(mineral)
	end

	-- Upgraded Glowing Emerald Gas Geysers
	for _, node in mapModule.GasNodes do
		local position = node.Position
		local gas = makePart(parent, "GasVent", Vector3.new(6, 3, 6), Vector3.new(position.X, position.Y, position.Z), Color3.fromRGB(115, 218, 112), Enum.Material.Basalt, true)
		gas:SetAttribute("Resource", "Gas")
		gas:SetAttribute("Stock", tonumber(node.Amount) or 500)
		decorateGasVent(gas)
	end

	-- Neutral contested tactical landing zones
	for _, area in mapModule.NeutralAreas do
		local neutral = makePart(
			parent,
			area.Name or "NeutralArea",
			Vector3.new(area.Width, 0.5, area.Length),
			Vector3.new(area.Position.X, (area.Position.Y or 0) + 0.05, area.Position.Z),
			Color3.fromRGB(64, 78, 72),
			Enum.Material.Concrete,
			false
		)
		neutral.CanQuery = false
		makeDecorPart(
			neutral,
			"SectorRing",
			Vector3.new(area.Width * 0.85, 0.12, area.Length * 0.85),
			CFrame.new(area.Position.X, (area.Position.Y or 0) + 0.34, area.Position.Z),
			Color3.fromRGB(48, 66, 84),
			Enum.Material.Metal
		)
	end

	-- Subtle metallic deployment pads under StartLocations
	if typeof(mapModule.StartLocations) == "table" then
		local padsFolder = Instance.new("Folder")
		padsFolder.Name = "DeploymentPads"
		padsFolder.Parent = parent
		for index, spawn in mapModule.StartLocations do
			if typeof(spawn) == "table" and typeof(spawn.Position) == "table" then
				local p = spawn.Position
				local teamColor = if spawn.Team == 1 then Color3.fromRGB(56, 189, 248) else Color3.fromRGB(249, 115, 22)
				makeDecorPart(padsFolder, "Pad_" .. tostring(index), Vector3.new(20, 0.25, 20), CFrame.new(p.X + 4, 0.14, p.Z), Color3.fromRGB(34, 44, 58), Enum.Material.DiamondPlate)
				makeDecorPart(padsFolder, "PadGlow_" .. tostring(index), Vector3.new(20.4, 0.16, 0.5), CFrame.new(p.X + 4, 0.22, p.Z - 10), teamColor, Enum.Material.Neon)
				makeDecorPart(padsFolder, "PadGlowB_" .. tostring(index), Vector3.new(20.4, 0.16, 0.5), CFrame.new(p.X + 4, 0.22, p.Z + 10), teamColor, Enum.Material.Neon)
			end
		end
	end
end

function MapRenderer.toRuntimeMetadata(mapModule)
	return {
		MapId = mapModule.MapId,
		Version = mapModule.Version,
		MapName = mapModule.MapName,
		Description = mapModule.Description,
		MapSize = table.clone(mapModule.MapSize),
		Terrain = mapModule.Terrain,
		Height = table.clone(mapModule.Height),
		MaxPlayers = mapModule.MaxPlayers,
		GameModes = table.clone(mapModule.GameModes),
		MinimapData = table.clone(mapModule.MinimapData),
		StartLocations = table.clone(mapModule.StartLocations),
		Obstacles = table.clone(mapModule.Obstacles or {}),
		ImpassableAreas = table.clone(mapModule.ImpassableAreas or {}),
		NeutralAreas = table.clone(mapModule.NeutralAreas or {}),
		MineralNodes = table.clone(mapModule.MineralNodes or {}),
		GasNodes = table.clone(mapModule.GasNodes or {}),
	}
end

function MapRenderer.projectToMinimap(mapModule, x, z)
	local minimap = mapModule.MinimapData
	local size = mapModule.MapSize
	return {
		X = math.clamp(math.floor((x + size.Width * 0.5) / size.Width * minimap.Width + 0.5), 1, minimap.Width),
		Y = math.clamp(math.floor((z + size.Length * 0.5) / size.Length * minimap.Height + 0.5), 1, minimap.Height),
	}
end

return table.freeze(MapRenderer)
