return function(XP, History, Stats, Tutorial, registry, Adapter)
    local profile = {Level = 1}
    assert(XP.snapshot(profile).required == 100)
    assert(not XP.award(profile, "wave", 2))
    local gain = XP.award(profile, "wave", 1, 20)
    assert(gain.level == 3 and gain.xp == 65 and gain.required == 170 and gain.levelsGained == 2)
    assert(not XP.award(profile, "wave", 1))
    assert(XP.award(profile, "victory", 1).xp == 125)
    assert(not XP.award(profile, "quest", 1, math.huge))
    local migrated = {Level = 25}
    assert(XP.award(migrated, "boss", 1).level == 25)

    local state = {}
    for i = 1, 31 do
        assert(History.record(state, {matchId = tostring(i), startedAt = i, endedAt = i + 1,
            source = "Player", outcome = i % 2 == 0 and "Victory" or "Defeat", mode = "Fixed", units = {"Zuki"}}))
    end
    local playerRows = History.query(state, "Player")
    assert(#playerRows == 30 and playerRows[1].matchId == "31" and playerRows[30].matchId == "2")
    assert(not History.record(state, playerRows[1]))
    playerRows[1].units[1] = "mutated"
    assert(History.query(state, "Player")[1].units[1] == "Zuki")
    assert(History.record(state, {matchId = "qa", startedAt = 50, endedAt = 60, source = "QA",
        outcome = "Victory", mode = "DDA", damage = 123.5, bosses = 1, rewards = {Yen = 800}, xp = 175}))
    assert(#History.query(state, "QA", "Victory", "DDA") == 1)
    local qa = History.query(state, "QA")[1]
    assert(qa.damage == 123.5 and qa.bosses == 1 and qa.rewards.Yen == 800 and qa.xp == 175)
    assert(#History.query(state, "Player", "Victory", "Fixed") == 15 and #History.query(state, "Player", nil, "DDA") == 0)

    local stats = {}
    assert(Stats.snapshot(stats, registry, {}).winRate == nil)
    assert(Stats.record(stats, "victories", 1, 1) and Stats.record(stats, "defeats", 1, 1))
    assert(not Stats.record(stats, "victories", 1, 1) and not Stats.record(stats, "kills", 10, 2))
    local view = Stats.snapshot(stats, registry, {Gojo = 1, Retired = 1})
    assert(view.matches == 2 and view.winRate == 0.5 and view.owned == 1 and view.playSeconds == nil)

    local tutorial = {}
    assert(not Tutorial.advance(tutorial, "matchStarted"))
    for i = 1, 9 do
        local step = Tutorial.snapshot(tutorial)
        assert(step.index == i and Tutorial.advance(tutorial, step.event))
        assert(not Tutorial.advance(tutorial, step.event))
    end
    assert(Tutorial.snapshot(tutorial).completed)
    Tutorial.replay(tutorial)
    assert(Tutorial.snapshot(tutorial).event == "collectionOpened")
    Tutorial.skip(tutorial)
    assert(Tutorial.snapshot(tutorial).skipped and not Tutorial.advance(tutorial, "collectionOpened"))

    local original = {Level = 25, Gems = 850, OwnedUnits = {IceHero = true}}
    local migratedDraft = assert(Adapter.migrate(original))
    assert(migratedDraft.Level == 25 and migratedDraft.Gems == 850 and migratedDraft.OwnedUnits == original.OwnedUnits)
    assert(original.XP == nil and Adapter.migrate({Level = 1, ContentProgression = {version = 2}}) == nil)
    local draft, receipt = Adapter.stageEvent(original, {kind = "waveCompleted", sequence = 1}, registry, 0)
    assert(receipt.xp == 15 and draft.XP == 15 and original.XP == nil)
    assert(not Adapter.stageEvent(draft, {kind = "waveCompleted", sequence = 1}, registry, 0))
    assert(not Adapter.stageEvent(draft, {kind = "summonCommitted", sequence = 1, count = 2}, registry, 0))
    local request = {group = "attendance", period = 0}
    assert(not Adapter.stageClaim(draft, request, 0, false))
    local claimed = assert(Adapter.stageClaim(draft, request, 0, true))
    assert(claimed.Gems == 860 and draft.Gems == 850)
    assert(not Adapter.stageClaim(claimed, request, 0, true))
    assert(Stats.snapshot({}, registry, original.OwnedUnits).owned == 1)
end
