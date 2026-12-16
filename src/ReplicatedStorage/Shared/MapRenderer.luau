local Lighting = game:GetService("Lighting")

local MapRenderer = {}

local function makePart(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material?, canCollide: boolean?, transparency: number?)
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material or Enum.Material.Slate
	part.Transparency = transparency or 0
	part.Anchored = true
	part.CanCollide = if canCollide == nil then true else canCollide
	part.CastShadow = (transparency or 0) < 0.9
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function makeDecorPart(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?, shape: Enum.PartType?, transparency: number?, castShadow: boolean?)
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
	part.CastShadow = castShadow == true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function makeDecorWedge(parent: Instance, name: string, size: Vector3, cframe: CFrame, color: Color3, material: Enum.Material?, transparency: number?, castShadow: boolean?)
	local wedge = Instance.new("WedgePart")
	wedge.Name = name
	wedge.Size = size
	wedge.CFrame = cframe
	wedge.Color = color
	wedge.Material = material or Enum.Material.Neon
	wedge.Transparency = transparency or 0
	wedge.Anchored = true
	wedge.CanCollide = false
	wedge.CanQuery = false
	wedge.CanTouch = false
	wedge.CastShadow = castShadow == true
	wedge.TopSurface = Enum.SurfaceType.Smooth
	wedge.BottomSurface = Enum.SurfaceType.Smooth
	wedge.Parent = parent
	return wedge
end

local function getWorkspaceTerrain(): Terrain?
	local ok, terrain = pcall(function()
		return workspace.Terrain
	end)
	if ok and terrain and typeof(terrain) == "Instance" and terrain:IsA("Terrain") then
		return terrain
	end
	return nil
end

local function isNearAnyRamp(ramps: {any}?, x: number, z: number, margin: number): boolean
	if typeof(ramps) ~= "table" then
		return false
	end
	for _, ramp in ramps do
		local xMin = (tonumber(ramp.XMin) or 0) - margin
		local xMax = (tonumber(ramp.XMax) or 0) + margin
		local zMin = (tonumber(ramp.ZMin) or 0) - margin
		local zMax = (tonumber(ramp.ZMax) or 0) + margin
		if x >= xMin and x <= xMax and z >= zMin and z <= zMax then
			return true
		end
	end
	return false
end

local function isNearAnyImportantPoint(mapModule: any, x: number, z: number): boolean
	if isNearAnyRamp(mapModule.Ramps, x, z, 7) then
		return true
	end
	if typeof(mapModule.StartLocations) == "table" then
		for _, spawn in mapModule.StartLocations do
			local p = typeof(spawn) == "table" and spawn.Position or nil
			if typeof(p) == "table" then
				local dx = x - (tonumber(p.X) or 0)
				local dz = z - (tonumber(p.Z) or 0)
				if dx * dx + dz * dz < 22 * 22 then
					return true
				end
			end
		end
	end
	for _, field in {"MineralNodes", "GasNodes"} do
		if typeof(mapModule[field]) == "table" then
			for _, node in mapModule[field] do
				local p = typeof(node) == "table" and node.Position or nil
				if typeof(p) == "table" then
					local dx = x - (tonumber(p.X) or 0)
					local dz = z - (tonumber(p.Z) or 0)
					if dx * dx + dz * dz < 11 * 11 then
						return true
					end
				end
			end
		end
	end
	return false
end

local function computeRampGeometry(ramp: any)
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
	return {
		cx = cx,
		cz = cz,
		lowH = lowH,
		highH = highH,
		h = h,
		acrossWidth = acrossWidth,
		slopeLength = slopeLength,
		highDir = highDir,
		center = center,
		wedgeCf = wedgeCf,
	}
end

local function applyTacticalLighting(terrainType: string?)
	pcall(function()
		Lighting.GlobalShadows = true
		Lighting.GeographicLatitude = 32
		Lighting.ShadowSoftness = 0.22

		local isTemple = terrainType == "Temple"
		if isTemple then
			-- Warm classic desert-temple golden-hour sun with cool shadow contrast
			Lighting.ClockTime = 15.2
			Lighting.Brightness = 2.4
			Lighting.ColorShift_Top = Color3.fromRGB(255, 238, 212)
			Lighting.Ambient = Color3.fromRGB(74, 68, 62)
			Lighting.OutdoorAmbient = Color3.fromRGB(95, 108, 128)
		elseif terrainType == "Canyon" then
			Lighting.ClockTime = 15.5
			Lighting.Brightness = 2.3
			Lighting.ColorShift_Top = Color3.fromRGB(244, 224, 200)
			Lighting.Ambient = Color3.fromRGB(50, 56, 68)
			Lighting.OutdoorAmbient = Color3.fromRGB(84, 96, 116)
		else
			Lighting.ClockTime = 14.6
			Lighting.Brightness = 2.35
			Lighting.ColorShift_Top = Color3.fromRGB(246, 248, 240)
			Lighting.Ambient = Color3.fromRGB(48, 58, 66)
			Lighting.OutdoorAmbient = Color3.fromRGB(82, 102, 118)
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
		atmo.Offset = if isTemple then 0.18 else 0.15
		atmo.Color = if isTemple then Color3.fromRGB(234, 208, 174) else Color3.fromRGB(168, 194, 218)
		atmo.Decay = if isTemple then Color3.fromRGB(122, 96, 70) else Color3.fromRGB(54, 72, 96)
		atmo.Glare = if isTemple then 0.18 else 0.14
		atmo.Haze = if isTemple then 0.92 else 0.8

		local bloomInst = Lighting:FindFirstChild("StarfallBloom")
		local bloom: BloomEffect
		if bloomInst and bloomInst:IsA("BloomEffect") then
			bloom = bloomInst
		else
			bloom = Instance.new("BloomEffect")
			bloom.Name = "StarfallBloom"
			bloom.Parent = Lighting
		end
		bloom.Intensity = 0.35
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
		cc.Saturation = if isTemple then 0.08 else 0.06
		cc.TintColor = if isTemple then Color3.fromRGB(255, 246, 232) else Color3.fromRGB(246, 250, 255)
	end)
end

local function configureTerrainPalette(terrain: Terrain, terrainType: string)
	pcall(function()
		terrain.WaterColor = Color3.fromRGB(16, 48, 68)
		terrain.WaterTransparency = 0.35
		terrain.WaterWaveSize = 0.14
		terrain.WaterWaveSpeed = 8
		terrain.WaterReflectance = 0.45

		if terrainType == "Temple" then
			terrain:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(194, 166, 122))
			terrain:SetMaterialColor(Enum.Material.Sandstone, Color3.fromRGB(168, 134, 94))
			terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(130, 108, 80))
			terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(108, 92, 74))
			terrain:SetMaterialColor(Enum.Material.Basalt, Color3.fromRGB(62, 56, 52))
			terrain:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(136, 128, 114))
			terrain:SetMaterialColor(Enum.Material.Concrete, Color3.fromRGB(160, 148, 130))
		elseif terrainType == "Canyon" then
			terrain:SetMaterialColor(Enum.Material.Sand, Color3.fromRGB(146, 120, 96))
			terrain:SetMaterialColor(Enum.Material.Sandstone, Color3.fromRGB(124, 94, 76))
			terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(92, 82, 74))
			terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(86, 76, 72))
			terrain:SetMaterialColor(Enum.Material.Basalt, Color3.fromRGB(54, 52, 58))
			terrain:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(106, 108, 112))
		else
			terrain:SetMaterialColor(Enum.Material.Grass, Color3.fromRGB(96, 116, 82))
			terrain:SetMaterialColor(Enum.Material.Ground, Color3.fromRGB(108, 100, 82))
			terrain:SetMaterialColor(Enum.Material.Sandstone, Color3.fromRGB(138, 126, 102))
			terrain:SetMaterialColor(Enum.Material.Rock, Color3.fromRGB(96, 98, 102))
			terrain:SetMaterialColor(Enum.Material.Basalt, Color3.fromRGB(62, 66, 72))
			terrain:SetMaterialColor(Enum.Material.Slate, Color3.fromRGB(110, 116, 120))
		end
	end)
end

local function sculptDesertFloorPatches(terrain: Terrain, mapModule: any, terrainType: string)
	local size = mapModule.MapSize
	local halfW = size.Width * 0.5
	local halfL = size.Length * 0.5

	if terrainType == "Temple" then
		-- Packed badlands earth crossroads connecting the 4 main ramps & flanking ring around Central Temple
		terrain:FillBlock(CFrame.new(0, -2, 0), Vector3.new(20, 4, size.Length * 0.62), Enum.Material.Ground)
		terrain:FillBlock(CFrame.new(0, -2, 0), Vector3.new(size.Width * 0.62, 4, 20), Enum.Material.Ground)

		local ringPatches = {
			{54, 0, 26, 46, 0, Enum.Material.Ground},
			{-54, 0, 26, 46, 0, Enum.Material.Ground},
			{0, 54, 46, 26, 0, Enum.Material.Ground},
			{0, -54, 46, 26, 0, Enum.Material.Ground},
			{46, -46, 30, 18, 45, Enum.Material.Sandstone},
			{46, 46, 30, 18, -45, Enum.Material.Sandstone},
			{-46, 46, 30, 18, 45, Enum.Material.Sandstone},
			{-46, -46, 30, 18, -45, Enum.Material.Sandstone},
			-- Natural expansion desert sandstone bedrock shelves
			{42, -62, 34, 28, 18, Enum.Material.Sandstone},
			{62, 42, 28, 34, -18, Enum.Material.Sandstone},
			{-42, 62, 34, 28, 18, Enum.Material.Sandstone},
			{-62, -42, 28, 34, -18, Enum.Material.Sandstone},
			-- Subtle outer badlands dust pockets near flanking lanes
			{-44, -68, 22, 18, -28, Enum.Material.Ground},
			{68, -44, 18, 22, 28, Enum.Material.Ground},
			{44, 68, 22, 18, -28, Enum.Material.Ground},
			{-68, 44, 18, 22, 28, Enum.Material.Ground},
		}
		for _, patch in ringPatches do
			local cf = CFrame.new(patch[1], -2, patch[2]) * CFrame.Angles(0, math.rad(patch[5]), 0)
			terrain:FillBlock(cf, Vector3.new(patch[3], 4, patch[4]), patch[6])
		end
	else
		-- Varied biome floor patches for Canyon / Plains / FastInfinite (exact top at Y = 0)
		local patchMatA = if terrainType == "Canyon" then Enum.Material.Sandstone else Enum.Material.Ground
		local patchMatB = if terrainType == "Canyon" then Enum.Material.Ground else Enum.Material.Sandstone
		local genericPatches = {
			{0, 0, math.min(54, halfW * 0.45), math.min(54, halfL * 0.45), 45, patchMatA},
			{-halfW * 0.45, -halfL * 0.45, 42, 30, 22, patchMatB},
			{halfW * 0.45, halfL * 0.45, 42, 30, 22, patchMatB},
			{halfW * 0.42, -halfL * 0.42, 32, 26, -30, patchMatA},
			{-halfW * 0.42, halfL * 0.42, 32, 26, -30, patchMatA},
		}
		for _, patch in genericPatches do
			local cf = CFrame.new(patch[1], -2, patch[2]) * CFrame.Angles(0, math.rad(patch[5]), 0)
			terrain:FillBlock(cf, Vector3.new(patch[3], 4, patch[4]), patch[6])
		end
	end
end

local function sculptPerimeterCanyonWalls(terrain: Terrain, mapModule: any, terrainType: string)
	local size = mapModule.MapSize
	local halfW = size.Width * 0.5
	local halfL = size.Length * 0.5
	local wallMat = Enum.Material.Rock
	local capMat = if terrainType == "Temple" then Enum.Material.Sandstone else Enum.Material.Slate

	-- Raised natural canyon rim surrounding the playable battlefield so it feels like a real alien canyon
	local borderThick = 22
	local borderCenterOff = 13
	local rims = {
		{CFrame.new(0, 5, -halfL - borderCenterOff), Vector3.new(size.Width + borderThick * 2, 18, borderThick)},
		{CFrame.new(0, 5, halfL + borderCenterOff), Vector3.new(size.Width + borderThick * 2, 18, borderThick)},
		{CFrame.new(-halfW - borderCenterOff, 5, 0), Vector3.new(borderThick, 18, size.Length + 8)},
		{CFrame.new(halfW + borderCenterOff, 5, 0), Vector3.new(borderThick, 18, size.Length + 8)},
	}
	for _, rim in rims do
		terrain:FillBlock(rim[1], rim[2], wallMat)
		local capCf = rim[1] * CFrame.new(0, 8, 0)
		local capSz = Vector3.new(rim[2].X, 4, rim[2].Z)
		terrain:FillBlock(capCf, capSz, capMat)
	end

	-- Organic rocky canyon rim outcrops along outer edges
	local step = 34
	for offset = -halfW + 18, halfW - 18, step do
		local r1 = 5.5 + (math.abs(offset) % 3)
		terrain:FillBall(Vector3.new(offset, 6, -halfL - 6), r1, wallMat)
		terrain:FillBall(Vector3.new(offset, 6, halfL + 6), r1, wallMat)
		terrain:FillBall(Vector3.new(-halfW - 6, 6, offset), r1, wallMat)
		terrain:FillBall(Vector3.new(halfW + 6, 6, offset), r1, wallMat)
	end
end

local function sculptAbyssalChasms(terrain: Terrain, mapModule: any)
	if typeof(mapModule.ImpassableAreas) ~= "table" then
		return
	end
	local size = mapModule.MapSize
	local halfW = size.Width * 0.5
	local halfL = size.Length * 0.5

	for _, area in mapModule.ImpassableAreas do
		local xMin = tonumber(area.XMin) or 0
		local xMax = tonumber(area.XMax) or 0
		local zMin = tonumber(area.ZMin) or 0
		local zMax = tonumber(area.ZMax) or 0
		if area.Kind == "Chasm" then
			-- Extend chasm slightly where it touches the outer map boundary so canyon water drains cleanly
			local carveXMin = if xMin <= -halfW + 2 then xMin - 24 else xMin
			local carveXMax = if xMax >= halfW - 2 then xMax + 24 else xMax
			local carveZMin = if zMin <= -halfL + 2 then zMin - 24 else zMin
			local carveZMax = if zMax >= halfL - 2 then zMax + 24 else zMax

			local cw = math.max(4, carveXMax - carveXMin)
			local cl = math.max(4, carveZMax - carveZMin)
			local cx = (carveXMin + carveXMax) * 0.5
			local cz = (carveZMin + carveZMax) * 0.5

			-- Carve deep canyon chasm down to Y = -14
			terrain:FillBlock(CFrame.new(cx, 2, cz), Vector3.new(cw, 32, cl), Enum.Material.Air)
			-- Dark basalt abyssal canyon floor at Y = -18..-13
			terrain:FillBlock(CFrame.new(cx, -15.5, cz), Vector3.new(cw + 8, 5, cl + 8), Enum.Material.Basalt)
			-- Deep glowing alien teal canyon water filled up to exact Y = -5
			terrain:FillBlock(CFrame.new(cx, -9, cz), Vector3.new(cw, 8, cl), Enum.Material.Water)
		else
			local w = math.max(4, xMax - xMin)
			local l = math.max(4, zMax - zMin)
			local h = math.max(4, tonumber(area.Height) or 6)
			local cx = (xMin + xMax) * 0.5
			local cz = (zMin + zMax) * 0.5
			terrain:FillBlock(CFrame.new(cx, h * 0.5 - 1, cz), Vector3.new(w + 1, h + 2, l + 1), Enum.Material.Basalt)
			terrain:FillBlock(CFrame.new(cx, h - 1, cz), Vector3.new(math.max(2, w - 2), 2, math.max(2, l - 2)), Enum.Material.Rock)
			terrain:FillBall(Vector3.new(xMin, h * 0.45, zMin), 3.6, Enum.Material.Rock)
			terrain:FillBall(Vector3.new(xMax, h * 0.45, zMin), 3.6, Enum.Material.Rock)
			terrain:FillBall(Vector3.new(xMax, h * 0.45, zMax), 3.6, Enum.Material.Rock)
			terrain:FillBall(Vector3.new(xMin, h * 0.45, zMax), 3.6, Enum.Material.Rock)
		end
	end
end

local function sculptHighGroundPlateaus(terrain: Terrain, mapModule: any)
	if typeof(mapModule.HighGroundAreas) ~= "table" then
		return
	end
	local ramps = mapModule.Ramps

	for _, area in mapModule.HighGroundAreas do
		local xMin = tonumber(area.XMin) or 0
		local xMax = tonumber(area.XMax) or 0
		local zMin = tonumber(area.ZMin) or 0
		local zMax = tonumber(area.ZMax) or 0
		local w = math.max(4, xMax - xMin)
		local l = math.max(4, zMax - zMin)
		local h = math.max(4, tonumber(area.Height) or 8)
		local cx = (xMin + xMax) * 0.5
		local cz = (zMin + zMax) * 0.5
		local isIsland = area.Kind == "Island"
		local isCentral = area.Kind == "CentralTemple"

		-- Lower rugged rock/basalt cliff skirt
		if isIsland then
			-- Steep basalt island cliff walls rising straight out of Y = -14 canyon water!
			terrain:FillBlock(CFrame.new(cx, -4, cz), Vector3.new(w + 2, 20, l + 2), Enum.Material.Basalt)
			terrain:FillBlock(CFrame.new(cx, h * 0.4, cz), Vector3.new(w + 1.5, h * 0.8, l + 1.5), Enum.Material.Rock)
		else
			terrain:FillBlock(CFrame.new(cx, (h - 2) * 0.5 - 1, cz), Vector3.new(w + 1.5, h, l + 1.5), Enum.Material.Rock)
		end

		-- Walkable plateau top finishing cleanly at exact Y = h (Y = 8)
		local topMat = if isCentral then Enum.Material.Slate else Enum.Material.Sandstone
		terrain:FillBlock(CFrame.new(cx, h - 2, cz), Vector3.new(w, 4, l), topMat)

		-- Subtle organic surface variation flush at exact Y = h
		if isCentral then
			terrain:FillBlock(CFrame.new(cx, h - 2, cz) * CFrame.Angles(0, math.rad(45), 0), Vector3.new(w * 0.52, 4, l * 0.52), Enum.Material.Sandstone)
		else
			terrain:FillBlock(CFrame.new(cx, h - 2, cz) * CFrame.Angles(0, math.rad(22), 0), Vector3.new(w * 0.42, 4, l * 0.42), Enum.Material.Sand)
		end

		-- Angled rocky cliff outcrops along outer cliff perimeter (strictly outside ramps & below top Y = h)
		local outcropMat = if isIsland then Enum.Material.Basalt else Enum.Material.Rock
		local outcropY = if isIsland then 0.5 else 2.2
		local perimeterPts = {
			{xMin - 1, zMin - 1, 4.4},
			{xMax + 1, zMin - 1, 4.4},
			{xMax + 1, zMax + 1, 4.4},
			{xMin - 1, zMax + 1, 4.4},
			{cx, zMin - 1.5, 4.2},
			{cx, zMax + 1.5, 4.2},
			{xMin - 1.5, cz, 4.2},
			{xMax + 1.5, cz, 4.2},
		}
		for _, pt in perimeterPts do
			if not isNearAnyRamp(ramps, pt[1], pt[2], 7) then
				terrain:FillBall(Vector3.new(pt[1], outcropY, pt[2]), pt[3], outcropMat)
				if isIsland then
					terrain:FillBall(Vector3.new(pt[1], -5.5, pt[2]), pt[3] + 1.0, Enum.Material.Basalt)
				end
			end
		end
	end
end

local function sculptObstacleCliffs(terrain: Terrain, mapModule: any, terrainType: string)
	if typeof(mapModule.Obstacles) ~= "table" then
		return
	end
	local ramps = mapModule.Ramps
	local bodyMat = Enum.Material.Rock
	local baseMat = Enum.Material.Basalt
	local crestMat = if terrainType == "Temple" then Enum.Material.Sandstone else Enum.Material.Slate

	for _, obstacle in mapModule.Obstacles do
		local pos = obstacle.Position
		local dim = obstacle.Size
		local px = tonumber(pos.X) or 0
		local py = tonumber(pos.Y) or 4
		local pz = tonumber(pos.Z) or 0
		local sx = math.max(4, tonumber(dim.X) or 6)
		local sy = math.max(4, tonumber(dim.Y) or 8)
		local sz = math.max(4, tonumber(dim.Z) or 6)

		-- Sculpt rocky cliff ridge with basalt skirt and sandstone cap
		terrain:FillBlock(CFrame.new(px, py - sy * 0.15, pz), Vector3.new(sx, sy * 0.7, sz), baseMat)
		terrain:FillBlock(CFrame.new(px, py + sy * 0.15, pz), Vector3.new(math.max(3, sx - 0.8), sy * 0.7, math.max(3, sz - 0.8)), bodyMat)
		terrain:FillBlock(CFrame.new(px, py + sy * 0.5 - 1.0, pz), Vector3.new(math.max(2, sx - 1.4), 2.0, math.max(2, sz - 1.4)), crestMat)

		-- Natural rocky buttresses along the longer axis (strictly clear of ramps)
		local longX = sx >= sz
		local halfSpan = (if longX then sx else sz) * 0.5 - 3
		if halfSpan > 2 then
			for stepOff = -halfSpan, halfSpan, 11 do
				local bx = if longX then px + stepOff else px
				local bz = if longX then pz else pz + stepOff
				if not isNearAnyRamp(ramps, bx, bz, 6) then
					terrain:FillBall(Vector3.new(bx, py - 0.8, bz), 3.6, bodyMat)
				end
			end
		end
	end
end

local function sculptTerrainRamps(terrain: Terrain, mapModule: any)
	if typeof(mapModule.Ramps) ~= "table" then
		return
	end
	for _, ramp in mapModule.Ramps do
		local g = computeRampGeometry(ramp)
		local slopeAngle = math.atan2(g.h, g.slopeLength)
		local hypLen = math.sqrt(g.slopeLength * g.slopeLength + g.h * g.h)
		local slopedBaseCf = g.wedgeCf * CFrame.Angles(-slopeAngle, 0, 0)

		-- Carve clean open air corridor directly above the ramp slope so cliff outcrops never overhang the choke
		local clearCf = slopedBaseCf * CFrame.new(0, 5.5, 0)
		terrain:FillBlock(clearCf, Vector3.new(g.acrossWidth - 0.5, 10, hypLen + 2), Enum.Material.Air)

		-- Smooth walkable PBR terrain wedge connecting Y = 0 to Y = 8
		local rampMat = if string.find(tostring(ramp.Name or ""), "Temple") then Enum.Material.Concrete else Enum.Material.Sandstone
		terrain:FillWedge(g.wedgeCf, Vector3.new(g.acrossWidth + 0.8, g.h, g.slopeLength), rampMat)
	end
end

local function sculptRobloxTerrain(mapModule: any)
	local terrain = getWorkspaceTerrain()
	if not terrain then
		return
	end
	pcall(function()
		local terrainType = tostring(mapModule.Terrain or "Plain")
		local size = mapModule.MapSize
		local baseGroundMat = if terrainType == "Temple"
			then Enum.Material.Sand
			elseif terrainType == "Canyon" then Enum.Material.Sandstone
			else Enum.Material.Grass

		terrain:Clear()
		configureTerrainPalette(terrain, terrainType)

		-- 1. Low-ground battlefield floor slab finishing cleanly at Y = 0
		terrain:FillBlock(CFrame.new(0, -3, 0), Vector3.new(size.Width + 56, 6, size.Length + 56), baseGroundMat)

		-- 2. Organic desert/biome surface texture patches (flush at Y = 0)
		sculptDesertFloorPatches(terrain, mapModule, terrainType)

		-- 3. Outer canyon perimeter cliffs outside playable bounds
		sculptPerimeterCanyonWalls(terrain, mapModule, terrainType)

		-- 4. Carve abyssal canyon water chasms down to Y = -14 & fill Water at Y = -5
		sculptAbyssalChasms(terrain, mapModule)

		-- 5. Sculpt high-ground plateaus & island cliff walls (flat top at Y = 8)
		sculptHighGroundPlateaus(terrain, mapModule)

		-- 6. Sculpt rocky obstacle cliff bastions
		sculptObstacleCliffs(terrain, mapModule, terrainType)

		-- 7. Sculpt smooth walkable sloped ramps (0 -> 8)
		sculptTerrainRamps(terrain, mapModule)
	end)
end

local function decorateMineralPatch(mineral: Part)
	mineral.Size = Vector3.new(7.4, 2.0, 5.4)
	mineral.Material = Enum.Material.Basalt
	mineral.Color = Color3.fromRGB(36, 42, 50)

	local crystals = Instance.new("Folder")
	crystals.Name = "CrystalCluster"
	crystals.Parent = mineral

	-- 4 angled, multi-height faceted StarCraft-style cyan/ice-blue crystal shards
	local shards = {
		{pos = Vector3.new(-1.85, 1.8, -0.55), size = Vector3.new(1.35, 3.4, 1.35), rot = Vector3.new(14, 18, -22), col = Color3.fromRGB(34, 211, 238), mat = Enum.Material.Neon, trans = 0.12},
		{pos = Vector3.new(-0.15, 2.4, 0.35), size = Vector3.new(1.55, 4.45, 1.55), rot = Vector3.new(-8, 34, -9), col = Color3.fromRGB(125, 240, 255), mat = Enum.Material.Neon, trans = 0.08},
		{pos = Vector3.new(1.55, 2.05, -0.45), size = Vector3.new(1.4, 3.75, 1.4), rot = Vector3.new(12, -26, 18), col = Color3.fromRGB(14, 165, 233), mat = Enum.Material.Neon, trans = 0.14},
		{pos = Vector3.new(0.45, 1.4, 1.35), size = Vector3.new(1.15, 2.55, 1.15), rot = Vector3.new(-22, 12, 14), col = Color3.fromRGB(165, 243, 252), mat = Enum.Material.Glass, trans = 0.16},
	}
	for i, s in shards do
		local cf = CFrame.new(mineral.Position + s.pos)
			* CFrame.Angles(math.rad(s.rot.X), math.rad(s.rot.Y), math.rad(s.rot.Z))
		makeDecorWedge(crystals, "Shard" .. tostring(i), s.size, cf, s.col, s.mat, s.trans, false)
	end
end

local function decorateGasVent(gas: Part)
	gas.Size = Vector3.new(6.4, 3.0, 6.4)
	gas.Material = Enum.Material.Basalt
	gas.Color = Color3.fromRGB(36, 40, 38)

	local ventFolder = Instance.new("Folder")
	ventFolder.Name = "GeyserDetails"
	ventFolder.Parent = gas

	-- Dark volcanic rock crater ring (4 angled basalt rim wedges framing the vent)
	local rimColor = Color3.fromRGB(52, 54, 50)
	local rimOffsets = {
		{0, -2.55, 0},
		{2.55, 0, 90},
		{0, 2.55, 180},
		{-2.55, 0, 270},
	}
	for i, r in rimOffsets do
		local cf = CFrame.new(gas.Position + Vector3.new(r[1], 1.25, r[2]))
			* CFrame.Angles(0, math.rad(r[3]), 0)
			* CFrame.Angles(math.rad(-14), 0, 0)
		makeDecorWedge(ventFolder, "CraterRim_" .. tostring(i), Vector3.new(3.9, 1.9, 1.95), cf, rimColor, Enum.Material.Basalt, 0, false)
	end

	-- Glowing emerald Vespene vent core + lightweight rising gas plume (Rate = 7/sec)
	local core = makeDecorPart(
		ventFolder,
		"GasCore",
		Vector3.new(1.0, 3.8, 3.8),
		CFrame.new(gas.Position + Vector3.new(0, 1.28, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(16, 215, 138),
		Enum.Material.Neon,
		Enum.PartType.Cylinder,
		0.08,
		false
	)

	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = "GasPlume"
	emitter.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(16, 215, 138)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(52, 232, 168)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(134, 248, 204)),
	})
	emitter.Lifetime = NumberRange.new(1.4, 2.3)
	emitter.Rate = 7
	emitter.Speed = NumberRange.new(2.6, 4.6)
	emitter.SpreadAngle = Vector2.new(16, 16)
	emitter.LightEmission = 0.6
	emitter.RotSpeed = NumberRange.new(-35, 35)
	emitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1.2),
		NumberSequenceKeypoint.new(0.5, 2.4),
		NumberSequenceKeypoint.new(1, 3.5),
	})
	emitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.65),
		NumberSequenceKeypoint.new(0.22, 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	emitter.Parent = core
end

local function sampleMapElevation(mapModule: any, x: number, z: number): number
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

	-- Stepped ancient temple stone plaza mosaic inlaid flush onto Y = 8 (CanCollide = false, cleanly ascending Y layers)
	makeDecorPart(details, "TemplePlazaOuter", Vector3.new(38, 0.10, 38), CFrame.new(cx, topY + 0.02, cz), Color3.fromRGB(116, 110, 98), Enum.Material.Slate, Enum.PartType.Block, 0, false)
	makeDecorPart(details, "TemplePlazaDiamond", Vector3.new(25, 0.10, 25), CFrame.new(cx, topY + 0.04, cz) * CFrame.Angles(0, math.rad(45), 0), Color3.fromRGB(152, 136, 110), Enum.Material.Sandstone, Enum.PartType.Block, 0, false)
	makeDecorPart(details, "TempleMosaicTrim", Vector3.new(18, 0.10, 18), CFrame.new(cx, topY + 0.055, cz), Color3.fromRGB(92, 86, 76), Enum.Material.Basalt, Enum.PartType.Block, 0, false)

	-- 4 carved ancient stone temple columns/obelisks at plaza corners with glowing crystal braziers
	local obeliskColor = Color3.fromRGB(110, 102, 88)
	local trimColor = Color3.fromRGB(148, 138, 118)
	local brazierColor = Color3.fromRGB(255, 196, 86)
	local sigilColor = Color3.fromRGB(56, 215, 248)
	local cornerOffsets = {
		{-20, -20},
		{20, -20},
		{20, 20},
		{-20, 20},
	}
	for idx, offset in cornerOffsets do
		local ox = cx + offset[1]
		local oz = cz + offset[2]
		makeDecorPart(details, "TemplePlinth_" .. tostring(idx), Vector3.new(4.6, 1.3, 4.6), CFrame.new(ox, topY + 0.65, oz), trimColor, Enum.Material.Slate, Enum.PartType.Block, 0, true)
		makeDecorPart(details, "TempleObelisk_" .. tostring(idx), Vector3.new(2.7, 9.0, 2.7), CFrame.new(ox, topY + 5.7, oz), obeliskColor, Enum.Material.Sandstone, Enum.PartType.Block, 0, true)
		local crystal = makeDecorPart(details, "TempleBrazier_" .. tostring(idx), Vector3.new(1.75, 2.4, 1.75), CFrame.new(ox, topY + 11.4, oz) * CFrame.Angles(math.rad(14), math.rad(45), 0), brazierColor, Enum.Material.Neon, Enum.PartType.Block, 0.08, false)
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 208, 128)
		light.Brightness = 1.35
		light.Range = 18
		light.Shadows = false
		light.Parent = crystal
	end

	-- Ornate concentric glowing cyan ancient sigil ring recessed cleanly flush above mosaic at Y = 8.07..8.09
	makeDecorPart(details, "TempleAltarRing", Vector3.new(0.10, 16.4, 16.4), CFrame.new(cx, topY + 0.07, cz) * CFrame.Angles(0, 0, math.rad(90)), sigilColor, Enum.Material.Neon, Enum.PartType.Cylinder, 0.34, false)
	makeDecorPart(details, "TempleAltarCore", Vector3.new(0.10, 13.0, 13.0), CFrame.new(cx, topY + 0.08, cz) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(118, 112, 102), Enum.Material.Slate, Enum.PartType.Cylinder, 0, false)
	makeDecorPart(details, "TempleInnerGlyph", Vector3.new(0.10, 5.2, 5.2), CFrame.new(cx, topY + 0.09, cz) * CFrame.Angles(0, 0, math.rad(90)), sigilColor, Enum.Material.Neon, Enum.PartType.Cylinder, 0.24, false)
end

local function renderTerrainRamps(parent: Instance, ramps: {any})
	local rampFolder = Instance.new("Folder")
	rampFolder.Name = "TerrainRamps"
	rampFolder.Parent = parent

	local wallColor = Color3.fromRGB(114, 104, 88)
	local pillarColor = Color3.fromRGB(142, 130, 110)
	local chevronColor = Color3.fromRGB(218, 178, 108)

	for idx, ramp in ramps do
		local g = computeRampGeometry(ramp)

		-- Precision invisible sloped WedgePart keeps RTS raycasts & elevation 100% exact over PBR Terrain wedge
		local wedge = Instance.new("WedgePart")
		wedge.Name = tostring(ramp.Name or ("Ramp_" .. tostring(idx)))
		wedge.Size = Vector3.new(g.acrossWidth, g.h, g.slopeLength)
		wedge.CFrame = g.wedgeCf
		wedge.Color = wallColor
		wedge.Material = Enum.Material.Sandstone
		wedge.Transparency = 1
		wedge.Anchored = true
		wedge.CanCollide = true
		wedge.CastShadow = false
		wedge.TopSurface = Enum.SurfaceType.Smooth
		wedge.BottomSurface = Enum.SurfaceType.Smooth
		wedge.Parent = rampFolder

		-- Weathered ancient stone ramp side-walls, entrance ruin pillars & subtle tactical chevron inlays
		local hypLen = math.sqrt(g.slopeLength * g.slopeLength + g.h * g.h)
		local slopeAngle = math.atan2(g.h, g.slopeLength)
		local slopedBaseCf = g.wedgeCf * CFrame.Angles(-slopeAngle, 0, 0)
		local curbOffset = g.acrossWidth * 0.5 - 0.55

		makeDecorPart(rampFolder, "RampWallL_" .. tostring(idx), Vector3.new(1.2, 1.35, hypLen + 0.6), slopedBaseCf * CFrame.new(-curbOffset, 0.55, 0), wallColor, Enum.Material.Basalt, Enum.PartType.Block, 0, true)
		makeDecorPart(rampFolder, "RampWallR_" .. tostring(idx), Vector3.new(1.2, 1.35, hypLen + 0.6), slopedBaseCf * CFrame.new(curbOffset, 0.55, 0), wallColor, Enum.Material.Basalt, Enum.PartType.Block, 0, true)

		-- Short carved ancient stone gate pillars framing the ramp choke entrance
		local lowEdgeCenter = g.center - g.highDir * (g.slopeLength * 0.5 - 0.6)
		local sideDir = g.wedgeCf.RightVector
		local pillarOff = g.acrossWidth * 0.5 + 0.4
		local lowPillarBase = Vector3.new(lowEdgeCenter.X, g.lowH + 2.2, lowEdgeCenter.Z)
		makeDecorPart(rampFolder, "RampPillarL_" .. tostring(idx), Vector3.new(2.1, 4.4, 2.1), CFrame.new(lowPillarBase - sideDir * pillarOff), pillarColor, Enum.Material.Sandstone, Enum.PartType.Block, 0, true)
		makeDecorPart(rampFolder, "RampPillarR_" .. tostring(idx), Vector3.new(2.1, 4.4, 2.1), CFrame.new(lowPillarBase + sideDir * pillarOff), pillarColor, Enum.Material.Sandstone, Enum.PartType.Block, 0, true)

		-- Subtle recessed sandstone/amber tactical chevron inlay bar along ramp center
		makeDecorPart(rampFolder, "RampChevron_" .. tostring(idx), Vector3.new(g.acrossWidth - 4.4, 0.12, 1.15), slopedBaseCf * CFrame.new(0, 0.12, 0), chevronColor, Enum.Material.Sandstone, Enum.PartType.Block, 0.12, false)
	end
end

local function renderTerranLandingPads(parent: Instance, mapModule: any)
	if typeof(mapModule.StartLocations) ~= "table" then
		return
	end
	local padsFolder = Instance.new("Folder")
	padsFolder.Name = "DeploymentPads"
	padsFolder.Parent = parent

	for index, spawn in mapModule.StartLocations do
		if typeof(spawn) == "table" and typeof(spawn.Position) == "table" then
			local p = spawn.Position
			local padX = (tonumber(p.X) or 0) + 7
			local padZ = tonumber(p.Z) or 0
			local padY = sampleMapElevation(mapModule, padX, padZ)
			local hazardColor = Color3.fromRGB(234, 179, 8)
			local teamColor = if spawn.Team == 1 then Color3.fromRGB(56, 189, 248) else Color3.fromRGB(249, 115, 22)

			-- Weathered dark-steel & hazard-trimmed Terran Landing Pad right beneath the Command Center
			makeDecorPart(padsFolder, "LandingPad_" .. tostring(index), Vector3.new(18, 0.10, 18), CFrame.new(padX, padY + 0.04, padZ), Color3.fromRGB(40, 46, 54), Enum.Material.DiamondPlate, Enum.PartType.Block, 0, false)
			makeDecorPart(padsFolder, "LandingDeck_" .. tostring(index), Vector3.new(12.6, 0.10, 12.6), CFrame.new(padX, padY + 0.06, padZ), Color3.fromRGB(56, 64, 74), Enum.Material.Metal, Enum.PartType.Block, 0, false)
			makeDecorPart(padsFolder, "HazardTrimN_" .. tostring(index), Vector3.new(18.2, 0.10, 0.72), CFrame.new(padX, padY + 0.08, padZ - 8.9), hazardColor, Enum.Material.Metal, Enum.PartType.Block, 0, false)
			makeDecorPart(padsFolder, "TeamBeaconS_" .. tostring(index), Vector3.new(18.2, 0.10, 0.62), CFrame.new(padX, padY + 0.08, padZ + 8.9), teamColor, Enum.Material.Neon, Enum.PartType.Block, 0.15, false)
		end
	end
end

local function renderCanyonDoodads(parent: Instance, mapModule: any, isTemple: boolean)
	local doodadFolder = Instance.new("Folder")
	doodadFolder.Name = "CanyonDoodads"
	doodadFolder.Parent = parent

	local size = mapModule.MapSize
	local halfW = size.Width * 0.5
	local halfL = size.Length * 0.5
	local rockColor = if isTemple then Color3.fromRGB(122, 102, 80) else Color3.fromRGB(88, 92, 96)
	local ruinColor = if isTemple then Color3.fromRGB(144, 134, 114) else Color3.fromRGB(104, 110, 116)

	-- 1. Low-part-count perimeter canyon boulders outside playable map borders (elevation-aware for every map)
	local borderBoulders = {
		{-halfW - 4, -halfL * 0.4, 6.4, 4.8, 5.2, 12, 24, -8},
		{halfW + 4, halfL * 0.4, 6.4, 4.8, 5.2, -10, 32, 10},
		{-halfW * 0.4, -halfL - 4, 5.4, 4.4, 6.2, 8, -28, 6},
		{halfW * 0.4, halfL + 4, 5.4, 4.4, 6.2, -8, 18, -10},
		{-halfW - 5, halfL * 0.38, 5.8, 5.0, 5.0, 14, -18, 12},
		{halfW + 5, -halfL * 0.38, 5.8, 5.0, 5.0, -14, 22, -12},
		{halfW * 0.42, -halfL - 5, 6.0, 4.6, 5.4, 10, 42, -8},
		{-halfW * 0.42, halfL + 5, 6.0, 4.6, 5.4, -10, -40, 8},
	}
	for idx, b in borderBoulders do
		local px, pz = b[1], b[2]
		if not isNearAnyImportantPoint(mapModule, px, pz) then
			local baseY = sampleMapElevation(mapModule, px, pz) + b[4] * 0.38
			local cf = CFrame.new(px, baseY, pz) * CFrame.Angles(math.rad(b[6]), math.rad(b[7]), math.rad(b[8]))
			makeDecorWedge(doodadFolder, "CanyonBoulder_" .. tostring(idx), Vector3.new(b[3], b[4], b[5]), cf, rockColor, Enum.Material.Rock, 0, true)
		end
	end

	-- 2. Cracked ancient ruin pillars framing any CentralTemple plateau corners (data-driven)
	if typeof(mapModule.HighGroundAreas) == "table" then
		for _, area in mapModule.HighGroundAreas do
			if area.Kind == "CentralTemple" then
				local xMin = tonumber(area.XMin) or -30
				local xMax = tonumber(area.XMax) or 30
				local zMin = tonumber(area.ZMin) or -30
				local zMax = tonumber(area.ZMax) or 30
				local corners = {
					{xMin - 4, zMin - 4, 14, 22, -10},
					{xMax + 4, zMin - 4, -12, 38, 12},
					{xMax + 4, zMax + 4, 12, -26, 14},
					{xMin - 4, zMax + 4, -14, -34, -12},
				}
				for idx, c in corners do
					if not isNearAnyImportantPoint(mapModule, c[1], c[2]) then
						local py = sampleMapElevation(mapModule, c[1], c[2]) + 3.0
						local cf = CFrame.new(c[1], py, c[2]) * CFrame.Angles(math.rad(c[3]), math.rad(c[4]), math.rad(c[5]))
						makeDecorPart(doodadFolder, "CrackedPillar_" .. tostring(idx), Vector3.new(2.2, 6.2, 2.2), cf, ruinColor, Enum.Material.Sandstone, Enum.PartType.Block, 0, true)
					end
				end
			end
		end
	end

	-- 3. Up to 8 weathered rock spires seated directly atop map Obstacles (works for any map, zero floating rocks)
	if typeof(mapModule.Obstacles) == "table" then
		local spireCount = 0
		for idx, obstacle in mapModule.Obstacles do
			if spireCount >= 8 then
				break
			end
			if idx % 3 == 1 then
				local pos = obstacle.Position
				local dim = obstacle.Size
				local px = tonumber(pos.X) or 0
				local py = tonumber(pos.Y) or 4
				local pz = tonumber(pos.Z) or 0
				local sy = math.max(4, tonumber(dim.Y) or 8)
				if not isNearAnyRamp(mapModule.Ramps, px, pz, 7) then
					spireCount += 1
					local topY = py + sy * 0.5 + 1.1
					local yaw = (spireCount * 47) % 360
					local cf = CFrame.new(px, topY, pz) * CFrame.Angles(math.rad(8), math.rad(yaw), math.rad(-6))
					makeDecorWedge(doodadFolder, "ObstacleSpire_" .. tostring(spireCount), Vector3.new(4.2, 3.2, 4.4), cf, rockColor, Enum.Material.Rock, 0, true)
				end
			end
		end
	end
end

function MapRenderer.clear(parent: Instance?)
	local terrain = getWorkspaceTerrain()
	if terrain then
		pcall(function()
			terrain:Clear()
		end)
	end
	if typeof(parent) == "Instance" and parent.Parent then
		pcall(function()
			parent:Destroy()
		end)
	end
end

function MapRenderer.renderWorld(parent: Instance, mapModule: any)
	if typeof(parent) ~= "Instance" or typeof(mapModule) ~= "table" then
		error("MapRenderer requires a parent and validated map data")
	end

	local terrainType = tostring(mapModule.Terrain or "Plain")
	local isTemple = terrainType == "Temple"
	local size = mapModule.MapSize

	-- 1. Warm desert-temple lighting & PBR Roblox Workspace.Terrain sculpting
	applyTacticalLighting(terrainType)
	sculptRobloxTerrain(mapModule)

	-- 2. Invisible precision collision & raycast surface at exact Y = 0 (aligns 100% with MapRegistry & client raycasts)
	makePart(parent, "Ground", Vector3.new(size.Width, 2, size.Length), Vector3.new(0, -1, 0), Color3.fromRGB(142, 122, 92), Enum.Material.Sand, true, 1)

	-- 3. Precision high-ground plateau raycast decks (invisible over sculpted Terrain) + Central Temple ruins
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

			makePart(
				plateausFolder,
				tostring(area.Name or ("HighGround_" .. tostring(idx))),
				Vector3.new(w, 1.0, l),
				Vector3.new(cx, h - 0.5, cz),
				Color3.fromRGB(136, 126, 110),
				Enum.Material.Sandstone,
				true,
				1
			)
			if area.Kind == "CentralTemple" then
				renderCentralTempleDetails(plateausFolder, cx, cz, h)
			end
		end
	end

	-- 4. Natural sloped ramps (invisible precision WedgePart + ancient stone ramp curbs/pillars/chevrons over Terrain wedge)
	if typeof(mapModule.Ramps) == "table" and #mapModule.Ramps > 0 then
		renderTerrainRamps(parent, mapModule.Ramps)
	end

	-- 5. Subtle abyssal canyon chasm luminous water sheen under real Terrain water (air-only island dividers)
	if typeof(mapModule.ImpassableAreas) == "table" and #mapModule.ImpassableAreas > 0 then
		local chasmFolder = Instance.new("Folder")
		chasmFolder.Name = "AbyssalChasms"
		chasmFolder.Parent = parent
		for idx, area in mapModule.ImpassableAreas do
			if area.Kind == "Chasm" then
				local w = math.max(2, (tonumber(area.XMax) or 0) - (tonumber(area.XMin) or 0))
				local l = math.max(2, (tonumber(area.ZMax) or 0) - (tonumber(area.ZMin) or 0))
				local cx = ((tonumber(area.XMin) or 0) + (tonumber(area.XMax) or 0)) * 0.5
				local cz = ((tonumber(area.ZMin) or 0) + (tonumber(area.ZMax) or 0)) * 0.5
				makeDecorPart(
					chasmFolder,
					"AbyssalWater",
					Vector3.new(w, 0.2, l),
					CFrame.new(cx, -5.35, cz),
					Color3.fromRGB(22, 84, 112),
					Enum.Material.Neon,
					Enum.PartType.Block,
					0.82,
					false
				)
			end
		end
	end

	-- 6. Upgraded StarCraft-style Mineral Crystal Clusters (direct BasePart children of parent for server/client contracts)
	for index, node in mapModule.MineralNodes do
		local position = node.Position
		local mineral = makePart(parent, "MineralField", Vector3.new(7.4, 2.0, 5.4), Vector3.new(position.X, position.Y, position.Z), Color3.fromRGB(36, 42, 50), Enum.Material.Basalt, true, 0)
		mineral:SetAttribute("Resource", "Minerals")
		mineral:SetAttribute("Stock", tonumber(node.Amount) or 1000)
		mineral:SetAttribute("NodeId", "mineral-" .. tostring(index))
		decorateMineralPatch(mineral)
	end

	-- 7. Upgraded Volcanic Vespene Gas Geysers with rising emerald ParticleEmitter plumes
	for _, node in mapModule.GasNodes do
		local position = node.Position
		local gas = makePart(parent, "GasVent", Vector3.new(6.4, 3.0, 6.4), Vector3.new(position.X, position.Y, position.Z), Color3.fromRGB(36, 40, 38), Enum.Material.Basalt, true, 0)
		gas:SetAttribute("Resource", "Gas")
		gas:SetAttribute("Stock", tonumber(node.Amount) or 500)
		decorateGasVent(gas)
	end

	-- 8. Terran Military Outpost Landing Pads under StartLocations
	renderTerranLandingPads(parent, mapModule)

	-- 9. Lightweight canyon boulders & cracked ancient ruin pillars along borders/cliffs
	renderCanyonDoodads(parent, mapModule, isTemple)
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
