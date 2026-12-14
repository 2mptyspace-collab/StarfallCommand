-- Centralized optional 2D custom image catalog for Starfall Command.
-- Unprovided entries stay nil/"" so Roblox never logs invalid asset load errors.
-- Consumers render pure-Roblox vector/frame/typography fallbacks until the owner supplies rbxassetid:// IDs.

export type CatalogEntry = {
	Category: string,
	Key: string,
	AssetId: string?,
	Purpose: string,
	RecommendedSize: string,
	StyleNotes: string,
}

local AssetCatalog = {}

-- Fill in valid "rbxassetid://<numeric-id>" strings here once uploaded to Roblox.
-- Leaving an entry as nil or "" keeps the procedural SF vector/frame fallback active.
AssetCatalog.Assets = {
	Backdrop = {
		LobbyBackdrop = nil,
		WaitingRoomBackdrop = nil,
		MatchConsoleTexture = nil,
	},
	Emblems = {
		TerranFederationEmblem = nil,
		StarfallWordmark = nil,
		ArcaEmblem = nil,
		NekraEmblem = nil,
	},
	UnitIcons = {
		["terra-worker"] = nil,
		["terra-assault-infantry"] = nil,
		["terra-heavy-infantry"] = nil,
		["terra-recon-vehicle"] = nil,
		["terra-tank"] = nil,
		["terra-fighter-aircraft"] = nil,
	},
	UnitPortraits = {
		["terra-worker"] = nil,
		["terra-assault-infantry"] = nil,
		["terra-heavy-infantry"] = nil,
		["terra-recon-vehicle"] = nil,
		["terra-tank"] = nil,
		["terra-fighter-aircraft"] = nil,
	},
	BuildingIcons = {
		["terra-command-center"] = nil,
		["terra-barracks"] = nil,
		["terra-supply-depot"] = nil,
	},
	BuildingPortraits = {
		["terra-command-center"] = nil,
		["terra-barracks"] = nil,
		["terra-supply-depot"] = nil,
	},
	CommandIcons = {
		Move = nil,
		Stop = nil,
		Defend = nil,
		Attack = nil,
		Patrol = nil,
		Gather = nil,
		Produce = nil,
		Build = nil,
		Cancel = nil,
		Ping = nil,
		Surrender = nil,
	},
	ResourceIcons = {
		Minerals = nil,
		Gas = nil,
		Supply = nil,
	},
	RankBadges = {
		Recruit = nil,
		Commander = nil,
		Admiral = nil,
	},
	MapPreviews = {
		LostCanyon = nil,
		FastInfinite = nil,
		Plains2v2 = nil,
	},
}

AssetCatalog.Entries = table.freeze({
	table.freeze({
		Category = "Backdrop",
		Key = "LobbyBackdrop",
		Purpose = "Main lobby deep-space command deck backdrop",
		RecommendedSize = "1920x1080",
		StyleNotes = "Dark deep-space orbital horizon (#070B12-#0E1522), subtle blue rim light, low contrast center for readable UI panels",
	}),
	table.freeze({
		Category = "Backdrop",
		Key = "WaitingRoomBackdrop",
		Purpose = "Pre-match tactical briefing background",
		RecommendedSize = "1920x1080",
		StyleNotes = "Dark brushed steel briefing room bulkhead with subtle cyan tactical grid",
	}),
	table.freeze({
		Category = "Backdrop",
		Key = "MatchConsoleTexture",
		Purpose = "Bottom 3-part RTS console brushed metal overlay",
		RecommendedSize = "1920x256",
		StyleNotes = "Tileable dark gunmetal steel texture with subtle rivets and bevel wear, transparent center cutout",
	}),
	table.freeze({
		Category = "Emblems",
		Key = "TerranFederationEmblem",
		Purpose = "Terran Federation faction insignia (top header, waiting room, standby HUD)",
		RecommendedSize = "512x512",
		StyleNotes = "Original angular eagle/wing-and-shield SF crest in brushed silver and tactical cyan (#38BDF8), transparent PNG",
	}),
	table.freeze({
		Category = "Emblems",
		Key = "StarfallWordmark",
		Purpose = "STARFALL COMMAND stylized logo banner",
		RecommendedSize = "1024x256",
		StyleNotes = "Metallic beveled futuristic typography with subtle cyan glow, transparent PNG",
	}),
	table.freeze({
		Category = "Emblems",
		Key = "ArcaEmblem",
		Purpose = "Locked Arca Civilization faction icon in waiting room",
		RecommendedSize = "256x256",
		StyleNotes = "Geometric crystalline gold-blue emblem, transparent PNG",
	}),
	table.freeze({
		Category = "Emblems",
		Key = "NekraEmblem",
		Purpose = "Locked Nekra Legion faction icon in waiting room",
		RecommendedSize = "256x256",
		StyleNotes = "Bio-organic crimson/violet crest, transparent PNG",
	}),
	table.freeze({
		Category = "UnitIcons",
		Key = "terra-worker",
		Purpose = "Command card & multi-select icon for Terra Worker (Engineer)",
		RecommendedSize = "128x128",
		StyleNotes = "High-contrast isometric SF utility mech icon on dark slate background",
	}),
	table.freeze({
		Category = "UnitIcons",
		Key = "terra-assault-infantry",
		Purpose = "Command card & multi-select icon for Assault Infantry",
		RecommendedSize = "128x128",
		StyleNotes = "Armored Terran trooper helmet/rifle silhouette with cyan visor accent",
	}),
	table.freeze({
		Category = "UnitIcons",
		Key = "terra-heavy-infantry",
		Purpose = "Command card & multi-select icon for Heavy Infantry",
		RecommendedSize = "128x128",
		StyleNotes = "Heavy exo-suit with twin shoulder cannons, amber/cyan highlights",
	}),
	table.freeze({
		Category = "UnitIcons",
		Key = "terra-recon-vehicle",
		Purpose = "Command card & multi-select icon for Recon Vehicle",
		RecommendedSize = "128x128",
		StyleNotes = "Fast scout hover-buggy silhouette with radar dish accent",
	}),
	table.freeze({
		Category = "UnitIcons",
		Key = "terra-tank",
		Purpose = "Command card & multi-select icon for Tank",
		RecommendedSize = "128x128",
		StyleNotes = "Heavy armored battle tank turret silhouette on dark metal tile",
	}),
	table.freeze({
		Category = "UnitIcons",
		Key = "terra-fighter-aircraft",
		Purpose = "Command card & multi-select icon for Fighter Aircraft",
		RecommendedSize = "128x128",
		StyleNotes = "Swept-wing tactical starfighter silhouette with cyan afterburner",
	}),
	table.freeze({
		Category = "UnitPortraits",
		Key = "terra-worker",
		Purpose = "Center HUD portrait for selected Worker",
		RecommendedSize = "256x256",
		StyleNotes = "Classic RTS comms-screen pilot portrait in industrial visor helmet",
	}),
	table.freeze({
		Category = "UnitPortraits",
		Key = "terra-assault-infantry",
		Purpose = "Center HUD portrait for selected Assault Infantry",
		RecommendedSize = "256x256",
		StyleNotes = "Classic RTS armored marine comms portrait with cyan HUD reflection",
	}),
	table.freeze({
		Category = "UnitPortraits",
		Key = "terra-heavy-infantry",
		Purpose = "Center HUD portrait for selected Heavy Infantry",
		RecommendedSize = "256x256",
		StyleNotes = "Heavy exo-trooper comms portrait with reinforced visor",
	}),
	table.freeze({
		Category = "UnitPortraits",
		Key = "terra-recon-vehicle",
		Purpose = "Center HUD portrait for selected Recon Vehicle",
		RecommendedSize = "256x256",
		StyleNotes = "Recon pilot in tactical goggles inside cockpit comms feed",
	}),
	table.freeze({
		Category = "UnitPortraits",
		Key = "terra-tank",
		Purpose = "Center HUD portrait for selected Tank",
		RecommendedSize = "256x256",
		StyleNotes = "Armored commander inside tank turret comms screen",
	}),
	table.freeze({
		Category = "UnitPortraits",
		Key = "terra-fighter-aircraft",
		Purpose = "Center HUD portrait for selected Fighter Aircraft",
		RecommendedSize = "256x256",
		StyleNotes = "Starfighter pilot in flight helmet with HUD reticle",
	}),
	table.freeze({
		Category = "BuildingIcons",
		Key = "terra-command-center",
		Purpose = "Build grid & selection icon for Command Center",
		RecommendedSize = "128x128",
		StyleNotes = "Armored orbital command hub with dome and radar dish",
	}),
	table.freeze({
		Category = "BuildingIcons",
		Key = "terra-barracks",
		Purpose = "Build grid & selection icon for Barracks",
		RecommendedSize = "128x128",
		StyleNotes = "Terran steel troop deployment bay with lit doorway",
	}),
	table.freeze({
		Category = "BuildingIcons",
		Key = "terra-supply-depot",
		Purpose = "Future/optional Supply Depot structure icon",
		RecommendedSize = "128x128",
		StyleNotes = "Compact reinforced supply bunker with glowing energy cells",
	}),
	table.freeze({
		Category = "BuildingPortraits",
		Key = "terra-command-center",
		Purpose = "Center HUD comms portrait for Command Center",
		RecommendedSize = "256x256",
		StyleNotes = "Orbital tactical advisor / holographic command hub display",
	}),
	table.freeze({
		Category = "BuildingPortraits",
		Key = "terra-barracks",
		Purpose = "Center HUD comms portrait for Barracks",
		RecommendedSize = "256x256",
		StyleNotes = "Barracks operations bay blueprint / officer feed",
	}),
	table.freeze({
		Category = "BuildingPortraits",
		Key = "terra-supply-depot",
		Purpose = "Center HUD comms portrait for Supply Depot",
		RecommendedSize = "256x256",
		StyleNotes = "Logistics power-grid diagnostic display",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Move",
		Purpose = "3x3 Command Card Move button icon",
		RecommendedSize = "96x96",
		StyleNotes = "Crisp tactical directional chevron in cyan/ice-white, transparent PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Stop",
		Purpose = "3x3 Command Card Stop button icon",
		RecommendedSize = "96x96",
		StyleNotes = "Octagonal halt/hand emblem in crisp steel/amber, transparent PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Defend",
		Purpose = "3x3 Command Card Defend/Hold Position icon",
		RecommendedSize = "96x96",
		StyleNotes = "Armored tactical shield emblem, transparent PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Attack",
		Purpose = "3x3 Command Card Attack button icon",
		RecommendedSize = "96x96",
		StyleNotes = "Precision targeting crosshair in crimson/amber, transparent PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Patrol",
		Purpose = "3x3 Command Card Patrol button icon",
		RecommendedSize = "96x96",
		StyleNotes = "Bidirectional tactical sweep arrows, transparent PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Gather",
		Purpose = "3x3 Command Card Gather Minerals icon",
		RecommendedSize = "96x96",
		StyleNotes = "Crystal shard with extraction beam, transparent PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Produce",
		Purpose = "3x3 Command Card Train/Produce icon",
		RecommendedSize = "96x96",
		StyleNotes = "Factory gear/assembly chevron in cyan, transparent PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Build",
		Purpose = "3x3 Command Card Build Structure icon",
		RecommendedSize = "96x96",
		StyleNotes = "Blueprint wireframe crane/wrench emblem in amber, transparent PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Cancel",
		Purpose = "3x3 Command Card Cancel Production icon",
		RecommendedSize = "96x96",
		StyleNotes = "Sharp crimson X-cancel symbol, transparent PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Ping",
		Purpose = "Minimap Ping button icon",
		RecommendedSize = "96x96",
		StyleNotes = "Expanding concentric radar ping rings in cyan, transparent PNG",
	}),
	table.freeze({
		Category = "CommandIcons",
		Key = "Surrender",
		Purpose = "Top-right HUD Surrender/Menu icon",
		RecommendedSize = "96x96",
		StyleNotes = "Minimal white flag / tactical abort emblem, transparent PNG",
	}),
	table.freeze({
		Category = "ResourceIcons",
		Key = "Minerals",
		Purpose = "Top-right HUD and cost strip Minerals icon",
		RecommendedSize = "64x64",
		StyleNotes = "Faceted glowing cyan crystal cluster (#38BDF8), transparent PNG",
	}),
	table.freeze({
		Category = "ResourceIcons",
		Key = "Gas",
		Purpose = "Top-right HUD and cost strip Gas icon",
		RecommendedSize = "64x64",
		StyleNotes = "Pressurized emerald gas canister (#10B981), transparent PNG",
	}),
	table.freeze({
		Category = "ResourceIcons",
		Key = "Supply",
		Purpose = "Top-right HUD and cost strip Supply icon",
		RecommendedSize = "64x64",
		StyleNotes = "Terran trooper helmet / logistics supply emblem (#E2E8F0), transparent PNG",
	}),
	table.freeze({
		Category = "RankBadges",
		Key = "Recruit",
		Purpose = "Profile modal & player callsign rank insignia (Tier 1)",
		RecommendedSize = "128x128",
		StyleNotes = "Single brushed steel chevron badge, transparent PNG",
	}),
	table.freeze({
		Category = "RankBadges",
		Key = "Commander",
		Purpose = "Profile modal & player callsign rank insignia (Tier 2)",
		RecommendedSize = "128x128",
		StyleNotes = "Double amber-gold chevron with cyan star, transparent PNG",
	}),
	table.freeze({
		Category = "RankBadges",
		Key = "Admiral",
		Purpose = "Profile modal & player callsign rank insignia (Tier 3)",
		RecommendedSize = "128x128",
		StyleNotes = "Winged fleet star insignia in gold and cyan, transparent PNG",
	}),
	table.freeze({
		Category = "MapPreviews",
		Key = "LostCanyon",
		Purpose = "Optional custom painted tactical thumbnail for Lost Canyon",
		RecommendedSize = "512x512",
		StyleNotes = "Top-down tactical satellite render matching canyon ridges and spawns",
	}),
	table.freeze({
		Category = "MapPreviews",
		Key = "FastInfinite",
		Purpose = "Optional custom painted tactical thumbnail for Fast Infinite",
		RecommendedSize = "512x512",
		StyleNotes = "Top-down tactical satellite render matching open lanes and center expansion",
	}),
	table.freeze({
		Category = "MapPreviews",
		Key = "Plains2v2",
		Purpose = "Optional custom painted tactical thumbnail for Plains 2v2",
		RecommendedSize = "512x512",
		StyleNotes = "Top-down tactical satellite render matching mirrored 2v2 bases and center impassable rock",
	}),
})

local function isValidAssetId(value: any): boolean
	if type(value) ~= "string" or value == "" then
		return false
	end
	if value == "rbxassetid://0" or value == "0" then
		return false
	end
	return string.sub(value, 1, 13) == "rbxassetid://" or string.sub(value, 1, 15) == "rbxthumb://"
end

function AssetCatalog.get(category: string, key: string): string?
	local bucket = AssetCatalog.Assets[category]
	if typeof(bucket) ~= "table" then
		return nil
	end
	local assetId = bucket[key]
	if isValidAssetId(assetId) then
		return assetId
	end
	return nil
end

function AssetCatalog.hasAsset(category: string, key: string): boolean
	return AssetCatalog.get(category, key) ~= nil
end

function AssetCatalog.applyOrFallback(
	parent: Instance,
	category: string,
	key: string,
	fallbackBuilder: ((Instance) -> Instance?)?,
	imageProps: {[string]: any}?
): Instance?
	local assetId = AssetCatalog.get(category, key)
	if assetId then
		local img = Instance.new("ImageLabel")
		img.Name = "Asset_" .. key
		img.Size = UDim2.fromScale(1, 1)
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.Image = assetId
		img.ScaleType = Enum.ScaleType.Fit
		if typeof(imageProps) == "table" then
			for prop, value in imageProps do
				(img :: any)[prop] = value
			end
		end
		img.Parent = parent
		return img
	end
	if fallbackBuilder then
		return fallbackBuilder(parent)
	end
	return nil
end

function AssetCatalog.getCatalogEntries()
	return AssetCatalog.Entries
end

return table.freeze(AssetCatalog)
