local Combat = {}

Combat.TARGET_CLASSES = table.freeze({
	Light = "Light",
	Heavy = "Heavy",
	Biological = "Biological",
Mechanical = "Mechanical",
	Air = "Air",
})

Combat.WEAPON_TYPES = table.freeze({
	Bullet = "Bullet",
	Energy = "Energy",
	Heavy = "Heavy",
	AntiAir = "AntiAir",
})

Combat.ARMOR_CLASSES = table.freeze({
	Light = "Light",
	Heavy = "Heavy",
	Biological = "Biological",
	Mechanical = "Mechanical",
	Air = "Air",
})

Combat.WeaponVsArmor = table.freeze({
	Bullet = table.freeze({Light = 1.15, Heavy = 0.85, Biological = 1.10, Mechanical = 0.90, Air = 1.05}),
	Energy = table.freeze({Light = 1.10, Heavy = 1.05, Biological = 0.95, Mechanical = 1.15, Air = 1.00}),
	Heavy = table.freeze({Light = 1.25, Heavy = 1.15, Biological = 1.05, Mechanical = 1.20, Air = 0.80}),
	AntiAir = table.freeze({Light = 0.75, Heavy = 0.90, Biological = 0.70, Mechanical = 0.90, Air = 1.35}),
})

Combat.CAPABILITY = table.freeze({
	GroundOnly = "GroundOnly",
	AirOnly = "AirOnly",
	GroundAndAir = "GroundAndAir",
})

function Combat.hitChance(attackerPosition: Vector3, targetPosition: Vector3): number
	local deltaY = targetPosition.Y - attackerPosition.Y
	if deltaY <= 0 then
		return 1
	end
	return 0.5
end

function Combat.rollHit(attackerPosition: Vector3, targetPosition: Vector3, random: Random?): boolean
	local chance = Combat.hitChance(attackerPosition, targetPosition)
	local rng = random or Random.new()
	return rng:NextNumber() <= chance
end

function Combat.inRange(attackerPosition: Vector3, targetPosition: Vector3, attackRange: number): boolean
	return (targetPosition - attackerPosition).Magnitude <= (tonumber(attackRange) or 0)
end

function Combat.cooldownReady(lastAttackTime: number?, attackSpeed: number, now: number): boolean
	local cooldown = math.max(0.1, tonumber(attackSpeed) or 1)
	return not lastAttackTime or now - lastAttackTime >= cooldown
end

function Combat.canAttackMovement(attackerCapability: string?, targetMovementType: string?)
	local capability = tostring(attackerCapability or Combat.CAPABILITY.GroundOnly)
	local movement = tostring(targetMovementType or "Ground")
	if capability == Combat.CAPABILITY.AirOnly then
		return movement == "Aircraft"
	end
	if capability == Combat.CAPABILITY.GroundAndAir then
		return true
	end
	return movement ~= "Aircraft"
end

function Combat.matchupModifier(weaponType: string?, armorClass: string?): number
	local weapon = Combat.WeaponVsArmor[tostring(weaponType or Combat.WEAPON_TYPES.Bullet)]
	if not weapon then return 1 end
	return tonumber(weapon[tostring(armorClass or Combat.ARMOR_CLASSES.Light)]) or 1
end

function Combat.calculateDamage(attack: number, defense: number, weaponType: string?, armorClass: string?, elevationHit: boolean?): number
	if elevationHit == false then return 0 end
	local modifier = Combat.matchupModifier(weaponType, armorClass)
	local attackValue = tonumber(attack) or 0
	local defenseValue = tonumber(defense) or 0
	return math.max(1, math.floor((attackValue - defenseValue) * modifier + 0.5))
end

-- StarCraft 1 Siege Tank AoE splash falloff (inner 50% radius = 75% damage, outer radius = 45% damage)
function Combat.calculateSplashDamage(
	attack: number,
	defense: number,
	weaponType: string?,
	armorClass: string?,
	distance: number,
	splashRadius: number
): number
	local radius = tonumber(splashRadius) or 0
	if radius <= 0 or distance > radius then
		return 0
	end
	local base = Combat.calculateDamage(attack, defense, weaponType, armorClass, true)
	local falloff = if distance <= radius * 0.5 then 0.75 else 0.45
	return math.max(1, math.floor(base * falloff + 0.5))
end

function Combat.hasLineOfSight(mapRegistry, mapId: string, attackerPosition: Vector3, targetPosition: Vector3): boolean
	local distance = (Vector3.new(targetPosition.X - attackerPosition.X, 0, targetPosition.Z - attackerPosition.Z)).Magnitude
	if distance <= 1 then return true end
	local steps = math.max(1, math.ceil(distance / 4))
	for index = 1, steps - 1 do
		local alpha = index / steps
		local x = attackerPosition.X + (targetPosition.X - attackerPosition.X) * alpha
		local z = attackerPosition.Z + (targetPosition.Z - attackerPosition.Z) * alpha
		if mapRegistry:isBlocked(mapId, x, z) then
			return false
		end
	end
	return true
end

Combat.COMBAT_UPDATE_INTERVAL = 0.25

return table.freeze(Combat)
