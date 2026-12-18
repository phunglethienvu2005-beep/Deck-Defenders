local History = {}
local LIMIT = 30

local function copyList(values, limit)
    if not values then return nil end
    local list = {}
    for i = 1, math.min(#values, limit) do list[i] = values[i] end
    return list
end

-- Accepts only normalized server results. Separate buffers keep QA out of player exports.
function History.record(state, row)
    if type(row.matchId) ~= "string" or row.matchId == "" or #row.matchId > 100
        or (row.outcome ~= "Victory" and row.outcome ~= "Defeat")
        or (row.mode ~= "Fixed" and row.mode ~= "DDA")
        or (row.source ~= "QA" and row.source ~= "Player")
        or type(row.startedAt) ~= "number" or type(row.endedAt) ~= "number"
        or not (row.startedAt >= 0 and row.endedAt >= row.startedAt and row.endedAt < math.huge) then
        return false, "InvalidMatch"
    end
    local list = state[row.source] or {}
    for _, saved in ipairs(list) do
        if saved.matchId == row.matchId then return false, "DuplicateMatch" end
    end
    if #list == LIMIT and row.endedAt < list[#list].endedAt then return false, "OutsideRetention" end
    local entry = {
        matchId = row.matchId, source = row.source, startedAt = row.startedAt, endedAt = row.endedAt,
        world = row.world, act = row.act, difficulty = row.difficulty, outcome = row.outcome, mode = row.mode,
        wave = row.wave, kills = row.kills, bosses = row.bosses, damage = row.damage, xp = row.xp,
        units = copyList(row.units, 32), multipliers = copyList(row.multipliers, 100),
        rewards = row.rewards and table.clone(row.rewards),
    }
    local position = #list + 1
    for i, saved in ipairs(list) do
        if entry.endedAt >= saved.endedAt then position = i; break end
    end
    table.insert(list, position, entry)
    if #list > LIMIT then table.remove(list) end
    state[row.source] = list
    return true
end

function History.query(state, source, outcome, mode)
    if source ~= "QA" and source ~= "Player" then return {} end
    local result = {}
    for _, row in ipairs(state[source] or {}) do
        if (not outcome or row.outcome == outcome) and (not mode or row.mode == mode) then
            local copy = table.clone(row)
            for _, key in ipairs({"units", "multipliers", "rewards"}) do
                if row[key] then copy[key] = table.clone(row[key]) end
            end
            table.insert(result, copy)
        end
    end
    return result
end

return History
