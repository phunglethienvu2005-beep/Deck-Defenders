-- EnemyMover: Centralized Heartbeat + BulkMoveTo Waypoint Movement & Walk Cycle
-- ReplicatedStorage.Modules.EnemyMover

local RunService = game:GetService("RunService")

local EnemyMover = {}

local _waypoints = nil
local function getWaypoints()
    if _waypoints then return _waypoints end

    local folder = workspace:FindFirstChild("Waypoints")
    if not folder then
        warn("[EnemyMover] Waypoints folder not found!")
        return {}
    end

    local list = {}
    for _, child in ipairs(folder:GetChildren()) do
        if child:IsA("BasePart") then table.insert(list, child) end
    end
    table.sort(list, function(a, b)
        local na = tonumber(a.Name:match("%d+")) or 0
        local nb = tonumber(b.Name:match("%d+")) or 0
        return na < nb
    end)

    local base = workspace:FindFirstChild("EnemyBase")
    if base and base:IsA("BasePart") then
        table.insert(list, base)
    end

    _waypoints = list
    return _waypoints
end

-- Shared RaycastParams (Enemies & Towers folders excluded once -> zero per-enemy table allocations)
local _sharedRayParams = RaycastParams.new()
_sharedRayParams.FilterType = Enum.RaycastFilterType.Exclude
local _filterDirty = true

local function getSharedRayParams()
    if _filterDirty then
        local filter = {}
        for _, name in ipairs({"Waypoints", "Towers", "Enemies", "VFX", "EnemySpawn", "EnemyBase"}) do
            local inst = workspace:FindFirstChild(name)
            if inst then table.insert(filter, inst) end
        end
        _sharedRayParams.FilterDescendantsInstances = filter
        _filterDirty = false
    end
    return _sharedRayParams
end

local _activeEnemies = {}
local _activeList = {}
local _heartbeatConn = nil
local _bulkParts = {}
local _bulkCFrames = {}
local _staggerSeed = 0

local RAD_30 = math.rad(30)
local RAD_82 = math.rad(82)
local RAD_7  = math.rad(7)
local RAD_6  = math.rad(6)
local RAD_5  = math.rad(5)
local RAD_4  = math.rad(4)
local RAD_2_5 = math.rad(2.5)
local GROUND_RAY_VEC = Vector3.new(0, -20, 0)

local function resetStateVisuals(state)
    if state.animTrack then
        pcall(function()
            state.animTrack:Stop()
            state.animTrack:Destroy()
        end)
        state.animTrack = nil
    end
    if state.baseC0 then
        for m, c0 in pairs(state.baseC0) do
            if m.Parent then m.C0 = c0 end
        end
    end
end

local function stepAllEnemies(rawDt)
    local dt = if rawDt > 0.1 then 0.033 else rawDt
    local waypoints = getWaypoints()
    local wpCount = #waypoints
    if wpCount == 0 then return end

    local nowClock = os.clock()
    local rayParams = getSharedRayParams()
    local moveCount = 0
    local finishedCallbacks = nil

    for idx = #_activeList, 1, -1 do
        local enemyModel = _activeList[idx]
        local state = _activeEnemies[enemyModel]
        if not state or not state.active or not enemyModel.Parent or not state.root.Parent then
            if state then
                state.active = false
                _activeEnemies[enemyModel] = nil
                resetStateVisuals(state)
            end
            local last = #_activeList
            _activeList[idx] = _activeList[last]
            _activeList[last] = nil
            continue
        end

        local wp = waypoints[state.wpIndex]
        if not wp then
            state.active = false
            _activeEnemies[enemyModel] = nil
            local last = #_activeList
            _activeList[idx] = _activeList[last]
            _activeList[last] = nil
            resetStateVisuals(state)
            if state.onReachedEnd then
                if not finishedCallbacks then finishedCallbacks = {} end
                table.insert(finishedCallbacks, { fn = state.onReachedEnd, model = enemyModel })
            end
            continue
        end

        local root = state.root
        local currentPos = state.pos
        local targetPos = wp.Position
        local dx = targetPos.X - currentPos.X
        local dz = targetPos.Z - currentPos.Z
        local dist = math.sqrt(dx * dx + dz * dz)

        while dist <= 0.4 do
            state.wpIndex += 1
            state.nextRayAt = 0 -- Re-sample ground immediately on corner turn
            wp = waypoints[state.wpIndex]
            if not wp then break end
            targetPos = wp.Position
            dx = targetPos.X - currentPos.X
            dz = targetPos.Z - currentPos.Z
            dist = math.sqrt(dx * dx + dz * dz)
        end

        if not wp then
            state.active = false
            _activeEnemies[enemyModel] = nil
            local last = #_activeList
            _activeList[idx] = _activeList[last]
            _activeList[last] = nil
            resetStateVisuals(state)
            if state.onReachedEnd then
                if not finishedCallbacks then finishedCallbacks = {} end
                table.insert(finishedCallbacks, { fn = state.onReachedEnd, model = enemyModel })
            end
            continue
        end

        local slow = enemyModel:GetAttribute("SlowUntil")
        local factor = if slow and slow > nowClock then (enemyModel:GetAttribute("SlowFactor") or 1) else 1
        local stepDist = math.min(dist, state.moveSpeed * factor * dt)
        local invDist = if dist > 1e-4 then (1 / dist) else 0
        local dirX = dx * invDist
        local dirZ = dz * invDist
        local nextX = currentPos.X + dirX * stepDist
        local nextZ = currentPos.Z + dirZ * stepDist

        -- Throttled ground raycast (~7 Hz staggered per enemy instead of 33 Hz) with smooth vertical lerp
        if nowClock >= state.nextRayAt then
            state.nextRayAt = nowClock + 0.14
            local groundRay = workspace:Raycast(Vector3.new(nextX, currentPos.Y + 5, nextZ), GROUND_RAY_VEC, rayParams)
            if groundRay then
                state.targetY = groundRay.Position.Y + state.footOffset
            end
        end
        local nextY = currentPos.Y + (state.targetY - currentPos.Y) * math.min(1, dt * 18)
        local finalPos = Vector3.new(nextX, nextY, nextZ)
        state.pos = finalPos
        state.distanceTravelled += stepDist
        state.walkTime += dt

        moveCount += 1
        _bulkParts[moveCount] = root
        _bulkCFrames[moveCount] = CFrame.lookAt(finalPos, Vector3.new(nextX + dirX, nextY, nextZ + dirZ))

        -- Procedural R15 walk cycle (only if rig actually has R15 procedural joints, throttled to ~22 Hz)
        if state.hasProceduralJoints and nowClock >= state.nextPoseAt then
            state.nextPoseAt = nowClock + 0.045
            local phase = state.walkTime * state.strideFreq
            local s = math.sin(phase)
            local legAngle = s * RAD_30
            local baseC0 = state.baseC0

            local rHip, lHip = state.rHip, state.lHip
            if rHip and rHip.Parent then rHip.C0 = baseC0[rHip] * CFrame.Angles(legAngle, 0, 0) end
            if lHip and lHip.Parent then lHip.C0 = baseC0[lHip] * CFrame.Angles(-legAngle, 0, 0) end

            local rKnee, lKnee = state.rKnee, state.lKnee
            if rKnee and rKnee.Parent then rKnee.C0 = baseC0[rKnee] * CFrame.Angles(-math.max(0, -s) * RAD_30, 0, 0) end
            if lKnee and lKnee.Parent then lKnee.C0 = baseC0[lKnee] * CFrame.Angles(-math.max(0, s) * RAD_30, 0, 0) end

            local armSway = s * RAD_7
            local rShoulder, lShoulder = state.rShoulder, state.lShoulder
            if rShoulder and rShoulder.Parent then rShoulder.C0 = baseC0[rShoulder] * CFrame.Angles(-RAD_82 + armSway, 0, -RAD_5) end
            if lShoulder and lShoulder.Parent then lShoulder.C0 = baseC0[lShoulder] * CFrame.Angles(-RAD_82 - armSway, 0, RAD_5) end

            local rootJoint = state.rootJoint
            if rootJoint and rootJoint.Parent then
                rootJoint.C0 = baseC0[rootJoint] * CFrame.new(0, math.abs(s) * 0.18, 0) * CFrame.Angles(0, 0, s * RAD_2_5)
            end

            local neck = state.neck
            if neck and neck.Parent then
                neck.C0 = baseC0[neck] * CFrame.Angles(RAD_6, s * RAD_4, 0)
            end
        end
    end

    if moveCount > 0 then
        for i = #_bulkParts, moveCount + 1, -1 do
            _bulkParts[i] = nil
            _bulkCFrames[i] = nil
        end
        workspace:BulkMoveTo(_bulkParts, _bulkCFrames, Enum.BulkMoveMode.FireCFrameChanged)
    end

    if #_activeList == 0 and _heartbeatConn then
        _heartbeatConn:Disconnect()
        _heartbeatConn = nil
        table.clear(_bulkParts)
        table.clear(_bulkCFrames)
    end

    if finishedCallbacks then
        for _, item in ipairs(finishedCallbacks) do
            item.fn(item.model)
        end
    end
end

local function ensureScheduler()
    if not _heartbeatConn then
        _heartbeatConn = RunService.Heartbeat:Connect(stepAllEnemies)
    end
end

function EnemyMover.StartMoving(enemyModel, speed, onReachedEnd)
    EnemyMover.StopMoving(enemyModel)

    local waypoints = getWaypoints()
    if #waypoints == 0 then
        warn("[EnemyMover] No waypoints defined, cannot move enemy.")
        return false
    end

    local root = enemyModel:FindFirstChild("HumanoidRootPart") or enemyModel.PrimaryPart
    local humanoid = enemyModel:FindFirstChildOfClass("Humanoid")
    if not root or not root:IsA("BasePart") then
        warn("[EnemyMover] HumanoidRootPart not found on " .. enemyModel.Name)
        return false
    end

    root.Anchored = true
    for _, part in ipairs(enemyModel:GetDescendants()) do
        if part:IsA("BasePart") then
            part.CanCollide = false
            part.CanTouch = false
            if part ~= root then
                part.Anchored = false
            end
        elseif part:IsA("WeldConstraint") or (part:IsA("Weld") and not part:IsA("Motor6D")) then
            part:Destroy()
        end
    end

    local animTrack = nil
    local animator = humanoid and humanoid:FindFirstChildOfClass("Animator")
    if animator then
        local animObj = enemyModel:FindFirstChild("RunAnim", true) or enemyModel:FindFirstChild("Animation1", true)
        if animObj and animObj:IsA("Animation") then
            pcall(function()
                animTrack = animator:LoadAnimation(animObj)
                animTrack.Looped = true
                animTrack:Play()
            end)
        end
    end

    local joints = {}
    local baseC0 = {}
    for _, m in ipairs(enemyModel:GetDescendants()) do
        if m:IsA("Motor6D") then
            joints[m.Name] = m
            baseC0[m] = m.C0
        end
    end

    local rHip = joints["RightHip"]
    local lHip = joints["LeftHip"]
    local rKnee = joints["RightKnee"]
    local lKnee = joints["LeftKnee"]
    local rShoulder = joints["RightShoulder"]
    local lShoulder = joints["LeftShoulder"]
    local rootJoint = joints["Root"]
    local neck = joints["Neck"]
    local hasProceduralJoints = (rHip or lHip or rKnee or lKnee or rShoulder or lShoulder or rootJoint or neck) ~= nil

    local footOffset = 1.15
    local rFoot = enemyModel:FindFirstChild("RightFoot") or enemyModel:FindFirstChild("LeftFoot") or enemyModel:FindFirstChild("Right Leg")
    if rFoot and rFoot:IsA("BasePart") then
        footOffset = math.max(0.8, root.Position.Y - (rFoot.Position.Y - rFoot.Size.Y / 2))
    end

    local rayParams = getSharedRayParams()
    local startPos = root.Position
    local initRay = workspace:Raycast(Vector3.new(startPos.X, startPos.Y + 6, startPos.Z), Vector3.new(0, -25, 0), rayParams)
    local initY = if initRay then (initRay.Position.Y + footOffset) else startPos.Y
    if initRay then
        startPos = Vector3.new(startPos.X, initY, startPos.Z)
        root.CFrame = CFrame.new(startPos) * (root.CFrame - root.Position)
    end

    local moveSpeed = speed or (humanoid and humanoid.WalkSpeed) or 10
    _staggerSeed = (_staggerSeed + 1) % 7
    local nowClock = os.clock()

    local state = {
        active = true,
        root = root,
        pos = startPos,
        targetY = initY,
        footOffset = footOffset,
        moveSpeed = moveSpeed,
        strideFreq = (moveSpeed / 10) * 5.0,
        walkTime = 0,
        wpIndex = 1,
        distanceTravelled = 0,
        nextRayAt = nowClock + _staggerSeed * 0.02,
        nextPoseAt = nowClock + (_staggerSeed % 3) * 0.015,
        onReachedEnd = onReachedEnd,
        animTrack = animTrack,
        joints = joints,
        baseC0 = baseC0,
        hasProceduralJoints = hasProceduralJoints,
        rHip = rHip,
        lHip = lHip,
        rKnee = rKnee,
        lKnee = lKnee,
        rShoulder = rShoulder,
        lShoulder = lShoulder,
        rootJoint = rootJoint,
        neck = neck,
    }
    _activeEnemies[enemyModel] = state
    table.insert(_activeList, enemyModel)
    ensureScheduler()
    return true
end

function EnemyMover.StopMoving(enemyModel)
    local state = _activeEnemies[enemyModel]
    if state then
        state.active = false
        _activeEnemies[enemyModel] = nil
        resetStateVisuals(state)
    end
end

function EnemyMover.GetProgress(enemyModel)
    local state = _activeEnemies[enemyModel]
    if state then
        return state.wpIndex, state.distanceTravelled
    end
    return 0, 0
end

function EnemyMover.IsMoving(enemyModel)
    return _activeEnemies[enemyModel] ~= nil
end

function EnemyMover.RefreshWaypoints()
    _waypoints = nil
    _filterDirty = true
end

return EnemyMover
