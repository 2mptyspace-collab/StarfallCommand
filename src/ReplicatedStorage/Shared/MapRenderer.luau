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
	part.CastShadow = false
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
		if terrainType == "Temple" then
			Lighting.Ambient = Color3.fromRGB(54, 52, 48)
			Lighting.OutdoorAmbient = Color3.fromRGB(108, 102, 90)
		elseif terrainType == "Canyon" then
			Lighting.Ambient = Color3.fromRGB(38, 46, 62)
			Lighting.OutdoorAmbient = Color3.fromRGB(78, 86, 102)
		else
			Lighting.Ambient = Color3.fromRGB(34, 48, 64)
			Lighting.OutdoorAmbient = Color3.fromRGB(68, 90, 108)
		end

		local atmoInst = Lighting:FindFirstChild("StarfallAtmosphere")
		local atmo: Atmosphere
		if atmoInst and atmoInst:IsA("Atmosphere") then
			atmo = atmoInst
		else
			atmo = Instance.new("Atmosphere")
			atmo.Name = "StarfallAtmosphere"
			atmo.Parent = Lighting
		end
		atmo.Density = 0.22
		atmo.Offset = 0.15
		atmo.Color = Color3.fromRGB(145, 180, 215)
		atmo.Decay = Color3.fromRGB(48, 66, 94)
		atmo.Glare = 0.15
		atmo.Haze = 0.8

		local bloomInst = Lighting:FindFirstChild("StarfallBloom")
		local bloom: BloomEffect
		if bloomInst and bloomInst:IsA("BloomEffect") then
			bloom = bloomInst
		else
			bloom = Instance.new("BloomEffect")
			bloom.Name = "StarfallBloom"
			bloom.Parent = Lighting
		end
		bloom.Intensity = 0.42
		bloom.Size = 18
		bloom.Threshold = 1.05

		local ccInst = Lighting:FindFirstChild("StarfallColorCorrection")
		local cc: ColorCorrectionEffect
		if ccInst and ccInst:IsA("ColorCorrectionEffect") then
			cc = ccInst
		else
			cc = Instance.new("ColorCorrectionEffect")
			cc.Name = "StarfallColorCorrection"
			cc.Parent = Lighting
		end
		cc.Contrast = 0.08
		cc.Saturation = 0.06
		cc.TintColor = Color3.fromRGB(246, 250, 255)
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
	emitter.Rate = 4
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

local function sampleMapElevation(mapModule, x: number, z: number): number
	local ground = tonumber(mapModule.Height and mapModule.Height.Ground) or 0
	if typeof(mapModule.HighGroundAreas) == "table" then
		for _, area in mapModule.HighGroundAreas do
			local xMin = tonumber(area.XMin)
			local xMax = tonumber(area.XMax)
			local zMin = tonumber(area.ZMin)
			local zMax = tonumber(area.ZMax)
			if xMin and xMax and zMin and zMax and x >= xMin and x <= xMax and z >= zMin and z <= zMax then
				return tonumber(area.Height) or (tonumber(mapModule.Height and mapModule.Height.Base) or 8)
			end
		end
	end
	return ground
end

local function renderCentralTempleDetails(parent: Instance, cx: number, cz: number, topY: number)
	local details = Instance.new("Folder")
	details.Name = "CentralTempleDetails"
	details.Parent = parent

	-- 4 lightweight ancient temple corner obelisks/pillars (clear of all 4 N/E/S/W ramps)
	local obeliskColor = Color3.fromRGB(98, 92, 82)
	local trimColor = Color3.fromRGB(142, 134, 118)
	local crystalColor = Color3.fromRGB(56, 215, 248)
	local cornerOffsets = {
		{-20, -20},
		{20, -20},
		{20, 20},
		{-20, 20},
	}
	for idx, offset in cornerOffsets do
		local ox = cx + offset[1]
		local oz = cz + offset[2]
		makeDecorPart(details, "TemplePlinth_" .. tostring(idx), Vector3.new(4.6, 1.2, 4.6), CFrame.new(ox, topY + 0.6, oz), trimColor, Enum.Material.Slate)
		makeDecorPart(details, "TempleObelisk_" .. tostring(idx), Vector3.new(2.8, 9.2, 2.8), CFrame.new(ox, topY + 5.8, oz), obeliskColor, Enum.Material.Basalt)
		makeDecorPart(details, "TempleCap_" .. tostring(idx), Vector3.new(3.4, 0.8, 3.4), CFrame.new(ox, topY + 10.6, oz), trimColor, Enum.Material.Slate)
		makeDecorPart(details, "TempleCrystal_" .. tostring(idx), Vector3.new(1.5, 2.2, 1.5), CFrame.new(ox, topY + 12.1, oz) * CFrame.Angles(0, math.rad(45), 0), crystalColor, Enum.Material.Neon, Enum.PartType.Block, 0.12)
	end

	-- Subtle glowing cyan temple floor ring & altar inlay at center (0, 0) (CanCollide = false so pathing stays clean)
	makeDecorPart(details, "TempleAltarRing", Vector3.new(0.16, 16, 16), CFrame.new(cx, topY + 0.08, cz) * CFrame.Angles(0, 0, math.rad(90)), crystalColor, Enum.Material.Neon, Enum.PartType.Cylinder, 0.42)
	makeDecorPart(details, "TempleAltarCore", Vector3.new(0.20, 12.6, 12.6), CFrame.new(cx, topY + 0.10, cz) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(118, 112, 102), Enum.Material.Slate, Enum.PartType.Cylinder, 0)
	makeDecorPart(details, "TempleInnerGlyph", Vector3.new(0.24, 4.4, 4.4), CFrame.new(cx, topY + 0.12, cz) * CFrame.Angles(0, 0, math.rad(90)), crystalColor, Enum.Material.Neon, Enum.PartType.Cylinder, 0.35)
end

local function renderTerrainRamps(parent: Instance, ramps: {any})
	local rampFolder = Instance.new("Folder")
	rampFolder.Name = "TerrainRamps"
	rampFolder.Parent = parent

	local rampColor = Color3.fromRGB(154, 144, 128)
	local curbColor = Color3.fromRGB(96, 88, 76)
	local treadColor = Color3.fromRGB(124, 116, 102)

	for idx, ramp in ramps do
		local xMin = tonumber(ramp.XMin) or 0
		local xMax = tonumber(ramp.XMax) or 0
		local zMin = tonumber(ramp.ZMin) or 0
		local zMax = tonumber(ramp.ZMax) or 0
		local lowH = tonumber(ramp.LowHeight) or 0
		local highH = tonumber(ramp.HighHeight) or 8
		local h = math.max(0.5, highH - lowH)
		local axis = tostring(ramp.Axis or "Z")
		local highSide = tonumber(ramp.HighSide) or 1

		local cx = (xMin + xMax) * 0.5
		local cz = (zMin + zMax) * 0.5
		local spanX = math.max(2, xMax - xMin)
		local spanZ = math.max(2, zMax - zMin)

		local acrossWidth = if axis == "X" then spanZ else spanX
		local slopeLength = if axis == "X" then spanX else spanZ
		local highDir = if axis == "X"
			then Vector3.new(highSide >= 0 and 1 or -1, 0, 0)
			else Vector3.new(0, 0, highSide >= 0 and 1 or -1)

		local center = Vector3.new(cx, lowH + h * 0.5, cz)
		local wedgeCf = CFrame.lookAt(center, center - highDir)

		local wedge = Instance.new("WedgePart")
		wedge.Name = tostring(ramp.Name or ("Ramp_" .. tostring(idx)))
		wedge.Size = Vector3.new(acrossWidth, h, slopeLength)
		wedge.CFrame = wedgeCf
		wedge.Color = rampColor
		wedge.Material = Enum.Material.Concrete
		wedge.Anchored = true
		wedge.CanCollide = true
		wedge.TopSurface = Enum.SurfaceType.Smooth
		wedge.BottomSurface = Enum.SurfaceType.Smooth
		wedge.Parent = rampFolder

		-- Sloped visual edge trim curbs & subtle stone tread bars so choke points read cleanly
		local hypLen = math.sqrt(slopeLength * slopeLength + h * h)
		local slopeAngle = math.atan2(h, slopeLength)
		local slopedBaseCf = wedgeCf * CFrame.Angles(slopeAngle, 0, 0)
		local curbOffset = acrossWidth * 0.5 - 0.55
		makeDecorPart(rampFolder, "RampCurbL_" .. tostring(idx), Vector3.new(1.1, 0.55, hypLen + 0.4), slopedBaseCf * CFrame.new(-curbOffset, 0.25, 0), curbColor, Enum.Material.Basalt)
		makeDecorPart(rampFolder, "RampCurbR_" .. tostring(idx), Vector3.new(1.1, 0.55, hypLen + 0.4), slopedBaseCf * CFrame.new(curbOffset, 0.25, 0), curbColor, Enum.Material.Basalt)
		for stepIdx = -1, 1 do
			local stepZ = stepIdx * (hypLen * 0.28)
			makeDecorPart(rampFolder, "RampTread_" .. tostring(idx) .. "_" .. tostring(stepIdx + 2), Vector3.new(acrossWidth - 2.6, 0.14, 0.9), slopedBaseCf * CFrame.new(0, 0.08, stepZ), treadColor, Enum.Material.Slate)
		end
	end
end

function MapRenderer.renderWorld(parent, mapModule)
	if typeof(parent) ~= "Instance" or typeof(mapModule) ~= "table" then
		error("MapRenderer requires a parent and validated map data")
	end

	applyTacticalLighting(mapModule.Terrain)

	local size = mapModule.MapSize
	local terrainType = tostring(mapModule.Terrain or "Plain")
	local isTemple = terrainType == "Temple"
	local groundColor = if isTemple
		then Color3.fromRGB(142, 122, 92)
		elseif terrainType == "Canyon" then Color3.fromRGB(58, 64, 62)
		elseif terrainType == "Plains" then Color3.fromRGB(48, 68, 60)
		else Color3.fromRGB(46, 64, 58)
	local groundMaterial = if isTemple
		then Enum.Material.Sand
		elseif terrainType == "Canyon" then Enum.Material.Slate
		else Enum.Material.Concrete

	makePart(parent, "Ground", Vector3.new(size.Width, 2, size.Length), Vector3.new(0, -1, 0), groundColor, groundMaterial, true)

	-- Tactical armored sector boundary rim (outside playable coordinates)
	local borderFolder = Instance.new("Folder")
	borderFolder.Name = "SectorBorder"
	borderFolder.Parent = parent
	local halfW = size.Width * 0.5
	local halfL = size.Length * 0.5
	local borderColor = if isTemple then Color3.fromRGB(42, 38, 34) else Color3.fromRGB(24, 34, 48)
	makeDecorPart(borderFolder, "NorthRim", Vector3.new(size.Width + 12, 3, 6), CFrame.new(0, 0.2, -halfL - 3), borderColor, Enum.Material.Metal)
	makeDecorPart(borderFolder, "SouthRim", Vector3.new(size.Width + 12, 3, 6), CFrame.new(0, 0.2, halfL + 3), borderColor, Enum.Material.Metal)
	makeDecorPart(borderFolder, "WestRim", Vector3.new(6, 3, size.Length), CFrame.new(-halfW - 3, 0.2, 0), borderColor, Enum.Material.Metal)
	makeDecorPart(borderFolder, "EastRim", Vector3.new(6, 3, size.Length), CFrame.new(halfW + 3, 0.2, 0), borderColor, Enum.Material.Metal)

	-- High-ground plateaus (Main Bases, Central Temple, Corner Islands)
	if typeof(mapModule.HighGroundAreas) == "table" and #mapModule.HighGroundAreas > 0 then
		local plateausFolder = Instance.new("Folder")
		plateausFolder.Name = "HighGroundPlateaus"
		plateausFolder.Parent = parent
		for idx, area in mapModule.HighGroundAreas do
			local xMin = tonumber(area.XMin) or 0
			local xMax = tonumber(area.XMax) or 0
			local zMin = tonumber(area.ZMin) or 0
			local zMax = tonumber(area.ZMax) or 0
			local w = math.max(2, xMax - xMin)
			local l = math.max(2, zMax - zMin)
			local h = math.max(2, tonumber(area.Height) or 8)
			local cx = (xMin + xMax) * 0.5
			local cz = (zMin + zMax) * 0.5
			local topColor = if area.Kind == "CentralTemple"
				then Color3.fromRGB(144, 136, 122)
				elseif area.Kind == "Island" then Color3.fromRGB(128, 122, 108)
				else Color3.fromRGB(134, 124, 108)

			local baseH = math.max(1, h - 0.8)
			local cliffBase = makePart(
				plateausFolder,
				tostring(area.Name or ("HighGround_" .. tostring(idx))),
				Vector3.new(w, baseH, l),
				Vector3.new(cx, baseH * 0.5, cz),
				Color3.fromRGB(86, 78, 68),
				Enum.Material.Basalt,
				true
			)
			-- Stepped temple stone deck finishing cleanly at Y = h
			makePart(
				plateausFolder,
				tostring(area.Name or ("HighGround_" .. tostring(idx))) .. "_Deck",
				Vector3.new(math.max(2, w - 1.2), 0.8, math.max(2, l - 1.2)),
				Vector3.new(cx, h - 0.4, cz),
				topColor,
				Enum.Material.Slate,
				true
			)
			-- Crisp stepped cliff mid-ledge trim
			makeDecorPart(
				cliffBase,
				"CliffStep",
				Vector3.new(w + 1.2, 0.7, l + 1.2),
				CFrame.new(cx, h * 0.45, cz),
				Color3.fromRGB(70, 64, 56),
				Enum.Material.Basalt
			)
			if area.Kind == "CentralTemple" then
				renderCentralTempleDetails(plateausFolder, cx, cz, h)
			end
		end
	end

	-- Sloped stone ramps connecting low ground and high ground
	if typeof(mapModule.Ramps) == "table" and #mapModule.Ramps > 0 then
		renderTerrainRamps(parent, mapModule.Ramps)
	end

	-- Elevated impassable plateaus OR sunken abyssal chasms (air-only island dividers)
	if typeof(mapModule.ImpassableAreas) == "table" then
		for idx, area in mapModule.ImpassableAreas do
			local w = math.max(2, (tonumber(area.XMax) or 0) - (tonumber(area.XMin) or 0))
			local l = math.max(2, (tonumber(area.ZMax) or 0) - (tonumber(area.ZMin) or 0))
			local cx = ((tonumber(area.XMin) or 0) + (tonumber(area.XMax) or 0)) * 0.5
			local cz = ((tonumber(area.ZMin) or 0) + (tonumber(area.ZMax) or 0)) * 0.5
			if area.Kind == "Chasm" then
				local chasm = makePart(
					parent,
					tostring(area.Name or ("AbyssalChasm_" .. tostring(idx))),
					Vector3.new(w, 1.2, l),
					Vector3.new(cx, -0.45, cz),
					Color3.fromRGB(10, 28, 54),
					Enum.Material.Slate,
					true
				)
				makeDecorPart(
					chasm,
					"AbyssalWater",
					Vector3.new(w, 0.25, l),
					CFrame.new(cx, 0.08, cz),
					Color3.fromRGB(16, 56, 98),
					Enum.Material.Glass,
					Enum.PartType.Block,
					0.28
				)
				makeDecorPart(
					chasm,
					"ChasmRim",
					Vector3.new(w + 0.8, 0.4, l + 0.8),
					CFrame.new(cx, -0.08, cz),
					Color3.fromRGB(48, 44, 40),
					Enum.Material.Basalt
				)
			else
				local h = math.max(4, tonumber(area.Height) or 6)
				local rock = makePart(parent, "ImpassablePlateau_" .. tostring(idx), Vector3.new(w, h, l), Vector3.new(cx, h * 0.5, cz), Color3.fromRGB(64, 68, 74), Enum.Material.Basalt, true)
				makeDecorPart(rock, "PlateauCap", Vector3.new(math.max(1, w - 2), 0.7, math.max(1, l - 2)), CFrame.new(cx, h + 0.35, cz), Color3.fromRGB(92, 100, 110), Enum.Material.Slate)
			end
		end
	end

	-- High-contrast ridges & cliff obstacles with beveled plateau caps
	local obstacleColor = if isTemple then Color3.fromRGB(82, 74, 64) else Color3.fromRGB(78, 82, 86)
	local obstacleCapColor = if isTemple then Color3.fromRGB(126, 118, 104) else Color3.fromRGB(108, 114, 122)
	local obstacleTrimColor = if isTemple then Color3.fromRGB(62, 56, 48) else Color3.fromRGB(42, 52, 64)
	for _, obstacle in mapModule.Obstacles do
		local position = obstacle.Position
		local dimensions = obstacle.Size
		local ridge = makePart(
			parent,
			obstacle.Name or "Obstacle",
			Vector3.new(dimensions.X, dimensions.Y, dimensions.Z),
			Vector3.new(position.X, position.Y, position.Z),
			obstacleColor,
			Enum.Material.Basalt,
			true
		)
		local topY = position.Y + dimensions.Y * 0.5
		makeDecorPart(
			ridge,
			"RidgeCap",
			Vector3.new(math.max(2, dimensions.X - 2.4), 0.8, math.max(2, dimensions.Z - 2.4)),
			CFrame.new(position.X, topY + 0.35, position.Z),
			obstacleCapColor,
			Enum.Material.Slate
		)
		makeDecorPart(
			ridge,
			"RidgeTrim",
			Vector3.new(dimensions.X + 0.6, 0.35, dimensions.Z + 0.6),
			CFrame.new(position.X, position.Y - dimensions.Y * 0.5 + 0.4, position.Z),
			obstacleTrimColor,
			if isTemple then Enum.Material.Basalt else Enum.Material.Metal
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
		local neutralColor = if isTemple then Color3.fromRGB(122, 114, 100) else Color3.fromRGB(64, 78, 72)
		local neutral = makePart(
			parent,
			area.Name or "NeutralArea",
			Vector3.new(area.Width, 0.25, area.Length),
			Vector3.new(area.Position.X, (area.Position.Y or 0) + 0.04, area.Position.Z),
			neutralColor,
			if isTemple then Enum.Material.Slate else Enum.Material.Concrete,
			false
		)
		neutral.CanQuery = false
		if not isTemple then
			makeDecorPart(
				neutral,
				"SectorRing",
				Vector3.new(area.Width * 0.85, 0.12, area.Length * 0.85),
				CFrame.new(area.Position.X, (area.Position.Y or 0) + 0.34, area.Position.Z),
				Color3.fromRGB(48, 66, 84),
				Enum.Material.Metal
			)
		end
	end

	-- Subtle metallic deployment pads under StartLocations (elevation-aware)
	if typeof(mapModule.StartLocations) == "table" then
		local padsFolder = Instance.new("Folder")
		padsFolder.Name = "DeploymentPads"
		padsFolder.Parent = parent
		for index, spawn in mapModule.StartLocations do
			if typeof(spawn) == "table" and typeof(spawn.Position) == "table" then
				local p = spawn.Position
				local padY = sampleMapElevation(mapModule, tonumber(p.X) or 0, tonumber(p.Z) or 0)
				local teamColor = if spawn.Team == 1 then Color3.fromRGB(56, 189, 248) else Color3.fromRGB(249, 115, 22)
				makeDecorPart(padsFolder, "Pad_" .. tostring(index), Vector3.new(20, 0.25, 20), CFrame.new(p.X + 4, padY + 0.14, p.Z), Color3.fromRGB(34, 44, 58), Enum.Material.DiamondPlate)
				makeDecorPart(padsFolder, "PadGlow_" .. tostring(index), Vector3.new(20.4, 0.16, 0.5), CFrame.new(p.X + 4, padY + 0.22, p.Z - 10), teamColor, Enum.Material.Neon)
				makeDecorPart(padsFolder, "PadGlowB_" .. tostring(index), Vector3.new(20.4, 0.16, 0.5), CFrame.new(p.X + 4, padY + 0.22, p.Z + 10), teamColor, Enum.Material.Neon)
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
		HighGroundAreas = table.clone(mapModule.HighGroundAreas or {}),
		Ramps = table.clone(mapModule.Ramps or {}),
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
