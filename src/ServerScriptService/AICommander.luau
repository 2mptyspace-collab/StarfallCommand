-- Server-Authoritative AI Commander for Solo & Mixed Human+AI Skirmish Matches.
-- Runs a lightweight throttled decision tick (~1.2s) using the exact same TerraEconomy,
-- TerraUnits, UnitPathSystem, and Combat rules as human players.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local TerraEconomy = require(Shared:WaitForChild("TerraEconomy"))
local TerraUnits = require(Shared:WaitForChild("TerraUnits"))
local UnitPathSystem = require(Shared:WaitForChild("UnitPathSystem"))
local GameRules = require(Shared:WaitForChild("GameRules"))

local AICommander = {}
AICommander.DECISION_INTERVAL = 1.2
AICommander.MAX_WORKERS = 8
AICommander.MAX_COMBAT_UNITS = 14
AICommander.SQUAD_ATTACK_MIN = 4
AICommander.DEFENSE_RADIUS = 52
AICommander.MAX_BARRACKS = 2

local PLACEMENT_OFFSETS = {
	Vector3.new(18, 0, 0),
	Vector3.new(-18, 0, 0),
	Vector3.new(0, 0, 18),
	Vector3.new(0, 0, -18),
	Vector3.new(16, 0, 16),
	Vector3.new(-16, 0, 16),
	Vector3.new(16, 0, -16),
	Vector3.new(-16, 0, -16),
	Vector3.new(26, 0, 8),
	Vector3.new(-26, 0, -8),
	Vector3.new(8, 0, 26),
	Vector3.new(-8, 0, -26),
}

local function findPlacementNear(ctx, mapId: string, anchorPos: Vector3, size: Vector3): Vector3?
	for _, offset in PLACEMENT_OFFSETS do
		local candidate = Vector3.new(anchorPos.X + offset.X, anchorPos.Y, anchorPos.Z + offset.Z)
		local clamped = ctx.clampMapPosition(mapId, candidate)
		local groundY = ctx.mapRegistry:getElevation(mapId, clamped.X, clamped.Z)
		local finalPos = Vector3.new(clamped.X, groundY + 3, clamped.Z)
		local ok = ctx.canPlaceBuilding(mapId, finalPos, size)
		if ok then
			return finalPos
		end
	end
	return nil
end

local function computeAiSupply(entities: {[BasePart]: any}, ownerId: number, reservedSupply: number): (number, number)
	local used = reservedSupply
	local cap = 0
	for part, data in entities do
		if part.Parent and data.ownerId == ownerId then
			if data.kind == "Command Center" then
				cap += 10
			elseif data.kind == "Supply Depot" then
				cap += 8
			elseif part:GetAttribute("Building") == false then
				used += (tonumber(data.supply) or 0)
			end
		end
	end
	cap = math.clamp(cap, 10, GameRules.MAX_SUPPLY)
	return used, cap
end

local function isEnemyOf(myTeam: number, myOwnerId: number, otherData: any, isFfa: boolean): boolean
	if otherData.ownerId == myOwnerId then
		return false
	end
	if isFfa then
		return otherData.ownerId ~= nil and otherData.ownerId ~= myOwnerId
	end
	return otherData.team ~= nil and otherData.team ~= myTeam
end

local function issueAttackMove(ctx, mapId: string, unitPart: BasePart, unitData: any, destination: Vector3, targetInst: BasePart?)
	local movementType = unitData.movementType or "Ground"
	local clamped = ctx.clampMapPosition(mapId, destination)
	local path, found = UnitPathSystem.findPath(ctx.mapRegistry, mapId, unitPart.Position, clamped, movementType)
	unitData.commandState = "attack-move"
	unitData.attackMoveTarget = clamped
	unitData.target = targetInst
	unitData.path = path
	unitData.pathIndex = 1
	unitData.repathCooldown = 0.6
	unitPart:SetAttribute("CommandState", found and "attack-move" or "blocked")
end

function AICommander.step(ctx, aiOwnerId: number, slot: any)
	local entities = ctx.entities
	local mapId = ctx.mapId
	local isFfa = ctx.isFfa == true
	local team = tonumber(slot.team) or 2
	local faction = tostring(slot.faction or "Terra Federation")
	local colorKey = tostring(slot.color or "red")

	local resources = ctx.getResources(aiOwnerId)
	if not resources then
		return
	end

	local commandCenters: {BasePart} = {}
	local barracksList: {BasePart} = {}
	local buildings: {BasePart} = {}
	local workers: {BasePart} = {}
	local combatUnits: {BasePart} = {}

	for part, data in entities do
		if part.Parent and data.ownerId == aiOwnerId then
			if part:GetAttribute("Building") == true then
				table.insert(buildings, part)
				if data.kind == "Command Center" then
					table.insert(commandCenters, part)
				elseif data.kind == "Barracks" then
					table.insert(barracksList, part)
				end
			elseif data.kind == "Worker" then
				table.insert(workers, part)
			else
				table.insert(combatUnits, part)
			end
		end
	end

	-- Eliminated AI has nothing left to command
	if #buildings == 0 and #workers == 0 and #combatUnits == 0 then
		return
	end

	local primaryBase = commandCenters[1] or buildings[1]

	-- 1. Send idle AI workers to gather from the nearest available Mineral or Gas node
	if primaryBase and ctx.matchFolder then
		local gasWorkers = 0
		for _, w in workers do
			local wData = entities[w]
			if wData and w:GetAttribute("Gathering") == true then
				-- Count workers already positioned near a gas vent
				for _, child in ctx.matchFolder:GetChildren() do
					if child:IsA("BasePart") and child:GetAttribute("Resource") == "Gas" and (w.Position - child.Position).Magnitude < 10 then
						gasWorkers += 1
						break
					end
				end
			end
		end
		local desiredGasWorkers = if #workers >= 5 then 2 elseif #workers >= 4 then 1 else 0
		for _, worker in workers do
			local workerData = entities[worker]
			if workerData and not ctx.isWorkerBusy(worker) then
				local preferGas = (gasWorkers < desiredGasWorkers)
				local bestNode: BasePart? = nil
				local bestDist = math.huge
				local targetResource = if preferGas then "Gas" else "Minerals"
				local minStock = if preferGas then TerraEconomy.GasPayout else TerraEconomy.GatherPayout
				for _, child in ctx.matchFolder:GetChildren() do
					if child:IsA("BasePart") and child:GetAttribute("Resource") == targetResource then
						local stock = tonumber(child:GetAttribute("Stock")) or 0
						if stock >= minStock then
							local dist = (child.Position - primaryBase.Position).Magnitude
							if dist < bestDist then
								bestDist = dist
								bestNode = child
							end
						end
					end
				end
				-- Fallback to Minerals if no nearby Gas geyser has stock
				if not bestNode and preferGas then
					for _, child in ctx.matchFolder:GetChildren() do
						if child:IsA("BasePart") and child:GetAttribute("Resource") == "Minerals" then
							local stock = tonumber(child:GetAttribute("Stock")) or 0
							if stock >= TerraEconomy.GatherPayout then
								local dist = (child.Position - primaryBase.Position).Magnitude
								if dist < bestDist then
									bestDist = dist
									bestNode = child
								end
							end
						end
					end
				end
				if bestNode then
					if bestNode:GetAttribute("Resource") == "Gas" then
						gasWorkers += 1
					end
					ctx.startAiGather(aiOwnerId, team, worker, bestNode, primaryBase)
				end
			end
		end
	end

	-- 2. Base construction: Proactive Supply Depot (when supplyUsed >= supplyMax - 2) and Barracks (up to 2)
	local usedSupply, supplyCap = computeAiSupply(entities, aiOwnerId, tonumber(resources.reservedSupply) or 0)
	if primaryBase and #workers > 0 then
		local builderWorker: BasePart? = nil
		for _, w in workers do
			if not ctx.isWorkerConstructing(w) then
				builderWorker = w
				break
			end
		end

		if builderWorker then
			local depotSpec = TerraEconomy.getBuilding("terra-supply-depot")
			local barracksSpec = TerraEconomy.getBuilding("terra-barracks")
			local buildingDepot = ctx.hasActiveConstruction(aiOwnerId, "terra-supply-depot")
			local buildingBarracks = ctx.hasActiveConstruction(aiOwnerId, "terra-barracks")

			if depotSpec and (usedSupply >= supplyCap - 2) and supplyCap < GameRules.MAX_SUPPLY
				and not buildingDepot and TerraEconomy.canAfford(resources.minerals, depotSpec.Cost)
			then
				local size = Vector3.new(depotSpec.Size.X, depotSpec.Size.Y, depotSpec.Size.Z)
				local pos = findPlacementNear(ctx, mapId, primaryBase.Position, size)
				if pos then
					ctx.startAiConstruction(aiOwnerId, team, faction, colorKey, builderWorker, depotSpec, pos)
				end
			elseif barracksSpec and (#barracksList == 0 or (#barracksList < AICommander.MAX_BARRACKS and #workers >= 5 and resources.minerals >= 300))
				and not buildingBarracks and TerraEconomy.canAfford(resources.minerals, barracksSpec.Cost)
			then
				local size = Vector3.new(barracksSpec.Size.X, barracksSpec.Size.Y, barracksSpec.Size.Z)
				local pos = findPlacementNear(ctx, mapId, primaryBase.Position, size)
				if pos then
					ctx.startAiConstruction(aiOwnerId, team, faction, colorKey, builderWorker, barracksSpec, pos)
				end
			end
		end
	end

	-- 3. Unit training: Workers (up to 8) + StarCraft 1 Terran Marine & Siege Tank mix
	usedSupply, supplyCap = computeAiSupply(entities, aiOwnerId, tonumber(resources.reservedSupply) or 0)

	if #workers < AICommander.MAX_WORKERS and #commandCenters > 0 then
		local workerSpec = TerraEconomy.getWorker("terra-worker")
		if workerSpec and TerraEconomy.canAfford(resources.minerals, workerSpec.Cost)
			and TerraEconomy.canSupply(usedSupply, workerSpec.Supply, supplyCap)
		then
			for _, cc in commandCenters do
				if cc:GetAttribute("ProductionActive") ~= true then
					ctx.startAiProduction(aiOwnerId, team, faction, colorKey, cc, "terra-worker")
					usedSupply += workerSpec.Supply
					break
				end
			end
		end
	end

	if #combatUnits < AICommander.MAX_COMBAT_UNITS and #barracksList > 0 then
		local tankCount = 0
		for _, cu in combatUnits do
			local uData = entities[cu]
			if uData and uData.unitId == "terra-tank" then
				tankCount += 1
			end
		end
		for _, rax in barracksList do
			local queueSize = tonumber(rax:GetAttribute("ProductionQueueSize")) or 0
			if queueSize < 2 then
				-- Mix Marines and Siege Tanks (roughly 3:1 Marine:Tank ratio once baseline Marines exist)
				local desiredUnitId = "terra-assault-infantry"
				local tankSpec = TerraUnits.get("terra-tank")
				local gasAvail = tonumber(resources.gas) or 0
				if #combatUnits >= 3 and tankCount * 3 < #combatUnits and tankSpec
					and TerraEconomy.canAfford(resources.minerals, tankSpec.MineralCost)
					and gasAvail >= (tonumber(tankSpec.GasCost) or 0)
					and TerraEconomy.canSupply(usedSupply, tankSpec.SupplyCost, supplyCap)
				then
					desiredUnitId = "terra-tank"
				end
				local unitSpec = TerraUnits.get(desiredUnitId)
				if unitSpec and TerraEconomy.canAfford(resources.minerals, unitSpec.MineralCost)
					and gasAvail >= (tonumber(unitSpec.GasCost) or 0)
					and TerraEconomy.canSupply(usedSupply, unitSpec.SupplyCost, supplyCap)
				then
					ctx.startAiProduction(aiOwnerId, team, faction, colorKey, rax, desiredUnitId)
					usedSupply += unitSpec.SupplyCost
					if desiredUnitId == "terra-tank" then
						tankCount += 1
					end
				end
			end
		end
	end

	-- 4. Combat Micro (Marine Stimpack & Siege Tank Siege Mode), Base Defense & Coordinated Attack Waves
	if #combatUnits == 0 then
		return
	end

	-- Trigger Stimpack on healthy Marines in active combat, and toggle Siege Mode tactically on Siege Tanks
	if ctx.triggerAiAbility then
		local nowClock = os.clock()
		local stimCandidates: {BasePart} = {}
		local siegeToggleCandidates: {BasePart} = {}
		for _, unit in combatUnits do
			local uData = entities[unit]
			if uData then
				if uData.unitId == "terra-assault-infantry" and uData.health > 20
					and (not uData.stimUntil or nowClock >= uData.stimUntil)
					and uData.target and uData.target.Parent
					and (uData.target.Position - unit.Position).Magnitude <= 22
				then
					table.insert(stimCandidates, unit)
				elseif uData.unitId == "terra-tank" then
					local nearestEnemyDist = math.huge
					for enemyPart, enemyData in entities do
						if enemyPart.Parent and isEnemyOf(team, aiOwnerId, enemyData, isFfa)
							and (enemyData.movementType or "Ground") ~= "Aircraft"
						then
							local d = (enemyPart.Position - unit.Position).Magnitude
							if d < nearestEnemyDist then
								nearestEnemyDist = d
							end
						end
					end
					if not uData.siegeMode and nearestEnemyDist <= 34 and nearestEnemyDist >= 10 then
						table.insert(siegeToggleCandidates, unit)
					elseif uData.siegeMode and nearestEnemyDist > 40 then
						table.insert(siegeToggleCandidates, unit)
					end
				end
			end
		end
		if #stimCandidates > 0 then
			ctx.triggerAiAbility(aiOwnerId, "Stimpack", stimCandidates)
		end
		if #siegeToggleCandidates > 0 then
			ctx.triggerAiAbility(aiOwnerId, "ToggleSiege", siegeToggleCandidates)
		end
	end

	-- Check for threats attacking our base first
	local baseThreat: BasePart? = nil
	local threatDist = AICommander.DEFENSE_RADIUS
	for _, bld in buildings do
		for enemyPart, enemyData in entities do
			if enemyPart.Parent and isEnemyOf(team, aiOwnerId, enemyData, isFfa) then
				local d = (enemyPart.Position - bld.Position).Magnitude
				if d < threatDist then
					threatDist = d
					baseThreat = enemyPart
				end
			end
		end
	end

	if baseThreat then
		for _, unit in combatUnits do
			local uData = entities[unit]
			if uData and not uData.siegeMode and (not uData.target or not uData.target.Parent) then
				issueAttackMove(ctx, mapId, unit, uData, baseThreat.Position, baseThreat)
			end
		end
		return
	end

	-- Assemble a squad of idle/stopped mobile combat units and launch a coordinated Attack-Move wave
	local readySquad: {BasePart} = {}
	for _, unit in combatUnits do
		local uData = entities[unit]
		if uData and not uData.siegeMode then
			local hasTarget = uData.target ~= nil and uData.target.Parent ~= nil
			local hasPath = uData.path ~= nil and uData.path[uData.pathIndex] ~= nil
			if not hasTarget and not hasPath then
				table.insert(readySquad, unit)
			end
		end
	end

	if #readySquad >= AICommander.SQUAD_ATTACK_MIN then
		local anchorPos = primaryBase and primaryBase.Position or readySquad[1].Position
		local targetEnemy: BasePart? = nil
		local targetScore = math.huge
		for enemyPart, enemyData in entities do
			if enemyPart.Parent and isEnemyOf(team, aiOwnerId, enemyData, isFfa) then
				local dist = (enemyPart.Position - anchorPos).Magnitude
				-- Prefer enemy combat units or Command Centers slightly over peripheral buildings
				local weight = if enemyData.kind == "Command Center" then 0.85
					elseif enemyPart:GetAttribute("Building") == false then 0.9
					else 1.0
				local score = dist * weight
				if score < targetScore then
					targetScore = score
					targetEnemy = enemyPart
				end
			end
		end
		if targetEnemy then
			local squadCount = #readySquad
			for idx, unit in readySquad do
				local uData = entities[unit]
				if uData then
					local formationOffset = UnitPathSystem.formationOffsets(squadCount, idx)
					issueAttackMove(ctx, mapId, unit, uData, targetEnemy.Position + formationOffset, nil)
				end
			end
		end
	end
end

return table.freeze(AICommander)
