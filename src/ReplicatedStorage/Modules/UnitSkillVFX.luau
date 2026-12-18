local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local AssetService = game:GetService("AssetService")
local VFX = {}

local function part(parent, color, size, frame, transparency)
    local p = Instance.new("Part")
    p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
    p.Material, p.Color, p.Size, p.CFrame, p.Transparency = Enum.Material.Neon, color, size, frame, transparency
    p.Parent = parent
    return p
end

local function motion(p, seconds, options)
    TweenService:Create(p, TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), options):Play()
end

local function sweep(parent, frame, colors, radius, span, width, lifetime, expansion)
    local anchor = part(parent, colors[1], Vector3.one * 0.1, frame, 1)
    local segments = math.ceil(span / (math.pi / 2))
    local step = span / segments
    local attachments = {}
    for index = 0, segments do
        local angle = index * step - span / 2
        local position = Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius
        local attachment = Instance.new("Attachment")
        attachment.Position = position
        attachment.Axis = Vector3.new(-math.sin(angle), 0, math.cos(angle))
        attachment.SecondaryAxis = Vector3.yAxis
        attachment.Parent = anchor
        table.insert(attachments, attachment)
        motion(attachment, lifetime, {Position = position * expansion})
    end
    local handle = radius * 4 / 3 * math.tan(step / 4)
    for index = 1, segments do
        local beam = Instance.new("Beam")
        beam.Name = "EnergySweep"
        beam.Attachment0, beam.Attachment1 = attachments[index], attachments[index + 1]
        beam.Color = ColorSequence.new(colors[1], colors[2])
        beam.LightEmission, beam.FaceCamera, beam.Segments = 0.85, true, 10
        beam.CurveSize0, beam.CurveSize1 = handle, handle
        beam.Width0 = width * (0.35 + 0.65 * math.sin((index - 1) / segments * math.pi))
        beam.Width1 = width * (0.35 + 0.65 * math.sin(index / segments * math.pi))
        beam.Parent = anchor
        motion(beam, lifetime, {Width0 = 0, Width1 = 0, CurveSize0 = handle * expansion, CurveSize1 = handle * expansion})
    end
end

local function arc(parent, transform, color, radius, thickness, segments, span, life, expand)
    local step = span / segments
    for i = 1, segments do
        local angle = (i - 0.5) * step - span / 2
        local ray = transform * CFrame.Angles(0, angle, 0)
        local p = part(parent, color, Vector3.new(radius * step * 1.1, thickness, thickness * 1.35),
            ray * CFrame.new(0, 0, -radius), 0.12 + 0.42 * math.abs(angle) / (span / 2))
        motion(p, life, {CFrame = ray * CFrame.new(0, 0, -radius * expand), Transparency = 1,
            Size = p.Size * Vector3.new(expand, 0.3, 0.3)})
    end
end

local function rays(parent, frame, color, count, radius, life, lift)
    for i = 1, count do
        local angle = i * math.pi * 2 / count
        local direction = Vector3.new(math.sin(angle), lift + (i % 3) * 0.16, math.cos(angle)).Unit
        local origin = frame.Position + direction * radius * 0.15
        local heading = CFrame.lookAt(origin, origin + direction)
        local p = part(parent, color, Vector3.new(0.08, 0.08, radius * (0.11 + i % 3 * 0.06)), heading, 0.12)
        motion(p, life, {CFrame = heading + direction * radius, Transparency = 1})
    end
end

local function core(parent, frame, color, radius, life)
    local p = part(parent, color, Vector3.one * radius * 0.24, frame, 0.33)
    p.Shape = Enum.PartType.Ball
    motion(p, life, {Size = Vector3.one * radius * 1.5, Transparency = 1})
end

-- One local, double-sided blade mesh and one hand-shaped RGBA texture shared by Xiao casts.
local jadeBlade
local function prepareJadeBlade()
    local mesh, image
    local ok, result = pcall(function()
        mesh = assert(AssetService:CreateEditableMesh(), "EditableMesh budget unavailable")
        image = assert(AssetService:CreateEditableImage({Size = Vector2.new(128, 32)}), "EditableImage budget unavailable")
        local pixels = buffer.create(128 * 32 * 4)
        for y = 0, 31 do
            for x = 0, 127 do
                local u, v = x / 127, y / 31
                local white = math.exp(-((v - 0.73) / 0.18)^2)
                local filament = 0.5 + 0.5 * math.sin(u * 43 + v * 53 + math.sin(u * 17) * 2)
                local alpha = math.sin(math.pi * u)^0.26 * math.sin(math.pi * v)^0.32 * (0.79 + 0.21 * filament)
                local i = (y * 128 + x) * 4
                buffer.writeu8(pixels, i, math.floor(12 + 232 * white))
                buffer.writeu8(pixels, i + 1, math.floor(125 + 127 * white))
                buffer.writeu8(pixels, i + 2, math.floor(101 + 150 * white))
                buffer.writeu8(pixels, i + 3, math.floor(alpha * 255))
            end
        end
        image:WritePixelsBuffer(Vector2.zero, Vector2.new(128, 32), pixels)
        local previous
        for i = 0, 32 do
            local u = i / 32
            local angle = -1.9 + 3.5 * u
            local width = 0.035 + math.sin(math.pi * u)^0.9 * (0.44 + u * 0.18)
            local direction = Vector3.new(math.cos(angle), 0, math.sin(angle))
            local roll = math.sin(u * math.pi) * 0.19
            local inner = mesh:AddVertex(direction * (1 - width) + Vector3.yAxis * roll)
            local outer = mesh:AddVertex(direction * (1 + 0.07 * u) - Vector3.yAxis * roll)
            local low, high = mesh:AddUV(Vector2.new(u, 0)), mesh:AddUV(Vector2.new(u, 1))
            if previous then
                local face = mesh:AddTriangle(previous[1], inner, previous[2])
                mesh:SetFaceUVs(face, {previous[3], low, previous[4]})
                face = mesh:AddTriangle(previous[2], inner, outer)
                mesh:SetFaceUVs(face, {previous[4], low, high})
            end
            previous = {inner, outer, low, high}
        end
        local blade = AssetService:CreateMeshPartAsync(Content.fromObject(mesh))
        blade.Name = "JadeSlashMesh"
        blade.TextureContent = Content.fromObject(image)
        blade.DoubleSided = true
        blade.Material = Enum.Material.Neon
        blade.Anchored, blade.CanCollide, blade.CanTouch, blade.CanQuery, blade.CastShadow = true, false, false, false, false
        return blade
    end)
    if ok then
        jadeBlade = result
    else
        if image then image:Destroy() end
        if mesh then mesh:Destroy() end
        warn("[JadePlunge] Stylized mesh unavailable, using curved beam: " .. tostring(result))
    end
end



local function castJadeBlade(parent, frame, size, duration, finish, color)
    if not jadeBlade then
        sweep(parent, finish, {color, Color3.fromRGB(222, 255, 240)}, size, 3.5, 0.38, duration, 1.24)
        return
    end
    local blade = jadeBlade:Clone()
    local nativeSize = blade.Size
    blade.Size, blade.Color, blade.CFrame = nativeSize * size, color, frame
    blade.Transparency = 0
    blade.Parent = parent
    motion(blade, duration, {CFrame = finish, Size = nativeSize * size * 1.32})
    TweenService:Create(blade, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
        {Transparency = 1}):Play()
end

function VFX.xiaoPhase(parent, phase, origin, target, options)
    options = options or {}
    local scale = math.clamp(options.scale or 1, 0.4, 1.6)
    local life = math.clamp(options.lifetime or 0.65, 0.2, 1.4)
    local jade = options.color or Color3.fromRGB(39, 242, 193)
    local phaseFolder = Instance.new("Folder")
    phaseFolder.Name = phase
    phaseFolder.Parent = parent
    if phase == "Attack" then
        local strike = target * CFrame.new(0, 1.85, 0) * CFrame.Angles(0.35, 0.64, 1.17)
        local launch = CFrame.new(origin.Position:Lerp(strike.Position, 0.30)) * strike.Rotation
        castJadeBlade(phaseFolder, launch, 4.25 * scale, options.travelTime or 0.19, strike, Color3.new(1, 1, 1))
    elseif phase == "Impact" then
        local edge = target * CFrame.new(0, 0.26, -0.4) * CFrame.Angles(0.08, 1.38, 0.05)
        castJadeBlade(phaseFolder, edge, 5.15 * scale, 0.42, edge * CFrame.new(0, 0.15, -2), Color3.new(1, 1, 1))
        local rising = target * CFrame.new(0, 0.6, 0) * CFrame.Angles(0.75, -0.65, 0.26)
        castJadeBlade(phaseFolder, rising, 2.75 * scale, 0.35, rising * CFrame.new(0, 1.25, 0), jade:Lerp(Color3.new(1, 1, 1), 0.72))
    end
    task.delay(life + 0.04, function() if phaseFolder.Parent then phaseFolder:Destroy() end end)
    return phaseFolder
end

local designs = {
    IceHero = {Color3.fromRGB(128, 225, 255), Color3.fromRGB(42, 118, 223)},
    CrimsonHero = {Color3.fromRGB(255, 95, 32), Color3.fromRGB(255, 215, 106)},
    D4C = {Color3.fromRGB(178, 80, 255), Color3.fromRGB(255, 147, 227)},
    KingCrimson = {Color3.fromRGB(240, 30, 67), Color3.fromRGB(75, 8, 26)},
}
local pale = Color3.fromRGB(248, 233, 255)
local tau = math.pi * 2
local jade = Color3.fromRGB(39, 242, 193)
local activeLights = 0

local function sparks(anchor, tint, count, speed, inward)
    local emitter = Instance.new("ParticleEmitter")
    emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
    emitter.Rate = 0
    emitter.Color = ColorSequence.new(pale, tint)
    emitter.LightEmission = 1
    emitter.Lifetime = NumberRange.new(0.18, 0.48)
    emitter.Speed = NumberRange.new(speed * 0.55, speed)
    emitter.SpreadAngle = Vector2.new(180, 180)
    emitter.Size = NumberSequence.new(0.24, 0)
    emitter.Transparency = NumberSequence.new(0.12, 1)
    emitter.Acceleration = Vector3.new(0, inward and 5 or -18, 0)
    emitter.Parent = anchor
    emitter:Emit(count)
end

local function flare(anchor, tint, brightness, duration)
    if activeLights >= 4 then return end
    local light = Instance.new("PointLight")
    activeLights += 1
    light.Destroying:Once(function() activeLights -= 1 end)
    light.Color, light.Brightness, light.Range = tint, brightness, 9
    light.Parent = anchor
    motion(light, duration, {Brightness = 0})
end

local ribbon

local function contactGeometry(kind, fx, anchor, target, tint, accent, detail)
    local count = math.floor(12 * detail)
    local vertical = kind == "D4C" or kind == "KingCrimson"
    local plane = CFrame.new(target.Position) * target.Rotation
    for i = 1, count do
        local angle = i * 2.399963
        local radial = Vector3.new(math.cos(angle), 0, math.sin(angle))
        local offset = radial * (0.55 + 0.21 * (i % 4))
        local rise = 0.55 + 0.42 * (i % 4)
        local shard = Instance.new("WedgePart")
        shard.Name = "ImpactFragment"
        shard.Anchored, shard.CanCollide, shard.CanQuery, shard.CanTouch, shard.CastShadow = true, false, false, false, false
        shard.Material = if kind == "IceHero" then Enum.Material.Glass else Enum.Material.SmoothPlastic
        shard.Color = if i % 3 == 0 then pale elseif i % 2 == 0 then accent else tint
        shard.Transparency = 0.12
        shard.Size = Vector3.new(0.09, 0.25 + rise * 0.25, 0.14 + rise * 0.2)
        shard.CFrame = plane * CFrame.new(offset + Vector3.yAxis * rise) * CFrame.Angles(angle, -angle * 2, 0.7)
        shard.Parent = fx
        local drift = plane:VectorToWorldSpace(radial * 2.4 + Vector3.yAxis * (vertical and 1.4 or 0.7))
        motion(shard, 0.34 + i % 3 * 0.04, {
            CFrame = (shard.CFrame + drift) * CFrame.Angles(1.1, angle, 0.6),
            Size = shard.Size * 0.32,
            Transparency = 1,
        })
    end
    if kind == "CrimsonHero" then
        local slash = plane * CFrame.new(0, 0.45, 0) * CFrame.Angles(0.35, 0, 0.95)
        sweep(fx, slash, {tint, Color3.fromRGB(154, 28, 12)}, 2.65, 4, 0.68, 0.28, 1.35)
        sweep(fx, slash, {pale, accent}, 2.63, 3.6, 0.22, 0.22, 1.35)
    elseif kind == "D4C" or kind == "KingCrimson" then
        -- Short, uneven breaks in the energy plane frame the point of contact.
        for i = 1, 3 do
            local side = i % 2 == 0 and -1 or 1
            local tip = plane:VectorToWorldSpace(Vector3.new(side * (1 + i * 0.55), i * 0.48, -0.6))
            ribbon(anchor, tip * 0.18, tip, i == 2 and pale or tint, side * 0.32, 0.28, 0.23)
        end
    end
end

ribbon = function(anchor, startPoint, endPoint, tint, bend, width, duration)
    local a, b = Instance.new("Attachment"), Instance.new("Attachment")
    a.Position, b.Position = startPoint, endPoint
    a.Parent, b.Parent = anchor, anchor
    local beam = Instance.new("Beam")
    beam.Attachment0, beam.Attachment1 = a, b
    beam.FaceCamera, beam.LightEmission, beam.Segments = true, 1, 12
    beam.CurveSize0, beam.CurveSize1 = bend, -bend * 0.7
    beam.Color = ColorSequence.new(pale, tint)
    beam.Width0, beam.Width1 = width, width * 0.16
    beam.Parent = anchor
    motion(beam, duration, {Width0 = 0, Width1 = 0})
end

local function layeredPhase(kind, parent, phase, root, rig, target, options)
    local palette = designs[kind]
    local tint, accent = jade, Color3.fromRGB(15, 114, 138)
    if palette then tint, accent = palette[1], palette[2] end
    local detail = math.clamp(options and options.detail or 1, 0.4, 1)
    local scale = math.clamp(root.Size.Y / 1.12, 0.75, 1.25)
    local spear = kind == "Xiao" and rig:FindFirstChild("xiaospear", true)
    local source = if spear and spear:IsA("BasePart") then spear.Position else (root.CFrame * CFrame.new(0.55 * scale, 0.45 * scale, -0.8 * scale)).Position
    local destination = target.Position + Vector3.new(0, 0.9, 0)
    local fx = Instance.new("Folder")
    fx.Name, fx.Parent = phase, parent
    local position = if phase == "Charge" then source else destination
    local anchor = part(fx, tint, Vector3.one * 0.2, CFrame.new(position), 1)
    if phase == "Charge" then
        sparks(anchor, tint, math.floor(20 * detail), 7, true)
        flare(anchor, tint, 1.4, 0.25)
        if kind == "Xiao" then
            local wind = CFrame.new(source) * root.CFrame.Rotation * CFrame.Angles(0.8, 0, 0.5)
            castJadeBlade(fx, wind, 2.15, 0.26, wind * CFrame.Angles(0, 1.5, -0.35), pale)
            task.delay(0.58, function() fx:Destroy() end)
            return
        end
        for i = 1, 3 do
            local angle = i * tau / 3
            local offset = Vector3.new(math.cos(angle), 0.65, math.sin(angle)) * scale
            ribbon(anchor, offset, -offset, i == 2 and accent or tint, 1.1 * scale, 0.32, 0.28)
        end
    elseif phase == "Travel" then
        local offset = destination - source
        if offset.Magnitude > 0.05 then
            local heading = CFrame.lookAt(source, destination)
            local bolt = part(fx, tint, Vector3.new(0.18, 0.18, 0.7), heading, 0.18)
            local a, b = Instance.new("Attachment"), Instance.new("Attachment")
            a.Position, b.Position = Vector3.new(-0.31, 0.12, 0), Vector3.new(0.31, -0.12, 0)
            a.Parent, b.Parent = bolt, bolt
            local trail = Instance.new("Trail")
            trail.Attachment0, trail.Attachment1 = a, b
            trail.Color = ColorSequence.new(pale, accent)
            trail.Transparency = NumberSequence.new(0.08, 1)
            trail.WidthScale = NumberSequence.new(1, 0)
            trail.LightEmission, trail.Lifetime, trail.FaceCamera = 1, 0.17, true
            trail.Parent = bolt
            TweenService:Create(bolt, TweenInfo.new(options.travelTime, Enum.EasingStyle.Linear), {
                CFrame = heading + offset, Transparency = 1,
            }):Play()
            ribbon(anchor, -offset, Vector3.zero, tint, if kind == "D4C" then 3 else 1.5, 0.52, 0.22)
        end
    elseif phase == "Impact" then
        sparks(anchor, tint, math.floor(34 * detail), 19, false)
        flare(anchor, tint, 2.6, 0.23)
        contactGeometry(kind, fx, anchor, target, tint, accent, detail)
        for i = 1, math.floor(7 * detail) do
            local angle = i * 2.399963
            local endpoint = Vector3.new(math.cos(angle) * 4.4, 0.3 + (i % 3) * 1.2, math.sin(angle) * 4.4)
            local bend = if kind == "KingCrimson" then 0.15 else 1.4
            ribbon(anchor, Vector3.zero, endpoint, i % 2 == 0 and accent or tint, bend, 0.38, 0.42)
        end
    elseif phase == "Dissolve" then
        sparks(anchor, accent, math.floor(12 * detail), 4, true)
    end
    task.delay(0.58, function() fx:Destroy() end)
end

local function renderPhase(kind, parent, phase, origin, target, options)
    if kind == "Xiao" then return VFX.xiaoPhase(parent, phase, origin, target, options) end
    local colors = assert(designs[kind], "Unknown skill effect")
    local tint, accent = colors[1], colors[2]
    local fx = Instance.new("Folder")
    fx.Name, fx.Parent = phase, parent
    local life = 0.57
    local density = math.clamp(options and options.detail or 1, 0.4, 1)
    local count = math.floor(23 * density)
    local source = origin * CFrame.new(0, 0.7, -1)
    local impact = target + Vector3.new(0, 0.25, 0)
    if kind == "D4C" then
        if phase == "WindUp" then
            local opening = source * CFrame.Angles(math.pi / 2, 0, 0)
            arc(fx, opening, tint, 2.8, 0.24, count, tau, life, 1.1)
            arc(fx, opening, pale, 2.2, 0.08, count, 5.1, life, 0.78)
        elseif phase == "Attack" then
            local gate = impact * CFrame.new(0, 2.6, 0) * CFrame.Angles(math.pi / 2, 0, 0.3)
            sweep(fx, gate, {accent, tint}, 2.9, tau, 0.44, 0.44, 1.12)
            sweep(fx, gate * CFrame.Angles(0.2, 0.8, 0), {pale, tint}, 2.35, 4.7, 0.23, 0.42, 0.65)
            rays(fx, gate, pale, math.floor(count / 2), 5.55, life, 0.25)
        else
            local split = impact * CFrame.new(0, 1.7, 0)
            core(fx, split, pale, 4.1, life * 0.66)
            arc(fx, impact, tint, 2.2, 0.18, count, tau, life, 2.15)
            rays(fx, split, accent, count, 6, life, 0.34)
        end
    elseif kind == "KingCrimson" then
        if phase == "WindUp" then
            arc(fx, source, tint, 2.8, 0.23, count, tau, life, 0.64)
            arc(fx, source * CFrame.Angles(0.7, 0, 0.41), accent, 3.3, 0.29, count, 4.7, life, 0.74)
        elseif phase == "Attack" then
            local center = impact * CFrame.new(0, 2.45, 0)
            sweep(fx, center * CFrame.Angles(0.51, 0.12, 1.1), {tint, accent}, 3.8, 3.8, 0.65, 0.23, 1.26)
            sweep(fx, center * CFrame.Angles(-0.51, 0.32, -1.1), {pale, tint}, 3.5, 3.15, 0.29, 0.2, 1.19)
        else
            arc(fx, impact, accent, 2.8, 0.42, count, tau, life, 2.31)
            arc(fx, impact + Vector3.new(0, 0.21, 0), tint, 2.25, 0.24, count, tau, life, 2.44)
            rays(fx, impact, tint, count, 5.6, life, 0.17)
        end
    elseif phase == "WindUp" then
        local spiral = source * CFrame.Angles(1.15, 0.28, 0.35)
        arc(fx, spiral, tint, 2.3, 0.16, count, 5.3, life, 0.53)
        arc(fx, spiral * CFrame.Angles(0.4, 2.5, 0), accent, 2.55, 0.14, count, 5.6, life, 0.58)
    elseif phase == "Attack" then
        local destination = impact.Position + Vector3.new(0, 1.6, 0)
        local flight = CFrame.lookAt(source.Position, destination)
        local travel = (destination - source.Position).Magnitude
        for i = 1, count do
            local progress = i / count
            local angle = progress * tau * 2.5
            local offset = Vector3.new(math.cos(angle) * 0.62, math.sin(angle) * 0.62, -travel * progress)
            local p = part(fx, if i % 2 == 0 then tint else accent, Vector3.new(0.15, 0.15, 0.45),
                flight * CFrame.new(offset), 0.18)
            motion(p, life * 0.7, {Transparency = 1})
        end
    else
        core(fx, impact * CFrame.new(0, 1.0, 0), accent, 5.1, life * 0.8)
        arc(fx, impact * CFrame.Angles(0.25, 0, 0.13), tint, 3.2, 0.28, count, tau, life, 2.45)
        arc(fx, impact, accent, 2.1, 0.15, count, tau, life, 2.81)
        rays(fx, impact, pale, count, 6.35, life, 0.61)
    end
    task.delay(life + 0.05, function() if fx.Parent then fx:Destroy() end end)
end

-- Full authored effects. Template geometry, colors and textures are kept intact.
local originalEffects = {
    Broly = {duration = 0.65, height = 0, line = true},
    Zuki = {duration = 2.4, height = 0, groundAnchor = "kengan battlegrounds mikazuchi mode unleash"},
    AllMight = {duration = 4, height = 0, groundBeams = true},
    GojoImpact = {duration = 0.30, height = 0},
    Xiao = {duration = 0.18, height = 0.10},
    D4C = {duration = 0.36, height = 2.1},
    KingCrimson = {duration = 0.30, height = 1.3},
    Flame = {duration = 0.45, height = 0.1, drop = 22},
}
local missingWarnings = {}

if RunService:IsClient() then
    task.defer(function()
        local library = game:GetService("ReplicatedStorage"):WaitForChild("ImportedUnitVFX", 5)
        if not library then return end
        local assets = {}
        for kind in pairs(originalEffects) do
            local template = library:FindFirstChild(kind)
            if template and template:IsA("Model") then table.insert(assets, template) end
        end
        if #assets == 0 then return end
        local ok, message = pcall(function()
            game:GetService("ContentProvider"):PreloadAsync(assets, function(uri, status)
                if status ~= Enum.AssetFetchStatus.Success then
                    warn("[UnitSkillVFX] Original asset failed to load:", uri, status.Name)
                end
            end)
        end)
        if not ok then warn("[UnitSkillVFX] Original asset preload failed:", message) end
    end)
end

local activeGojoImpact = setmetatable({}, {__mode = "k"})
local activeDetroitSmash = setmetatable({}, {__mode = "k"})
local activeZukiVFX = setmetatable({}, {__mode = "k"})

local function bindVFXCleanup(instance, rig, allowIntermission, onDestroyed)
    local matchId = rig and rig:GetAttribute("DeckMatchId")
    local conns = {}
    local function check()
        if not instance.Parent then return end
        local phase = workspace:GetAttribute("GamePhase")
        local canStay = phase == "WaveActive"
            or (allowIntermission and (phase == "WaveClear" or phase == "Intermission"))
        local sameMatch = (matchId == nil) or (workspace:GetAttribute("DeckMatchId") == matchId)
        if not rig or not rig:IsDescendantOf(workspace) or not canStay or not sameMatch then
            instance:Destroy()
        end
    end
    if rig then
        table.insert(conns, rig.AncestryChanged:Connect(check))
    end
    table.insert(conns, workspace:GetAttributeChangedSignal("GamePhase"):Connect(check))
    table.insert(conns, workspace:GetAttributeChangedSignal("DeckMatchId"):Connect(check))
    instance.Destroying:Once(function()
        for _, c in ipairs(conns) do c:Disconnect() end
        if onDestroyed then onDestroyed() end
    end)
end

local function configureDetroitExplosion(explosion, target)
    local bursts = {}
    for _, visual in explosion:GetDescendants() do
        if visual:IsA("ParticleEmitter") and visual.Enabled then
            visual.Enabled = false
            local authoredCount = visual:GetAttribute("EmitCount")
            local count = if type(authoredCount) == "number" and authoredCount > 0 then math.floor(authoredCount) else nil
            local authoredDelay = visual:GetAttribute("EmitDelay")
            local delay = if type(authoredDelay) == "number" then math.max(authoredDelay, 0) else 0
            local authoredDuration = visual:GetAttribute("EmitDuration")
            local duration = if type(authoredDuration) == "number" and authoredDuration > 0
                then authoredDuration else visual.Lifetime.Max
            table.insert(bursts, {emitter = visual, count = count, delay = delay, duration = duration})
        end
    end
    local impact = target * CFrame.new(0, explosion.Size.Y / 2 + .85, 0)
    explosion:PivotTo(impact)
    return bursts
end

local function playOriginal(kind, style, rig, target, untilImpact, targetRoot, line)
    local library = game:GetService("ReplicatedStorage"):FindFirstChild("ImportedUnitVFX")
    local templateName = if kind == "AllMight" then "AllMightWindBig" elseif kind == "Zuki" then "ZukiThunderGodFull" else kind
    local template = library and library:FindFirstChild(templateName)
    if not template or not template:IsA("Model") then
        if not missingWarnings[kind] then
            missingWarnings[kind] = true
            warn("[UnitSkillVFX] Missing original VFX template ImportedUnitVFX/" .. kind)
        end
        return
    end
    local travel = if style.drop then math.min(0.19, untilImpact) else 0
    task.delay(untilImpact - travel, function()
        if not rig:IsDescendantOf(workspace) then return end
        local explosionTemplate
        if kind == "AllMight" then
            if activeDetroitSmash[rig] then return end
            explosionTemplate = library:FindFirstChild("AllMightFireMegaExplosion")
            if not explosionTemplate or not explosionTemplate:IsA("BasePart") then
                if not missingWarnings.AllMightFireMegaExplosion then
                    missingWarnings.AllMightFireMegaExplosion = true
                    warn("[UnitSkillVFX] Missing Detroit Smash FireMegaExplosion template")
                end
                return
            end
        end

        local clone = template:Clone()
        clone.Name = kind .. "OriginalVFX"
        if kind == "Zuki" then
            local storm = clone:FindFirstChild("Rain and lightning")
            local display = storm and storm:FindFirstChild("kengan battlegrounds mikazuchi mode part1")
            local cloud = display and display:FindFirstChild("Cloud")
            -- This cloud has no Ground endpoint. Keep its rain, lightning and attachments.
            if cloud then
                for _, emitter in cloud:GetChildren() do
                    if emitter:IsA("ParticleEmitter") and emitter.Name:match("^Cloud[1-4]$") then emitter:Destroy() end
                end
            end
        end
        local rotation = template:GetPivot().Rotation
        local destination = target.Position + Vector3.yAxis * style.height
        if kind == "GojoImpact" and targetRoot and targetRoot:IsDescendantOf(workspace) then
            destination = targetRoot.Position
        end
        local moveTime = travel
        local from = if travel > 0 then destination + Vector3.yAxis * style.drop else destination
        if style.groundAnchor then
            local anchor = clone:FindFirstChild(style.groundAnchor, true)
            if not anchor or not anchor:IsA("BasePart") then clone:Destroy(); return end
            local ray = RaycastParams.new()
            ray.RespectCanCollide = true
            local excluded = {rig}
            for _, name in {"Towers", "Enemies", "Waypoints"} do
                local folder = workspace:FindFirstChild(name)
                if folder then table.insert(excluded, folder) end
            end
            ray.FilterDescendantsInstances = excluded
            local hit = workspace:Raycast(target.Position + Vector3.yAxis * 4, -Vector3.yAxis * 14, ray)
            local foot = (if hit then hit.Position else target.Position) + Vector3.yAxis * .12
            local anchorOffset = template:GetPivot():PointToObjectSpace(anchor.Position)
            rotation = target.Rotation
            from = foot - rotation:VectorToWorldSpace(anchorOffset)
        end
        if style.groundBeams then
            -- Orient the complete WindBig group using the original stark carrier as its reference.
            local stark = clone:FindFirstChild("stark")
            if not stark or not stark:IsA("BasePart") then clone:Destroy(); return end
            local pivot = stark.CFrame
            local lowest = 0
            for _, visual in stark:GetDescendants() do
                if visual:IsA("Beam") and visual.Enabled then
                    for _, attachment in {visual.Attachment0, visual.Attachment1} do
                        if attachment then
                            lowest = math.min(lowest, pivot:PointToObjectSpace(attachment.WorldPosition).Y)
                        end
                    end
                end
            end
            local aligned = CFrame.new(target.Position + Vector3.yAxis * -lowest) * target.Rotation
                * pivot:ToObjectSpace(clone:GetPivot())
            rotation, from = aligned.Rotation, aligned.Position
            local orb = clone:FindFirstChild("Orb")
            if orb and orb:IsA("MeshPart") then
                local visibleTransparency = orb:GetAttribute("Transparency")
                if type(visibleTransparency) == "number" then orb.Transparency = visibleTransparency end
            end
        end
        if style.line and line then
            local carrier = clone:FindFirstChild("electricslam", true)
            local emitter = carrier and carrier:FindFirstChildOfClass("Attachment")
            local right = rig:FindFirstChild("Right Arm")
            local left = rig:FindFirstChild("Left Arm")
            if not (emitter and right and right:IsA("BasePart") and left and left:IsA("BasePart")) then
                clone:Destroy()
                return
            end
            local rightHand = right.CFrame:PointToWorldSpace(Vector3.new(0, -right.Size.Y / 2, 0))
            local leftHand = left.CFrame:PointToWorldSpace(Vector3.new(0, -left.Size.Y / 2, 0))
            local direction = line.frame.LookVector
            local muzzle = (rightHand + leftHand) / 2 + direction * .20
            -- Preserve the authored up axis so the radial layers retain their original profile.
            -- The carrier travels along the locked aim, independently of the emitter orientation.
            local emission = CFrame.new(muzzle) * line.frame.Rotation * emitter.WorldCFrame.Rotation
            local launch = emission * clone:GetPivot():ToObjectSpace(emitter.WorldCFrame):Inverse()
            from, rotation = launch.Position, launch.Rotation
            local along = (muzzle - line.frame.Position):Dot(direction)
            destination = from + direction * math.max(line.range - along, 0)
            moveTime = line.travel
        end
        clone:PivotTo(CFrame.new(from) * rotation)
        local explosion, bursts
        if explosionTemplate then
            explosion = explosionTemplate:Clone()
            explosion.Name = "FireMegaExplosion"
            bursts = configureDetroitExplosion(explosion, target)
            explosion.Parent = clone
            activeDetroitSmash[rig] = clone
            clone.Destroying:Once(function()
                if activeDetroitSmash[rig] == clone then activeDetroitSmash[rig] = nil end
            end)
        end
        clone.Parent = workspace:FindFirstChild("VFX") or workspace
        local explosionLifetime = 0
        if bursts then
            for _, burst in ipairs(bursts) do
                explosionLifetime = math.max(explosionLifetime, burst.delay
                    + (if burst.count then 0 else burst.duration) + burst.emitter.Lifetime.Max)
                task.delay(burst.delay, function()
                    if not clone.Parent then return end
                    if burst.count then
                        burst.emitter:Emit(burst.count)
                    else
                        burst.emitter.Enabled = true
                        task.delay(burst.duration, function()
                            if clone.Parent then burst.emitter.Enabled = false end
                        end)
                    end
                end)
            end
        end
        if kind == "Zuki" then
            local prevZuki = activeZukiVFX[rig]
            if prevZuki and prevZuki.Parent then prevZuki:Destroy() end
            activeZukiVFX[rig] = clone
            bindVFXCleanup(clone, rig, true, function()
                if activeZukiVFX[rig] == clone then activeZukiVFX[rig] = nil end
            end)
        elseif kind == "Broly" then
            bindVFXCleanup(clone, rig, true)
        elseif kind == "AllMight" then
            bindVFXCleanup(clone, rig, false)
        elseif kind == "GojoImpact" then
            local previous = activeGojoImpact[rig]
            if previous and previous.Parent then previous:Destroy() end
            activeGojoImpact[rig] = clone
            bindVFXCleanup(clone, rig, false, function()
                if activeGojoImpact[rig] == clone then activeGojoImpact[rig] = nil end
            end)
        else
            bindVFXCleanup(clone, rig, true)
        end

        local running = {}
        local zukiTail = 0
        for _, visual in ipairs(clone:GetDescendants()) do
            if kind == "Zuki" then
                -- The original display runs its enabled emitters at their authored rates.
                if visual:IsA("ParticleEmitter") or visual:IsA("Trail") then
                    if visual.Enabled then
                        local lifetime = if visual:IsA("ParticleEmitter") then visual.Lifetime.Max else visual.Lifetime
                        zukiTail = math.max(zukiTail, lifetime)
                        table.insert(running, visual)
                    end
                elseif visual:IsA("Beam") or visual:IsA("Light") then
                    table.insert(running, visual)
                end
            elseif explosion and visual:IsDescendantOf(explosion) then
                if visual:IsA("Beam") or visual:IsA("Trail") or visual:IsA("Light") then
                    table.insert(running, visual)
                end
            elseif visual:IsA("ParticleEmitter") then
                local count = visual:GetAttribute("EmitCount")
                if type(count) == "number" and count > 0 then
                    local delay = visual:GetAttribute("EmitDelay")
                    visual.Enabled = false
                    task.delay(if type(delay) == "number" then math.max(delay, 0) else 0, function()
                        if not visual:IsDescendantOf(workspace) then return end
                        visual:Emit(count)
                    end)
                else
                    table.insert(running, visual)
                end
            elseif visual:IsA("Trail") or visual:IsA("Beam") then
                table.insert(running, visual)
            elseif visual:IsA("Sound") then
                visual:Play()
            end
        end

        if moveTime > 0 then
            local elapsed = 0
            local step
            step = RunService.Heartbeat:Connect(function(delta)
                elapsed += delta
                local t = math.min(elapsed / moveTime, 1)
                clone:PivotTo(CFrame.new(from:Lerp(destination, t)) * rotation)
                if t == 1 then step:Disconnect() end
            end)
            clone.Destroying:Once(function() step:Disconnect() end)
        end

        local stopAfter = travel + style.duration
        task.delay(stopAfter, function()
            if not clone.Parent then return end
            for _, visual in ipairs(running) do visual.Enabled = false end
        end)
        local tail = template:GetAttribute("TailSeconds") or 0
        local cleanupAfter = math.max(stopAfter + math.max(tail, zukiTail), explosionLifetime)
        if kind == "Broly" then
            -- Keep both the moving carrier and the last authored particles alive.
            cleanupAfter = math.max(cleanupAfter, moveTime)
            for _, visual in ipairs(clone:GetDescendants()) do
                if visual:IsA("ParticleEmitter") then
                    local count = visual:GetAttribute("EmitCount")
                    local delay = visual:GetAttribute("EmitDelay")
                    local lastEmission = if type(count) == "number" and count > 0
                        then (if type(delay) == "number" then math.max(delay, 0) else 0)
                        else stopAfter
                    cleanupAfter = math.max(cleanupAfter, lastEmission + visual.Lifetime.Max)
                end
            end
        end
        task.delay(cleanupAfter + 0.5, function() clone:Destroy() end)
    end)
end

local activePurple = setmetatable({}, {__mode = "k"})

local function hollowPurple(rig, options)
    if activePurple[rig] then return end
    local previous = activeGojoImpact[rig]
    if previous then previous:Destroy() end
    local library = game:GetService("ReplicatedStorage"):FindFirstChild("ImportedUnitVFX")
    local pack = library and library:FindFirstChild("Gojo")
    local red = pack and pack:FindFirstChild("Red")
    local blue = pack and pack:FindFirstChild("Blue")
    local purple = pack and pack:FindFirstChild("PURPLE")
    if not (red and blue and purple) then warn("[HollowPurple] Missing imported orb templates"); return end

    local line = options.purpleLine
    if not line then warn("[HollowPurple] Missing server line"); return end
    local center = line.frame:PointToWorldSpace(Vector3.new(0, 2, -line.fusion))
    local goal = line.frame:PointToWorldSpace(Vector3.new(0, 2, -line.range))
    local right = line.frame.RightVector
    local startTime = (options.impactTime or workspace:GetServerTimeNow() + 1.85) - 1.85
    local matchId = rig:GetAttribute("DeckMatchId")
    local effects = Instance.new("Folder")
    effects.Name = "HollowPurpleVFX"
    effects.Parent = workspace:FindFirstChild("VFX") or workspace
    activePurple[rig] = effects

    local function valid()
        return effects.Parent and rig:IsDescendantOf(workspace)
            and (matchId == nil or (workspace:GetAttribute("DeckMatchId") == matchId
                and workspace:GetAttribute("GamePhase") == "WaveActive"))
    end
    local function at(seconds, callback)
        task.delay(math.max(0, startTime + seconds - workspace:GetServerTimeNow()), function()
            if valid() then callback() end
        end)
    end
    local function spawnOrb(template, position)
        local orb = template:Clone()
        orb:PivotTo(CFrame.new(position) * template:GetPivot().Rotation)
        orb.Parent = effects
        return orb
    end
    local function move(orb, position, endTime)
        local frame = CFrame.new(position) * orb.CFrame.Rotation
        local duration = math.max(0, startTime + endTime - workspace:GetServerTimeNow())
        if duration == 0 then orb.CFrame = frame; return end
        TweenService:Create(orb, TweenInfo.new(duration, Enum.EasingStyle.Linear), {CFrame = frame}):Play()
    end
    local redOrb = spawnOrb(red, center + right * 4.7)
    local blueOrb, purpleOrb
    local wakeStart
    at(0.4, function() blueOrb = spawnOrb(blue, center - right * 4.7) end)
    at(0.8, function()
        move(redOrb, center, 1.2)
        if blueOrb then move(blueOrb, center, 1.2) end
    end)
    at(1.2, function()
        redOrb:Destroy()
        if blueOrb then blueOrb:Destroy() end
        purpleOrb = spawnOrb(purple, center)
    end)
    at(1.45, function()
        if not purpleOrb then return end
        local authored = purpleOrb:FindFirstChildWhichIsA("Beam", true)
        if authored then
            local beam = authored:Clone()
            local start = Instance.new("Attachment")
            local finish = Instance.new("Attachment")
            start.Parent, finish.Parent = purpleOrb, purpleOrb
            beam.Name = "HollowPurpleWake"
            beam.Attachment0, beam.Attachment1 = start, finish
            beam.Parent = purpleOrb
            wakeStart = start
        end
        move(purpleOrb, goal, 1.85)
    end)
    at(1.85, function() if purpleOrb then purpleOrb.CFrame = CFrame.new(goal) * purpleOrb.CFrame.Rotation end end)

    local watcher = RunService.Heartbeat:Connect(function()
        if not valid() then effects:Destroy(); return end
        if wakeStart then
            local elapsed = workspace:GetServerTimeNow() - startTime
            wakeStart.WorldPosition = center:Lerp(goal, math.clamp((elapsed - 1.85) / 0.27, 0, 1))
        end
    end)
    effects.Destroying:Once(function()
        watcher:Disconnect()
        activePurple[rig] = nil
    end)
    task.delay(math.max(0, startTime + 2.12 - workspace:GetServerTimeNow()), function() effects:Destroy() end)
    return effects
end

function VFX.playSkill(kind, rig, target, options)
    assert(RunService:IsClient() or (RunService:IsStudio() and not RunService:IsRunning()), "VFX are client-side")
    local root = rig:FindFirstChild("HumanoidRootPart")
    local humanoid = rig:FindFirstChildOfClass("Humanoid")
    local impactOnly = kind == "IceHero" or kind == "CrimsonHero"
    if not root or not humanoid or (not impactOnly and humanoid.RigType ~= Enum.HumanoidRigType.R6) then return end
    if kind == "Gojo" then return hollowPurple(rig, options or {}) end
    local style = originalEffects[kind]
    if style then
        local impactTime = options and options.impactTime
        local untilImpact = if type(impactTime) == "number"
            then math.clamp(impactTime - workspace:GetServerTimeNow(), 0, if kind == "Zuki" or kind == "AllMight" then 1 else 0.5) else 0.5
        return playOriginal(kind, style, rig, target, untilImpact, options.targetRoot, options.purpleLine)
    end
    options = table.clone(options or {})
    local camera = workspace.CurrentCamera
    if camera and (camera.CFrame.Position - target.Position).Magnitude > 85 then
        options.detail = math.min(options.detail or 1, 0.4)
    end
    local effects = Instance.new("Folder")
    effects.Name = kind == "Xiao" and "XiaoWindVFX" or (kind .. "SkillVFX")
    effects.Parent = workspace:FindFirstChild("VFX") or workspace
    bindVFXCleanup(effects, rig, true)
    local shoulder = rig:FindFirstChild("Right Shoulder", true)
    local joint = rig:FindFirstChild("RootJoint", true)
    local shoulderBase = shoulder and shoulder.C0
    local rootBase = joint and joint.C0
    local function pose(time, arm, body)
        if options and options.effectsOnly then return end
        if shoulder and shoulder.Parent then motion(shoulder, time, {C0 = shoulderBase * arm}) end
        if joint and joint.Parent then motion(joint, time, {C0 = rootBase * body}) end
    end
    local untilImpact = if type(options.impactTime) == "number"
        then math.clamp(options.impactTime - workspace:GetServerTimeNow(), 0, 0.5) else 0.5
    if not impactOnly then
        if untilImpact > 0.19 then
            pose(0.27, CFrame.Angles(-0.8, -0.28, 0.28), CFrame.Angles(0, -0.27, 0.16))
            renderPhase(kind, effects, "WindUp", root.CFrame, target, options)
            task.delay(math.max(0, untilImpact - 0.40), function()
                if effects.Parent and rig:IsDescendantOf(workspace) then
                    layeredPhase(kind, effects, "Charge", root, rig, target, options)
                end
            end)
        end
        options.travelTime = math.min(untilImpact, 0.19)
        if options.travelTime > 0.02 then task.delay(untilImpact - options.travelTime, function()
            if not effects.Parent or not rig:IsDescendantOf(workspace) then return end
            pose(0.17, CFrame.Angles(0.95, 0.18, -0.45), CFrame.Angles(-0.26, 0.35, -0.08))
            renderPhase(kind, effects, "Attack", root.CFrame, target, options)
            if kind ~= "Xiao" then layeredPhase(kind, effects, "Travel", root, rig, target, options) end
        end) end
    end
    task.delay(untilImpact, function()
        if not effects.Parent or not root.Parent then return end
        if not impactOnly then renderPhase(kind, effects, "Impact", root.CFrame, target, options) end
        layeredPhase(kind, effects, "Impact", root, rig, target, options)
        pose(0.24, CFrame.identity, CFrame.identity)
    end)
    task.delay(untilImpact + 0.06, function()
        if not effects.Parent or not rig:IsDescendantOf(workspace) then return end
        local shockwave = Instance.new("Folder")
        shockwave.Name, shockwave.Parent = "Shockwave", effects
        local colors = designs[kind] or {jade, Color3.fromRGB(12, 139, 145)}
        local floor = CFrame.new(target.Position + Vector3.new(0, 0.13, 0))
        if kind == "Xiao" then
            local edge = floor * target.Rotation * CFrame.Angles(0, -math.pi / 2, 0)
            castJadeBlade(shockwave, edge, 5.7, 0.34, edge * CFrame.new(1.2, 0.15, 0), pale)
        else
            sweep(shockwave, floor, colors, 1.8, tau, 0.28, 0.35, 2.7)
            if (options.detail or 1) >= 0.55 then
                sweep(shockwave, floor * CFrame.Angles(0, 0.52, 0), {pale, colors[1]}, 2.4, 4.3, 0.13, 0.31, 2.35)
            end
        end
        task.delay(0.38, function() shockwave:Destroy() end)
    end)
    task.delay(untilImpact + 0.29, function()
        if effects.Parent and root.Parent then layeredPhase(kind, effects, "Dissolve", root, rig, target, options) end
    end)
    task.delay(2, function() effects:Destroy() end)
    return effects
end

function VFX.playXiao(rig, target, options)
    return VFX.playSkill("Xiao", rig, target, options)
end

return VFX
