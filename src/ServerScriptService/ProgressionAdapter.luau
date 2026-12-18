-- Detached server adapter. Its caller owns the session lock and atomic commit.
local Quest = require(script.Parent.ProgressionState)
local XP = require(script.Parent.PlayerXP)
local Stats = require(script.Parent.PlayerStatistics)
local History = require(script.Parent.PlayerMatchHistory)
local Claims = require(script.Parent.ProgressionClaimDraft)
local Adapter = {}

local eventRules = {
    enemyKilled = {goal = "kills", stat = "kills"},
    bossKilled = {goal = "bosses", stat = "bosses", xp = "boss"},
    unitPlaced = {goal = "placements", stat = "placements"},
    unitUpgraded = {goal = "upgrades"},
    waveCompleted = {xp = "wave"},
    summonCommitted = {goal = "summons", stat = "summons"},
    matchFinalized = {goal = "matches", xp = "match"},
    collectionChanged = {},
}

local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, child in pairs(value) do result[key] = copy(child) end
    return result
end

local function validInteger(value, minimum, maximum)
    return type(value) == "number" and value >= minimum and value <= maximum and value % 1 == 0
end

local function draftProfile(profile)
    local draft = table.clone(profile)
    draft.ContentProgression = copy(profile.ContentProgression or {})
    draft.XPCursors = table.clone(profile.XPCursors or {})
    local content = draft.ContentProgression
    for _, key in ipairs({"goals", "attendance", "history", "statistics", "tutorial", "eventCursors"}) do
        content[key] = content[key] or {}
    end
    content.version = 1
    if draft.XP == nil then draft.XP = 0 end
    return draft, content
end

function Adapter.migrate(profile)
    if type(profile) ~= "table" or not validInteger(profile.Level, 1, 999999)
        or (profile.XP ~= nil and not validInteger(profile.XP, 0, 999999999999))
        or (profile.ContentProgression ~= nil and type(profile.ContentProgression) ~= "table") then
        return nil, "InvalidProfile"
    end
    local content = profile.ContentProgression
    if content and content.version and content.version ~= 1 then return nil, "UnsupportedVersion" end
    if profile.XPCursors ~= nil and type(profile.XPCursors) ~= "table" then return nil, "InvalidProfile" end
    if content then
        for _, key in ipairs({"goals", "attendance", "history", "statistics", "tutorial", "eventCursors"}) do
            if content[key] ~= nil and type(content[key]) ~= "table" then return nil, "InvalidProfile" end
        end
    end
    return draftProfile(profile)
end

-- Only trusted server adapters call this. A retry MUST reuse the originally allocated
-- sequence for the same domain event. The host serializes on player/profile session.
function Adapter.stageEvent(profile, event, registry, now)
    if type(event) ~= "table" or not validInteger(now, 0, 999999999999) then return nil, "InvalidEvent" end
    local kind = event.kind
    local rule = eventRules[kind]
    if not rule or not validInteger(event.sequence, 1, 999999999999) then return nil, "InvalidEvent" end
    local amount = event.count or 1
    if kind == "summonCommitted" then
        if amount ~= 1 and amount ~= 10 then return nil, "InvalidCount" end
    elseif amount ~= 1 then
        return nil, "InvalidCount"
    end
    if kind == "matchFinalized" and (type(event.result) ~= "table"
        or (event.result.outcome ~= "Victory" and event.result.outcome ~= "Defeat")) then return nil, "InvalidMatch" end
    local draft, content = Adapter.migrate(profile)
    if not draft then return nil, content end
    if event.sequence ~= (content.eventCursors[kind] or 0) + 1 then return nil, "InvalidSequence" end
    local function addStat(field)
        local nextSequence = ((content.statistics.cursors or {})[field] or 0) + 1
        Stats.record(content.statistics, field, amount, nextSequence)
    end
    local function award(kindToAward)
        local view = XP.award(draft, kindToAward, (draft.XPCursors[kindToAward] or 0) + 1, amount)
        return view.credited
    end
    if rule.goal then Quest.record(content.goals, rule.goal, amount, now) end
    if rule.stat then addStat(rule.stat) end
    local gained = rule.xp and award(rule.xp) or 0
    if kind == "matchFinalized" then
        local result = table.clone(event.result)
        if result.outcome == "Victory" then
            Quest.record(content.goals, "wins", 1, now)
            addStat("victories")
            gained += award("victory")
        else
            addStat("defeats")
        end
        -- The host supplies total XP across waves, bosses and finalization when available.
        result.xp = type(result.xpBeforeFinalization) == "number" and result.xpBeforeFinalization + gained or nil
        local accepted, reason = History.record(content.history, result)
        if not accepted then return nil, reason end
    end
    if kind == "collectionChanged" or kind == "summonCommitted" then
        if type(registry) ~= "table" or type(profile.OwnedUnits) ~= "table" then return nil, "CollectionUnavailable" end
        Quest.observeCollection(content.goals, registry, profile.OwnedUnits, now)
    end
    content.eventCursors[kind] = event.sequence
    return draft, {xp = gained}
end

-- The enable flag belongs to the hosting server, never the claim payload.
function Adapter.stageClaim(profile, request, now, rewardsEnabled)
    if rewardsEnabled ~= true then return nil, "RewardsDisabled" end
    if type(request) ~= "table" or not validInteger(now, 0, 999999999999)
        or not validInteger(request.period, 0, 999999999999) then return nil, "InvalidRequest" end
    local group, id = request.group, request.id
    if group ~= "attendance" and group ~= "daily" and group ~= "weekly" and group ~= "achievements" then
        return nil, "InvalidGroup"
    end
    if group ~= "attendance" and (type(id) ~= "string" or #id > 48) then return nil, "InvalidGoal" end
    local draft, content = Adapter.migrate(profile)
    if not draft then return nil, content end
    if not validInteger(draft.Gems, 0, 9007199254740000) then return nil, "InvalidBalance" end
    local nextContent, reward = Claims.stage(content, group, id, request.period, now)
    if not nextContent then return nil, reward end
    draft.ContentProgression = nextContent
    draft.Gems += reward.amount
    if group == "daily" or group == "weekly" then
        local view = XP.award(draft, "quest", (draft.XPCursors.quest or 0) + 1)
        reward.xp = view.credited
    end
    return draft, reward
end

return Adapter
