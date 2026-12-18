local config = require(script.Parent.PlayerXPConfig)
local XP = {}

local function cost(level)
    return config.baseCost + (level - 1) * config.costPerLevel
end

function XP.snapshot(profile)
    local level = profile.Level
    return {level = level, xp = profile.XP or 0, required = level < config.maxLevel and cost(level) or 0}
end

-- Each trusted event stream supplies a contiguous, persistent sequence. Retries reuse it.
function XP.award(profile, kind, sequence, count)
    local amount = config.awards[kind]
    count = count or 1
    if not amount or type(count) ~= "number" or count < 1 or count > 1000 or count % 1 ~= 0 then
        return nil, "InvalidAward"
    end
    local cursors = profile.XPCursors or {}
    local previous = cursors[kind] or 0
    if type(sequence) ~= "number" or sequence ~= previous + 1 then return nil, "InvalidSequence" end
    local level, balance = profile.Level, (profile.XP or 0) + amount * count
    local gained = 0
    while level < config.maxLevel and balance >= cost(level) do
        balance -= cost(level)
        level += 1
        gained += 1
    end
    local credited = amount * count
    if level >= config.maxLevel then
        credited -= balance
        balance = 0
    end
    cursors[kind] = sequence
    profile.XPCursors, profile.Level, profile.XP = cursors, level, balance
    local view = XP.snapshot(profile)
    view.levelsGained, view.credited = gained, math.max(0, credited)
    return view
end

return XP
