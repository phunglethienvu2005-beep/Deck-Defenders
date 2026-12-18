local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Cinematic = {}
local profiles = {
    Rare = {duration = 2.6, stars = 2, color = Color3.fromRGB(97, 175, 255), layers = {"Portal"}},
    Epic = {duration = 3.7, stars = 3, color = Color3.fromRGB(185, 108, 255), layers = {"Portal", "Vortex"}},
    Legendary = {duration = 5.5, stars = 4, color = Color3.fromRGB(255, 210, 115), layers = {"Portal", "Star", "Shock"}},
    Mythic = {duration = 7.5, stars = 5, color = Color3.fromRGB(255, 100, 198), layers = {"Portal", "Rift", "Spiral", "Flash"}},
}
local featured = {
    IceHero = {pose = -0.30, effect = "Wind"},
    CrimsonHero = {pose = -0.70, effect = "Slash"},
    D4C = {pose = -0.55, effect = "D4C"},
    Xiao = {pose = -0.80, effect = "Xiao"},
    Shigeo = {pose = -0.20, effect = "Vortex"},
    Flame = {pose = -0.65, effect = "Fire"},
    KingCrimson = {pose = -0.45, effect = "KingCrimson"},
    Broly = {pose = -1.10, effect = "Broly", low = true},
    AllMight = {pose = -0.95, effect = "AllMight", drop = true, paired = "AllMightFireMegaExplosion"},
    Gojo = {pose = -0.58, effect = "Gojo/PURPLE", fusion = true},
    Zuki = {pose = -1.35, effect = "Zuki"},
}

local function asset(path)
    local item = ReplicatedStorage:FindFirstChild("ImportedUnitVFX")
    for _, name in string.split(path, "/") do item = item and item:FindFirstChild(name) end
    return item
end

local function safeClone(template)
    if not template or not template.Archivable then return nil end
    for _, child in template:GetDescendants() do
        if child:IsA("LuaSourceContainer") or child:IsA("RemoteEvent") or child:IsA("RemoteFunction") then
            return nil
        end
    end
    local copy = template:Clone()
    if copy then
        for _, child in copy:GetDescendants() do
            if child:IsA("Sound") then child.Playing = false end
        end
    end
    return copy
end

local function inert(part)
    part.Anchored = true
    part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
end

local function text(parent, value, y, height, color)
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Position, label.Size = UDim2.fromScale(.12, y), UDim2.fromScale(.76, height)
    label.Font, label.Text, label.TextScaled = Enum.Font.FredokaOne, value, true
    label.TextColor3, label.TextStrokeTransparency = color, .25
    label.Parent = parent
    return label
end

function Cinematic.play(entry, info, mode, finished)
    local player = Players.LocalPlayer
    local gui = player:FindFirstChildOfClass("PlayerGui")
    local camera = workspace.CurrentCamera
    local profile = profiles[info.rarity]
    local lobby = workspace:FindFirstChild("MainLobby")
    local prompt
    for _, candidate in CollectionService:GetTagged("DeckOfficialSummonPrompt") do
        if lobby and candidate:IsDescendantOf(lobby) and candidate.Parent:IsA("Attachment") then
            prompt = candidate
            break
        end
    end
    local towers = ReplicatedStorage:FindFirstChild("Towers")
    local rig = towers and safeClone(towers:FindFirstChild(entry.id))
    if not rig or not prompt or not profile or not gui or not camera then
        if rig then rig:Destroy() end
        return nil
    end

    local saved = {camera.CameraType, camera.CameraSubject, camera.CFrame, camera.FieldOfView, camera.Focus}
    local stage = Instance.new("Folder")
    stage.Name = "DeckSummonPresentation"
    rig.Parent = stage
    local screen = Instance.new("ScreenGui")
    screen.Name, screen.DisplayOrder, screen.IgnoreGuiInset = "DeckSummonCinematic", 500, true
    screen.ResetOnSpawn = false
    local connections, hidden, motions = {}, {}, {}
    local stopped = false
    local function stop()
        if stopped then return end
        stopped = true
        for _, connection in connections do connection:Disconnect() end
        for _, motion in motions do motion:Cancel() end
        stage:Destroy()
        screen:Destroy()
        if workspace.CurrentCamera == camera then
            camera.CFrame, camera.FieldOfView, camera.Focus = saved[3], saved[4], saved[5]
            if saved[2] and saved[2].Parent then camera.CameraSubject = saved[2] end
            camera.CameraType = saved[1]
        end
        for layer, enabled in hidden do if layer.Parent then layer.Enabled = enabled end end
        finished()
    end

    local ok, err = pcall(function()
        for _, layer in gui:GetChildren() do
            if layer:IsA("ScreenGui") and layer.Enabled then hidden[layer] = true; layer.Enabled = false end
        end
        local shade = Instance.new("Frame")
        shade.Size, shade.BackgroundColor3 = UDim2.fromScale(1, 1), Color3.fromRGB(9, 6, 19)
        shade.BackgroundTransparency = 0
        shade.Parent = screen
        local portrait = Instance.new("ViewportFrame")
        portrait.Name = "CinematicPortrait"
        portrait.Position, portrait.Size = UDim2.fromScale(.27, .13), UDim2.fromScale(.46, .57)
        portrait.BackgroundTransparency = 1
        portrait.Ambient = Color3.fromRGB(162, 151, 184)
        portrait.LightColor = profile.color:Lerp(Color3.new(1, 1, 1), .70)
        portrait.LightDirection = Vector3.new(-.8, -.8, -.6)
        portrait.Parent = shade
        local portraitCamera = Instance.new("Camera")
        portraitCamera.FieldOfView = 38
        portraitCamera.Parent = portrait
        portrait.CurrentCamera = portraitCamera
        portrait.Visible = false
        local header = text(shade, "DIMENSIONAL AWAKENING", .065, .038, profile.color)
        local rarity = text(shade, string.upper(info.rarity), .70, .055, profile.color)
        local name = text(shade, info.name, .757, .073, Color3.new(1, 1, 1))
        local detail = text(shade, entry.detail, .83, .04, profile.color)
        local stars = text(shade, string.rep("★", profile.stars), .872, .037, profile.color)
        local reveal = {rarity, name, detail, stars}
        for _, label in reveal do label.TextTransparency, label.TextStrokeTransparency = 1, 1 end
        local skip = Instance.new("TextButton")
        skip.Name, skip.Text, skip.Font, skip.TextScaled = "SkipCinematic", "SKIP", Enum.Font.FredokaOne, true
        skip.Size, skip.Position = UDim2.fromScale(.14, .065), UDim2.fromScale(.81, .90)
        skip.TextColor3, skip.BackgroundColor3 = Color3.new(1, 1, 1), Color3.fromRGB(51, 31, 79)
        skip.Parent = shade
        local corner = Instance.new("UICorner")
        corner.Parent = skip
        screen.Parent = gui

        local stageHint = prompt.Parent.WorldPosition + Vector3.new(0, 0, .7)
        local surfaceRay = RaycastParams.new()
        surfaceRay.FilterType = Enum.RaycastFilterType.Include
        surfaceRay.FilterDescendantsInstances = {lobby}
        surfaceRay.RespectCanCollide = true
        local surface = workspace:Raycast(stageHint + Vector3.yAxis * 3, -Vector3.yAxis * 12, surfaceRay)
        if not surface or surface.Normal.Y < .7 then error("Summon platform ground unavailable") end
        local center = surface.Position + Vector3.yAxis * .025
        local intro = featured[entry.id] or {pose = -.4}
        local rigPivot = rig:GetPivot()
        local box, size = rig:GetBoundingBox()
        local footOffset = box.Position.Y - size.Y * .5 - rigPivot.Position.Y
        local height = math.clamp(size.Y, 2.5, 8)
        local stand = CFrame.lookAt(center - Vector3.yAxis * footOffset, center - Vector3.yAxis * footOffset - Vector3.zAxis)
        local parts = {}
        local shoulders = {}
        local root = rig:FindFirstChild("HumanoidRootPart")
        for _, object in rig:GetDescendants() do
            if object:IsA("BasePart") then
                parts[object] = object.LocalTransparencyModifier
                inert(object)
                object.Anchored = not root or object == root
                object.LocalTransparencyModifier = 1
            elseif object:IsA("Motor6D") and object.Name:lower():find("shoulder", 1, true) then
                shoulders[object] = object.C0
            elseif object:IsA("ParticleEmitter") or object:IsA("Trail") or object:IsA("Beam") then
                object.Enabled = false
            end
        end
        rig:PivotTo(stand)
        stage.Parent = workspace
        local emitterHost = Instance.new("Part")
        emitterHost.Transparency = 1
        emitterHost.Size = Vector3.one
        emitterHost.CFrame = CFrame.new(center)
        inert(emitterHost)
        emitterHost.Parent = stage

        local function effect(path, position, isBurst)
            local copy = safeClone(asset(path))
            if not copy then return end
            if copy:IsA("ParticleEmitter") then
                local anchor = Instance.new("Attachment")
                anchor.Position = emitterHost.CFrame:PointToObjectSpace(position)
                anchor.Parent = emitterHost
                copy.Enabled = false
                copy.Parent = anchor
                copy:Emit(math.clamp(copy:GetAttribute("EmitCount") or (if isBurst then 12 else 6), 1, 30))
            elseif copy:IsA("PVInstance") then
                for _, object in copy:GetDescendants() do if object:IsA("BasePart") then inert(object) end end
                if copy:IsA("BasePart") then inert(copy) end
                local rotation = copy:GetPivot().Rotation
                if path == "AllMight" then
                    local lowest = 0
                    for _, d in copy:GetDescendants() do
                        if d:IsA("Attachment") then lowest = math.min(lowest, copy:GetPivot():PointToObjectSpace(d.WorldPosition).Y) end
                    end
                    position += Vector3.yAxis * -lowest
                    rotation = CFrame.identity
                end
                copy:PivotTo(CFrame.new(position) * rotation)
                copy.Parent = stage
                for _, object in copy:GetDescendants() do
                    if object:IsA("ParticleEmitter") then
                        object.Enabled = false
                        object:Emit(math.clamp(object:GetAttribute("EmitCount") or 5, 1, if intro.paired then 12 else 25))
                    elseif object:IsA("Sound") and isBurst then object:Play() end
                end
                return copy
            else
                copy:Destroy()
            end
        end

        local rays = RaycastParams.new()
        rays.FilterDescendantsInstances = {player.Character, stage}
        rays.RespectCanCollide = true
        local total = profile.duration * (if mode == "Short" then .62 else 1)
        local elapsed, step, revealStarted = 0, 0, false
        local streamReady = not workspace.StreamingEnabled
        if not streamReady then
            task.spawn(function()
                local loaded = pcall(function() player:RequestStreamAroundAsync(center, 2) end)
                if not stopped then streamReady = loaded end
            end)
        end
        local streamWait = 0
        local red, blue
        local function usePortraitFallback()
            local world = Instance.new("WorldModel")
            world.Parent = portrait
            rig.Parent = world
            portrait.Visible = true
        end
        camera.CameraType = Enum.CameraType.Scriptable
        local function update(delta)
            if not streamReady and streamWait < 2 then
                streamWait += delta
                return
            end
            if not streamReady and rig.Parent == stage then usePortraitFallback() end
            elapsed += delta
            local t = math.clamp(elapsed / total, 0, 1)
            local focus = center + Vector3.yAxis * (height * (if t < .73 then .51 else .59))
            local angle = (t - .5) * (if mode == "Short" then .27 else .66)
            -- Keep the camera above the stairs and in front of the blue platform.
            local distance = math.clamp(height * 4.8, 14, 28) - 3 * math.sin(t * math.pi)
            local offset = Vector3.new(math.sin(angle) * distance, if intro.low then 3.4 else 4.7, -math.cos(angle) * distance)
            local hit = workspace:Raycast(focus, offset, rays)
            local position = if hit and hit.Distance > height * 1.65 then hit.Position - offset.Unit * .55 else focus + offset
            camera.CFrame = CFrame.lookAt(position, focus)
            camera.FieldOfView, camera.Focus = 34 + 9 * (1 - t), CFrame.new(focus)
            shade.BackgroundTransparency = math.clamp(.67 + t * 3, .67, .94)
            if t > .12 and step == 0 then
                step = 1
                local layers = if mode == "Short" then 1 else #profile.layers
                for index = 1, layers do effect(profile.layers[index], center, false) end
                if intro.fusion then
                    red = effect("Gojo/Red", center + Vector3.new(3.4, 2.5, 3), false)
                    blue = effect("Gojo/Blue", center + Vector3.new(-3.4, 2.5, 3), false)
                end
            end
            if intro.fusion and step == 1 then
                local gap = 3.4 * (1 - math.clamp((t - .19) / .34, 0, 1))
                if red then red:PivotTo(CFrame.new(center + Vector3.new(gap, 2.5, 3)) * red:GetPivot().Rotation) end
                if blue then blue:PivotTo(CFrame.new(center + Vector3.new(-gap, 2.5, 3)) * blue:GetPivot().Rotation) end
            end
            local breakAt = if intro.fusion then .53 else .45
            if t > breakAt and step == 1 then
                step = 2
                if red then red:Destroy() end
                if blue then blue:Destroy() end
                local strike = if intro.drop then center else center + Vector3.zAxis * 2.8
                if intro.effect then effect(intro.effect, strike, true) end
                if intro.paired then effect(intro.paired, strike, true) end
            end
            local exposure = math.clamp((t - .38) / .22, 0, 1)
            local lift = if intro.drop then math.max(0, 1 - (t - .31) / .13) * 7 else (1 - exposure) * .45
            rig:PivotTo(stand + Vector3.yAxis * lift)
            local portraitDistance = height * (1.95 + .3 * math.cos(t * math.pi))
            portraitCamera.CFrame = CFrame.lookAt(
                focus + Vector3.new(math.sin(angle) * portraitDistance, height * .12, -math.cos(angle) * portraitDistance),
                focus
            )
            for part, original in parts do part.LocalTransparencyModifier = 1 - exposure * (1 - original) end
            for motor, rest in shoulders do
                motor.C0 = rest * CFrame.Angles(intro.pose * math.sin(exposure * math.pi * .7), 0, 0)
            end
            if t > .64 and not revealStarted then
                revealStarted = true
                for _, label in reveal do
                    local motion = TweenService:Create(label, TweenInfo.new(.27), {TextTransparency = 0, TextStrokeTransparency = .3})
                    table.insert(motions, motion)
                    motion:Play()
                end
                header.Text = "SUMMON RESULT"
            end
            if t >= 1 then stop() end
        end
        table.insert(connections, skip.Activated:Connect(stop))
        table.insert(connections, player.CharacterRemoving:Connect(stop))
        table.insert(connections, player:GetAttributeChangedSignal("DeckMatchId"):Connect(function()
            if player:GetAttribute("DeckMatchId") then stop() end
        end))
        table.insert(connections, workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(stop))
        table.insert(connections, RunService.RenderStepped:Connect(function(delta)
            local success, message = pcall(update, delta)
            if not success then warn("[SummonCinematic]", message); stop() end
        end))
    end)
    if not ok then warn("[SummonCinematic]", err); stop(); return nil end
    return stop
end

return Cinematic
