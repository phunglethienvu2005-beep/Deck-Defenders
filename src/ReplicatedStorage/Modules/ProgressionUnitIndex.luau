local UnitIndex = {}

function UnitIndex.snapshot(registry, owned, summonRates)
    local rows, collected = {}, 0
    for id, unit in pairs(registry) do
        local unlocked = owned[id] == true or (type(owned[id]) == "number" and owned[id] > 0)
        if unlocked then collected += 1 end
        table.insert(rows, {
            id = id, name = unlocked and unit.name or "???", owned = unlocked,
            rarity = unit.rarity, accent = unit.rarity == "Mythic" and "Rainbow" or unit.rarity,
            damage = unlocked and unit.damage or nil, spa = unlocked and unit.attackRate or nil,
            range = unlocked and unit.range or nil, placementLimit = unlocked and unit.placementLimit or nil,
            attackType = unlocked and (unit.indicatorShape or (unit.skillAoE and "Circle") or "Single") or nil,
            summonRate = summonRates and summonRates[id],
        })
    end
    table.sort(rows, function(a, b) return a.id < b.id end)
    return {rows = rows, collected = collected, total = #rows}
end

return UnitIndex
