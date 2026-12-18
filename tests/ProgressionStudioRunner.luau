-- For use after Studio handover. Pass the two spec ModuleScripts as arguments.
return function(phase1Spec, phase2Spec)
    local server = game:GetService("ServerScriptService")
    local shared = game:GetService("ReplicatedStorage").Modules
    local registry = require(shared.UnitLoadout).units
    require(phase1Spec)(
        require(server.ProgressionState), require(server.DailyAttendance),
        require(shared.ProgressionUnitIndex), registry, require(server.ProgressionClaimDraft)
    )
    require(phase2Spec)(
        require(server.PlayerXP), require(server.PlayerMatchHistory), require(server.PlayerStatistics),
        require(shared.PlayerTutorial), registry, require(server.ProgressionAdapter)
    )
    return true
end
