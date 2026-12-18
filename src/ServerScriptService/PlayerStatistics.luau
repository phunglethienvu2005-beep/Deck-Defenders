local Statistics = {}
local allowed = {victories = true, defeats = true, kills = true, bosses = true, placements = true, summons = true, playSeconds = true}

function Statistics.record(state, field, amount, sequence)
    if not allowed[field] or type(amount) ~= "number" or amount < 1 or amount > 86400 or amount % 1 ~= 0 then return false end
    local cursors = state.cursors or {}
    if sequence ~= (cursors[field] or 0) + 1 then return false end
    cursors[field] = sequence
    state.cursors = cursors
    state[field] = (state[field] or 0) + amount
    return true
end

function Statistics.snapshot(state, registry, owned)
    local victories, defeats = state.victories or 0, state.defeats or 0
    local total, collected = victories + defeats, 0
    for id in pairs(registry) do
        if owned[id] == true or (type(owned[id]) == "number" and owned[id] > 0) then collected += 1 end
    end
    return {
        matches = total, victories = victories, defeats = defeats,
        winRate = total > 0 and victories / total or nil,
        kills = state.kills or 0, bosses = state.bosses or 0, placements = state.placements or 0,
        summons = state.summons or 0, owned = collected, playSeconds = state.playSeconds,
    }
end

return Statistics
