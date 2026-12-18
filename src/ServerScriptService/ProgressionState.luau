-- Server-only domain logic. The host supplies authoritative events and the UTC clock.
local Catalog = require(script.Parent.ProgressionCatalog)
local Progression = {}

local DAY = 86400
local groups = {"daily", "weekly", "achievements"}
local events = {kills = true, matches = true, wins = true, placements = true, upgrades = true, summons = true, bosses = true}

local function period(group, now)
    local day = math.floor(now / DAY)
    if group == "daily" then return day, (day + 1) * DAY end
    if group == "weekly" then
        local monday = day - (day + 3) % 7
        return monday, (monday + 7) * DAY
    end
    return 0, nil
end

local function bucket(state, group, now)
    local key, resetsAt = period(group, now)
    local previous = state[group]
    if not previous or previous.key < key then
        previous = {key = key, counts = {}, claimed = {}}
        state[group] = previous
    end
    return previous, resetsAt
end

function Progression.record(state, event, amount, now)
    if not events[event] or type(amount) ~= "number" or amount < 1 or amount > 10000 or amount % 1 ~= 0 then
        return false
    end
    for _, group in ipairs(groups) do
        local counts = bucket(state, group, now).counts
        counts[event] = math.min(10000, (counts[event] or 0) + amount)
    end
    return true
end

function Progression.observeCollection(state, registry, owned, now)
    local total, mythic = 0, 0
    for id, unit in pairs(registry) do
        if owned[id] == true or (type(owned[id]) == "number" and owned[id] > 0) then
            total += 1
            if unit.rarity == "Mythic" then mythic = 1 end
        end
    end
    local counts = bucket(state, "achievements", now).counts
    counts.owned = math.max(counts.owned or 0, total)
    counts.mythic = math.max(counts.mythic or 0, mythic)
    if registry.AllMight and registry.AllMight.rarity == "Secret"
        and (owned.AllMight == true or (type(owned.AllMight) == "number" and owned.AllMight > 0)) then
        counts.allMightSecret = 1
    end
end

function Progression.snapshot(state, now)
    local result = {}
    for _, group in ipairs(groups) do
        local current, resetsAt = bucket(state, group, now)
        local rows = {}
        for _, goal in ipairs(Catalog[group]) do
            local progress = math.min(goal.target, current.counts[goal.event] or 0)
            table.insert(rows, {id = goal.id, title = goal.title, description = goal.description, icon = goal.icon,
                progress = progress, target = goal.target, claimed = current.claimed[goal.id] == true,
                reward = Catalog.rewards[group][goal.id]})
        end
        result[group] = {period = current.key, resetsAt = resetsAt, rows = rows}
    end
    return result
end

function Progression.claim(state, group, id, expectedPeriod, now)
    if group ~= "daily" and group ~= "weekly" and group ~= "achievements" then return nil, "UnknownGroup" end
    local current = bucket(state, group, now)
    if current.key ~= expectedPeriod or current.key ~= period(group, now) then return nil, "StalePeriod" end
    for _, goal in ipairs(Catalog[group]) do
        if goal.id == id then
            if current.claimed[id] then return nil, "AlreadyClaimed" end
            if (current.counts[goal.event] or 0) < goal.target then return nil, "Incomplete" end
            current.claimed[id] = true
            return {currency = "Gems", amount = Catalog.rewards[group][id]}
        end
    end
    return nil, "UnknownGoal"
end

return Progression
