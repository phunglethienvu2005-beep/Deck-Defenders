return function(Progression, Attendance, Index, registry, Claims)
    local day = 86400
    local sunday = 3 * day + 86399
    local monday = sunday + 1
    local progress = {}
    assert(not Progression.record(progress, "Gems", 1, sunday))
    assert(not Progression.record(progress, "kills", 0 / 0, sunday))
    assert(Progression.record(progress, "kills", 100, sunday))
    local snapshot = Progression.snapshot(progress, sunday)
    assert(snapshot.daily.resetsAt == monday and snapshot.weekly.resetsAt == monday)
    assert(snapshot.daily.rows[1].progress == 100 and snapshot.weekly.rows[1].progress == 100)
    assert(not Progression.claim(progress, "daily", "wins", snapshot.daily.period, sunday))
    assert(Progression.claim(progress, "daily", "kills", snapshot.daily.period, sunday).currency == "Gems")
    local duplicate, errorCode = Progression.claim(progress, "daily", "kills", snapshot.daily.period, sunday)
    assert(duplicate == nil and errorCode == "AlreadyClaimed")
    local stale, staleError = Progression.claim(progress, "daily", "kills", snapshot.daily.period, monday)
    assert(stale == nil and staleError == "StalePeriod")
    local reset = Progression.snapshot(progress, monday)
    assert(reset.daily.rows[1].progress == 0 and reset.weekly.rows[1].progress == 0)
    assert(reset.achievements.rows[2].progress == 100)
    assert(Progression.record(progress, "kills", 5, monday))
    local tuesday = Progression.snapshot(progress, monday + day)
    assert(tuesday.daily.rows[1].progress == 0 and tuesday.weekly.rows[1].progress == 5)

    local login = {}
    for step = 1, 7 do
        local now = step * day * 2
        local before = Attendance.snapshot(login, now)
        assert(before.rows[step].status == "Available")
        assert(Attendance.claim(login, before.period, now))
        assert(not Attendance.claim(login, before.period, now))
        local after = Attendance.snapshot(login, now)
        assert(after.rows[step].status == "Claimed" and after.nextClaimAt == now + day)
    end
    assert(Attendance.snapshot(login, 15 * day).rows[1].status == "Available")
    local original = {}
    local draft, reward = Claims.stage(original, "attendance", nil, 0, 0)
    assert(reward.currency == "Gems" and original.attendance == nil)
    assert(not Claims.stage(draft, "attendance", nil, 0, 0))

    local owned = {Zuki = 1, AllMight = 1, Retired = 1}
    Progression.observeCollection(progress, registry, owned, monday)
    local milestones = Progression.snapshot(progress, monday).achievements.rows
    assert(milestones[4].progress == 2 and milestones[5].progress == 1 and milestones[6].progress == 1)
    local collection = Index.snapshot(registry, owned, {AllMight = 0.01})
    assert(collection.total == 11 and collection.collected == 2)
    for _, row in ipairs(collection.rows) do
        if row.id == "Zuki" then assert(row.accent == "Rainbow" and row.spa == registry.Zuki.attackRate) end
        if row.id == "Gojo" then assert(row.name == "???" and row.damage == nil) end
        if row.id == "AllMight" then assert(row.rarity == "Secret" and row.summonRate == 0.01) end
    end
end
