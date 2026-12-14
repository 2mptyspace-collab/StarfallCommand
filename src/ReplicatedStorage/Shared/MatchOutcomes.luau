local MatchOutcomes = {}

MatchOutcomes.END_STATES = table.freeze({
	Eliminated = "Eliminated",
	Surrendered = "Surrendered",
	Departed = "Departed",
	ObjectiveDestroyed = "ObjectiveDestroyed",
	TeamDefeat = "TeamDefeat",
})

function MatchOutcomes.isFFA(mode: string?): boolean
	return tostring(mode or "") == "FFA"
end

function MatchOutcomes.teamSurvivors(teamCounts: {[number]: number}, surrenderedTeams: {[number]: boolean}?, departedTeams: {[number]: boolean}?): {[number]: boolean}
	local result = {}
	for team, count in teamCounts do
		result[team] = tonumber(count) > 0
			and not (surrenderedTeams and surrenderedTeams[team] == true)
			and not (departedTeams and departedTeams[team] == true)
	end
	return result
end

function MatchOutcomes.teamWinner(teamCounts: {[number]: number}, surrenderedTeams: {[number]: boolean}?, departedTeams: {[number]: boolean}?)
	local survivors = MatchOutcomes.teamSurvivors(teamCounts, surrenderedTeams, departedTeams)
	local winner = nil
	local survivorCount = 0
	for team, alive in survivors do
		if alive then
			survivorCount += 1
			winner = team
		end
	end
	if survivorCount == 1 then return winner end
	return nil
end

function MatchOutcomes.ffaWinner(playerEliminated: {[number]: boolean}, activePlayers: {[number]: boolean}): number?
	local winner = nil
	local count = 0
	for userId, active in activePlayers do
		if active and not (playerEliminated and playerEliminated[userId] == true) then
			count += 1
			winner = userId
		end
	end
	if count == 1 then return winner end
	return nil
end

function MatchOutcomes.elapsed(startTime: number, now: number): number
	return math.max(0, math.floor((tonumber(now) or 0) - (tonumber(startTime) or 0) + 0.5))
end

return table.freeze(MatchOutcomes)
