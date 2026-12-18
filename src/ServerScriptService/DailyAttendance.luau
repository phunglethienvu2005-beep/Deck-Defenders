local rewards = require(script.Parent.ProgressionCatalog).attendance
local Attendance = {}
local DAY = 86400

-- Each UTC date unlocks at most one claim. Missed dates pause the seven-claim cycle.
function Attendance.snapshot(state, now)
    local day = math.floor(now / DAY)
    local claimedToday = state.lastDay ~= nil and state.lastDay >= day
    local claimed = state.claimsInCycle or 0
    if claimed == #rewards and not claimedToday then claimed = 0 end
    local rows = {}
    for index, amount in ipairs(rewards) do
        local status = "Locked"
        if index <= claimed then status = "Claimed"
        elseif index == claimed + 1 and not claimedToday then status = "Available" end
        table.insert(rows, {day = index, reward = amount, status = status})
    end
    return {period = day, nextClaimAt = claimedToday and (state.lastDay + 1) * DAY or nil, rows = rows}
end

function Attendance.claim(state, expectedPeriod, now)
    local snapshot = Attendance.snapshot(state, now)
    if expectedPeriod ~= snapshot.period then return nil, "StalePeriod" end
    if snapshot.nextClaimAt then return nil, "AlreadyClaimed" end
    local nextIndex = (state.claimsInCycle or 0) % #rewards + 1
    state.lastDay, state.claimsInCycle = snapshot.period, nextIndex
    return {currency = "Gems", amount = rewards[nextIndex]}
end

return Attendance
