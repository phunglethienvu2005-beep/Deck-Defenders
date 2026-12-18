-- Client-only geometry shared by placement and tower inspection.
local Indicator = {}
local warned = {}
local white = Color3.fromRGB(247, 250, 255)
local accent = Color3.fromRGB(222, 183, 255)

function Indicator.new(adornee)
    local folder = Instance.new("Folder")
    folder.Name = if adornee then "TowerRangeIndicator" else "PlacementRangeIndicator"
    folder.Parent = workspace
    local parts = {}
    if adornee then
        local outline = Instance.new("Highlight")
        outline.Adornee = adornee
        outline.FillTransparency = 1
        outline.OutlineColor = white
        outline.DepthMode = Enum.HighlightDepthMode.Occluded
        outline.Parent = folder
    end
    local count = 0
    local function draw(a, b, color, thickness)
        count += 1
        local part = parts[count]
        if not part then
            part = Instance.new("Part")
            part.Anchored = true
            part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = false, false, false, false
            part.Material = Enum.Material.SmoothPlastic
            part.Parent = folder
            parts[count] = part
        end
        part.Size = Vector3.new(thickness, 0.025, (b - a).Magnitude)
        part.CFrame = CFrame.lookAt((a + b) / 2, b)
        part.Color, part.Transparency = color, 0.08
    end
    local function arc(frame, radius, angle, segments, dashed, color)
        local step = angle / segments
        local function point(theta)
            return frame:PointToWorldSpace(Vector3.new(math.sin(theta) * radius, 0, -math.cos(theta) * radius))
        end
        for i = 0, segments - 1 do
            local theta = -angle / 2 + i * step
            draw(point(theta), point(theta + step * (if dashed then 0.64 else 1)), color, 0.12)
        end
    end
    local lastFrame, lastRange, lastTarget, lastConfig
    local handle = {}
    function handle:Update(frame, range, config, target)
        if frame == lastFrame and range == lastRange and target == lastTarget and config == lastConfig then return end
        lastFrame, lastRange, lastTarget, lastConfig = frame, range, target, config
        count = 0
        if frame and range > 0 then
            local profile = config or {}
            local radius = profile.skillAoE
            local shape = profile.indicatorShape or (if type(radius) == "number" and radius > 0 then "Circle" else "Single")
            local known = shape == "Circle" or shape == "Full" or shape == "Single"
                or (shape == "Line" and type(profile.lineWidth) == "number" and profile.lineWidth > 0)
                or (shape == "Cone" and type(profile.coneAngle) == "number" and profile.coneAngle > 0 and profile.coneAngle <= 180)
            if not config or not known then
                if not warned[shape] then
                    warned[shape] = true
                    warn("[AttackRangeIndicator] Missing or invalid configuration:", shape)
                end
                shape = "Single"
            end
            folder:SetAttribute("Shape", shape)
            folder:SetAttribute("Range", range)
            arc(frame, range, 2 * math.pi, 40, true, white)
            arc(frame, 1.3, 2 * math.pi, 12, false, white)
            local function point(x, z)
                return frame:PointToWorldSpace(Vector3.new(x, 0, -z))
            end
            if shape == "Line" then
                local halfWidth = profile.lineWidth / 2
                for _, side in ipairs({-halfWidth, halfWidth}) do draw(point(side, 0), point(side, range), white, 0.11) end
                draw(point(-halfWidth, range), point(halfWidth, range), white, 0.11)
                for i = 1, 4 do
                    local z = range * i / 5
                    local wing = math.min(halfWidth * 0.7, range / 16)
                    draw(point(-wing, z - wing), point(0, z), white, 0.12)
                    draw(point(0, z), point(wing, z - wing), white, 0.12)
                end
            elseif shape == "Cone" then
                local angle = math.rad(profile.coneAngle)
                arc(frame, range, angle, 18, false, white)
                local x, z = math.sin(angle / 2) * range, math.cos(angle / 2) * range
                draw(frame.Position, point(-x, z), white, 0.12)
                draw(frame.Position, point(x, z), white, 0.12)
            elseif shape == "Full" then
                arc(frame, radius or range, 2 * math.pi, 36, false, accent)
            elseif target then
                local impact = CFrame.new(target.X, frame.Y + 0.015, target.Z)
                if shape == "Circle" and type(radius) == "number" and radius > 0 then
                    arc(impact, radius, 2 * math.pi, 28, false, accent)
                else
                    arc(impact, 1, 2 * math.pi, 8, false, accent)
                end
            end
        end
        for i = count + 1, #parts do parts[i].Transparency = 1 end
    end
    function handle:Destroy()
        folder:Destroy()
    end
    return handle
end

return Indicator
