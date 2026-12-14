local ServerRole = {}

function ServerRole.detect()
	local roleAttribute = game:GetAttribute("StarfallServerRole")
	local privateServerId = game.PrivateServerId
	if roleAttribute == "battle" then
		if privateServerId == "" then
			return "invalid", "Reserved battle role requires a private server"
		end
		return "battle", nil
	elseif roleAttribute == "lobby" then
		if privateServerId ~= "" then
			return "invalid", "Lobby role cannot run in a reserved battle server"
		end
		return "lobby", nil
	elseif privateServerId ~= "" then
		return "battle", nil
	elseif roleAttribute == nil then
		return "lobby", nil
	end
	return "invalid", "Unknown StarfallServerRole metadata"
end

function ServerRole.assertLobby(role)
	if role ~= "lobby" then
		return false
	end
	return true
end

return ServerRole
