-- SummonCinematic.luau: Anime Tower Defense Portal Opening + Character Reveal + x10 Sequential Flow
-- ReplicatedStorage.Modules.SummonCinematic

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")
local CrystalTheme = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("CrystalMenuTheme"))

local Cinematic = {}

--------------------------------------------------------------------------------
-- RARITY VISUAL PROFILES (Distinct Aura, Rings, Rays, Stars & Colors)
--------------------------------------------------------------------------------
local RARITY_STYLES = {
	Rare = {
		rank = 1,
		color = Color3.fromRGB(64, 196, 255),
		secondary = Color3.fromRGB(130, 235, 255),
		ringCount = 1,
		rayCount = 10,
		starCount = 6,
		auraScale = 1.0,
		burstPower = 0.45,
		lightBrightness = 2.4,
		soundPitch = 1.08,
	},
	Epic = {
		rank = 2,
		color = Color3.fromRGB(190, 82, 255),
		secondary = Color3.fromRGB(235, 130, 255),
		ringCount = 2,
		rayCount = 12,
		starCount = 9,
		auraScale = 1.12,
		burstPower = 0.65,
		lightBrightness = 3.0,
		soundPitch = 1.0,
	},
	Legendary = {
		rank = 3,
		color = Color3.fromRGB(255, 206, 62),
		secondary = Color3.fromRGB(255, 240, 145),
		ringCount = 2,
		rayCount = 16,
		starCount = 12,
		auraScale = 1.24,
		burstPower = 0.85,
		lightBrightness = 3.8,
		soundPitch = 0.92,
	},
	Mythic = {
		rank = 4,
		rainbow = true,
		color = Color3.fromRGB(255, 110, 210),
		secondary = Color3.fromRGB(56, 224, 248),
		tertiary = Color3.fromRGB(255, 224, 82),
		ringCount = 3,
		rayCount = 20,
		starCount = 18,
		auraScale = 1.40,
		burstPower = 0.95,
		lightBrightness = 4.6,
		soundPitch = 0.86,
	},
	Secret = {
		rank = 5,
		secret = true,
		color = Color3.fromRGB(255, 209, 102),
		secondary = Color3.fromRGB(255, 255, 255),
		tertiary = Color3.fromRGB(22, 22, 32),
		ringCount = 4,
		rayCount = 24,
		starCount = 22,
		auraScale = 1.54,
		burstPower = 1.0,
		lightBrightness = 5.4,
		soundPitch = 0.76,
	},
}

-- Existing authorized opening audio asset (moderate volume, opening-only)
local AUDIO_IDS = {
	opening = "rbxassetid://463010917",
}
local OPENING_SOUND_VOLUME = 0.40
local OPENING_SOUND_PITCH = 0.95

local activeSession = nil

--------------------------------------------------------------------------------
-- SAFE HELPERS (Never mutate original models or combat VFX!)
--------------------------------------------------------------------------------
local function safeClone(template)
	if not template or not template.Archivable then return nil end
	for _, child in ipairs(template:GetDescendants()) do
		if child:IsA("LuaSourceContainer") or child:IsA("RemoteEvent") or child:IsA("RemoteFunction") then
			return nil
		end
	end
	local copy = template:Clone()
	if copy then
		for _, child in ipairs(copy:GetDescendants()) do
			if child:IsA("Sound") then
				child.Playing = false
				child.Volume = 0
			end
		end
	end
	return copy
end

local function makeInert(part)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
end

local function playSound(parent, soundId, volume, pitch)
	if not soundId or soundId == "" or not parent then return nil end
	local s = Instance.new("Sound")
	s.SoundId = soundId
	s.Volume = volume or 0.65
	s.PlaybackSpeed = pitch or 1
	s.Parent = parent
	s:Play()
	return s
end

local function addCorner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = if typeof(radius) == "UDim" then radius else UDim.new(0, radius or 8)
	c.Parent = parent
	return c
end

local function addStroke(parent, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(10, 10, 16)
	s.Thickness = thickness or 2
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function addTextStroke(parent, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color or Color3.fromRGB(8, 8, 14)
	s.Thickness = thickness or 2.4
	s.Transparency = transparency or 0.08
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Parent = parent
	return s
end

local function formatNumber(n)
	if type(n) ~= "number" then return tostring(n or "-") end
	if n >= 1000 then
		local s = tostring(math.floor(n))
		return s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	end
	if n == math.floor(n) then return tostring(n) end
	return string.format("%.2f", n):gsub("0+$", ""):gsub("%.$", "")
end

local function getAttackTypeTag(info)
	if info.role == "Farm" then return "Farm" end
	if info.indicatorShape == "Line" then return "Line AoE" end
	if info.skillAoE and info.skillAoE > 0 then return "Circle AoE" end
	return "Single Target"
end

--------------------------------------------------------------------------------
-- STAGE RESOLVER (Uses existing MainLobby SUMMON area exclusively!)
--------------------------------------------------------------------------------
local function resolveSummonStage()
	local lobby = workspace:FindFirstChild("MainLobby")
	if not lobby then return nil end

	local prompt
	for _, candidate in ipairs(CollectionService:GetTagged("DeckOfficialSummonPrompt")) do
		if candidate:IsDescendantOf(lobby) and candidate.Parent and candidate.Parent:IsA("Attachment") then
			prompt = candidate
			break
		end
	end

	local hint = if prompt
		then prompt.Parent.WorldPosition + Vector3.new(0, 0, 0.7)
		else Vector3.new(460.23, 8.60, 106.40)

	local rayParams = RaycastParams.new()
	rayParams.FilterType = Enum.RaycastFilterType.Include
	rayParams.FilterDescendantsInstances = {lobby}
	rayParams.RespectCanCollide = true

	local hit = workspace:Raycast(hint + Vector3.yAxis * 4, -Vector3.yAxis * 16, rayParams)
	if hit and hit.Normal.Y >= 0.7 then
		return hit.Position + Vector3.yAxis * 0.03, lobby
	end
	return Vector3.new(460.23, 6.68, 106.40), lobby
end

--------------------------------------------------------------------------------
-- SUBTLE HERO REVEAL POSES (Optional signature touch for Rare/Epic/Legendary/Mythic)
--------------------------------------------------------------------------------
local function collectJoints(rig)
	local joints = {}
	for _, d in ipairs(rig:GetDescendants()) do
		if d:IsA("Motor6D") then
			joints[d.Name] = {motor = d, base = d.C0}
		end
	end
	return joints
end

local function setR6Arm(joints, side, fwd, out, inw)
	local name = if side == "Right" then "Right Shoulder" else "Left Shoulder"
	local entry = joints[name]
	if not (entry and entry.motor.Parent) then return end
	if side == "Right" then
		entry.motor.C0 = entry.base * CFrame.Angles(out or 0, inw or 0, fwd or 0)
	else
		entry.motor.C0 = entry.base * CFrame.Angles(out or 0, -(inw or 0), -(fwd or 0))
	end
end

local function applyRevealPose(unitId, joints, revealElapsed)
	local intro = math.clamp(revealElapsed / 0.45, 0, 1)
	local ease = 1 - (1 - intro) ^ 3
	local breathe = math.sin(revealElapsed * 2.4) * 0.04

	if unitId == "Gojo" then
		-- Iconic calm raised right hand pointing forward, left arm relaxed
		setR6Arm(joints, "Right", 1.35 * ease + breathe, 0.12 * ease, 0.08 * ease)
		setR6Arm(joints, "Left", 0.18 * ease - breathe, 0.12 * ease, 0)
	elseif unitId == "Zuki" then
		-- Confident power stance with right arm slightly raised
		setR6Arm(joints, "Right", 0.55 * ease + breathe, 0.25 * ease, 0)
		setR6Arm(joints, "Left", 0.22 * ease - breathe, 0.18 * ease, 0)
	elseif unitId == "Broly" then
		-- Legendary power flare stance (arms braced slightly back & out)
		setR6Arm(joints, "Right", -0.22 * ease + breathe, 0.36 * ease, 0)
		setR6Arm(joints, "Left", -0.22 * ease + breathe, 0.36 * ease, 0)
	elseif unitId == "AllMight" then
		-- Heroic chest-out victory pose
		setR6Arm(joints, "Right", 0.35 * ease + breathe, 0.32 * ease, 0)
		setR6Arm(joints, "Left", 0.35 * ease + breathe, 0.32 * ease, 0)
	else
		-- Subtle natural idle breathing for all other units
		if joints["Right Shoulder"] then
			setR6Arm(joints, "Right", 0.12 + breathe, 0.10, 0)
			setR6Arm(joints, "Left", 0.12 - breathe, 0.10, 0)
		elseif joints["RightShoulder"] then
			local rs = joints["RightShoulder"]
			local ls = joints["LeftShoulder"]
			if rs and rs.motor.Parent then rs.motor.C0 = rs.base * CFrame.Angles(-0.08 + breathe, 0, 0.08) end
			if ls and ls.motor.Parent then ls.motor.C0 = ls.base * CFrame.Angles(-0.08 - breathe, 0, -0.08) end
		end
	end
end

--------------------------------------------------------------------------------
-- 3D DIMENSIONAL PORTAL BUILDER (Opening Phase 2 & 3 — Safe Roblox Presentation)
--------------------------------------------------------------------------------
local function buildDimensionalPortal(parent, portalPos, style)
	local folder = Instance.new("Folder")
	folder.Name = "DimensionalPortal"
	folder.Parent = parent

	-- Black circular core facing -Z (toward Camera)
	local core = Instance.new("Part")
	core.Name = "PortalCore"
	core.Shape = Enum.PartType.Cylinder
	core.Material = Enum.Material.SmoothPlastic
	core.Color = Color3.fromRGB(4, 3, 10)
	core.Size = Vector3.new(0.35, 0.2, 0.2)
	core.CFrame = CFrame.new(portalPos) * CFrame.Angles(0, math.pi / 2, 0)
	makeInert(core)
	core.Parent = folder

	-- Glowing outer rim ring behind core
	local rim = Instance.new("Part")
	rim.Name = "PortalRim"
	rim.Shape = Enum.PartType.Cylinder
	rim.Material = Enum.Material.Neon
	rim.Color = style.color
	rim.Transparency = 0.12
	rim.Size = Vector3.new(0.22, 0.25, 0.25)
	rim.CFrame = CFrame.new(portalPos + Vector3.zAxis * 0.12) * CFrame.Angles(0, math.pi / 2, 0)
	makeInert(rim)
	rim.Parent = folder

	-- Rotating energy ring arcs around the portal
	local ringParts = {}
	local arcCount = 12
	for layer = 1, 2 do
		local radius = if layer == 1 then 4.6 else 6.4
		local col = if layer == 1 then style.color else style.secondary
		for i = 1, arcCount do
			local seg = Instance.new("Part")
			seg.Name = string.format("PortalArc_%d_%d", layer, i)
			seg.Material = Enum.Material.Neon
			seg.Color = col
			seg.Transparency = if layer == 1 then 0.1 else 0.3
			seg.Size = Vector3.new(1.5, 0.22, 0.22)
			makeInert(seg)
			seg.Parent = folder
			table.insert(ringParts, {
				part = seg,
				layer = layer,
				baseAngle = (i / arcCount) * math.pi * 2,
				radius = radius,
				speed = if layer == 1 then 2.2 else -1.5,
			})
		end
	end

	-- Converging energy beams pulling inward toward portal core
	local beamAnchor = Instance.new("Part")
	beamAnchor.Name = "PortalLightAnchor"
	beamAnchor.Transparency = 1
	beamAnchor.Size = Vector3.one
	beamAnchor.CFrame = CFrame.new(portalPos)
	makeInert(beamAnchor)
	beamAnchor.Parent = folder

	local portalLight = Instance.new("PointLight")
	portalLight.Color = style.color
	portalLight.Brightness = 0
	portalLight.Range = 32
	portalLight.Parent = beamAnchor

	-- Inward pulling particle emitter (clean, self-contained)
	local vortexEmitter = Instance.new("ParticleEmitter")
	vortexEmitter.Color = ColorSequence.new(style.secondary, style.color)
	vortexEmitter.LightEmission = 1
	vortexEmitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.5, 0.18),
		NumberSequenceKeypoint.new(1, 0),
	})
	vortexEmitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	vortexEmitter.Lifetime = NumberRange.new(0.5, 0.9)
	vortexEmitter.Rate = 48
	vortexEmitter.Speed = NumberRange.new(6, 14)
	vortexEmitter.SpreadAngle = Vector2.new(180, 180)
	vortexEmitter.Parent = beamAnchor

	-- Also clone existing imported Portal emitter if present (unmodified original)
	local imported = ReplicatedStorage:FindFirstChild("ImportedUnitVFX")
	local origPortal = imported and imported:FindFirstChild("Portal")
	if origPortal and origPortal:IsA("ParticleEmitter") then
		local pClone = safeClone(origPortal)
		if pClone then
			pClone.Enabled = true
			pClone.Parent = beamAnchor
		end
	end

	return {
		folder = folder,
		core = core,
		rim = rim,
		ringParts = ringParts,
		light = portalLight,
		emitter = vortexEmitter,
		pos = portalPos,
	}
end

--------------------------------------------------------------------------------
-- DEDICATED RARITY AURA BEHIND CHARACTER (Matches Luffie & Gahan Reference!)
--------------------------------------------------------------------------------
local function buildRarityAura(parent, auraPos, style)
	local folder = Instance.new("Folder")
	folder.Name = "RarityRevealAura"
	folder.Parent = parent

	local anchor = Instance.new("Part")
	anchor.Name = "AuraAnchor"
	anchor.Transparency = 1
	anchor.Size = Vector3.one
	anchor.CFrame = CFrame.new(auraPos)
	makeInert(anchor)
	anchor.Parent = folder

	local auraLight = Instance.new("PointLight")
	auraLight.Color = style.color
	auraLight.Brightness = style.lightBrightness
	auraLight.Range = 22
	auraLight.Parent = anchor

	-- Rising subtle sparkles behind character
	local sparkles = Instance.new("ParticleEmitter")
	sparkles.Name = "AuraSparkles"
	if style.rainbow then
		sparkles.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 72, 108)),
			ColorSequenceKeypoint.new(0.25, Color3.fromRGB(255, 224, 82)),
			ColorSequenceKeypoint.new(0.50, Color3.fromRGB(62, 242, 155)),
			ColorSequenceKeypoint.new(0.75, Color3.fromRGB(56, 189, 248)),
			ColorSequenceKeypoint.new(1.0, Color3.fromRGB(192, 92, 255)),
		})
	elseif style.secret then
		sparkles.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0.0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 209, 102)),
			ColorSequenceKeypoint.new(1.0, Color3.fromRGB(255, 245, 200)),
		})
	else
		sparkles.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, style.secondary),
			ColorSequenceKeypoint.new(0.6, style.color),
			ColorSequenceKeypoint.new(1, style.tertiary or style.color),
		})
	end
	sparkles.LightEmission = 1
	sparkles.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(0.35, 0.28 * style.auraScale),
		NumberSequenceKeypoint.new(1, 0),
	})
	sparkles.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.15),
		NumberSequenceKeypoint.new(0.8, 0.45),
		NumberSequenceKeypoint.new(1, 1),
	})
	sparkles.Lifetime = NumberRange.new(1.0, 1.8)
	sparkles.Rate = 18 * style.auraScale
	sparkles.Speed = NumberRange.new(2.2, 4.8)
	sparkles.SpreadAngle = Vector2.new(180, 180)
	sparkles.Parent = anchor

	-- BillboardGui strictly BEHIND the 3D character (AlwaysOnTop = false!)
	local bb = Instance.new("BillboardGui")
	bb.Name = "AuraBackdrop"
	bb.Adornee = anchor
	bb.AlwaysOnTop = false
	bb.LightInfluence = 0
	bb.Brightness = 1.8
	local dim = 11.5 * style.auraScale
	bb.Size = UDim2.fromScale(dim, dim)
	bb.Parent = folder

	local container = Instance.new("Frame")
	container.Size = UDim2.fromScale(1, 1)
	container.BackgroundTransparency = 1
	container.Parent = bb

	-- Soft radial center glow
	local glowDisc = Instance.new("Frame")
	glowDisc.AnchorPoint = Vector2.new(0.5, 0.5)
	glowDisc.Position = UDim2.fromScale(0.5, 0.5)
	glowDisc.Size = UDim2.fromScale(0.56, 0.56)
	glowDisc.BackgroundColor3 = if style.secret then Color3.fromRGB(14, 14, 22) else style.color
	glowDisc.BackgroundTransparency = if style.secret then 0.25 else 0.42
	glowDisc.BorderSizePixel = 0
	glowDisc.ZIndex = 1
	glowDisc.Parent = container
	addCorner(glowDisc, UDim.new(1, 0))
	if style.rainbow then
		glowDisc.BackgroundColor3 = Color3.new(1, 1, 1)
		CrystalTheme.applyRarityGradient(glowDisc, "Mythic")
	elseif style.secret then
		CrystalTheme.applyRarityGradient(glowDisc, "Secret")
	end

	local innerGlow = Instance.new("Frame")
	innerGlow.AnchorPoint = Vector2.new(0.5, 0.5)
	innerGlow.Position = UDim2.fromScale(0.5, 0.5)
	innerGlow.Size = UDim2.fromScale(0.34, 0.34)
	innerGlow.BackgroundColor3 = style.secondary
	innerGlow.BackgroundTransparency = 0.25
	innerGlow.BorderSizePixel = 0
	innerGlow.ZIndex = 2
	innerGlow.Parent = container
	addCorner(innerGlow, UDim.new(1, 0))

	-- Rotating starburst light rays radiating from center
	local raysHolder = Instance.new("Frame")
	raysHolder.Name = "RaysHolder"
	raysHolder.AnchorPoint = Vector2.new(0.5, 0.5)
	raysHolder.Position = UDim2.fromScale(0.5, 0.5)
	raysHolder.Size = UDim2.fromScale(1, 1)
	raysHolder.BackgroundTransparency = 1
	raysHolder.ZIndex = 2
	raysHolder.Parent = container

	for i = 1, style.rayCount do
		local ray = Instance.new("Frame")
		ray.AnchorPoint = Vector2.new(0.5, 0.5)
		ray.Position = UDim2.fromScale(0.5, 0.5)
		local thickness = if (i % 2 == 0) then 0.032 else 0.018
		local length = if (i % 2 == 0) then 0.96 else 0.78
		ray.Size = UDim2.fromScale(thickness, length)
		ray.Rotation = (i / style.rayCount) * 180
		if style.rainbow then
			ray.BackgroundColor3 = Color3.fromHSV((i / style.rayCount) % 1, 0.85, 1)
			ray.BackgroundTransparency = if (i % 2 == 0) then 0.24 else 0.38
		elseif style.secret then
			ray.BackgroundColor3 = if (i % 3 == 0) then Color3.fromRGB(255, 255, 255)
				elseif (i % 3 == 1) then Color3.fromRGB(255, 209, 102)
				else Color3.fromRGB(24, 24, 34)
			ray.BackgroundTransparency = if (i % 3 == 2) then 0.35 else 0.22
		else
			ray.BackgroundColor3 = if (i % 2 == 0) then style.color else (style.tertiary or style.secondary)
			ray.BackgroundTransparency = if (i % 2 == 0) then 0.32 else 0.48
		end
		ray.BorderSizePixel = 0
		ray.ZIndex = 2
		ray.Parent = raysHolder
		addCorner(ray, UDim.new(1, 0))
	end

	-- Layered glowing energy rings (1 for Rare, 2 for Epic/Legendary, 3 Rainbow for Mythic, 4 for Secret!)
	local rings = {}
	for r = 1, style.ringCount do
		local ring = Instance.new("Frame")
		ring.AnchorPoint = Vector2.new(0.5, 0.5)
		ring.Position = UDim2.fromScale(0.5, 0.5)
		local sz = 0.42 + (r - 1) * 0.145
		ring.Size = UDim2.fromScale(sz, sz)
		ring.BackgroundTransparency = 1
		ring.ZIndex = 3 + r
		ring.Parent = container
		addCorner(ring, UDim.new(1, 0))
		local ringCol = if r == 1 then style.secondary elseif r == 2 then style.color else (style.tertiary or style.secondary)
		local st = addStroke(ring, ringCol, if r == 1 then 4.8 else 3.4, 0.08)
		if style.rainbow then
			CrystalTheme.applyRarityGradient(st, "Mythic")
		elseif style.secret then
			CrystalTheme.applyRarityGradient(st, "Secret")
		end
		table.insert(rings, {frame = ring, stroke = st, baseSize = sz, idx = r})
	end

	-- Twinkling 4-point anime stars (✦) around the aura
	local stars = {}
	for s = 1, style.starCount do
		local ang = (s / style.starCount) * math.pi * 2 + (s % 2) * 0.25
		local dist = 0.26 + ((s * 37) % 100) / 100 * 0.22
		local star = Instance.new("TextLabel")
		star.AnchorPoint = Vector2.new(0.5, 0.5)
		star.Position = UDim2.fromScale(0.5 + math.cos(ang) * dist, 0.5 + math.sin(ang) * dist)
		local baseSz = 0.055 + (s % 3) * 0.022
		star.Size = UDim2.fromScale(baseSz, baseSz)
		star.BackgroundTransparency = 1
		star.Text = "✦"
		star.Font = Enum.Font.FredokaOne
		star.TextScaled = true
		if style.rainbow then
			star.TextColor3 = Color3.fromHSV((s / style.starCount) % 1, 0.78, 1)
		elseif style.secret then
			star.TextColor3 = if (s % 2 == 0) then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(255, 209, 102)
		else
			star.TextColor3 = if (s % 2 == 0) then style.secondary else (style.tertiary or style.color)
		end
		star.ZIndex = 7
		star.Parent = container
		table.insert(stars, {label = star, phase = s * 1.15, baseSz = baseSz})
	end

	return {
		folder = folder,
		anchor = anchor,
		light = auraLight,
		raysHolder = raysHolder,
		glowDisc = glowDisc,
		rings = rings,
		stars = stars,
		style = style,
	}
end

--------------------------------------------------------------------------------
-- MINI 3D VIEWPORT PORTRAIT FOR TOP X10 PROGRESS BAR SLOTS
--------------------------------------------------------------------------------
local function populateSlotViewport(vp, unitId)
	for _, c in ipairs(vp:GetChildren()) do c:Destroy() end
	local towers = ReplicatedStorage:FindFirstChild("Towers")
	local rig = towers and safeClone(towers:FindFirstChild(unitId))
	if not rig then return end

	local wm = Instance.new("WorldModel")
	wm.Parent = vp
	for _, obj in ipairs(rig:GetDescendants()) do
		if obj:IsA("BasePart") then makeInert(obj)
		elseif obj:IsA("ParticleEmitter") or obj:IsA("Beam") or obj:IsA("Trail") then obj.Enabled = false end
	end
	rig:PivotTo(CFrame.identity)
	rig.Parent = wm

	local boxCF, boxSize = rig:GetBoundingBox()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 38
	local dist = math.max(boxSize.Y, boxSize.X) * 1.28
	local lookTarget = boxCF.Position + Vector3.yAxis * (boxSize.Y * 0.14)
	cam.CFrame = CFrame.lookAt(lookTarget + Vector3.new(0, boxSize.Y * 0.08, -dist), lookTarget)
	cam.Parent = vp
	vp.CurrentCamera = cam
end

--------------------------------------------------------------------------------
-- MAIN CINEMATIC PLAYBACK
-- Supports both:
--   Cinematic.play(entriesArray, unitsTable, mode, finished, options)  [x1 or x10!]
--   Cinematic.play(singleEntry, unitInfo, mode, finished, options)     [legacy compatible]
--------------------------------------------------------------------------------
function Cinematic.play(entryOrEntries, infoOrUnits, mode, finished, options)
	if activeSession then
		activeSession.cleanup(false)
	end

	options = options or {}
	local UnitLoadout = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("UnitLoadout"))
	local unitsMap = if type(infoOrUnits) == "table" and infoOrUnits.rarity then UnitLoadout.units else (infoOrUnits or UnitLoadout.units)

	-- Normalize input into an ordered list (NEVER reorders server results!)
	local entries = {}
	if type(entryOrEntries) == "table" then
		if type(entryOrEntries.id) == "string" then
			entries = {entryOrEntries}
		else
			for _, item in ipairs(entryOrEntries) do
				if type(item) == "table" and type(item.id) == "string" and unitsMap[item.id] then
					table.insert(entries, item)
				end
			end
		end
	end

	local player = Players.LocalPlayer
	local gui = player and player:FindFirstChildOfClass("PlayerGui")
	local camera = workspace.CurrentCamera
	local center, lobby = resolveSummonStage()

	if #entries == 0 or not (center and gui and camera) then
		if type(finished) == "function" then finished() end
		return nil
	end

	-- Determine highest rarity for the shared Dimensional Portal Opening tint
	local topStyle = RARITY_STYLES.Rare
	for _, item in ipairs(entries) do
		local u = unitsMap[item.id]
		local st = u and RARITY_STYLES[u.rarity]
		if st and st.rank > topStyle.rank then topStyle = st end
	end

	-- Save Camera, DepthOfField, Character, Movement, and HUD states
	local savedCamera = {
		type = camera.CameraType,
		subject = camera.CameraSubject,
		cframe = camera.CFrame,
		fov = camera.FieldOfView,
		focus = camera.Focus,
	}
	local hiddenGuis = {}
	local hiddenCharParts = {}
	local disabledDOFs = {}
	local savedMove = nil

	local char = player.Character
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			savedMove = {humanoid = hum, walk = hum.WalkSpeed, jump = hum.JumpPower, jumpH = hum.JumpHeight}
			hum.WalkSpeed = 0
			hum.JumpPower = 0
			hum.JumpHeight = 0
		end
		for _, p in ipairs(char:GetDescendants()) do
			if p:IsA("BasePart") then
				hiddenCharParts[p] = p.LocalTransparencyModifier
				p.LocalTransparencyModifier = 1
			end
		end
	end

	for _, eff in ipairs(Lighting:GetChildren()) do
		if eff:IsA("DepthOfFieldEffect") and eff.Enabled then
			disabledDOFs[eff] = true
			eff.Enabled = false
		end
	end

	local stage = Instance.new("Folder")
	stage.Name = "DeckSummonPresentation"
	local screen = Instance.new("ScreenGui")
	screen.Name = "DeckSummonCinematic"
	screen.DisplayOrder = 500
	screen.IgnoreGuiInset = true
	screen.ResetOnSpawn = false

	local dof = Instance.new("DepthOfFieldEffect")
	dof.Name = "DeckSummonDOF"
	dof.Enabled = false
	dof.NearIntensity = 0
	dof.FarIntensity = 0.78
	dof.InFocusRadius = 6
	dof.FocusDistance = 12
	dof.Parent = Lighting

	local colorMood = Instance.new("ColorCorrectionEffect")
	colorMood.Name = "DeckSummonMood"
	colorMood.Brightness = 0
	colorMood.Contrast = 0
	colorMood.Saturation = 0
	colorMood.Parent = Lighting

	local connections, tweens, activeSounds = {}, {}, {}
	local stopped = false
	local finishedCalled = false
	local summonAgainRequested = false

	local function stopSummonSounds()
		for i = #activeSounds, 1, -1 do
			local s = activeSounds[i]
			activeSounds[i] = nil
			if s then
				pcall(function()
					s:Stop()
					if s.Parent then s:Destroy() end
				end)
			end
		end
	end

	local session = {}

	local function cleanup(triggerCallback)
		if stopped then return end
		stopped = true
		if activeSession == session then activeSession = nil end

		pcall(function() RunService:UnbindFromRenderStep("DeckSummonCamera") end)
		stopSummonSounds()
		for _, c in ipairs(connections) do c:Disconnect() end
		for _, tw in ipairs(tweens) do pcall(function() tw:Cancel(); tw:Destroy() end) end

		if dof and dof.Parent then dof:Destroy() end
		if colorMood and colorMood.Parent then colorMood:Destroy() end
		for eff in pairs(disabledDOFs) do
			if eff and eff.Parent then eff.Enabled = true end
		end

		if stage and stage.Parent then stage:Destroy() end
		if screen and screen.Parent then screen:Destroy() end

		if workspace.CurrentCamera == camera then
			camera.CameraType = if savedCamera.type == Enum.CameraType.Scriptable then Enum.CameraType.Custom else savedCamera.type
			if savedCamera.subject and savedCamera.subject.Parent then
				camera.CameraSubject = savedCamera.subject
			end
			camera.CFrame = savedCamera.cframe
			camera.FieldOfView = savedCamera.fov
			camera.Focus = savedCamera.focus
		end

		for p, orig in pairs(hiddenCharParts) do
			if p and p.Parent then p.LocalTransparencyModifier = orig end
		end
		if savedMove and savedMove.humanoid and savedMove.humanoid.Parent then
			savedMove.humanoid.WalkSpeed = savedMove.walk
			savedMove.humanoid.JumpPower = savedMove.jump
			savedMove.humanoid.JumpHeight = savedMove.jumpH
		end

		for layer, wasOn in pairs(hiddenGuis) do
			if layer and layer.Parent then layer.Enabled = wasOn end
		end

		if triggerCallback ~= false and not finishedCalled then
			finishedCalled = true
			if summonAgainRequested and type(options.onSummonAgain) == "function" then
				if type(finished) == "function" then finished() end
				task.defer(options.onSummonAgain)
			elseif type(finished) == "function" then
				finished()
			end
		end
	end
	session.cleanup = cleanup
	activeSession = session

	local ok, err = pcall(function()
		-- Temporarily hide normal HUDs
		for _, layer in ipairs(gui:GetChildren()) do
			if layer:IsA("ScreenGui") and layer.Enabled then
				hiddenGuis[layer] = true
				layer.Enabled = false
			end
		end

		-- Non-blocking streaming warmup around SUMMON stage
		if workspace.StreamingEnabled then
			task.spawn(function()
				pcall(function() player:RequestStreamAroundAsync(center, 2) end)
			end)
		end

		stage.Parent = workspace

		local soundHost = Instance.new("Part")
		soundHost.Name = "SummonSoundHost"
		soundHost.Transparency = 1
		soundHost.Size = Vector3.one
		soundHost.CFrame = CFrame.new(center)
		makeInert(soundHost)
		soundHost.Parent = stage

		------------------------------------------------------------------------
		-- BUILD CLEAN ANIME REVEAL UI (Matching Luffie / Gahan Reference!)
		------------------------------------------------------------------------
		local root = Instance.new("Frame")
		root.Name = "RevealRoot"
		root.Size = UDim2.fromScale(1, 1)
		root.BackgroundTransparency = 1
		root.Parent = screen

		-- Full-screen click catcher (ZIndex = 1, sits BEHIND Rotate & Skip buttons)
		local clickCatcher = Instance.new("TextButton")
		clickCatcher.Name = "ClickAnywhereCatcher"
		clickCatcher.Size = UDim2.fromScale(1, 1)
		clickCatcher.BackgroundTransparency = 1
		clickCatcher.Text = ""
		clickCatcher.AutoButtonColor = false
		clickCatcher.ZIndex = 1
		clickCatcher.Parent = root

		-- White/Colored energy transition flash overlay (always transparent except during burst!)
		local flashOverlay = Instance.new("Frame")
		flashOverlay.Name = "FlashOverlay"
		flashOverlay.Size = UDim2.fromScale(1, 1)
		flashOverlay.BackgroundColor3 = Color3.new(1, 1, 1)
		flashOverlay.BackgroundTransparency = 1
		flashOverlay.BorderSizePixel = 0
		flashOverlay.ZIndex = 30
		flashOverlay.Parent = root

		-- 1) TOP-CENTER X10 PROGRESS BAR (Visible when #entries > 1)
		local topBar = Instance.new("Frame")
		topBar.Name = "SummonProgressBar"
		topBar.AnchorPoint = Vector2.new(0.5, 0)
		topBar.Position = UDim2.fromScale(0.5, 0.025)
		topBar.Size = UDim2.fromScale(0.46, 0.125)
		topBar.BackgroundColor3 = Color3.fromRGB(12, 14, 22)
		topBar.BackgroundTransparency = 0.22
		topBar.Visible = false
		topBar.ZIndex = 10
		topBar.Parent = root
		addCorner(topBar, 12)
		addStroke(topBar, Color3.fromRGB(110, 125, 160), 1.8, 0.35)

		local progressTitle = Instance.new("TextLabel")
		progressTitle.Name = "ProgressLabel"
		progressTitle.Size = UDim2.fromScale(1, 0.28)
		progressTitle.Position = UDim2.fromScale(0, 0.04)
		progressTitle.BackgroundTransparency = 1
		progressTitle.Font = Enum.Font.FredokaOne
		progressTitle.Text = string.format("Summon 1 / %d", #entries)
		progressTitle.TextScaled = true
		progressTitle.TextColor3 = Color3.new(1, 1, 1)
		progressTitle.ZIndex = 11
		progressTitle.Parent = topBar
		addTextStroke(progressTitle, Color3.fromRGB(8, 8, 14), 1.8)

		local slotsRow = Instance.new("Frame")
		slotsRow.Name = "SlotsRow"
		slotsRow.AnchorPoint = Vector2.new(0.5, 1)
		slotsRow.Position = UDim2.fromScale(0.5, 0.92)
		slotsRow.Size = UDim2.fromScale(0.96, 0.62)
		slotsRow.BackgroundTransparency = 1
		slotsRow.ZIndex = 11
		slotsRow.Parent = topBar

		local slotsLayout = Instance.new("UIListLayout")
		slotsLayout.FillDirection = Enum.FillDirection.Horizontal
		slotsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
		slotsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
		slotsLayout.SortOrder = Enum.SortOrder.LayoutOrder
		slotsLayout.Padding = UDim.new(0.012, 0)
		slotsLayout.Parent = slotsRow

		local slotFrames = {}
		local slotCount = math.max(#entries, 1)
		local slotW = math.clamp((1 - 0.012 * (slotCount - 1)) / slotCount, 0.06, 0.14)
		for i = 1, #entries do
			local slot = Instance.new("Frame")
			slot.Name = "Slot_" .. i
			slot.LayoutOrder = i
			slot.Size = UDim2.fromScale(slotW, 1)
			slot.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
			slot.BackgroundTransparency = 0.12
			slot.ZIndex = 12
			slot.Parent = slotsRow
			addCorner(slot, 7)
			local stroke = addStroke(slot, Color3.fromRGB(62, 70, 92), 1.6, 0.25)

			local vp = Instance.new("ViewportFrame")
			vp.Name = "Portrait"
			vp.Size = UDim2.fromScale(1, 0.82)
			vp.Position = UDim2.fromScale(0, 0)
			vp.BackgroundTransparency = 1
			vp.ZIndex = 13
			vp.Parent = slot

			local miniName = Instance.new("TextLabel")
			miniName.Name = "MiniName"
			miniName.AnchorPoint = Vector2.new(0.5, 1)
			miniName.Position = UDim2.fromScale(0.5, 0.98)
			miniName.Size = UDim2.fromScale(0.94, 0.24)
			miniName.BackgroundTransparency = 1
			miniName.Font = Enum.Font.FredokaOne
			miniName.Text = ""
			miniName.TextScaled = true
			miniName.TextColor3 = Color3.new(1, 1, 1)
			miniName.ZIndex = 14
			miniName.Parent = slot
			addTextStroke(miniName, Color3.fromRGB(6, 6, 12), 1.4)

			local newDot = Instance.new("TextLabel")
			newDot.Name = "NewTag"
			newDot.Position = UDim2.fromScale(0.06, 0.04)
			newDot.Size = UDim2.fromScale(0.52, 0.22)
			newDot.BackgroundColor3 = Color3.fromRGB(46, 204, 113)
			newDot.Font = Enum.Font.FredokaOne
			newDot.Text = "NEW"
			newDot.TextScaled = true
			newDot.TextColor3 = Color3.new(1, 1, 1)
			newDot.Visible = false
			newDot.ZIndex = 15
			newDot.Parent = slot
			addCorner(newDot, 4)

			slotFrames[i] = {frame = slot, stroke = stroke, vp = vp, nameLbl = miniName, newTag = newDot}
		end

		-- 2) LEFT-SIDE UNIT INFO PANEL (Clean floating typography, zero heavy dark box!)
		local infoPanel = Instance.new("Frame")
		infoPanel.Name = "LeftUnitInfo"
		infoPanel.Position = UDim2.fromScale(0.045, 0.24)
		infoPanel.Size = UDim2.fromScale(0.28, 0.48)
		infoPanel.BackgroundTransparency = 1
		infoPanel.Visible = false
		infoPanel.ZIndex = 10
		infoPanel.Parent = root

		local nameLabel = Instance.new("TextLabel")
		nameLabel.Name = "UnitName"
		nameLabel.Position = UDim2.fromScale(0, 0)
		nameLabel.Size = UDim2.fromScale(1, 0.17)
		nameLabel.BackgroundTransparency = 1
		nameLabel.Font = Enum.Font.FredokaOne
		nameLabel.Text = ""
		nameLabel.TextScaled = true
		nameLabel.TextXAlignment = Enum.TextXAlignment.Left
		nameLabel.TextColor3 = Color3.new(1, 1, 1)
		nameLabel.ZIndex = 11
		nameLabel.Parent = infoPanel
		addTextStroke(nameLabel, Color3.fromRGB(8, 8, 14), 3.2)

		local divider = Instance.new("Frame")
		divider.Name = "Divider"
		divider.Position = UDim2.fromScale(0, 0.185)
		divider.Size = UDim2.new(0.82, 0, 0, 2)
		divider.BackgroundColor3 = Color3.fromRGB(220, 228, 245)
		divider.BackgroundTransparency = 0.25
		divider.BorderSizePixel = 0
		divider.ZIndex = 11
		divider.Parent = infoPanel

		local rarityRow = Instance.new("Frame")
		rarityRow.Name = "RarityRow"
		rarityRow.Position = UDim2.fromScale(0, 0.205)
		rarityRow.Size = UDim2.fromScale(1, 0.105)
		rarityRow.BackgroundTransparency = 1
		rarityRow.ZIndex = 11
		rarityRow.Parent = infoPanel

		local rarityLabel = Instance.new("TextLabel")
		rarityLabel.Name = "RarityText"
		rarityLabel.Size = UDim2.fromScale(0.46, 1)
		rarityLabel.BackgroundTransparency = 1
		rarityLabel.Font = Enum.Font.FredokaOne
		rarityLabel.Text = ""
		rarityLabel.TextScaled = true
		rarityLabel.TextXAlignment = Enum.TextXAlignment.Left
		rarityLabel.TextColor3 = Color3.new(1, 1, 1)
		rarityLabel.ZIndex = 11
		rarityLabel.Parent = rarityRow
		addTextStroke(rarityLabel, Color3.fromRGB(8, 8, 14), 2.5)

		local statusBadge = Instance.new("TextLabel")
		statusBadge.Name = "StatusBadge"
		statusBadge.Position = UDim2.fromScale(0.48, 0.12)
		statusBadge.Size = UDim2.fromScale(0.50, 0.78)
		statusBadge.BackgroundTransparency = 1
		statusBadge.Font = Enum.Font.FredokaOne
		statusBadge.Text = ""
		statusBadge.TextScaled = true
		statusBadge.TextXAlignment = Enum.TextXAlignment.Left
		statusBadge.TextColor3 = Color3.fromRGB(92, 245, 162)
		statusBadge.ZIndex = 11
		statusBadge.Parent = rarityRow
		addTextStroke(statusBadge, Color3.fromRGB(8, 8, 14), 2.2)

		local statsHolder = Instance.new("Frame")
		statsHolder.Name = "StatsList"
		statsHolder.Position = UDim2.fromScale(0, 0.34)
		statsHolder.Size = UDim2.fromScale(1, 0.48)
		statsHolder.BackgroundTransparency = 1
		statsHolder.ZIndex = 11
		statsHolder.Parent = infoPanel

		local statsLayout = Instance.new("UIListLayout")
		statsLayout.Padding = UDim.new(0.04, 0)
		statsLayout.SortOrder = Enum.SortOrder.LayoutOrder
		statsLayout.Parent = statsHolder

		local function makeStatRow(order, icon, iconColor)
			local row = Instance.new("Frame")
			row.Size = UDim2.fromScale(1, 0.21)
			row.BackgroundTransparency = 1
			row.LayoutOrder = order
			row.ZIndex = 11
			row.Parent = statsHolder

			local ic = Instance.new("TextLabel")
			ic.Name = "Icon"
			ic.Size = UDim2.fromScale(0.14, 1)
			ic.BackgroundTransparency = 1
			ic.Font = Enum.Font.FredokaOne
			ic.Text = icon
			ic.TextScaled = true
			ic.TextColor3 = iconColor
			ic.ZIndex = 12
			ic.Parent = row
			addTextStroke(ic, Color3.fromRGB(8, 8, 14), 2.2)

			local val = Instance.new("TextLabel")
			val.Name = "Value"
			val.Position = UDim2.fromScale(0.16, 0)
			val.Size = UDim2.fromScale(0.84, 1)
			val.BackgroundTransparency = 1
			val.Font = Enum.Font.FredokaOne
			val.Text = ""
			val.TextScaled = true
			val.TextXAlignment = Enum.TextXAlignment.Left
			val.TextColor3 = Color3.new(1, 1, 1)
			val.ZIndex = 12
			val.Parent = row
			addTextStroke(val, Color3.fromRGB(8, 8, 14), 2.4)

			return row, ic, val
		end

		local row1, row1Icon, row1Val = makeStatRow(1, "⚔", Color3.fromRGB(255, 98, 98))
		local row2, row2Icon, row2Val = makeStatRow(2, "⏳", Color3.fromRGB(96, 212, 255))
		local row3, row3Icon, row3Val = makeStatRow(3, "◎", Color3.fromRGB(255, 214, 88))
		local row4, row4Icon, row4Val = makeStatRow(4, "¥", Color3.fromRGB(115, 245, 148))

		local tagsLabel = Instance.new("TextLabel")
		tagsLabel.Name = "TagsLabel"
		tagsLabel.Position = UDim2.fromScale(0, 0.85)
		tagsLabel.Size = UDim2.fromScale(1, 0.11)
		tagsLabel.BackgroundTransparency = 1
		tagsLabel.Font = Enum.Font.FredokaOne
		tagsLabel.Text = ""
		tagsLabel.TextScaled = true
		tagsLabel.TextXAlignment = Enum.TextXAlignment.Left
		tagsLabel.TextColor3 = Color3.fromRGB(165, 220, 255)
		tagsLabel.ZIndex = 12
		tagsLabel.Parent = infoPanel
		addTextStroke(tagsLabel, Color3.fromRGB(8, 8, 14), 2.0)

		-- 3) BOTTOM CONTROLS: (Click anywhere to continue) + Rotate Left/Right + Skip All
		local promptLabel = Instance.new("TextLabel")
		promptLabel.Name = "ContinuePrompt"
		promptLabel.AnchorPoint = Vector2.new(0.5, 1)
		promptLabel.Position = UDim2.fromScale(0.5, 0.905)
		promptLabel.Size = UDim2.fromScale(0.38, 0.04)
		promptLabel.BackgroundTransparency = 1
		promptLabel.Font = Enum.Font.FredokaOne
		promptLabel.Text = "(Click anywhere to continue)"
		promptLabel.TextScaled = true
		promptLabel.TextColor3 = Color3.new(1, 1, 1)
		promptLabel.Visible = false
		promptLabel.ZIndex = 12
		promptLabel.Parent = root
		addTextStroke(promptLabel, Color3.fromRGB(8, 8, 14), 2.0)

		local rotateRow = Instance.new("Frame")
		rotateRow.Name = "RotateControls"
		rotateRow.AnchorPoint = Vector2.new(0.5, 1)
		rotateRow.Position = UDim2.fromScale(0.5, 0.975)
		rotateRow.Size = UDim2.fromScale(0.30, 0.055)
		rotateRow.BackgroundTransparency = 1
		rotateRow.Visible = false
		rotateRow.ZIndex = 12
		rotateRow.Parent = root

		local function makeControlBtn(parent, name, caption, pos, size, bgColor)
			local b = Instance.new("TextButton")
			b.Name = name
			b.Position = pos
			b.Size = size
			b.BackgroundColor3 = bgColor or Color3.fromRGB(20, 24, 34)
			b.BackgroundTransparency = 0.14
			b.Text = caption
			b.Font = Enum.Font.FredokaOne
			b.TextScaled = true
			b.TextColor3 = Color3.new(1, 1, 1)
			b.AutoButtonColor = true
			b.ZIndex = 15
			b.Parent = parent
			addCorner(b, 8)
			addStroke(b, Color3.fromRGB(215, 225, 245), 1.6, 0.25)
			addTextStroke(b, Color3.fromRGB(8, 8, 14), 1.6)
			return b
		end

		local rotLeftBtn = makeControlBtn(rotateRow, "RotateLeftButton", "[Q]  Rotate Left", UDim2.fromScale(0, 0), UDim2.fromScale(0.47, 1))
		local rotRightBtn = makeControlBtn(rotateRow, "RotateRightButton", "Rotate Right  [E]", UDim2.fromScale(0.53, 0), UDim2.fromScale(0.47, 1))

		local skipAllBtn = makeControlBtn(root, "SkipAllButton", "Skip All", UDim2.fromScale(0.86, 0.915), UDim2.fromScale(0.115, 0.058), Color3.fromRGB(26, 28, 42))
		skipAllBtn.ZIndex = 20

		screen.Parent = gui

		------------------------------------------------------------------------
		-- RUNTIME STATE MACHINE: "Opening" -> "Reveal" -> Cleanup
		------------------------------------------------------------------------
		local skipOpening = (options.skipOpening == true) or (mode == "Short")
		local openingDuration = 5.2
		local phase = if skipOpening then "Reveal" else "Opening"
		local openingElapsed = 0
		local portalObj = nil

		local currentIndex = 0
		local currentRig = nil
		local currentJoints = nil
		local currentAura = nil
		local currentStand = nil
		local currentCamDist = 9.5
		local currentFocusY = 3.0
		local currentUnitId = nil
		local revealElapsed = 0
		local userYaw = 0
		local rotLeftHeld = false
		local rotRightHeld = false
		local advanceCooldown = 0

		local function triggerFlash(col, peakAlpha, fadeDur)
			flashOverlay.BackgroundColor3 = col or Color3.new(1, 1, 1)
			flashOverlay.BackgroundTransparency = 1 - (peakAlpha or 0.85)
			local tw = TweenService:Create(flashOverlay, TweenInfo.new(fadeDur or 0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				BackgroundTransparency = 1,
			})
			table.insert(tweens, tw)
			tw:Play()
		end

		local function clearCurrentUnit()
			if currentRig and currentRig.Parent then currentRig:Destroy() end
			if currentAura and currentAura.folder and currentAura.folder.Parent then currentAura.folder:Destroy() end
			currentRig, currentJoints, currentAura = nil, nil, nil
		end

		local function showUnitAt(index)
			clearCurrentUnit()
			currentIndex = index
			revealElapsed = 0
			userYaw = 0
			advanceCooldown = 0.25

			local entry = entries[index]
			local info = unitsMap[entry.id]
			local style = RARITY_STYLES[info.rarity] or RARITY_STYLES.Rare
			currentUnitId = entry.id

			-- Spawn clean 3D character on the real SUMMON stage pedestal (never rescaled!)
			local towers = ReplicatedStorage:FindFirstChild("Towers")
			local rig = towers and safeClone(towers:FindFirstChild(entry.id))
			if rig then
				local rigPivot = rig:GetPivot()
				local boxCF, boxSize = rig:GetBoundingBox()
				local footOffset = (boxCF.Position.Y - boxSize.Y * 0.5) - rigPivot.Position.Y
				local rootPart = rig:FindFirstChild("HumanoidRootPart")
				for _, obj in ipairs(rig:GetDescendants()) do
					if obj:IsA("BasePart") then
						makeInert(obj)
						obj.Anchored = (not rootPart) or (obj == rootPart)
						obj.LocalTransparencyModifier = 0
					elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
						obj.Enabled = false
					end
				end

				local standPos = center - Vector3.yAxis * footOffset
				currentStand = CFrame.lookAt(standPos, standPos - Vector3.zAxis)
				rig:PivotTo(currentStand)
				rig.Parent = stage
				currentRig = rig
				currentJoints = collectJoints(rig)

				-- Auto-frame camera distance from BoundingBox (head-to-toe clearly visible!)
				local fovRad = math.rad(34)
				local safeH = math.clamp(boxSize.Y, 3.6, 7.2)
				currentCamDist = (safeH * 0.5 / math.tan(fovRad * 0.5)) * 1.48
				currentFocusY = safeH * 0.52

				-- Update DepthOfField so character is razor-sharp and Lobby background is softly blurred!
				dof.Enabled = true
				dof.FocusDistance = currentCamDist
				dof.InFocusRadius = math.max(boxSize.Z * 2.5, 5.5)
				dof.FarIntensity = 0.78

				-- Spawn Rarity Aura strictly BEHIND the character (+Z side)
				local auraPos = center + Vector3.new(0, safeH * 0.52, 1.9)
				currentAura = buildRarityAura(stage, auraPos, style)
			end

			-- Update Left-Side Unit Info with 100% REAL UnitLoadout data
			nameLabel.Text = info.name
			rarityLabel.Text = string.upper(info.rarity)
			rarityLabel.TextColor3 = style.color
			divider.BackgroundColor3 = style.color
			CrystalTheme.applyRarityGradient(rarityLabel, info.rarity)
			CrystalTheme.applyRarityGradient(divider, info.rarity)

			local detailStr = entry.detail or "NEW"
			local isNew = (detailStr == "NEW")
			statusBadge.Text = detailStr
			statusBadge.TextColor3 = if isNew then Color3.fromRGB(92, 245, 162) else Color3.fromRGB(255, 212, 92)

			if info.role == "Farm" and type(info.farmIncome) == "table" then
				row1Icon.Text = "¥"
				row1Icon.TextColor3 = Color3.fromRGB(115, 245, 148)
				row1Val.Text = string.format("+%s → %s / Wave", formatNumber(info.farmIncome[1]), formatNumber(info.farmIncome[#info.farmIncome]))
				row2Icon.Text = "¥"
				row2Icon.TextColor3 = Color3.fromRGB(255, 214, 88)
				row2Val.Text = string.format("%s Yen Cost", formatNumber(info.price))
				row3Icon.Text = "◎"
				row3Icon.TextColor3 = Color3.fromRGB(96, 212, 255)
				row3Val.Text = string.format("%s Range", formatNumber(info.range))
				row4.Visible = false
				tagsLabel.Text = string.format("Farm  ·  Limit %d", info.placementLimit or 3)
			else
				row1Icon.Text = "⚔"
				row1Icon.TextColor3 = Color3.fromRGB(255, 98, 98)
				row1Val.Text = string.format("%s DMG", formatNumber(info.damage))
				row2Icon.Text = "⏳"
				row2Icon.TextColor3 = Color3.fromRGB(96, 212, 255)
				row2Val.Text = string.format("%ss SPA", formatNumber(info.attackRate))
				row3Icon.Text = "◎"
				row3Icon.TextColor3 = Color3.fromRGB(255, 214, 88)
				row3Val.Text = string.format("%s Range", formatNumber(info.range))
				row4.Visible = true
				row4Icon.Text = "¥"
				row4Icon.TextColor3 = Color3.fromRGB(115, 245, 148)
				row4Val.Text = string.format("%s Yen", formatNumber(info.price))
				tagsLabel.Text = string.format("Ground  ·  %s  ·  Limit %d", getAttackTypeTag(info), info.placementLimit or 4)
			end

			infoPanel.Visible = true
			promptLabel.Visible = true
			rotateRow.Visible = true
			topBar.Visible = (#entries > 1)

			-- Update Top x10 Progress Bar
			if #entries > 1 then
				progressTitle.Text = string.format("Summon %d / %d", index, #entries)
				for i, sf in ipairs(slotFrames) do
					if i <= index then
						local e = entries[i]
						local u = unitsMap[e.id]
						local st = RARITY_STYLES[u.rarity] or RARITY_STYLES.Rare
						sf.stroke.Color = if i == index then Color3.new(1, 1, 1) else st.color
						sf.stroke.Thickness = if i == index then 2.8 else 2.0
						sf.stroke.Transparency = 0
						CrystalTheme.applyRarityGradient(sf.stroke, u.rarity)
						sf.frame.BackgroundColor3 = Color3.fromRGB(26, 30, 44)
						if i == index then
							sf.nameLbl.Text = u.name
							sf.nameLbl.TextColor3 = st.secondary
							sf.newTag.Visible = ((e.detail or "NEW") == "NEW")
							populateSlotViewport(sf.vp, e.id)
						end
					end
				end
			end

			-- Visual reveal flash only (no reveal/burst/thunder/climax audio for any rarity)
			triggerFlash(style.secondary, 0.35 + style.burstPower * 0.50, if info.rarity == "Secret" then 0.55 else 0.38)
		end

		local function enterRevealPhase()
			if phase == "Reveal" then return end
			phase = "Reveal"
			stopSummonSounds()
			if portalObj and portalObj.folder and portalObj.folder.Parent then
				portalObj.folder:Destroy()
				portalObj = nil
			end
			colorMood.Brightness = 0
			colorMood.Contrast = 0
			showUnitAt(1)
		end

		local function advance()
			if stopped then return end
			if phase == "Opening" then
				enterRevealPhase()
				return
			end
			if advanceCooldown > 0 then return end
			if currentIndex < #entries then
				showUnitAt(currentIndex + 1)
			else
				cleanup(true)
			end
		end

		session.advance = advance
		session.skipAll = function() cleanup(true) end
		session.showIndex = function(idx)
			if not stopped and idx >= 1 and idx <= #entries then
				if phase == "Opening" then
					if portalObj and portalObj.folder and portalObj.folder.Parent then portalObj.folder:Destroy(); portalObj = nil end
					phase = "Reveal"
					stopSummonSounds()
					colorMood.Brightness = 0
					colorMood.Contrast = 0
				end
				showUnitAt(idx)
			end
		end

		-- Wire input controls (Click anywhere, Mobile tap, Space, Q/E Rotate, Skip All)
		table.insert(connections, clickCatcher.Activated:Connect(advance))
		table.insert(connections, skipAllBtn.Activated:Connect(function() cleanup(true) end))

		table.insert(connections, rotLeftBtn.MouseButton1Down:Connect(function() rotLeftHeld = true end))
		table.insert(connections, rotLeftBtn.MouseButton1Up:Connect(function() rotLeftHeld = false end))
		table.insert(connections, rotLeftBtn.MouseLeave:Connect(function() rotLeftHeld = false end))

		table.insert(connections, rotRightBtn.MouseButton1Down:Connect(function() rotRightHeld = true end))
		table.insert(connections, rotRightBtn.MouseButton1Up:Connect(function() rotRightHeld = false end))
		table.insert(connections, rotRightBtn.MouseLeave:Connect(function() rotRightHeld = false end))

		table.insert(connections, UserInputService.InputBegan:Connect(function(input, gp)
			if stopped then return end
			if input.KeyCode == Enum.KeyCode.Q then rotLeftHeld = true
			elseif input.KeyCode == Enum.KeyCode.E then rotRightHeld = true
			elseif not gp and input.KeyCode == Enum.KeyCode.Space then advance() end
		end))
		table.insert(connections, UserInputService.InputEnded:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.Q then rotLeftHeld = false
			elseif input.KeyCode == Enum.KeyCode.E then rotRightHeld = false end
		end))

		-- Initialize Opening or jump straight to Reveal if skipOpening
		if phase == "Opening" then
			local openingSound = playSound(soundHost, AUDIO_IDS.opening, OPENING_SOUND_VOLUME, OPENING_SOUND_PITCH)
			if openingSound then
				table.insert(activeSounds, openingSound)
			end
			portalObj = buildDimensionalPortal(stage, center + Vector3.new(0, 5.0, 0), topStyle)
		else
			showUnitAt(1)
		end

		-- RenderStepped loop (bound AFTER Roblox CameraModule so Camera never fights!)
		local function step(dt)
			if stopped then return end
			if camera.CameraType ~= Enum.CameraType.Scriptable then
				camera.CameraType = Enum.CameraType.Scriptable
			end

			if phase == "Opening" then
				openingElapsed += dt
				local t = math.clamp(openingElapsed / openingDuration, 0, 1)
				local portalPos = center + Vector3.new(0, 5.0, 0)

				-- Animate Black Dimensional Portal & Counter-Rotating Rings
				if portalObj then
					local openP = math.clamp((openingElapsed - 0.55) / 1.4, 0, 1)
					local easeOpen = 1 - (1 - openP) ^ 3
					local coreDiam = 0.2 + 7.2 * easeOpen
					portalObj.core.Size = Vector3.new(0.35, coreDiam, coreDiam)
					portalObj.rim.Size = Vector3.new(0.22, coreDiam + 0.85, coreDiam + 0.85)
					portalObj.light.Brightness = 4.5 * easeOpen

					local speedBoost = 1 + t * 2.5
					for _, rp in ipairs(portalObj.ringParts) do
						local ang = rp.baseAngle + openingElapsed * rp.speed * speedBoost
						local r = rp.radius * (0.25 + 0.75 * easeOpen)
						local pos = portalPos + Vector3.new(math.cos(ang) * r, math.sin(ang) * r, -0.15 * rp.layer)
						rp.part.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, ang + math.pi * 0.5)
					end
				end

				-- Stage 1 (0..0.22): Camera transition onto SUMMON stage
				-- Stage 2 (0.22..0.74): Push closer toward Black Dimensional Portal
				-- Stage 3 (0.74..1.0): Plunge into Portal + Energy Burst + Flash into Reveal!
				local dist, elev, fov, shake
				if t < 0.22 then
					local p = t / 0.22
					dist = 26 - 8 * p
					elev = 3.2 - 1.4 * p
					fov = 46 - 4 * p
					shake = 0
				elseif t < 0.74 then
					local p = (t - 0.22) / 0.52
					dist = 18 - 10.5 * p
					elev = 1.8 - 1.4 * p
					fov = 42 + 4 * p
					shake = 0.14 * (p ^ 2)
					colorMood.Brightness = -0.18 * p
					colorMood.Contrast = 0.14 * p
				else
					local p = (t - 0.74) / 0.26
					dist = math.max(0.9, 7.5 * (1 - p * 0.88))
					elev = 0.4 * (1 - p)
					fov = 46 + 18 * p
					shake = 0.24 * (1 - p * 0.3)
					-- Bright energy flash right before transition
					if p > 0.55 then
						local fp = (p - 0.55) / 0.45
						flashOverlay.BackgroundColor3 = topStyle.secondary
						flashOverlay.BackgroundTransparency = 1 - fp * 0.95
					end
				end

				local shakeVec = if shake > 0
					then Vector3.new(math.sin(openingElapsed * 42) * shake, math.cos(openingElapsed * 48) * shake * 0.7, 0)
					else Vector3.zero
				local camPos = portalPos + Vector3.new(0, elev, -dist) + shakeVec
				camera.CFrame = CFrame.lookAt(camPos, portalPos)
				camera.FieldOfView = fov
				camera.Focus = CFrame.new(portalPos)

				if t >= 1 then
					enterRevealPhase()
				end
				return
			end

			-- CHARACTER REVEAL PHASE
			revealElapsed += dt
			if advanceCooldown > 0 then advanceCooldown = math.max(0, advanceCooldown - dt) end

			-- Smooth user model rotation (Q/E or Rotate buttons)
			if rotLeftHeld then userYaw -= dt * 2.4 end
			if rotRightHeld then userYaw += dt * 2.4 end

			-- Subtle floating/bobbing + signature pose on 3D Model
			if currentRig and currentRig.Parent and currentStand then
				local bob = math.sin(revealElapsed * 2.2) * 0.10
				currentRig:PivotTo((currentStand + Vector3.yAxis * bob) * CFrame.Angles(0, userYaw, 0))
				if currentJoints then
					applyRevealPose(currentUnitId, currentJoints, revealElapsed)
				end
			end

			-- Animate Rarity Aura behind the character (rotating rays, pulsing rings, twinkling stars, rainbow hue cycle!)
			if currentAura then
				local s = currentAura.style
				if s.rainbow and currentAura.light then
					currentAura.light.Color = Color3.fromHSV((revealElapsed * 0.28) % 1, 0.85, 1)
				elseif s.secret and currentAura.light then
					currentAura.light.Brightness = s.lightBrightness + math.sin(revealElapsed * 4.5) * 0.8
				end
				currentAura.raysHolder.Rotation = (revealElapsed * (16 + s.rank * 6)) % 360
				local pulse = 1 + math.sin(revealElapsed * 3.2) * 0.04
				currentAura.glowDisc.Size = UDim2.fromScale(0.56 * pulse, 0.56 * pulse)
				for _, rObj in ipairs(currentAura.rings) do
					local dir = if (rObj.idx % 2 == 1) then 1 else -1
					rObj.frame.Rotation = (revealElapsed * 24 * dir) % 360
					local rPulse = rObj.baseSize * (1 + math.sin(revealElapsed * 2.8 + rObj.idx) * 0.03)
					rObj.frame.Size = UDim2.fromScale(rPulse, rPulse)
				end
				for _, stObj in ipairs(currentAura.stars) do
					local tw = 0.65 + 0.45 * math.sin(revealElapsed * 4.5 + stObj.phase)
					stObj.label.Size = UDim2.fromScale(stObj.baseSz * tw, stObj.baseSz * tw)
					stObj.label.TextTransparency = 0.55 - 0.50 * math.abs(math.sin(revealElapsed * 2.8 + stObj.phase))
				end
			end

			-- Gentle pulse on "(Click anywhere to continue)"
			promptLabel.TextTransparency = 0.12 + 0.28 * math.abs(math.sin(revealElapsed * 2.6))

			-- Front-facing portrait camera auto-framed to unit BoundingBox (NEVER clips behind pink backdrop!)
			local focus = center + Vector3.yAxis * currentFocusY
			local swayX = math.sin(revealElapsed * 0.65) * 0.25
			local camPos = focus + Vector3.new(swayX, 0.25, -currentCamDist)
			camera.CFrame = CFrame.lookAt(camPos, focus)
			camera.FieldOfView = 34
			camera.Focus = CFrame.new(focus)
		end

		-- Safety cleanup connections
		table.insert(connections, player.CharacterRemoving:Connect(function() cleanup(true) end))
		table.insert(connections, player:GetAttributeChangedSignal("DeckMatchId"):Connect(function()
			if player:GetAttribute("DeckMatchId") then cleanup(true) end
		end))
		table.insert(connections, workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() cleanup(true) end))

		pcall(function() RunService:UnbindFromRenderStep("DeckSummonCamera") end)
		RunService:BindToRenderStep("DeckSummonCamera", Enum.RenderPriority.Camera.Value + 1, function(dt)
			local sOk, sErr = pcall(step, math.min(dt, 0.1))
			if not sOk then
				warn("[SummonCinematic]", sErr)
				cleanup(true)
			end
		end)
	end)

	if not ok then
		warn("[SummonCinematic]", err)
		cleanup(true)
		return nil
	end

	return function() cleanup(true) end
end

--------------------------------------------------------------------------------
-- STUDIO-ONLY PREVIEW HELPERS (Test any Unit / Rarity / x10 without Gems!)
--------------------------------------------------------------------------------
function Cinematic.preview(unitIdOrList, options)
	if not RunService:IsStudio() then
		warn("[SummonCinematic] Preview is Studio-only.")
		return nil
	end
	local UnitLoadout = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("UnitLoadout"))
	options = options or {}
	local entries = {}
	if type(unitIdOrList) == "string" then
		table.insert(entries, {
			id = unitIdOrList,
			detail = options.detail or "NEW",
		})
	elseif type(unitIdOrList) == "table" then
		for i, item in ipairs(unitIdOrList) do
			if type(item) == "string" then
				table.insert(entries, {id = item, detail = if i % 3 == 0 then "DUPLICATE +25 Shards" else "NEW"})
			elseif type(item) == "table" and item.id then
				table.insert(entries, item)
			end
		end
	end
	return Cinematic.play(entries, UnitLoadout.units, options.mode or "Full", options.onFinished or function() end, {
		skipOpening = options.skipOpening,
		count = #entries,
		preview = true,
	})
end

function Cinematic.next()
	if activeSession and activeSession.advance then activeSession.advance() end
end

function Cinematic.showIndex(idx)
	if activeSession and activeSession.showIndex then activeSession.showIndex(idx) end
end

function Cinematic.skipAll()
	if activeSession and activeSession.skipAll then activeSession.skipAll() end
end

function Cinematic.stop()
	if activeSession and activeSession.cleanup then activeSession.cleanup(false) end
end

return Cinematic
