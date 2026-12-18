return function(Adapter, Goals, Attendance, Events, registry)
    local day = 86400
    local sunday = 11 * day - 1
    local monday = sunday + 1
    local original = {Level = 25, Gems = 850, XP = 0, OwnedUnits = {IceHero = true}}
    local ready = assert(Adapter.stageEvent(original, {kind = "summonCommitted", sequence = 1, count = 10}, registry, sunday))
    local goals = Goals.snapshot(ready.ContentProgression.goals, sunday)
    assert(goals.daily.resetsAt == monday and goals.weekly.resetsAt == monday)
    local request = {group = "daily", id = "summons", period = goals.daily.period}

    -- Fixture: a dropped response does not tell us if the write reached storage.
    local committed = assert(Adapter.stageClaim(ready, request, sunday, true))
    assert(ready.Gems == 850 and ready.XP == 0)
    assert(committed.Gems == 875 and committed.XP == 25)
    local replay, why = Adapter.stageClaim(committed, request, sunday, true)
    assert(replay == nil and why == "AlreadyClaimed")
    local retry = assert(Adapter.stageClaim(ready, request, sunday, true))
    assert(retry.Gems == committed.Gems and retry.XP == committed.XP)
    assert(not Adapter.stageEvent(ready, {kind = "summonCommitted", sequence = 1, count = 10}, registry, sunday))

    local weekly = {group = "weekly", id = "summons", period = goals.weekly.period}
    local weeklyClaim = assert(Adapter.stageClaim(committed, weekly, sunday, true))
    assert(weeklyClaim.Gems == 1025 and weeklyClaim.XP == 50)
    local reset = Goals.snapshot(weeklyClaim.ContentProgression.goals, monday)
    assert(reset.daily.rows[6].progress == 0 and not reset.daily.rows[6].claimed)
    assert(reset.weekly.rows[4].progress == 0 and not reset.weekly.rows[4].claimed)
    local expired, code = Adapter.stageClaim(weeklyClaim, weekly, monday, true)
    assert(expired == nil and code == "StalePeriod")

    local attendance = {lastDay = math.floor(sunday / day), claimsInCycle = 7}
    assert(Attendance.snapshot(attendance, sunday).nextClaimAt == monday)
    local nextDay = Attendance.snapshot(attendance, monday)
    assert(nextDay.rows[1].status == "Available" and nextDay.rows[7].status == "Locked")
    assert(not Attendance.claim(attendance, math.floor(sunday / day), monday))
    assert(Attendance.claim(attendance, nextDay.period, monday).amount == 10)

    local player = {UserId = 1}
    local matchId = "victory"
    function player:GetAttribute() return matchId end
    local tower = {}
    function tower:GetAttribute(key) return if key == "Owner" then 1 else "victory" end
    Events.beginMatch(player, matchId)
    Events.damage(tower, 31)
    Events.reward(player, 20)
    local result = assert(Events.finishMatch(player, matchId))
    assert(result.damage == 31 and result.yen == 20)
    assert(Events.finishMatch(player, matchId) == nil)
    matchId = "replay"
    Events.beginMatch(player, matchId)
    Events.damage(tower, 80) -- Late event from the previous match.
    assert(Events.finishMatch(player, "victory") == nil)
    local replayResult = assert(Events.finishMatch(player, matchId))
    assert(replayResult.damage == 0 and replayResult.yen == 0 and replayResult.bosses == 0)
end
