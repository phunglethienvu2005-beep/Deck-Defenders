local Tutorial = {}
local steps = {
    {"collectionOpened", "Open Collection"},
    {"unitEquipped", "Equip a unit"},
    {"playOpened", "Open Play"},
    {"stageSelected", "Choose a World and Act"},
    {"matchStarted", "Start the match"},
    {"unitPlaced", "Place a unit"},
    {"unitUpgraded", "Upgrade a unit"},
    {"waveCompleted", "Complete a wave"},
    {"rewardReceived", "View your match reward"},
}

function Tutorial.snapshot(state)
    local index = state.step or 1
    local step = not state.skipped and steps[index]
    return {index = math.min(index, #steps), total = #steps, completed = index > #steps,
        skipped = state.skipped == true, event = step and step[1], hint = step and step[2]}
end

function Tutorial.advance(state, event)
    local current = Tutorial.snapshot(state)
    if not current.event or event ~= current.event then return false end
    state.step = current.index + 1
    return true
end

function Tutorial.skip(state)
    state.skipped = true
end

function Tutorial.replay(state)
    state.step, state.skipped = 1, false
end

return Tutorial
