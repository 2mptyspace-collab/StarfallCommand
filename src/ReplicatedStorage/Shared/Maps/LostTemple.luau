-- Starfall Command Official 4-Player Symmetrical RTS Map: Lost Temple (로스트 템플)
-- Classic StarCraft-inspired 4-player tactical battlefield (280 x 280):
--   * 4 symmetrical high-ground Main Base Plateaus (12:00 N, 3:00 E, 6:00 S, 9:00 W)
--     each with 1 narrow choke ramp, curved 7-patch mineral crescent, and 1 gas geyser.
--   * 4 low-ground Natural Expansions (앞마당 멀티) right outside each main choke ramp
--     with 6 mineral patches and 1 gas geyser.
--   * Central Temple High-Ground Plateau at (0, 0) with 4 symmetrical N/E/S/W ramps
--     activating the high-ground combat hit-chance bonus, encircled by wide flanking lanes.
--   * 4 raised Corner Island Expansions (NE, SE, SW, NW) isolated by impassable abyssal
--     chasms (air-only access for Dropship/Valkyrie/Battlecruiser) with rich minerals & gas.

local HIGH_Y = 8

local function frozenPoint(x: number, y: number, z: number)
	return table.freeze({X = x, Y = y, Z = z})
end

local function frozenObstacle(name: string, x: number, y: number, z: number, sx: number, sy: number, sz: number)
	return table.freeze({
		Name = name,
		Position = frozenPoint(x, y, z),
		Size = frozenPoint(sx, sy, sz),
		Passable = false,
	})
end

local function frozenRect(xMin: number, xMax: number, zMin: number, zMax: number, height: number, kind: string?, name: string?)
	return table.freeze({
		Name = name,
		Kind = kind,
		XMin = xMin,
		XMax = xMax,
		ZMin = zMin,
		ZMax = zMax,
		Height = height,
	})
end

local function frozenRamp(name: string, xMin: number, xMax: number, zMin: number, zMax: number, axis: string, highSide: number)
	return table.freeze({
		Name = name,
		XMin = xMin,
		XMax = xMax,
		ZMin = zMin,
		ZMax = zMax,
		LowHeight = 0,
		HighHeight = HIGH_Y,
		Axis = axis,
		HighSide = highSide,
	})
end

local function frozenNode(x: number, y: number, z: number, amount: number)
	return table.freeze({
		Position = frozenPoint(x, y, z),
		Amount = amount,
	})
end

-- Helper to rotate a 2D point clockwise by 90*quarterTurns degrees (Y-up, +X East, +Z South)
local function rotateCW(x: number, z: number, quarterTurns: number): (number, number)
	local q = quarterTurns % 4
	if q == 1 then
		return -z, x
	elseif q == 2 then
		return -x, -z
	elseif q == 3 then
		return z, -x
	end
	return x, z
end

local mineralNodes = {}
local gasNodes = {}

-- 1. Four symmetrical Main Base curved mineral crescents (7 patches each = 28) + 1 Gas each (4)
local northMainMinerals = {
	{-22, -118},
	{-15, -122},
	{-8, -125},
	{0, -126},
	{8, -125},
	{15, -122},
	{22, -118},
}
for quarter = 0, 3 do
	for _, pt in northMainMinerals do
		local rx, rz = rotateCW(pt[1], pt[2], quarter)
		table.insert(mineralNodes, frozenNode(rx, HIGH_Y + 1, rz, 1500))
	end
	local gx, gz = rotateCW(-24, -106, quarter)
	table.insert(gasNodes, frozenNode(gx, HIGH_Y + 1.5, gz, 2000))
end

-- 2. Four symmetrical Natural Expansions right outside each Main Ramp (6 patches each = 24) + 1 Gas each (4)
local northNaturalMinerals = {
	{42, -74},
	{47, -70},
	{50, -64},
	{50, -58},
	{46, -53},
	{40, -50},
}
for quarter = 0, 3 do
	for _, pt in northNaturalMinerals do
		local rx, rz = rotateCW(pt[1], pt[2], quarter)
		table.insert(mineralNodes, frozenNode(rx, 1, rz, 1500))
	end
	local gx, gz = rotateCW(28, -74, quarter)
	table.insert(gasNodes, frozenNode(gx, 1.5, gz, 2000))
end

-- 3. Four symmetrical Corner Island rich expansions (6 patches each = 24) + 1 Gas each (4)
local neIslandMinerals = {
	{116, -130},
	{122, -128},
	{127, -125},
	{130, -120},
	{130, -114},
	{127, -108},
}
for quarter = 0, 3 do
	for _, pt in neIslandMinerals do
		local rx, rz = rotateCW(pt[1], pt[2], quarter)
		table.insert(mineralNodes, frozenNode(rx, HIGH_Y + 1, rz, 1800))
	end
	local gx, gz = rotateCW(106, -128, quarter)
	table.insert(gasNodes, frozenNode(gx, HIGH_Y + 1.5, gz, 2500))
end

return table.freeze({
	MapId = "LostTemple",
	Version = "1.0.0",
	MapName = "Lost Temple",
	Description = "Classic 4-player symmetrical temple battlefield with 4 high-ground main plateaus, natural expansions, a 4-ramp central temple high ground, and 4 air-only corner island expansions.",
	MapSize = table.freeze({Width = 280, Length = 280}),
	Terrain = "Temple",
	Height = table.freeze({Ground = 0, Base = HIGH_Y, Ridge = 10, Chasm = -6}),
	WalkableAreas = table.freeze({
		table.freeze({XMin = -140, XMax = 140, ZMin = -140, ZMax = 140, Height = 0}),
	}),
	HighGroundAreas = table.freeze({
		-- 4 Main Base Plateaus (12:00 North, 3:00 East, 6:00 South, 9:00 West)
		frozenRect(-36, 36, -134, -86, HIGH_Y, "MainBase", "NorthMainPlateau"),
		frozenRect(86, 134, -36, 36, HIGH_Y, "MainBase", "EastMainPlateau"),
		frozenRect(-36, 36, 86, 134, HIGH_Y, "MainBase", "SouthMainPlateau"),
		frozenRect(-134, -86, -36, 36, HIGH_Y, "MainBase", "WestMainPlateau"),
		-- Central Temple High-Ground Plateau
		frozenRect(-30, 30, -30, 30, HIGH_Y, "CentralTemple", "CentralTemplePlateau"),
		-- 4 Corner Island Expansions (NE, SE, SW, NW)
		frozenRect(98, 136, -136, -98, HIGH_Y, "Island", "NEIslandPlateau"),
		frozenRect(98, 136, 98, 136, HIGH_Y, "Island", "SEIslandPlateau"),
		frozenRect(-136, -98, 98, 136, HIGH_Y, "Island", "SWIslandPlateau"),
		frozenRect(-136, -98, -136, -98, HIGH_Y, "Island", "NWIslandPlateau"),
	}),
	Ramps = table.freeze({
		-- 4 Main Base Choke Ramps (16 studs wide -> grid columns -6, 0, +6 open)
		frozenRamp("NorthMainRamp", -8, 8, -88, -74, "Z", -1),
		frozenRamp("EastMainRamp", 74, 88, -8, 8, "X", 1),
		frozenRamp("SouthMainRamp", -8, 8, 74, 88, "Z", 1),
		frozenRamp("WestMainRamp", -88, -74, -8, 8, "X", -1),
		-- 4 Central Temple Ramps (N, E, S, W)
		frozenRamp("TempleNorthRamp", -8, 8, -42, -28, "Z", 1),
		frozenRamp("TempleEastRamp", 28, 42, -8, 8, "X", -1),
		frozenRamp("TempleSouthRamp", -8, 8, 28, 42, "Z", -1),
		frozenRamp("TempleWestRamp", -42, -28, -8, 8, "X", 1),
	}),
	-- Impassable deep abyssal chasms separating the 4 corner islands from mainland ground pathing
	ImpassableAreas = table.freeze({
		-- NE Chasm L-Moat
		frozenRect(80, 96, -140, -80, -6, "Chasm", "NEChasmWest"),
		frozenRect(96, 140, -96, -80, -6, "Chasm", "NEChasmSouth"),
		-- SE Chasm L-Moat
		frozenRect(80, 96, 80, 140, -6, "Chasm", "SEChasmWest"),
		frozenRect(96, 140, 80, 96, -6, "Chasm", "SEChasmNorth"),
		-- SW Chasm L-Moat
		frozenRect(-96, -80, 80, 140, -6, "Chasm", "SWChasmEast"),
		frozenRect(-140, -96, 80, 96, -6, "Chasm", "SWChasmNorth"),
		-- NW Chasm L-Moat
		frozenRect(-96, -80, -140, -80, -6, "Chasm", "NWChasmEast"),
		frozenRect(-140, -96, -96, -80, -6, "Chasm", "NWChasmSouth"),
	}),
	-- Cliff walls enclosing each Main Base Plateau & Central Temple Plateau (ramps remain open)
	Obstacles = table.freeze({
		-- 12:00 North Main Base cliffs
		frozenObstacle("NorthBaseWestCliff", -37, 4, -108, 6, HIGH_Y, 52),
		frozenObstacle("NorthBaseEastCliff", 37, 4, -108, 6, HIGH_Y, 52),
		frozenObstacle("NorthBaseSouthWestCliff", -21, 4, -85, 26, HIGH_Y, 6),
		frozenObstacle("NorthBaseSouthEastCliff", 21, 4, -85, 26, HIGH_Y, 6),
		-- 6:00 South Main Base cliffs
		frozenObstacle("SouthBaseWestCliff", -37, 4, 108, 6, HIGH_Y, 52),
		frozenObstacle("SouthBaseEastCliff", 37, 4, 108, 6, HIGH_Y, 52),
		frozenObstacle("SouthBaseNorthWestCliff", -21, 4, 85, 26, HIGH_Y, 6),
		frozenObstacle("SouthBaseNorthEastCliff", 21, 4, 85, 26, HIGH_Y, 6),
		-- 3:00 East Main Base cliffs
		frozenObstacle("EastBaseNorthCliff", 108, 4, -37, 52, HIGH_Y, 6),
		frozenObstacle("EastBaseSouthCliff", 108, 4, 37, 52, HIGH_Y, 6),
		frozenObstacle("EastBaseWestNorthCliff", 85, 4, -21, 6, HIGH_Y, 26),
		frozenObstacle("EastBaseWestSouthCliff", 85, 4, 21, 6, HIGH_Y, 26),
		-- 9:00 West Main Base cliffs
		frozenObstacle("WestBaseNorthCliff", -108, 4, -37, 52, HIGH_Y, 6),
		frozenObstacle("WestBaseSouthCliff", -108, 4, 37, 52, HIGH_Y, 6),
		frozenObstacle("WestBaseEastNorthCliff", -85, 4, -21, 6, HIGH_Y, 26),
		frozenObstacle("WestBaseEastSouthCliff", -85, 4, 21, 6, HIGH_Y, 26),
		-- Central Temple 4 corner cliff bastions (4 symmetrical N/E/S/W ramps open at [-8, 8])
		frozenObstacle("TempleNWNorthCliff", -20, 4, -29, 24, HIGH_Y, 6),
		frozenObstacle("TempleNWWestCliff", -29, 4, -17, 6, HIGH_Y, 18),
		frozenObstacle("TempleNENorthCliff", 20, 4, -29, 24, HIGH_Y, 6),
		frozenObstacle("TempleNEEastCliff", 29, 4, -17, 6, HIGH_Y, 18),
		frozenObstacle("TempleSESouthCliff", 20, 4, 29, 24, HIGH_Y, 6),
		frozenObstacle("TempleSEEastCliff", 29, 4, 17, 6, HIGH_Y, 18),
		frozenObstacle("TempleSWSouthCliff", -20, 4, 29, 24, HIGH_Y, 6),
		frozenObstacle("TempleSWWestCliff", -29, 4, 17, 6, HIGH_Y, 18),
	}),
	MineralNodes = table.freeze(mineralNodes),
	GasNodes = table.freeze(gasNodes),
	StartLocations = table.freeze({
		-- 12:00 North (Team 1, Slot 1)
		table.freeze({Team = 1, Slot = 1, Position = frozenPoint(-4, HIGH_Y, -104)}),
		-- 3:00 East (Team 1, Slot 2)
		table.freeze({Team = 1, Slot = 2, Position = frozenPoint(100, HIGH_Y, 0)}),
		-- 6:00 South (Team 2, Slot 1)
		table.freeze({Team = 2, Slot = 1, Position = frozenPoint(-4, HIGH_Y, 104)}),
		-- 9:00 West (Team 2, Slot 2)
		table.freeze({Team = 2, Slot = 2, Position = frozenPoint(-110, HIGH_Y, 0)}),
	}),
	NeutralAreas = table.freeze({
		table.freeze({Name = "CentralTemple", Position = frozenPoint(0, HIGH_Y, 0), Width = 52, Length = 52, Height = HIGH_Y}),
	}),
	MaxPlayers = 4,
	GameModes = table.freeze({"1:1", "2:2", "FFA"}),
	MinimapData = table.freeze({
		Width = 128,
		Height = 128,
		Projection = "centered-bounds",
		TerrainColor = "#8E7A5C",
		BlockedColor = "#3A352E",
		HighGroundColor = "#7B7263",
		RampColor = "#A89B84",
		ChasmColor = "#0D2645",
		SpawnColorTeam1 = "#5AB0FF",
		SpawnColorTeam2 = "#FF7A66",
	}),
	minPlayers = 2,
	maxPlayers = 4,
	modes = table.freeze({"1:1", "2:2", "FFA"}),
	size = 280,
	id = "LostTemple",
	name = "Lost Temple",
	preview = "rbxassetid://0",
	terrain = "temple",
})
