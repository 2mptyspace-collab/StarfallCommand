-- Central placeholder registry. Missing or zero assets fall back to generated Parts/UI.
local AssetRegistry = {}

AssetRegistry.Placeholder = "rbxassetid://0"
AssetRegistry.UnitIcon = "rbxassetid://0"
AssetRegistry.BuildingIcon = "rbxassetid://0"
AssetRegistry.Portrait = "rbxassetid://0"
AssetRegistry.MapPreviewLostCanyon = "rbxassetid://0"
AssetRegistry.MapPreviewFastInfinite = "rbxassetid://0"
AssetRegistry.MapPreviewPlains2v2 = "rbxassetid://0"

function AssetRegistry.resolve(assetId: string?): string
	if not assetId or assetId == "" or assetId == "rbxassetid://0" then
		return AssetRegistry.Placeholder
	end
	return assetId
end

function AssetRegistry.applyIcon(image: ImageLabel, assetId: string?)
	image.Image = AssetRegistry.resolve(assetId)
	image.BackgroundTransparency = if assetId and assetId ~= "rbxassetid://0" then 0.1 else 0.65
end

return table.freeze(AssetRegistry)
