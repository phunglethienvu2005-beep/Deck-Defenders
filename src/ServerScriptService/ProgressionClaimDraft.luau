local Quest = require(script.Parent.ProgressionState)
local Attendance = require(script.Parent.DailyAttendance)
local Claims = {}

-- Prepare a detached draft. The host must commit claim state and balance atomically.
function Claims.stage(content, group, id, period, now)
    local draft = table.clone(content)
    local reward, reason
    if group == "attendance" then
        draft.attendance = table.clone(content.attendance or {})
        reward, reason = Attendance.claim(draft.attendance, period, now)
    else
        draft.goals = {}
        for key, bucket in pairs(content.goals or {}) do
            draft.goals[key] = {key = bucket.key, counts = table.clone(bucket.counts), claimed = table.clone(bucket.claimed)}
        end
        reward, reason = Quest.claim(draft.goals, group, id, period, now)
    end
    if not reward then return nil, reason end
    return draft, reward
end

return Claims
