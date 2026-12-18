-- TowerServer: Tower Defense Server Combat, Anti-Overlap, Animations & VFX
-- ServerScriptService.TowerServer

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris            = game:GetService("Debris")
local RunService        = game:GetService("RunService")
local TweenService      = game:GetService("TweenService")

local Towers  = ReplicatedStorage:WaitForChild("Towers")
local VFX     = ReplicatedStorage:WaitForChild("VFX")
local PlacementRules = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("PlacementRules"))
local UnitLoadout = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("UnitLoadout"))
local EnemyMover = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("EnemyMover"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local RE_Cash   = Remotes:WaitForChild("UpdateCash")

local function getOrMake(parent, cls, name)
    local obj = parent:FindFirstChild(name)
    if not obj then obj = Instance.new(cls); obj.Name = name; obj.Parent = parent end
    return obj
end
local RE_Place = getOrMake(Remotes, "RemoteEvent", "PlaceUnit")
local ProgressionEvents = require(script.Parent:WaitForChild("ProgressionEvents"))
local RE_PlaceLegacy = getOrMake(Remotes, "RemoteEvent", "PlaceTower")
local RE_PlacementResult = getOrMake(Remotes, "RemoteEvent", "PlacementResult")
local RE_UnitSkillVFX = getOrMake(Remotes, "RemoteEvent", "UnitSkillVFX")
local EnemyFolder = workspace:WaitForChild("Enemies")
local TowerFolder = getOrMake(workspace, "Folder", "Towers")
local VFXFolder   = getOrMake(workspace, "Folder", "VFX")
local studioHeroLog = RunService:IsStudio()
if studioHeroLog then
    local manager = script.Parent:FindFirstChild("GameManager")
    print("[HeroLimit] Guard ready. BuildVersion=" .. tostring(manager and manager:GetAttribute("BuildVersion")))
end

------------------------------------------------------------------------
-- TOWER STATS
------------------------------------------------------------------------
local TOWER_STATS = UnitLoadout.units

------------------------------------------------------------------------
-- LEADERSTATS
------------------------------------------------------------------------
local function getYen(player)
    local ls = player:FindFirstChild("leaderstats")
    return ls and ls:FindFirstChild("Yen")
end
local function addYen(p, n)   local y = getYen(p); if y then y.Value += n; RE_Cash:FireClient(p, y.Value) end end
local function spendYen(p, n) local y = getYen(p); if y and y.Value >= n then y.Value -= n; RE_Cash:FireClient(p, y.Value); return true end return false end

------------------------------------------------------------------------
-- ENEMY VALIDATOR & SHARED PER-FRAME SNAPSHOT (Eliminates O(Towers * Enemies) C-boundary scans)
------------------------------------------------------------------------
local _snapshotDirty = true
local _snapshotMatchId = nil
local _enemySnapshot = {}

RunService.Heartbeat:Connect(function()
    _snapshotDirty = true
end)

local function isEnemy(model)
    local matchId = workspace:GetAttribute("DeckMatchId")
    if not matchId or not model or model.Parent ~= EnemyFolder or not model:IsA("Model") or model:GetAttribute("DeckMatchId") ~= matchId then
        return false
    end
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    return humanoid ~= nil and humanoid.Health > 0 and model.PrimaryPart ~= nil
end

local function getEnemySnapshot()
    local matchId = workspace:GetAttribute("DeckMatchId")
    if not matchId then
        if #_enemySnapshot > 0 then table.clear(_enemySnapshot) end
        return _enemySnapshot
    end
    if not _snapshotDirty and _snapshotMatchId == matchId then
        return _enemySnapshot
    end
    _snapshotDirty = false
    _snapshotMatchId = matchId
    local count = 0
    for _, enemy in ipairs(EnemyFolder:GetChildren()) do
        if enemy:IsA("Model") and enemy:GetAttribute("DeckMatchId") == matchId then
            local pp = enemy.PrimaryPart
            local hum = pp and enemy:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then
                count += 1
                local slot = _enemySnapshot[count]
                if slot then
                    slot.model = enemy
                    slot.pp = pp
                    slot.hum = hum
                else
                    _enemySnapshot[count] = { model = enemy, pp = pp, hum = hum }
                end
            end
        end
    end
    for i = #_enemySnapshot, count + 1, -1 do
        _enemySnapshot[i] = nil
    end
    return _enemySnapshot
end

local function findInRadius(pos, radius)
    local found = {}
    local radiusSq = radius * radius
    for _, entry in ipairs(getEnemySnapshot()) do
        if entry.hum.Health > 0 and entry.model.Parent == EnemyFolder and entry.pp.Parent then
            local d = entry.pp.Position - pos
            if (d.X * d.X + d.Y * d.Y + d.Z * d.Z) <= radiusSq then
                table.insert(found, entry.model)
            end
        end
    end
    return found
end

local function applyDamage(humanoid, damage, tower)
    local before = humanoid.Health
    humanoid:TakeDamage(damage)
    ProgressionEvents.damage(tower, math.max(0, before - humanoid.Health))
end

local function dealDamage(enemy, dmg, tower)
    if not isEnemy(enemy) then return end
    local h = enemy:FindFirstChildOfClass("Humanoid")
    if h and h.Health > 0 then applyDamage(h, dmg, tower) end
end

------------------------------------------------------------------------
-- R15 / R6 ANIMATIONS (O(1) Motor6D Cache + Tween Lifecycle Cleanup)
------------------------------------------------------------------------
local motorCache = setmetatable({}, { __mode = "k" })
local activeJointTweens = setmetatable({}, { __mode = "k" })

local function buildMotorMap(model)
    local map = {}
    for _, d in ipairs(model:GetDescendants()) do
        if d:IsA("Motor6D") then
            map[d.Name] = d
            if not d:GetAttribute("BaseC0") then
                d:SetAttribute("BaseC0", d.C0)
            end
        end
    end
    motorCache[model] = map
    return map
end

local function getMotor(model, name)
    local map = motorCache[model]
    if not map then map = buildMotorMap(model) end
    local m = map[name]
    if m and m.Parent then return m end
    return nil
end

local skillBusy = setmetatable({}, { __mode = "k" })
local swingBusy = setmetatable({}, { __mode = "k" })

local function saveOriginalC0(towerModel)
    buildMotorMap(towerModel)
end

local function getBaseC0(motor)
    if not motor then return nil end
    local saved = motor:GetAttribute("BaseC0")
    if saved then return saved end
    motor:SetAttribute("BaseC0", motor.C0)
    return motor.C0
end

local function tweenNumber(duration, style, dir, onStep)
    local nv   = Instance.new("NumberValue")
    local conn = nv.Changed:Connect(onStep)
    local tw   = TweenService:Create(nv, TweenInfo.new(duration, style, dir), { Value = 1 })
    tw:Play()
    tw.Completed:Wait()
    conn:Disconnect()
    onStep(1)
    nv:Destroy()
end

local function tweenJoint(joint, cf, t, style, dir)
    if joint and joint.Parent and cf then
        local prev = activeJointTweens[joint]
        if prev then
            activeJointTweens[joint] = nil
            prev:Cancel()
            prev:Destroy()
        end
        local dur = (type(t) == "number" and t > 0) and t or 0.3
        local tw = TweenService:Create(joint, TweenInfo.new(dur, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), { C0 = cf })
        activeJointTweens[joint] = tw
        tw.Completed:Once(function()
            if activeJointTweens[joint] == tw then activeJointTweens[joint] = nil end
            tw:Destroy()
        end)
        tw:Play()
    end
end

local function playAttackSwing(model)
    local rs  = getMotor(model, "RightShoulder")
    local wst = getMotor(model, "Waist")
    if not rs or skillBusy[model] then return end

    swingBusy[model] = true
    task.delay(0.6, function() swingBusy[model] = nil end)

    local origRS  = getBaseC0(rs)
    local origWST = wst and getBaseC0(wst)

    local SWING_UP = origRS * CFrame.Angles(-math.rad(100), 0, math.rad(30))
    local SWING_DN = origRS * CFrame.Angles(math.rad(40),   0, -math.rad(10))

    tweenJoint(rs, SWING_UP, 0.12, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    if wst and origWST then
        tweenJoint(wst, origWST * CFrame.Angles(0, math.rad(25), 0), 0.12, Enum.EasingStyle.Quint)
    end
    task.delay(0.12, function()
        if not model.Parent or skillBusy[model] then return end
        tweenJoint(rs, SWING_DN, 0.18, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        task.delay(0.18, function()
            if not model.Parent or skillBusy[model] then return end
            tweenJoint(rs, origRS, 0.20, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out)
            if wst and origWST then
                tweenJoint(wst, origWST, 0.25, Enum.EasingStyle.Bounce)
            end
        end)
    end)
end

local function playCrimsonSkill(model, onImpact)
    local rs   = getMotor(model, "RightShoulder")
    local ls   = getMotor(model, "LeftShoulder")
    local wst  = getMotor(model, "Waist")
    local root = getMotor(model, "Root")
    if not (rs and root) then onImpact(); return end

    skillBusy[model] = true
    while swingBusy[model] do task.wait() end

    local oRS   = getBaseC0(rs)
    local oRoot = getBaseC0(root)
    local oLS   = ls  and getBaseC0(ls)
    local oWST  = wst and getBaseC0(wst)

    local ARMS_UP = CFrame.Angles(-math.rad(165), 0, 0)
    local ARMS_DN = CFrame.Angles( math.rad(15),  0, 0)

    pcall(function()
        -- 1) gio tay len + lon 1 vong tren khong
        tweenJoint(rs, oRS * ARMS_UP, 0.15, Enum.EasingStyle.Quad)
        if ls and oLS then tweenJoint(ls, oLS * ARMS_UP, 0.15, Enum.EasingStyle.Quad) end

        tweenNumber(0.4, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, function(a)
            if not root.Parent then return end
            local lift = math.sin(a * math.pi) * 3.5
            root.C0 = CFrame.new(0, lift, 0) * oRoot * CFrame.Angles(-a * math.pi * 2, 0, 0)
        end)
        root.C0 = oRoot

        -- 2) chem thang xuong
        tweenJoint(rs,  oRS * ARMS_DN, 0.1, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        if ls and oLS then tweenJoint(ls, oLS * ARMS_DN, 0.1, Enum.EasingStyle.Quint, Enum.EasingDirection.In) end
        if wst and oWST then tweenJoint(wst, oWST * CFrame.Angles(-math.rad(25), 0, 0), 0.1, Enum.EasingStyle.Quint, Enum.EasingDirection.In) end
        task.wait(0.1)
        onImpact()
        task.wait(0.35)

        -- 3) tro ve tu the cu
        tweenJoint(rs,  oRS, 0.25)
        if ls and oLS then tweenJoint(ls, oLS, 0.25) end
        if wst and oWST then tweenJoint(wst, oWST, 0.25) end
        task.wait(0.25)
    end)

    if model.Parent then
        rs.C0 = oRS
        if ls  and oLS  then ls.C0  = oLS  end
        if wst and oWST then wst.C0 = oWST end
        root.C0 = oRoot
    end
    skillBusy[model] = nil
end

local function playIceSkill(model, onImpact)
    local rs   = getMotor(model, "RightShoulder")
    local ls   = getMotor(model, "LeftShoulder")
    local wst  = getMotor(model, "Waist")
    local root = getMotor(model, "Root")
    if not rs then onImpact(); return end

    skillBusy[model] = true
    while swingBusy[model] do task.wait() end

    local oRS   = getBaseC0(rs)
    local oLS   = ls   and getBaseC0(ls)
    local oWST  = wst  and getBaseC0(wst)
    local oRoot = root and getBaseC0(root)

    pcall(function()
        -- 1) lay da: keo nam dam ra sau/len cao, ngua nguoi
        tweenJoint(rs,   oRS * CFrame.Angles(-math.rad(150), 0, math.rad(10)), 0.25, Enum.EasingStyle.Back)
        if ls and oLS then tweenJoint(ls, oLS * CFrame.Angles(math.rad(25), 0, -math.rad(10)), 0.25, Enum.EasingStyle.Back) end
        if wst and oWST then tweenJoint(wst, oWST * CFrame.Angles(math.rad(12), 0, 0), 0.25, Enum.EasingStyle.Back) end
        task.wait(0.25)

        -- 2) dam xuong dat (chi nghieng eo & tay, giu nguyen root.C0 de khong bi lun dat)
        tweenJoint(rs,   oRS * CFrame.Angles(-math.rad(15), 0, 0), 0.12, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        if wst and oWST then tweenJoint(wst, oWST * CFrame.Angles(-math.rad(35), 0, 0), 0.12, Enum.EasingStyle.Quint, Enum.EasingDirection.In) end
        task.wait(0.12)
        onImpact()
        task.wait(0.35)

        -- 3) dung day
        tweenJoint(rs,   oRS, 0.25)
        if ls and oLS then tweenJoint(ls, oLS, 0.25) end
        if wst and oWST then tweenJoint(wst, oWST, 0.25) end
        task.wait(0.25)
    end)

    if model.Parent then
        rs.C0 = oRS
        if ls   and oLS   then ls.C0   = oLS   end
        if wst  and oWST  then wst.C0  = oWST  end
        if root and oRoot then root.C0 = oRoot end
    end
    skillBusy[model] = nil
end

local function smoothLookAt(towerRoot, targetPos)
    if not towerRoot or not towerRoot.Parent then return end
    local origin = towerRoot.Position
    local flatTarget = Vector3.new(targetPos.X, origin.Y, targetPos.Z)
    local diff = flatTarget - origin
    if diff.Magnitude < 0.5 then return end
    local targetCF = CFrame.lookAt(origin, flatTarget)
    towerRoot.CFrame = towerRoot.CFrame:Lerp(targetCF, 0.35)
end

local function showSkillLabel(towerModel, skillName, color)
    local head = towerModel:FindFirstChild("Head")
    if not head then return end

    local bb = head:FindFirstChild("SkillLabel")
    if not bb then
        bb = Instance.new("BillboardGui")
        bb.Name           = "SkillLabel"
        bb.Size           = UDim2.new(0, 160, 0, 36)
        bb.StudsOffset    = Vector3.new(0, 3.5, 0)
        bb.AlwaysOnTop    = false
        bb.LightInfluence = 0
        bb.Parent         = head

        local lbl = Instance.new("TextLabel", bb)
        lbl.Name                  = "Label"
        lbl.Size                  = UDim2.new(1, 0, 1, 0)
        lbl.BackgroundTransparency= 1
        lbl.TextScaled            = true
        lbl.Font                  = Enum.Font.GothamBold
        lbl.TextStrokeTransparency= 0.3
        lbl.TextStrokeColor3      = Color3.new(0,0,0)
    end

    local lbl = bb:FindFirstChild("Label")
    if lbl then
        lbl.Text       = "✦ " .. skillName .. " ✦"
        lbl.TextColor3 = color
        bb.Enabled     = true
    end

    task.delay(2, function()
        if bb and bb.Parent then bb.Enabled = false end
    end)
end

------------------------------------------------------------------------
-- VFX SPAWN UTILITY (Huong VFX chuan theo huong xuat chieu cua nhan vat)
------------------------------------------------------------------------
local function spawnVFX(vfxName, pos, dir, fallbackColor, debrisTime)
    debrisTime = debrisTime or 2
    dir = dir or Vector3.new(0, 0, -1)
    if dir.Magnitude < 0.01 then dir = Vector3.new(0, 0, -1) end
    dir = Vector3.new(dir.X, 0, dir.Z).Unit

    local template = VFX:FindFirstChild(vfxName)
    if template then
        local clone = template:Clone()
        clone:SetAttribute("DeckRuntimeVFX", true)
        clone.Parent = VFXFolder

        local vfxCFrame
        if vfxName == "IceVFX" then
            -- IceVFX: cac gai bang moc nguoc voi LookVector goc (+Z thay vi -Z),
            -- can quay 180 do de moc xuoi theo dir, phong tu chan nhan vat toi quai.
            local spawnPos = Vector3.new(pos.X, pos.Y - 1, pos.Z) + dir * 10.75
            vfxCFrame = CFrame.lookAt(spawnPos, spawnPos + dir) * CFrame.Angles(0, math.pi, 0)
        elseif vfxName == "SlashVFX" then
            local spawnPos = pos + Vector3.new(0, 1.5, 0)
            vfxCFrame = CFrame.lookAt(spawnPos, spawnPos + dir)
        else
            local spawnPos = pos + Vector3.new(0, 1, 0)
            vfxCFrame = CFrame.lookAt(spawnPos, spawnPos + dir)
        end

        if clone:IsA("Model") and clone.PrimaryPart then
            clone:PivotTo(vfxCFrame)
        elseif clone:IsA("Model") then
            clone:PivotTo(vfxCFrame)
        elseif clone:IsA("BasePart") then
            clone.CFrame = vfxCFrame
        end

        for _, desc in ipairs(clone:GetDescendants()) do
            if desc:IsA("BasePart") then
                desc.Anchored   = true
                desc.CanCollide = false
                desc.CanQuery   = false
                desc.CanTouch   = false
                if desc.Name:lower():find("plane") or desc.Name:lower():find("box") or desc.Size.X > 18 or desc.Size.Z > 25 then
                    desc.Transparency = 1
                end
            elseif desc:IsA("ParticleEmitter") then
                desc.Enabled = true
                local emitCount = desc:GetAttribute("EmitCount") or 30
                task.spawn(function() desc:Emit(emitCount) end)
            elseif desc:IsA("Beam") or desc:IsA("Trail") then
                desc.Enabled = true
            elseif desc:IsA("PointLight") or desc:IsA("SpotLight") then
                desc.Enabled = true
            end
        end

        if clone:IsA("BasePart") then
            clone.Anchored   = true
            clone.CanCollide = false
            clone.CanQuery   = false
            clone.CanTouch   = false
        end

        Debris:AddItem(clone, debrisTime)
    end

    -- Sphere burst tai vi tri xuat chieu
    local burstPos = (vfxName == "IceVFX") and (pos + dir * 12 + Vector3.new(0, 1, 0)) or (pos + Vector3.new(0, 1.5, 0))
    local sphere = Instance.new("Part")
    sphere.Name         = "VFX_Burst"
    sphere.Shape        = Enum.PartType.Ball
    sphere.Size         = Vector3.new(1, 1, 1)
    sphere.Position     = burstPos
    sphere.Anchored     = true
    sphere.CanCollide   = false
    sphere.CanQuery     = false
    sphere.CanTouch     = false
    sphere.CastShadow   = false
    sphere.Material     = Enum.Material.Neon
    sphere.Color        = fallbackColor
    sphere.Transparency = 0.1
    sphere:SetAttribute("DeckRuntimeVFX", true)
    sphere.Parent       = VFXFolder

    local pl = Instance.new("PointLight", sphere)
    pl.Brightness = 5
    pl.Range      = 20
    pl.Color      = fallbackColor

    TweenService:Create(sphere,
        TweenInfo.new(0.5, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        { Size = Vector3.new(16, 16, 16), Transparency = 0.95 }
    ):Play()
    Debris:AddItem(sphere, 0.6)

    -- Ring
    local ring = Instance.new("Part")
    ring.Name       = "VFX_Ring"
    ring.Shape      = Enum.PartType.Cylinder
    ring.Size       = Vector3.new(0.3, 1, 1)
    ring.CFrame     = CFrame.new(burstPos) * CFrame.Angles(0, 0, math.rad(90))
    ring.Anchored   = true
    ring.CanCollide = false
    ring.CanQuery   = false
    ring.CanTouch   = false
    ring.CastShadow = false
    ring.Material   = Enum.Material.Neon
    ring.Color      = fallbackColor
    ring.Transparency = 0.2
    ring:SetAttribute("DeckRuntimeVFX", true)
    ring.Parent     = VFXFolder
    TweenService:Create(ring,
        TweenInfo.new(0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
        { Size = Vector3.new(0.3, 24, 24), Transparency = 1 }
    ):Play()
    Debris:AddItem(ring, 0.5)
end

------------------------------------------------------------------------
-- SKILL HANDLERS
------------------------------------------------------------------------
local function doIceSkill(towerModel, towerRoot, target, stats)
    local targetHRP = target:FindFirstChild("HumanoidRootPart")
    if not targetHRP then return end

    local origin = towerRoot.Position
    local tPos = targetHRP.Position
    local flatDir = Vector3.new(tPos.X - origin.X, 0, tPos.Z - origin.Z)
    if flatDir.Magnitude > 0.1 then
        flatDir = flatDir.Unit
        towerRoot.CFrame = CFrame.lookAt(origin, origin + flatDir)
    else
        flatDir = towerRoot.CFrame.LookVector
    end


    task.spawn(playIceSkill, towerModel, function()
        if towerModel.Parent ~= TowerFolder or towerModel:GetAttribute("DeckMatchId") ~= workspace:GetAttribute("DeckMatchId") then return end
        if targetHRP.Parent then
            tPos = targetHRP.Position
            local newDir = Vector3.new(tPos.X - origin.X, 0, tPos.Z - origin.Z)
            if newDir.Magnitude > 0.1 then flatDir = newDir.Unit end
        end
        towerRoot.CFrame = CFrame.lookAt(origin, origin + flatDir)

        spawnVFX("IceVFX", origin, flatDir, Color3.fromRGB(80, 200, 255), 2)
        RE_UnitSkillVFX:FireAllClients("IceHero", towerModel, CFrame.lookAt(tPos, tPos + flatDir),
            towerModel:GetAttribute("DeckMatchId"), workspace:GetServerTimeNow())

        for _, enemy in ipairs(findInRadius(tPos, stats.skillAoE)) do
            if isEnemy(enemy) then
                dealDamage(enemy, stats.skillDamage, towerModel)
                enemy:SetAttribute("SlowFactor", stats.skillSlow)
                enemy:SetAttribute("SlowUntil", os.clock() + 3)
            end
        end
    end)
end

local function doCrimsonSkill(towerModel, towerRoot, target, stats)
    local targetHRP = target:FindFirstChild("HumanoidRootPart")
    if not targetHRP then return end

    local origin = towerRoot.Position
    local tPos = targetHRP.Position
    local flatDir = Vector3.new(tPos.X - origin.X, 0, tPos.Z - origin.Z)
    if flatDir.Magnitude > 0.1 then
        flatDir = flatDir.Unit
        towerRoot.CFrame = CFrame.lookAt(origin, origin + flatDir)
    else
        flatDir = towerRoot.CFrame.LookVector
    end


    task.spawn(playCrimsonSkill, towerModel, function()
        if towerModel.Parent ~= TowerFolder or towerModel:GetAttribute("DeckMatchId") ~= workspace:GetAttribute("DeckMatchId") then return end
        if targetHRP.Parent then
            tPos = targetHRP.Position
            local newDir = Vector3.new(tPos.X - origin.X, 0, tPos.Z - origin.Z)
            if newDir.Magnitude > 0.1 then flatDir = newDir.Unit end
        end
        towerRoot.CFrame = CFrame.lookAt(origin, origin + flatDir)

        spawnVFX("SlashVFX", tPos, flatDir, Color3.fromRGB(200, 50, 255), 1.5)
        RE_UnitSkillVFX:FireAllClients("CrimsonHero", towerModel, CFrame.lookAt(tPos, tPos + flatDir),
            towerModel:GetAttribute("DeckMatchId"), workspace:GetServerTimeNow())

        for _, enemy in ipairs(findInRadius(tPos, stats.skillAoE)) do
            if isEnemy(enemy) then
                dealDamage(enemy, math.floor(stats.damage * stats.skillMult), towerModel)
            end
        end
    end)
end

------------------------------------------------------------------------
-- SETUP TOWER PARTS
------------------------------------------------------------------------
local function setupTowerParts(towerModel)
    saveOriginalC0(towerModel)
    for _, part in ipairs(towerModel:GetDescendants()) do
        if part:IsA("BasePart") then
            if part.Name == "HumanoidRootPart" then
                part.Anchored   = true
                part.CanCollide = true
            else
                part.Anchored   = false
                part.CanCollide = false
            end
        end
    end
    local h = towerModel:FindFirstChildOfClass("Humanoid")
    if h then
        h.PlatformStand = false
        h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
        h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
        h.AutoRotate     = false
        h.WalkSpeed      = 0
        h.JumpPower      = 0
    end
end

local function findTargetByMode(pos, range, mode)
    local best, bestScore
    local rangeSq = range * range
    for _, entry in ipairs(getEnemySnapshot()) do
        if entry.hum.Health > 0 and entry.model.Parent == EnemyFolder and entry.pp.Parent then
            local diff = entry.pp.Position - pos
            local distSq = diff.X * diff.X + diff.Y * diff.Y + diff.Z * diff.Z
            if distSq <= rangeSq then
                local score
                if mode == "Strongest" then
                    score = entry.hum.Health
                elseif mode == "First" or mode == "Last" then
                    local _, progress = EnemyMover.GetProgress(entry.model)
                    score = if mode == "First" then progress else -progress
                else
                    score = -math.sqrt(distSq)
                end
                if not bestScore or score > bestScore then
                    best, bestScore = entry.model, score
                end
            end
        end
    end
    return best
end

------------------------------------------------------------------------
-- COMBAT LOOP
------------------------------------------------------------------------
-- Shoulder offsets are relative to each rig's imported bind pose.
local skillPoses = {
    Broly = {{-0.85, -0.35, 0.48}, {-0.85, 0.35, -0.48}, {-1.55, 0, 0.1}, {-1.55, 0, -0.1}},
    Zuki = {{-2.1, 0.1, 0.45}, {-0.3, 0, -0.2}, {0.95, 0, 0.12}, {-0.45, 0, -0.2}},
    AllMight = {{0.7, 0, 0.35}, {-0.65, 0, -0.5}, {0.15, 0, 0.08}, {-0.7, 0, -0.1}},
    Xiao = {{-1.1, -0.42, 0.58}, {-0.82, 0.36, -0.46}, {0.92, 0.23, -0.46}, {0.45, -0.22, 0.38}},
    D4C = {{-0.65, -0.55, 0.8}, {-0.65, 0.55, -0.8}, {-1.18, 0.44, 0.38}, {-1.18, -0.44, -0.38}},
    KingCrimson = {{-0.38, 0.44, 0.9}, {-0.22, -0.4, -0.84}, {-1.36, -0.48, -0.21}, {-0.46, 0.22, -0.32}},
    Flame = {{-0.35, -0.75, 0.92}, {-0.78, 0.20, -0.44}, {-1.53, 0.25, -0.12}, {-0.29, 0.42, -0.68}},
}

local function sweepPurple(tower, matchId, frame, range, width, damage, launchAt, impactAt, fusionDistance)
    local hit = {}
    local halfWidth = width / 2
    local span = math.max(impactAt - launchAt, 1e-3)
    while tower.Parent == TowerFolder and workspace:GetAttribute("DeckMatchId") == matchId
        and workspace:GetAttribute("GamePhase") == "WaveActive" do
        local progress = math.clamp((workspace:GetServerTimeNow() - launchAt) / span, 0, 1)
        local front = fusionDistance + (range - fusionDistance) * progress
        for _, entry in ipairs(getEnemySnapshot()) do
            local enemy = entry.model
            if not hit[enemy] and entry.hum.Health > 0 and enemy.Parent == EnemyFolder and entry.pp.Parent then
                local point = frame:PointToObjectSpace(entry.pp.Position)
                local along = -point.Z
                -- Check [0, front] so oncoming enemies walking toward Broly/Gojo never tunnel past the wavefront
                -- while never hitting behind the tower or outside [0, range] x [-width/2, +width/2]; hit[enemy] prevents double hits.
                if along >= 0 and along <= front and math.abs(point.X) <= halfWidth then
                    hit[enemy] = true
                    applyDamage(entry.hum, damage, tower)
                end
            end
        end
        if progress >= 1 then return end
        RunService.Heartbeat:Wait()
    end
end

local function startCombatLoop(towerModel, unitName)
    local stats = TOWER_STATS[unitName]
    if not stats then return end

    local towerRoot = towerModel:FindFirstChild("HumanoidRootPart")
    if not towerRoot then return end

    local lastAttack = -math.huge
    local lastSkill = -math.huge
    local SKILL_CD   = 5
    local nextScan = os.clock() + math.random() * 0.08
    local purpleLockUntil = 0
    local indicatorTarget
    if unitName ~= "Gojo" then
        indicatorTarget = Instance.new("ObjectValue")
        indicatorTarget.Name = "AttackIndicatorTarget"
        indicatorTarget.Parent = towerModel
    end
    if (stats.skillVFX and not stats.leap) or stats.role == "Farm" then
        local waist = getMotor(towerModel, "RootJoint")
        if waist then
            local rest = getBaseC0(waist)
            local idle = TweenService:Create(waist, TweenInfo.new(1.25, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
                {C0 = rest * CFrame.Angles(0, 0, math.rad(1.6))})
            idle:Play()
            towerModel.Destroying:Once(function() idle:Destroy() end)
        end
    end

    if stats.role == "Farm" then return end
    local conn
    conn = RunService.Heartbeat:Connect(function()
        if not towerModel.Parent then conn:Disconnect(); return end
        towerRoot = towerModel:FindFirstChild("HumanoidRootPart")
        if not towerRoot then conn:Disconnect(); return end

        local curRange = towerModel:GetAttribute("Range") or stats.range
        local curDmg   = towerModel:GetAttribute("Damage") or stats.damage
        local curSPA   = towerModel:GetAttribute("SPA") or stats.attackRate
        local curMode  = towerModel:GetAttribute("TargetMode") or "First"

        local now = os.clock()
        if now < nextScan or now < purpleLockUntil or workspace:GetAttribute("GamePhase") ~= "WaveActive" then return end
        nextScan = now + 0.1
        local target = findTargetByMode(towerRoot.Position, curRange, curMode)
        if indicatorTarget and indicatorTarget.Value ~= target then indicatorTarget.Value = target end
        if not target then return end

        local tHRP = target:FindFirstChild("HumanoidRootPart")
        if not tHRP then return end

        smoothLookAt(towerRoot, tHRP.Position)

        local areaReady = now - lastSkill >= SKILL_CD
        if stats.castDelay then
            if now - lastAttack < curSPA then return end
            lastAttack = now
            local origin = towerRoot.Position
            local delta = tHRP.Position - origin
            local flat = Vector3.new(delta.X, 0, delta.Z)
            local direction = if flat.Magnitude > 0.01 then flat.Unit else towerRoot.CFrame.LookVector
            local frame = CFrame.lookAt(origin, origin + direction)
            towerRoot.CFrame = frame
            local targetPosition = tHRP.Position
            local matchId = towerModel:GetAttribute("DeckMatchId")
            local launchAt = workspace:GetServerTimeNow() + stats.castDelay
            local impact = CFrame.new(targetPosition - Vector3.yAxis * 2) * frame.Rotation
            local profile = skillPoses[stats.skillVFX]
            local right = getMotor(towerModel, "Right Shoulder")
            local left = getMotor(towerModel, "Left Shoulder")
            local function pose(joint, offset, duration)
                if joint and joint.Parent then
                    local base = getBaseC0(joint)
                    tweenJoint(joint, if offset then base * CFrame.Angles(table.unpack(offset)) else base, duration)
                end
            end
            pose(right, profile[1], if stats.leap then 0.4 else 0.2)
            pose(left, profile[2], 0.2)
            local function valid()
                return towerModel.Parent == TowerFolder
                    and workspace:GetAttribute("DeckMatchId") == matchId
                    and workspace:GetAttribute("GamePhase") == "WaveActive"
            end
            if stats.leap then
                local joint = getMotor(towerModel, "RootJoint")
                if not joint then return end
                local groundRay = RaycastParams.new()
                groundRay.RespectCanCollide = true
                local leapExclude = {TowerFolder, EnemyFolder, VFXFolder}
                local wpFolder = workspace:FindFirstChild("Waypoints")
                if wpFolder then table.insert(leapExclude, wpFolder) end
                for _, plr in ipairs(Players:GetPlayers()) do
                    if plr.Character then table.insert(leapExclude, plr.Character) end
                end
                groundRay.FilterDescendantsInstances = leapExclude
                local ground = workspace:Raycast(targetPosition + Vector3.yAxis * 12, -Vector3.yAxis * 34, groundRay)
                local center = if ground then ground.Position else Vector3.new(targetPosition.X, towerModel:GetPivot().Position.Y, targetPosition.Z)
                local rest = getBaseC0(joint)
                local landingRoot = center + Vector3.yAxis * (towerRoot.Position.Y - towerModel:GetPivot().Position.Y - 0.72)
                local offset = frame:VectorToObjectSpace(landingRoot - origin)
                local returnDuration = 0.7
                purpleLockUntil = now + stats.castDelay + stats.damageInterval * stats.damageTicks + returnDuration
                local start = workspace:GetServerTimeNow()
                local rightHip = getMotor(towerModel, "Right Hip")
                local leftHip = getMotor(towerModel, "Left Hip")
                pose(rightHip, {-0.34, 0, 0}, 0.32)
                pose(leftHip, {-0.34, 0, 0}, 0.32)
                task.spawn(function()
                    local struck = false
                    local launched = false
                    local tickIndex = 0
                    local impactTime
                    local returnStart
                    while joint.Parent and valid() do
                        local age = workspace:GetServerTimeNow() - start
                        local flight = math.clamp((age - 0.5) / (stats.castDelay - 0.5), 0, 1)
                        if flight > 0 and not launched then
                            launched = true
                            pose(right, {-1.6, 0, 0.22}, 0.26)
                            pose(rightHip, {0.26, 0, 0}, 0.25)
                            pose(leftHip, {-0.28, 0, 0}, 0.25)
                        end
                        local back = if returnStart then math.clamp((age - returnStart) / returnDuration, 0, 1) else 0
                        local lift = math.sin(math.pi * flight) * 7 + math.sin(math.pi * back) * 3
                        local crouch = if age < 0.5 then -0.55 * math.sin(math.pi * age / 0.5) else 0
                        joint.C0 = CFrame.new(offset * (flight * (1 - back)) + Vector3.yAxis * (lift + crouch))
                            * rest * CFrame.Angles(0, 0, math.rad(12) * flight * (1 - back))
                        if age >= stats.castDelay - 0.2 and not struck and not impactTime then
                            pose(right, profile[3], 0.17)
                            pose(left, profile[4], 0.17)
                            pose(rightHip, {-0.24, 0, 0}, 0.17)
                            pose(leftHip, {-0.24, 0, 0}, 0.17)
                            impactTime = start + stats.castDelay
                        end
                        if flight >= 1 and not struck then
                            struck = true
                            impactTime = workspace:GetServerTimeNow()
                            RE_UnitSkillVFX:FireAllClients(stats.skillVFX, towerModel, CFrame.new(center) * frame.Rotation,
                                matchId, impactTime, false)
                        end
                        if struck and tickIndex < stats.damageTicks
                            and workspace:GetServerTimeNow() >= impactTime + (tickIndex + 1) * stats.damageInterval then
                            tickIndex += 1
                            local liveDmg = towerModel:GetAttribute("Damage") or curDmg
                            local damage = math.floor(liveDmg * tickIndex / stats.damageTicks)
                                - math.floor(liveDmg * (tickIndex - 1) / stats.damageTicks)
                            if tickIndex == stats.damageTicks then returnStart = age end
                            local aoeSq = stats.skillAoE * stats.skillAoE
                            for _, entry in ipairs(getEnemySnapshot()) do
                                if entry.hum.Health > 0 and entry.model.Parent == EnemyFolder and entry.pp.Parent then
                                    local dx = entry.pp.Position.X - center.X
                                    local dz = entry.pp.Position.Z - center.Z
                                    if (dx * dx + dz * dz) <= aoeSq then
                                        applyDamage(entry.hum, damage, towerModel)
                                    end
                                end
                            end
                        end
                        if back >= 1 then break end
                        RunService.Heartbeat:Wait()
                    end
                    if joint.Parent then joint.C0 = rest end
                    pose(right, nil, 0.24)
                    pose(left, nil, 0.24)
                    pose(rightHip, nil, 0.24)
                    pose(leftHip, nil, 0.24)
                end)
                return
            end
            local line = if stats.travel then {frame = frame, range = curRange, travel = stats.travel} else nil
            RE_UnitSkillVFX:FireAllClients(stats.skillVFX, towerModel, impact, matchId, launchAt, false, nil, line)
            if stats.travel then purpleLockUntil = now + stats.castDelay + stats.travel end
            task.delay(math.max(0, stats.castDelay - 0.13), function()
                if valid() then pose(right, profile[3], 0.13); pose(left, profile[4], 0.13) end
            end)
            task.delay(stats.castDelay, function()
                if valid() then
                    local liveDmg = towerModel:GetAttribute("Damage") or curDmg
                    local liveRange = towerModel:GetAttribute("Range") or curRange
                    if stats.travel then
                        sweepPurple(towerModel, matchId, frame, liveRange, stats.lineWidth, liveDmg,
                            launchAt, launchAt + stats.travel, 0)
                    else
                        for _, enemy in ipairs(findInRadius(targetPosition, stats.skillAoE)) do
                            if enemy:GetAttribute("DeckMatchId") == matchId then dealDamage(enemy, liveDmg, towerModel) end
                        end
                    end
                end
                pose(right, nil, 0.22)
                pose(left, nil, 0.22)
            end)
            return
        end
        if stats.skillVFX then
            local isGojo = unitName == "Gojo"
            local hollowPurple = isGojo and (towerModel:GetAttribute("Level") or 0) >= stats.skillUnlockLevel
            local effectKind = if isGojo and not hollowPurple then "GojoImpact" else stats.skillVFX
            local impactDelay = if hollowPurple then 1.85 else 0.50
            if hollowPurple and now - lastAttack < impactDelay + 0.30 then return end
            if not areaReady and now - lastAttack < curSPA then return end
            if areaReady then lastSkill = now end
            do
                local targetPosition = tHRP.Position
                local targetFrame = CFrame.new(targetPosition - Vector3.new(0, 2, 0)) * towerRoot.CFrame.Rotation
                local matchId = towerModel:GetAttribute("DeckMatchId")
                local impactAt = workspace:GetServerTimeNow() + impactDelay
                local purpleLine
                lastAttack = now
                local profile = skillPoses[stats.skillVFX]
                local right = getMotor(towerModel, "Right Shoulder")
                local left = getMotor(towerModel, "Left Shoulder")
                local function shoulders(rightPose, leftPose, duration)
                    if right and right.Parent then tweenJoint(right, getBaseC0(right) * rightPose, duration) end
                    if left and left.Parent then tweenJoint(left, getBaseC0(left) * leftPose, duration) end
                end
                if hollowPurple then
                    local delta = targetPosition - towerRoot.Position
                    local flat = Vector3.new(delta.X, 0, delta.Z)
                    local direction = if flat.Magnitude > 0.05 then flat.Unit else towerRoot.CFrame.LookVector
                    local frame = CFrame.lookAt(towerRoot.Position, towerRoot.Position + direction)
                    towerRoot.CFrame = frame
                    local fusion = math.min(curRange * 0.25, 7)
                    purpleLine = {frame = frame, range = curRange, width = stats.purpleLineWidth, fusion = fusion}
                    purpleLockUntil = now + impactDelay
                    towerModel:SetAttribute("HollowPurpleAim", frame)
                    towerModel:SetAttribute("HollowPurpleRange", curRange)
                    shoulders(CFrame.Angles(-1.15, 0.3, 0.5), CFrame.identity, 0.26)
                    task.delay(0.4, function()
                        shoulders(CFrame.Angles(-1.15, 0.3, 0.5), CFrame.Angles(-1.15, -0.3, -0.5), 0.24)
                    end)
                    task.delay(0.8, function()
                        shoulders(CFrame.Angles(-1.1, -0.35, -0.26), CFrame.Angles(-1.1, 0.35, 0.26), 0.38)
                    end)
                    task.delay(1.45, function()
                        shoulders(CFrame.Angles(-1.52, 0, 0.08), CFrame.Angles(-0.7, 0, -0.15), 0.18)
                        sweepPurple(towerModel, matchId, frame, curRange, stats.purpleLineWidth,
                            if areaReady then stats.skillDamage else curDmg, impactAt - 0.40, impactAt, fusion)
                    end)
                elseif isGojo then
                    shoulders(CFrame.Angles(-0.7, 0.2, 0.45), CFrame.Angles(-0.32, 0, -0.2), 0.22)
                    task.delay(0.28, function()
                        shoulders(CFrame.Angles(-1.55, 0, 0.08), CFrame.Angles(-0.32, 0, -0.2), 0.16)
                    end)
                elseif profile then
                    shoulders(CFrame.Angles(table.unpack(profile[1])), CFrame.Angles(table.unpack(profile[2])), 0.27)
                    task.delay(0.31, function()
                        shoulders(CFrame.Angles(table.unpack(profile[3])), CFrame.Angles(table.unpack(profile[4])), 0.17)
                    end)
                end
                RE_UnitSkillVFX:FireAllClients(effectKind, towerModel, targetFrame, matchId,
                    impactAt, areaReady, if isGojo and not hollowPurple then tHRP else nil, purpleLine)
                task.delay(impactDelay, function()
                    if profile or isGojo then shoulders(CFrame.identity, CFrame.identity, 0.24) end
                    if hollowPurple then
                        towerModel:SetAttribute("HollowPurpleAim", nil)
                        towerModel:SetAttribute("HollowPurpleRange", nil)
                        return
                    end
                    if towerModel.Parent ~= TowerFolder or workspace:GetAttribute("DeckMatchId") ~= matchId
                        or workspace:GetAttribute("GamePhase") ~= "WaveActive" then return end
                    if not areaReady then
                        if isEnemy(target) and target:GetAttribute("DeckMatchId") == matchId then
                            dealDamage(target, curDmg, towerModel)
                        end
                        return
                    end
                    if isGojo and not hollowPurple and isEnemy(target) and target:GetAttribute("DeckMatchId") == matchId then
                        targetPosition = target.PrimaryPart.Position
                    end
                    for _, enemy in ipairs(EnemyFolder:GetChildren()) do
                        if isEnemy(enemy) and enemy:GetAttribute("DeckMatchId") == matchId
                            and (enemy.PrimaryPart.Position - targetPosition).Magnitude <= stats.skillAoE then
                            dealDamage(enemy, stats.skillDamage, towerModel)
                        end
                    end
                end)
            end
            return
        end

        if areaReady then
            lastSkill = now
            if unitName == "IceHero" then
                task.spawn(doIceSkill, towerModel, towerRoot, target, stats)
            elseif unitName == "CrimsonHero" then
                task.spawn(doCrimsonSkill, towerModel, towerRoot, target, stats)
            end
        end

        if now - lastAttack >= curSPA then
            lastAttack = now
            local origin = towerRoot.Position
            local tPos = tHRP.Position
            local flatDir = Vector3.new(tPos.X - origin.X, 0, tPos.Z - origin.Z)
            if flatDir.Magnitude > 0.1 then
                towerRoot.CFrame = CFrame.lookAt(origin, origin + flatDir.Unit)
            end
            dealDamage(target, curDmg, towerModel)
            task.spawn(playAttackSwing, towerModel)
        end
    end)
end

------------------------------------------------------------------------
-- SERVER: NHAN LENH DAT TOWER (ANTI-OVERLAP < 5 STUDS)
------------------------------------------------------------------------
local requestTimes = {}

local function mayAct(player, action, interval)
    local matchId = workspace:GetAttribute("DeckMatchId")
    local phase = workspace:GetAttribute("GamePhase")
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not PlacementRules.canAct(matchId, player:GetAttribute("DeckMatchId"), phase,
        root and root:IsA("BasePart") and root.Position or nil) then return false end
    local times = requestTimes[player]
    if not times then times = {}; requestTimes[player] = times end
    local now = os.clock()
    if times[action] and now - times[action] < interval then return false end
    times[action] = now
    return true
end

Players.PlayerRemoving:Connect(function(player)
    requestTimes[player] = nil
end)

local function tryPlaceTower(player, unitName, placeCFrame)
    if not mayAct(player, "Place", 0.20) then return "Unavailable" end
    if typeof(unitName) ~= "string" or typeof(placeCFrame) ~= "CFrame" then return "Invalid" end
    for _, component in ipairs({placeCFrame:GetComponents()}) do
        if component ~= component or math.abs(component) == math.huge then return "Invalid" end
    end
    local stats = TOWER_STATS[unitName]
    if not stats then return "Invalid" end
    if not UnitLoadout.contains(player:GetAttribute("DeckMatchLoadout"), unitName) then return "NotEquipped" end
    -- Keep validation, debit and publication synchronous across both placement remotes.
    local matchId = workspace:GetAttribute("DeckMatchId")
    local counts, total = PlacementRules.countHeroes(TowerFolder, player.UserId, matchId)
    local limitReason = PlacementRules.heroLimitReason(unitName, counts, total)
    if limitReason then
        if studioHeroLog then
            local balance = getYen(player)
            print(string.format("[HeroLimit] REJECTED: %s limit reached | Owner=%s DeckMatchId=%s Count=%d Yen=%s",
                unitName, tostring(player.UserId), matchId, counts[unitName] or 0,
                tostring(balance and balance.Value)))
        end
        return limitReason
    end
    local position = placeCFrame.Position
    local reason = PlacementRules.geometry(workspace, position, TowerFolder)
    if reason then return reason end
    local excluded = {player.Character, TowerFolder, EnemyFolder, VFXFolder}
    local waypoints = workspace:FindFirstChild("Waypoints")
    if waypoints then table.insert(excluded, waypoints) end
    local ground = PlacementRules.findGround(workspace, position, excluded)
    if not ground then return "Ground" end
    local look = placeCFrame.LookVector
    local yaw = math.atan2(-look.X, -look.Z)

    local template = Towers:FindFirstChild(unitName)
    if not PlacementRules.validTemplate(template) then return "Invalid" end
    local yen = getYen(player)
    if not yen or yen.Value < stats.price then return "Cash" end

    local clone = template:Clone()
    clone.Name = unitName .. "_" .. player.Name

    for _, s in ipairs(clone:GetDescendants()) do
        if s:IsA("Script") or s:IsA("LocalScript") then s:Destroy() end
    end

    clone:PivotTo(CFrame.new(ground) * CFrame.Angles(0, yaw, 0))
    setupTowerParts(clone)

    -- Set dynamic attributes for Inspector UI and Combat Loop
    clone:SetAttribute("Owner", player.UserId)
    clone:SetAttribute("DeckMatchId", matchId)
    clone:SetAttribute("UnitType", unitName)
    clone:SetAttribute("Level", 0)
    clone:SetAttribute("MaxLevel", stats.maxUpgrade or 8)
    clone:SetAttribute("Role", stats.role)
    clone:SetAttribute("Damage", stats.damage)
    clone:SetAttribute("Range", stats.range)
    clone:SetAttribute("SPA", stats.attackRate)
    clone:SetAttribute("InvestedCash", stats.price)
    clone:SetAttribute("TargetMode", "First")
    clone:SetAttribute("CritChance", 0)
    clone:SetAttribute("CritDamage", 50)
    clone:SetAttribute("AttackType", if stats.role == "Farm" then "FARM" elseif stats.indicatorShape == "Line" then "Line AOE" elseif stats.skillAoE and stats.skillAoE > 0 then "Circle AOE" else "Single Target")
    clone:SetAttribute("SkillName", stats.skillName or "None")

    if not spendYen(player, stats.price) then clone:Destroy(); return "Cash" end
    clone.Parent = TowerFolder
    print(string.format("[TowerServer] %s placed %s (-%d¥) at %s", player.Name, unitName, stats.price, tostring(placeCFrame.Position)))
    if studioHeroLog then
        print(string.format("[HeroLimit] %s: %d/%d | Owner=%s UnitType=%s DeckMatchId=%s Yen=%d",
            unitName, (counts[unitName] or 0) + 1, PlacementRules.heroLimit(unitName),
            tostring(clone:GetAttribute("Owner")), clone:GetAttribute("UnitType"), clone:GetAttribute("DeckMatchId"), yen.Value))
    end
    task.spawn(startCombatLoop, clone, unitName)
    ProgressionEvents.record(player, "unitPlaced", unitName)
    return "Placed"
end

local lastReplyAt = {}
Players.PlayerRemoving:Connect(function(player) lastReplyAt[player] = nil end)

local function placeTower(player, unitName, placeCFrame, requestId, requestMatchId)
    if requestId == nil then
        tryPlaceTower(player, unitName, placeCFrame)
        return
    end
    if typeof(requestId) ~= "number" or requestId < 1 or requestId > 2147483647 or requestId % 1 ~= 0 then return end
    local reason = if typeof(requestMatchId) == "string" and requestMatchId == workspace:GetAttribute("DeckMatchId")
        then tryPlaceTower(player, unitName, placeCFrame) else "Unavailable"
    local now = os.clock()
    if reason ~= "Placed" and now - (lastReplyAt[player] or -math.huge) < 0.20 then return end
    lastReplyAt[player] = now
    RE_PlacementResult:FireClient(player, requestId, reason)
end

RE_Place.OnServerEvent:Connect(placeTower)
RE_PlaceLegacy.OnServerEvent:Connect(placeTower)

------------------------------------------------------------------------
-- UPGRADE / SELL / TARGET MODE REMOTES
------------------------------------------------------------------------
local RE_Upgrade = Remotes:FindFirstChild("UpgradeUnit")
if not RE_Upgrade then
    RE_Upgrade = Instance.new("RemoteEvent")
    RE_Upgrade.Name = "UpgradeUnit"
    RE_Upgrade.Parent = Remotes
end

local RE_Sell = Remotes:FindFirstChild("SellUnit")
if not RE_Sell then
    RE_Sell = Instance.new("RemoteEvent")
    RE_Sell.Name = "SellUnit"
    RE_Sell.Parent = Remotes
end

local RE_SetTargetMode = Remotes:FindFirstChild("SetTargetMode")
if not RE_SetTargetMode then
    RE_SetTargetMode = Instance.new("RemoteEvent")
    RE_SetTargetMode.Name = "SetTargetMode"
    RE_SetTargetMode.Parent = Remotes
end

RE_Upgrade.OnServerEvent:Connect(function(player, towerModel)
    if typeof(towerModel) ~= "Instance" or not towerModel:IsA("Model") or towerModel.Parent ~= TowerFolder then return end
    local unitName = towerModel:GetAttribute("UnitType") or "IceHero"
    local function respond(result, cost, balance)
        RE_Upgrade:FireClient(player, towerModel, result, cost, balance)
    end
    if not mayAct(player, "Upgrade", 0.2) then respond("Unavailable"); return end
    if towerModel:GetAttribute("Owner") ~= player.UserId or towerModel:GetAttribute("DeckMatchId") ~= workspace:GetAttribute("DeckMatchId") then respond("NotOwner"); return end

    local currentLvl = towerModel:GetAttribute("Level") or 0
    local maxLvl = towerModel:GetAttribute("MaxLevel") or 8
    if currentLvl >= maxLvl then respond("Max"); return end

    local cost = UnitLoadout.upgradeCost(unitName, currentLvl)
    if not cost then return end

    if not spendYen(player, cost) then
        local balance = getYen(player)
        respond("Cash", cost, balance and balance.Value or 0)
        return
    end

    local newLvl = currentLvl + 1
    local currentDmg = towerModel:GetAttribute("Damage") or 30
    local currentRange = towerModel:GetAttribute("Range") or 22
    local currentSPA = towerModel:GetAttribute("SPA") or 1.2
    local invested = towerModel:GetAttribute("InvestedCash") or 500
    local stats = TOWER_STATS[unitName]
    if stats and stats.role == "Farm" then
        towerModel:SetAttribute("InvestedCash", invested + cost)
        towerModel:SetAttribute("Level", newLvl)
        ProgressionEvents.record(player, "unitUpgraded")
        return
    end

    local newDmg = math.floor(currentDmg * 1.38)
    local newRange = currentRange + 1.2
    local newSPA = math.max(stats and stats.minSPA or 0.4, math.floor((currentSPA - 0.05) * 100) / 100)

    towerModel:SetAttribute("Damage", newDmg)
    towerModel:SetAttribute("Range", newRange)
    towerModel:SetAttribute("SPA", newSPA)
    towerModel:SetAttribute("InvestedCash", invested + cost)
    if unitName == "Gojo" and newLvl == stats.skillUnlockLevel then
        towerModel:SetAttribute("SkillName", stats.evolvedSkillName)
        showSkillLabel(towerModel, "HOLLOW PURPLE UNLOCKED!", Color3.fromRGB(206, 143, 255))
    end
    towerModel:SetAttribute("Level", newLvl)
    ProgressionEvents.record(player, "unitUpgraded")
    respond("OK")

    print(string.format("[TowerServer] %s upgraded %s to Lv.%d (-%d¥)", player.Name, unitName, newLvl, cost))
end)

RE_Sell.OnServerEvent:Connect(function(player, towerModel)
    if not mayAct(player, "Sell", 0.25) then return end
    if typeof(towerModel) ~= "Instance" or not towerModel:IsA("Model") or towerModel.Parent ~= TowerFolder then return end
    if towerModel:GetAttribute("Owner") ~= player.UserId or towerModel:GetAttribute("DeckMatchId") ~= workspace:GetAttribute("DeckMatchId") then return end

    local invested = towerModel:GetAttribute("InvestedCash") or 500
    local refund = math.floor(invested * 0.7)
    addYen(player, refund)
    print(string.format("[TowerServer] %s sold %s (+%d¥ refund)", player.Name, towerModel.Name, refund))
    towerModel:Destroy()
end)

RE_SetTargetMode.OnServerEvent:Connect(function(player, towerModel, mode)
    if not mayAct(player, "Target", 0.15) then return end
    if typeof(towerModel) ~= "Instance" or not towerModel:IsA("Model") or towerModel.Parent ~= TowerFolder then return end
    if towerModel:GetAttribute("Owner") ~= player.UserId or towerModel:GetAttribute("DeckMatchId") ~= workspace:GetAttribute("DeckMatchId") then return end

    local validModes = { First = true, Last = true, Strongest = true, Closest = true }
    if typeof(mode) == "string" and validModes[mode] then
        towerModel:SetAttribute("TargetMode", mode)
    end
end)

print("[TowerServer] Tower Defense combat server systems online with Anti-Overlap!")
