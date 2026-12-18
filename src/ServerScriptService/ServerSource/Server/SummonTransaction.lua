local Summon = {}

-- Exact basis-point weights summing to 10,000 (100.00% exact, zero rounding loss):
-- Rare 65.00% | Epic 25.00% | Legendary 8.99% | Mythic 1.00% | Secret 0.01% (1/10,000)
local TOTAL_WEIGHT = 10000
local tiers = {
	{ name = "Rare",      chance = 65,   weight = 6500, shards = 5 },
	{ name = "Epic",      chance = 25,   weight = 2500, shards = 15 },
	{ name = "Legendary", chance = 8.99, weight = 899,  shards = 50 },
	{ name = "Mythic",    chance = 1,    weight = 100,  shards = 100 },
	{ name = "Secret",    chance = 0.01, weight = 1,    shards = 100 },
}

Summon.TOTAL_WEIGHT = TOTAL_WEIGHT
Summon.TIERS = tiers

-- Stage a new profile for the persistence layer. Publish it only after a confirmed save.
function Summon.stage(profile, units, count, random)
	if count ~= 1 and count ~= 10 then return nil, "InvalidCount" end
	local cost = count * 50
	if profile.Gems < cost then return nil, "NotEnoughGems" end
	local pools = {}
	for _, tier in ipairs(tiers) do pools[tier.name] = {} end
	for id, unit in pairs(units) do
		local pool = pools[unit.rarity]
		if pool and unit.summonable == true then table.insert(pool, id) end
	end
	for _, pool in pairs(pools) do
		if #pool == 0 then return nil, "BannerUnavailable" end
		table.sort(pool)
	end

	local nextProfile = table.clone(profile)
	nextProfile.OwnedUnits = table.clone(profile.OwnedUnits)
	nextProfile.UnitLevels = table.clone(profile.UnitLevels)
	nextProfile.UnitShards = table.clone(profile.UnitShards)
	nextProfile.Gems -= cost
	nextProfile.TotalSummons += count
	local results = {}
	for _ = 1, count do
		-- Roll exact 1..10,000 first so a natural Secret (1/10,000) is NEVER lost to Pity!
		local rolledTier
		local roll = random:NextInteger(1, TOTAL_WEIGHT)
		for _, candidate in ipairs(tiers) do
			roll -= candidate.weight
			if roll <= 0 then
				rolledTier = candidate
				break
			end
		end

		local tier = rolledTier
		if tier ~= tiers[5] then
			-- Pity NEVER grants Secret (tiers[5]); Mythic Pity 200 has priority over Legendary Pity 50.
			if nextProfile.MythicPity >= 199 then
				tier = tiers[4]
			elseif nextProfile.LegendaryPity >= 49 and tier ~= tiers[4] then
				tier = tiers[3]
			end
		end

		-- Secret does not consume/reset Legendary or Mythic Pity
		if tier == tiers[4] then
			nextProfile.MythicPity = 0
			nextProfile.LegendaryPity = 0
		elseif tier == tiers[3] then
			nextProfile.LegendaryPity = 0
			nextProfile.MythicPity += 1
		elseif tier ~= tiers[5] then
			nextProfile.LegendaryPity += 1
			nextProfile.MythicPity += 1
		end

		local pool = pools[tier.name]
		local id = pool[random:NextInteger(1, #pool)]
		local duplicate = nextProfile.OwnedUnits[id] ~= nil
		if duplicate then
			nextProfile.UnitShards[id] = (nextProfile.UnitShards[id] or 0) + tier.shards
		else
			nextProfile.OwnedUnits[id] = true
			nextProfile.UnitLevels[id] = 1
		end
		table.insert(results, { id = id, rarity = tier.name, shards = if duplicate then tier.shards else 0 })
	end
	return nextProfile, results
end

return Summon
