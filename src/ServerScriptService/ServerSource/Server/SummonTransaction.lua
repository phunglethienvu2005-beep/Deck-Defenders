local Summon = {}

local tiers = {
	{ name = "Rare", chance = 65, shards = 5 },
	{ name = "Epic", chance = 25, shards = 15 },
	{ name = "Legendary", chance = 9, shards = 50 },
	{ name = "Mythic", chance = 1, shards = 100 },
}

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
		local tier
		if nextProfile.MythicPity >= 199 then
			tier = tiers[4]
		else
			local roll = random:NextInteger(1, 100)
			for _, candidate in ipairs(tiers) do
				roll -= candidate.chance
				if roll <= 0 then tier = candidate; break end
			end
			if nextProfile.LegendaryPity >= 49 and tier ~= tiers[4] then tier = tiers[3] end
		end
		nextProfile.LegendaryPity = if tier == tiers[3] or tier == tiers[4] then 0 else nextProfile.LegendaryPity + 1
		nextProfile.MythicPity = if tier == tiers[4] then 0 else nextProfile.MythicPity + 1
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
