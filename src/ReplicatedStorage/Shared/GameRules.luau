local GameRules = {}

GameRules.MAX_SUPPLY = 200
GameRules.MAX_SELECTION = 12
GameRules.MIN_BUTTON_SIZE = 52

function GameRules.canSelect(currentCount: number)
	return currentCount < GameRules.MAX_SELECTION
end

function GameRules.populationCost(factionUnit)
	return factionUnit.supply or 1
end

function GameRules.hasVictory(teamBuildingCounts)
	local survivors = 0
	for _, count in teamBuildingCounts do
		if count > 0 then survivors += 1 end
	end
	return survivors == 1
end

return table.freeze(GameRules)
