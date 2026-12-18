-- One synchronous server-only subscriber owned by the LobbyService profile host.
local Events = {}
local subscriber
local studio = game:GetService("RunService"):IsStudio()
local matches = {}

function Events.beginMatch(player, matchId)
    if studio then matches[player.UserId] = {id = matchId, damage = 0, yen = 0, bosses = 0} end
end

local function current(userId, matchId)
    local entry = userId and matchId and matches[userId]
    return if entry and entry.id == matchId then entry else nil
end

function Events.damage(tower, amount)
    if not studio or amount <= 0 then return end
    local entry = current(tower:GetAttribute("Owner"), tower:GetAttribute("DeckMatchId"))
    if entry then entry.damage += amount end
end

function Events.reward(player, yen)
    local entry = current(player.UserId, player:GetAttribute("DeckMatchId"))
    if entry then entry.yen += yen end
end

function Events.finishMatch(player, matchId)
    local entry = current(player.UserId, matchId)
    if entry then matches[player.UserId] = nil end
    return entry
end

function Events.bind(callback)
    assert(not subscriber, "Progression already bound")
    subscriber = callback
end

function Events.record(player, kind, result)
    if not subscriber then return end
    if kind == "bossKilled" then
        local entry = current(player.UserId, player:GetAttribute("DeckMatchId"))
        if entry then entry.bosses += 1 end
    end
    local ok, err = pcall(subscriber, player, kind, result)
    if not ok then warn("[Progression] Event failed", kind, err) end
end

return Events
