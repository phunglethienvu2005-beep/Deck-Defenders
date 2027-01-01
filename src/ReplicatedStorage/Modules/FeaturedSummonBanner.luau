-- FeaturedSummonBanner.luau: Clean 4-Zone Featured Character Summon Banner
-- ReplicatedStorage.Modules.FeaturedSummonBanner
-- Strictly divided into 4 non-overlapping vertical zones:
--   1. HeaderBar (~14%)
--   2. CharacterShowcase (~55%) with 4 clipped UnitSlots, uniform waist/chest camera, Broly face decal, soft bottom fade
--   3. PitySection (~14%) in its own dark translucent card
--   4. ActionFooter (~15%) with 4 standardized horizontal buttons
-- Preserves 100% server summon logic, rates, Gems, Pity, and Cosmic Summon Cinematic.

local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local CrystalTheme = require(script.Parent:WaitForChild("CrystalMenuTheme"))
local AnimeButton = require(script.Parent:WaitForChild("AnimeButtonStyle"))

local Banner = {}

local WHITE = Color3.new(1, 1, 1)
local BG_DEEP = Color3.fromRGB(11, 14, 26)
local BG_SLOT = Color3.fromRGB(14, 18, 34)
local STROKE_DARK = Color3.fromRGB(15, 18, 28)

local RARITY_COLORS = {
	Rare      = Color3.fromRGB(56, 189, 248),
	Epic      = Color3.fromRGB(168, 85, 247),
	Legendary = Color3.fromRGB(255, 209, 102),
	Mythic    = Color3.fromRGB(255, 255, 255),
	Secret    = Color3.fromRGB(255, 58, 76),
}

local RAINBOW_SEQ = ColorSequence.new({
	ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 72, 108)),
	ColorSequenceKeypoint.new(0.20, Color3.fromRGB(255, 196, 62)),
	ColorSequenceKeypoint.new(0.45, Color3.fromRGB(62, 242, 155)),
	ColorSequenceKeypoint.new(0.70, Color3.fromRGB(56, 189, 248)),
	ColorSequenceKeypoint.new(0.90, Color3.fromRGB(192, 92, 255)),
	ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 72, 108)),
})

-- Approved anime warrior face decal already present in this place for Broly's empty face Decal
local BROLY_FALLBACK_FACE = "rbxassetid://5485637927"

local function corner(p, radiusScale, radiusOffset)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(radiusScale or 0, radiusOffset or 12)
	c.Parent = p
	return c
end

local function borderStroke(p, col, thick, trans)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Color = col
	s.Thickness = thick or 2
	s.Transparency = trans or 0
	s.Parent = p
	return s
end

-- Clone & sanitize unit model for banner showcase without touching gameplay template
local function prepareShowcaseModel(template: Model, unitId: string, isSilhouette: boolean): Model
	local clone = template:Clone()
	for _, d in ipairs(clone:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("ParticleEmitter")
			or d:IsA("Beam") or d:IsA("Trail") or d:IsA("Light") then
			d:Destroy()
		elseif isSilhouette and (d:IsA("Decal") or d:IsA("Texture") or d:IsA("SurfaceAppearance")
			or d:IsA("Shirt") or d:IsA("Pants") or d:IsA("ShirtGraphic") or d:IsA("SpecialMesh")) then
			if d:IsA("SpecialMesh") then
				d.TextureId = ""
			else
				d:Destroy()
			end
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CastShadow = false
			if isSilhouette then
				d.Color = Color3.fromRGB(32, 6, 12)
				d.Material = Enum.Material.SmoothPlastic
				if d:IsA("MeshPart") then
					d.TextureID = ""
				end
			end
		end
	end

	-- Fix Broly's empty face Decal on the banner clone so his face renders clearly
	if not isSilhouette and unitId == "Broly" then
		local head = clone:FindFirstChild("Head")
		if head and head:IsA("BasePart") then
			local faceDecal = head:FindFirstChild("face") or head:FindFirstChildOfClass("Decal")
			if not faceDecal then
				faceDecal = Instance.new("Decal")
				faceDecal.Name = "face"
				faceDecal.Face = Enum.NormalId.Front
				faceDecal.Parent = head
			end
			if faceDecal.Texture == "" then
				faceDecal.Texture = BROLY_FALLBACK_FACE
			end
			faceDecal.Transparency = 0
		end
	end

	if isSilhouette then
		local hl = Instance.new("Highlight")
		hl.FillColor = Color3.fromRGB(42, 4, 12)
		hl.FillTransparency = 0.05
		hl.OutlineColor = Color3.fromRGB(255, 46, 68)
		hl.OutlineTransparency = 0.18
		hl.Parent = clone
	end
	return clone
end

-- Build 4 equal, clipped UnitSlot cards with uniform camera framing & bottom gradient fade
local function buildCharacterShowcase(showcase: Frame, towers: Folder)
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0.018, 0)
	list.Parent = showcase

	local slotsConfig = {
		{
			id = "Broly",
			displayName = "Broly (LSSJ)",
			rarity = "Legendary",
			rarityLabel = "LEGENDARY",
			rarityColor = RARITY_COLORS.Legendary,
			auraColor = Color3.fromRGB(28, 138, 68),
			rimColor = Color3.fromRGB(82, 214, 112),
			yaw = 10,
			silhouette = false,
		},
		{
			id = "Gojo",
			displayName = "Gojo Satoru",
			rarity = "Mythic",
			rarityLabel = "MYTHIC",
			rarityColor = WHITE,
			auraColor = Color3.fromRGB(92, 46, 178),
			rimColor = Color3.fromRGB(168, 108, 255),
			yaw = 4,
			silhouette = false,
		},
		{
			id = "Zuki",
			displayName = "Zuki",
			rarity = "Mythic",
			rarityLabel = "MYTHIC",
			rarityColor = WHITE,
			auraColor = Color3.fromRGB(26, 102, 182),
			rimColor = Color3.fromRGB(72, 192, 255),
			yaw = -8,
			silhouette = false,
		},
		{
			id = "AllMight",
			displayName = "???",
			rarity = "Secret",
			rarityLabel = "SECRET • 0.01%",
			rarityColor = RARITY_COLORS.Secret,
			auraColor = Color3.fromRGB(136, 18, 38),
			rimColor = Color3.fromRGB(235, 48, 72),
			yaw = -10,
			silhouette = true,
			isSecret = true,
		},
	}

	local secretRateLabel = nil

	for idx, cfg in ipairs(slotsConfig) do
		local unitSlot = Instance.new("Frame")
		unitSlot.Name = "UnitSlot_" .. cfg.id
		unitSlot.LayoutOrder = idx
		unitSlot.Size = UDim2.new(0.236, 0, 1, 0)
		unitSlot.BackgroundColor3 = BG_SLOT
		unitSlot.BackgroundTransparency = 0.18
		unitSlot.BorderSizePixel = 0
		unitSlot.ClipsDescendants = true
		unitSlot.ZIndex = 86
		unitSlot.Parent = showcase
		corner(unitSlot, 0, 12)
		borderStroke(unitSlot, cfg.rimColor, 1.5, 0.45)

		local slotBgGrad = Instance.new("UIGradient", unitSlot)
		slotBgGrad.Rotation = 90
		slotBgGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, cfg.auraColor:Lerp(BG_SLOT, 0.62)),
			ColorSequenceKeypoint.new(0.65, BG_SLOT),
			ColorSequenceKeypoint.new(1, BG_DEEP),
		})

		-- ZIndex + 1: Circular Aura Halo behind character
		local halo = Instance.new("Frame")
		halo.Name = "RarityHalo"
		halo.AnchorPoint = Vector2.new(0.5, 0.5)
		halo.Position = UDim2.fromScale(0.5, 0.43)
		halo.Size = UDim2.fromScale(0.76, 0.66)
		halo.BackgroundColor3 = cfg.auraColor
		halo.BackgroundTransparency = 0.30
		halo.BorderSizePixel = 0
		halo.ZIndex = 87
		halo.Parent = unitSlot
		Instance.new("UIAspectRatioConstraint", halo).AspectRatio = 1
		corner(halo, 1, 0)
		borderStroke(halo, cfg.rimColor, 1.8, 0.45)

		-- ZIndex + 2: Standardized ViewportFrame (uniform head & shoulder scale across all 4 heroes!)
		local vp = Instance.new("ViewportFrame")
		vp.Name = "CharacterViewport"
		vp.Position = UDim2.fromScale(0, 0.04)
		vp.Size = UDim2.fromScale(1, 0.84)
		vp.BackgroundTransparency = 1
		vp.BorderSizePixel = 0
		vp.Ambient = if cfg.silhouette then Color3.fromRGB(85, 16, 26) else Color3.fromRGB(192, 202, 228)
		vp.LightColor = if cfg.silhouette then Color3.fromRGB(255, 64, 86) else Color3.fromRGB(255, 250, 255)
		vp.LightDirection = Vector3.new(-0.5, -0.7, -1.2)
		vp.ZIndex = 88
		vp.Parent = unitSlot

		local tmpl = towers:FindFirstChild(cfg.id)
		if tmpl and tmpl:IsA("Model") then
			local world = Instance.new("WorldModel")
			world.Parent = vp

			local model = prepareShowcaseModel(tmpl, cfg.id, cfg.silhouette)
			model.Parent = world

			-- Uniform camera anchored relative to Head so all 4 R6 rigs share identical head/shoulder scale
			-- and have generous headroom at top for Broly's spiky hair and Secret's hair tufts!
			local head = model:FindFirstChild("Head")
			local torso = model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso") or model:FindFirstChild("HumanoidRootPart")
			local refPart = (head and head:IsA("BasePart") and head) or (torso and torso:IsA("BasePart") and torso)
			local headPos = if head and head:IsA("BasePart") then head.Position else model:GetPivot().Position + Vector3.new(0, 1.4, 0)
			local frontDir = if refPart then refPart.CFrame.LookVector else model:GetPivot().LookVector
			local rotFront = (CFrame.Angles(0, math.rad(cfg.yaw), 0):VectorToWorldSpace(frontDir)).Unit

			-- Look slightly below head center (0.20 studs) from a fixed 5.65-stud distance at FOV 34
			local lookTarget = headPos - Vector3.new(0, 0.20, 0)
			local camPos = lookTarget + rotFront * 5.65 + Vector3.new(0, 0.08, 0)

			local cam = Instance.new("Camera")
			cam.FieldOfView = 34
			cam.CFrame = CFrame.lookAt(camPos, lookTarget)
			cam.Parent = vp
			vp.CurrentCamera = cam
		end

		-- ZIndex + 3: Bottom 32% Soft Gradient Fade (hides waist cut smoothly into dark card base)
		local bottomFade = Instance.new("Frame")
		bottomFade.Name = "BottomSoftFade"
		bottomFade.AnchorPoint = Vector2.new(0, 1)
		bottomFade.Position = UDim2.fromScale(0, 1)
		bottomFade.Size = UDim2.fromScale(1, 0.36)
		bottomFade.BackgroundColor3 = BG_DEEP
		bottomFade.BorderSizePixel = 0
		bottomFade.ZIndex = 89
		bottomFade.Parent = unitSlot
		local fadeGrad = Instance.new("UIGradient", bottomFade)
		fadeGrad.Rotation = 90
		fadeGrad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0.00, 1.00),
			NumberSequenceKeypoint.new(0.42, 0.22),
			NumberSequenceKeypoint.new(0.75, 0.03),
			NumberSequenceKeypoint.new(1.00, 0.00),
		})

		-- ZIndex + 4: Aligned Name & Rarity Labels at bottom of each UnitSlot
		local nameLbl = Instance.new("TextLabel")
		nameLbl.Name = "UnitNameLabel"
		nameLbl.AnchorPoint = Vector2.new(0.5, 1)
		nameLbl.Position = UDim2.new(0.5, 0, 1, -26)
		nameLbl.Size = UDim2.new(0.92, 0, 0, 24)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Text = cfg.displayName
		nameLbl.TextColor3 = WHITE
		nameLbl.TextXAlignment = Enum.TextXAlignment.Center
		nameLbl.TextYAlignment = Enum.TextYAlignment.Center
		nameLbl.TextScaled = true
		nameLbl.ZIndex = 90
		nameLbl.Parent = unitSlot
		AnimeButton.applyCleanFont(nameLbl, Enum.FontWeight.ExtraBold)
		AnimeButton.applyTextStroke(nameLbl, 1.5, 0.20, STROKE_DARK)
		local nc = Instance.new("UITextSizeConstraint", nameLbl)
		nc.MinTextSize = 12
		nc.MaxTextSize = 19

		local rarityLbl = Instance.new("TextLabel")
		rarityLbl.Name = "UnitRarityLabel"
		rarityLbl.AnchorPoint = Vector2.new(0.5, 1)
		rarityLbl.Position = UDim2.new(0.5, 0, 1, -6)
		rarityLbl.Size = UDim2.new(0.92, 0, 0, 18)
		rarityLbl.BackgroundTransparency = 1
		rarityLbl.Text = cfg.rarityLabel
		rarityLbl.TextColor3 = cfg.rarityColor
		rarityLbl.TextXAlignment = Enum.TextXAlignment.Center
		rarityLbl.TextYAlignment = Enum.TextYAlignment.Center
		rarityLbl.TextScaled = true
		rarityLbl.ZIndex = 90
		rarityLbl.Parent = unitSlot
		AnimeButton.applyCleanFont(rarityLbl, Enum.FontWeight.ExtraBold)
		AnimeButton.applyTextStroke(rarityLbl, 1.4, 0.22, STROKE_DARK)
		local rc = Instance.new("UITextSizeConstraint", rarityLbl)
		rc.MinTextSize = 10
		rc.MaxTextSize = 14

		if cfg.rarity == "Mythic" then
			CrystalTheme.applyRarityGradient(rarityLbl, "Mythic")
		end
		if cfg.isSecret then
			secretRateLabel = rarityLbl
		end
	end

	return secretRateLabel
end

function Banner.mount(opts: {
	rootFrame: Frame,
	player: Player,
	summonRemote: RemoteFunction,
	units: { [string]: any },
	towers: Folder,
	cinematic: any,
	collection: any,
	formatGems: (number) -> string,
	gemsLabel: TextLabel?,
})
	local rootFrame = opts.rootFrame
	local player = opts.player
	local summon = opts.summonRemote
	local units = opts.units
	local towers = opts.towers
	local cinematic = opts.cinematic
	local collection = opts.collection
	local formatGems = opts.formatGems
	local gemsLabel = opts.gemsLabel

	-- Dimmed backdrop
	local backdrop = Instance.new("Frame")
	backdrop.Name = "SummonBackdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromRGB(6, 8, 18)
	backdrop.BackgroundTransparency = 0.42
	backdrop.BorderSizePixel = 0
	backdrop.Visible = false
	backdrop.Active = true
	backdrop.ZIndex = 83
	backdrop.Parent = rootFrame

	-- MainFrame: Scale-based (0.78 x 0.82) + UIAspectRatioConstraint (~1.65) + Neon Purple-Cyan UIStroke
	local panel = Instance.new("CanvasGroup")
	panel.Name = "SummonBannerPanel"
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.Size = UDim2.fromScale(0.80, 0.84)
	panel.BackgroundColor3 = BG_DEEP
	panel.Visible = false
	panel.Active = true
	panel.ZIndex = 85
	panel.Parent = rootFrame
	corner(panel, 0, 16)

	local aspect = Instance.new("UIAspectRatioConstraint")
	aspect.AspectRatio = 1.65
	aspect.AspectType = Enum.AspectType.FitWithinMaxSize
	aspect.DominantAxis = Enum.DominantAxis.Width
	aspect.Parent = panel

	local sizeCap = Instance.new("UISizeConstraint")
	sizeCap.MinSize = Vector2.new(480, 290)
	sizeCap.MaxSize = Vector2.new(1080, 655)
	sizeCap.Parent = panel

	local panelScale = Instance.new("UIScale")
	panelScale.Scale = 1
	panelScale.Parent = panel

	local neonStroke = borderStroke(panel, WHITE, 3.0, 0)
	local strokeGrad = Instance.new("UIGradient", neonStroke)
	strokeGrad.Rotation = 25
	strokeGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(168, 85, 247)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(56, 189, 248)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(168, 85, 247)),
	})

	-- Dedicated cosmic background surface (avoid parenting dark UIGradient directly to CanvasGroup)
	local bgSurface = Instance.new("Frame")
	bgSurface.Name = "BgSurface"
	bgSurface.Size = UDim2.fromScale(1, 1)
	bgSurface.BackgroundColor3 = WHITE
	bgSurface.BorderSizePixel = 0
	bgSurface.ZIndex = 85
	bgSurface.Parent = panel
	corner(bgSurface, 0, 16)

	local bgGrad = Instance.new("UIGradient", bgSurface)
	bgGrad.Rotation = 135
	bgGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(18, 24, 52)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(11, 14, 28)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(28, 16, 48)),
	})

	-- Inner content wrapper with clean outer padding so 4 zones never touch outer border
	local innerWrap = Instance.new("Frame")
	innerWrap.Name = "ZonesContainer"
	innerWrap.Position = UDim2.fromOffset(16, 12)
	innerWrap.Size = UDim2.new(1, -32, 1, -24)
	innerWrap.BackgroundTransparency = 1
	innerWrap.ZIndex = 85
	innerWrap.Parent = panel

	--------------------------------------------------------------------------------
	-- ZONE 1: HeaderBar (~13.5% height, strictly above CharacterShowcase)
	--------------------------------------------------------------------------------
	local headerBar = Instance.new("Frame")
	headerBar.Name = "HeaderBar"
	headerBar.Position = UDim2.fromScale(0, 0)
	headerBar.Size = UDim2.fromScale(1, 0.132)
	headerBar.BackgroundTransparency = 1
	headerBar.ZIndex = 91
	headerBar.Parent = innerWrap

	local titleGem = AnimeButton.createGemMini(headerBar, 40)
	titleGem.AnchorPoint = Vector2.new(0, 0.5)
	titleGem.Position = UDim2.new(0, 2, 0.5, 0)
	titleGem.ZIndex = 92

	local titleLbl = Instance.new("TextLabel")
	titleLbl.Name = "BannerTitle"
	titleLbl.Position = UDim2.new(0, 48, 0, 0)
	titleLbl.Size = UDim2.new(0.56, -48, 0.62, 0)
	titleLbl.BackgroundTransparency = 1
	titleLbl.Text = "TRIỆU HỒI ĐA VŨ TRỤ"
	titleLbl.TextColor3 = WHITE
	titleLbl.TextXAlignment = Enum.TextXAlignment.Left
	titleLbl.TextYAlignment = Enum.TextYAlignment.Center
	titleLbl.TextScaled = true
	titleLbl.ZIndex = 92
	titleLbl.Parent = headerBar
	AnimeButton.applyCleanFont(titleLbl, Enum.FontWeight.ExtraBold)
	AnimeButton.applyTextStroke(titleLbl, 1.8, 0.18, STROKE_DARK)
	local tGrad = Instance.new("UIGradient", titleLbl)
	tGrad.Rotation = 90
	tGrad.Color = ColorSequence.new(Color3.fromRGB(235, 250, 255), Color3.fromRGB(120, 218, 255))
	local tCap = Instance.new("UITextSizeConstraint", titleLbl)
	tCap.MinTextSize = 15
	tCap.MaxTextSize = 28

	local subLbl = Instance.new("TextLabel")
	subLbl.Name = "BannerSubtitle"
	subLbl.Position = UDim2.new(0, 50, 0.62, 0)
	subLbl.Size = UDim2.new(0.52, -50, 0.36, 0)
	subLbl.BackgroundTransparency = 1
	subLbl.Text = "Cơ hội nhận Unit bí mật!"
	subLbl.TextColor3 = Color3.fromRGB(255, 196, 98)
	subLbl.TextXAlignment = Enum.TextXAlignment.Left
	subLbl.TextYAlignment = Enum.TextYAlignment.Center
	subLbl.TextScaled = true
	subLbl.ZIndex = 92
	subLbl.Parent = headerBar
	AnimeButton.applyCleanFont(subLbl, Enum.FontWeight.Bold)
	AnimeButton.applyTextStroke(subLbl, 1.4, 0.25, STROKE_DARK)
	local sCap = Instance.new("UITextSizeConstraint", subLbl)
	sCap.MinTextSize = 11
	sCap.MaxTextSize = 15

	-- Close Button (Top-Right)
	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "CloseBannerBtn"
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.new(1, 0, 0.5, 0)
	closeBtn.Size = UDim2.fromOffset(44, 44)
	closeBtn.ZIndex = 93
	closeBtn.Parent = headerBar
	AnimeButton.apply(closeBtn, "Red", { text = "X", textSize = 20, minTextSize = 14, cornerRadius = 11, padX = 6, padY = 4, zIndex = 93 })

	-- Gems Pill (Left of Close Button)
	local gemsPill = Instance.new("Frame")
	gemsPill.Name = "GemsBalancePill"
	gemsPill.AnchorPoint = Vector2.new(1, 0.5)
	gemsPill.Position = UDim2.new(1, -56, 0.5, 0)
	gemsPill.Size = UDim2.new(0.28, 0, 0, 40)
	gemsPill.BackgroundColor3 = Color3.fromRGB(12, 16, 30)
	gemsPill.BackgroundTransparency = 0.10
	gemsPill.BorderSizePixel = 0
	gemsPill.ZIndex = 92
	gemsPill.Parent = headerBar
	corner(gemsPill, 1, 0)
	borderStroke(gemsPill, Color3.fromRGB(56, 198, 255), 1.8, 0.15)

	local balGem = AnimeButton.createGemMini(gemsPill, 22)
	balGem.AnchorPoint = Vector2.new(0, 0.5)
	balGem.Position = UDim2.new(0, 12, 0.5, 0)
	balGem.ZIndex = 93

	local balanceLbl = Instance.new("TextLabel")
	balanceLbl.Name = "GemsAmount"
	balanceLbl.Position = UDim2.fromOffset(38, 0)
	balanceLbl.Size = UDim2.new(1, -52, 1, 0)
	balanceLbl.BackgroundTransparency = 1
	balanceLbl.TextColor3 = WHITE
	balanceLbl.TextScaled = true
	balanceLbl.TextXAlignment = Enum.TextXAlignment.Right
	balanceLbl.TextYAlignment = Enum.TextYAlignment.Center
	balanceLbl.Text = "0 Gems"
	balanceLbl.ZIndex = 93
	balanceLbl.Parent = gemsPill
	AnimeButton.applyCleanFont(balanceLbl, Enum.FontWeight.Bold)
	AnimeButton.applyTextStroke(balanceLbl, 1.4, 0.25, STROKE_DARK)
	local bCap = Instance.new("UITextSizeConstraint", balanceLbl)
	bCap.MinTextSize = 11
	bCap.MaxTextSize = 17

	--------------------------------------------------------------------------------
	-- ZONE 2: CharacterShowcase (~54.5% height, >= 10px gap below HeaderBar!)
	--------------------------------------------------------------------------------
	local showcase = Instance.new("Frame")
	showcase.Name = "CharacterShowcase"
	showcase.Position = UDim2.fromScale(0, 0.152)
	showcase.Size = UDim2.fromScale(1, 0.538)
	showcase.BackgroundTransparency = 1
	showcase.ClipsDescendants = true
	showcase.ZIndex = 86
	showcase.Parent = innerWrap

	local secretRateLbl = buildCharacterShowcase(showcase, towers)

	--------------------------------------------------------------------------------
	-- ZONE 3: PitySection (~13.8% height, separate translucent dark Frame at ZIndex 92)
	--------------------------------------------------------------------------------
	local pitySection = Instance.new("Frame")
	pitySection.Name = "PitySection"
	pitySection.Position = UDim2.fromScale(0, 0.706)
	pitySection.Size = UDim2.fromScale(1, 0.138)
	pitySection.BackgroundColor3 = Color3.fromRGB(15, 18, 30)
	pitySection.BackgroundTransparency = 0.22
	pitySection.BorderSizePixel = 0
	pitySection.ZIndex = 92
	pitySection.Parent = innerWrap
	corner(pitySection, 0, 10)
	borderStroke(pitySection, Color3.fromRGB(52, 66, 102), 1.4, 0.25)

	local pityPad = Instance.new("UIPadding", pitySection)
	pityPad.PaddingLeft = UDim.new(0, 14)
	pityPad.PaddingRight = UDim.new(0, 14)
	pityPad.PaddingTop = UDim.new(0, 6)
	pityPad.PaddingBottom = UDim.new(0, 5)

	local function createPityColumn(xScale, widthScale, titleText, isRainbow, fillCol)
		local col = Instance.new("Frame")
		col.Position = UDim2.fromScale(xScale, 0)
		col.Size = UDim2.new(widthScale, 0, 0.68, 0)
		col.BackgroundTransparency = 1
		col.ZIndex = 93
		col.Parent = pitySection

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(0.62, 0, 0.52, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text = titleText
		lbl.TextColor3 = if isRainbow then WHITE else fillCol
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.TextYAlignment = Enum.TextYAlignment.Center
		lbl.TextScaled = true
		lbl.ZIndex = 94
		lbl.Parent = col
		AnimeButton.applyCleanFont(lbl, Enum.FontWeight.Bold)
		AnimeButton.applyTextStroke(lbl, 1.4, 0.25, STROKE_DARK)
		local lc = Instance.new("UITextSizeConstraint", lbl)
		lc.MinTextSize = 11
		lc.MaxTextSize = 15
		if isRainbow then CrystalTheme.applyRarityGradient(lbl, "Mythic") end

		local countLbl = Instance.new("TextLabel")
		countLbl.AnchorPoint = Vector2.new(1, 0)
		countLbl.Position = UDim2.fromScale(1, 0)
		countLbl.Size = UDim2.new(0.38, 0, 0.52, 0)
		countLbl.BackgroundTransparency = 1
		countLbl.Text = if isRainbow then "0 / 200" else "0 / 50"
		countLbl.TextColor3 = WHITE
		countLbl.TextXAlignment = Enum.TextXAlignment.Right
		countLbl.TextYAlignment = Enum.TextYAlignment.Center
		countLbl.TextScaled = true
		countLbl.ZIndex = 94
		countLbl.Parent = col
		AnimeButton.applyCleanFont(countLbl, Enum.FontWeight.Bold)
		AnimeButton.applyTextStroke(countLbl, 1.4, 0.25, STROKE_DARK)
		local cc = Instance.new("UITextSizeConstraint", countLbl)
		cc.MinTextSize = 11
		cc.MaxTextSize = 15

		local track = Instance.new("Frame")
		track.AnchorPoint = Vector2.new(0, 1)
		track.Position = UDim2.fromScale(0, 0.96)
		track.Size = UDim2.new(1, 0, 0, 11)
		track.BackgroundColor3 = Color3.fromRGB(8, 10, 18)
		track.BorderSizePixel = 0
		track.ClipsDescendants = true
		track.ZIndex = 94
		track.Parent = col
		corner(track, 1, 0)
		borderStroke(track, Color3.fromRGB(38, 46, 72), 1.2, 0.2)

		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(0, 1)
		fill.BackgroundColor3 = if isRainbow then WHITE else fillCol
		fill.BorderSizePixel = 0
		fill.ZIndex = 95
		fill.Parent = track
		corner(fill, 1, 0)
		if isRainbow then
			local g = Instance.new("UIGradient", fill)
			g.Color = RAINBOW_SEQ
		else
			local g = Instance.new("UIGradient", fill)
			g.Color = ColorSequence.new(Color3.fromRGB(240, 160, 0), Color3.fromRGB(255, 236, 112))
		end

		return function(cur, maxVal)
			countLbl.Text = string.format("%d / %d", cur or 0, maxVal)
			TweenService:Create(fill, TweenInfo.new(0.28), {
				Size = UDim2.fromScale(math.clamp((cur or 0) / math.max(1, maxVal), 0, 1), 1),
			}):Play()
		end
	end

	local updateLegendaryPity = createPityColumn(0.00, 0.48, "Legendary Pity", false, RARITY_COLORS.Legendary)
	local updateMythicPity    = createPityColumn(0.52, 0.48, "Mythic Pity",    true,  WHITE)

	local statusLbl = Instance.new("TextLabel")
	statusLbl.Name = "StatusNote"
	statusLbl.AnchorPoint = Vector2.new(0.5, 1)
	statusLbl.Position = UDim2.fromScale(0.5, 1)
	statusLbl.Size = UDim2.new(1, 0, 0.28, 0)
	statusLbl.BackgroundTransparency = 1
	statusLbl.TextColor3 = Color3.fromRGB(192, 206, 232)
	statusLbl.TextXAlignment = Enum.TextXAlignment.Center
	statusLbl.TextYAlignment = Enum.TextYAlignment.Center
	statusLbl.TextScaled = true
	statusLbl.Text = "Mythic Pity ưu tiên khi trùng mốc • Secret không có Pity"
	statusLbl.ZIndex = 94
	statusLbl.Parent = pitySection
	AnimeButton.applyCleanFont(statusLbl, Enum.FontWeight.Medium)
	local stCap = Instance.new("UITextSizeConstraint", statusLbl)
	stCap.MinTextSize = 10
	stCap.MaxTextSize = 13

	--------------------------------------------------------------------------------
	-- ZONE 4: ActionFooter (~14% height, 4 equal-height buttons with 12px gap)
	--------------------------------------------------------------------------------
	local actionRow = Instance.new("Frame")
	actionRow.Name = "SummonActionRow"
	actionRow.AnchorPoint = Vector2.new(0.5, 1)
	actionRow.Position = UDim2.fromScale(0.5, 1)
	actionRow.Size = UDim2.fromScale(1, 0.138)
	actionRow.BackgroundTransparency = 1
	actionRow.ZIndex = 92
	actionRow.Parent = innerWrap

	local rowLayout = Instance.new("UIListLayout")
	rowLayout.FillDirection = Enum.FillDirection.Horizontal
	rowLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	rowLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
	rowLayout.SortOrder = Enum.SortOrder.LayoutOrder
	rowLayout.Padding = UDim.new(0, 12)
	rowLayout.Parent = actionRow

	local btnOne = Instance.new("TextButton")
	btnOne.Name = "SummonOne"
	btnOne.LayoutOrder = 1
	btnOne.Size = UDim2.new(0.27, -9, 0.92, 0)
	btnOne.ZIndex = 93
	btnOne.Parent = actionRow
	AnimeButton.apply(btnOne, "Blue", { text = "TRIỆU HỒI x1", priceText = "50", textSize = 19, minTextSize = 13, cornerRadius = 11, zIndex = 93 })

	local btnTen = Instance.new("TextButton")
	btnTen.Name = "SummonTen"
	btnTen.LayoutOrder = 2
	btnTen.Size = UDim2.new(0.29, -9, 0.92, 0)
	btnTen.ZIndex = 93
	btnTen.Parent = actionRow
	AnimeButton.apply(btnTen, "Blue", { text = "TRIỆU HỒI x10", priceText = "500", textSize = 19, minTextSize = 13, cornerRadius = 11, zIndex = 93 })

	local btnRates = Instance.new("TextButton")
	btnRates.Name = "RatesButton"
	btnRates.LayoutOrder = 3
	btnRates.Size = UDim2.new(0.22, -9, 0.92, 0)
	btnRates.ZIndex = 93
	btnRates.Parent = actionRow
	AnimeButton.apply(btnRates, "Purple", { text = "CHI TIẾT TỶ LỆ", textSize = 18, minTextSize = 13, cornerRadius = 11, zIndex = 93 })

	local btnFx = Instance.new("TextButton")
	btnFx.Name = "FxToggleButton"
	btnFx.LayoutOrder = 4
	btnFx.Size = UDim2.new(0.22, -9, 0.92, 0)
	btnFx.ZIndex = 93
	btnFx.Parent = actionRow
	AnimeButton.apply(btnFx, "Yellow", { text = "HIỆU ỨNG: BẬT", textSize = 18, minTextSize = 13, cornerRadius = 11, zIndex = 93 })

	--------------------------------------------------------------------------------
	-- RESULTS OVERLAY (Replaces Zone 2+3 cleanly when displaying summon results)
	--------------------------------------------------------------------------------
	local resultsFrame = Instance.new("Frame")
	resultsFrame.Name = "ResultsContainer"
	resultsFrame.Position = UDim2.fromScale(0, 0.152)
	resultsFrame.Size = UDim2.fromScale(1, 0.692)
	resultsFrame.BackgroundColor3 = Color3.fromRGB(13, 17, 32)
	resultsFrame.BorderSizePixel = 0
	resultsFrame.Visible = false
	resultsFrame.ZIndex = 96
	resultsFrame.Parent = innerWrap
	corner(resultsFrame, 0, 12)
	borderStroke(resultsFrame, Color3.fromRGB(62, 84, 132), 1.8, 0.2)

	local resTitle = Instance.new("TextLabel")
	resTitle.Position = UDim2.fromOffset(16, 8)
	resTitle.Size = UDim2.new(0.6, 0, 0, 30)
	resTitle.BackgroundTransparency = 1
	resTitle.Text = "KẾT QUẢ TRIỆU HỒI"
	resTitle.TextColor3 = Color3.fromRGB(255, 218, 108)
	resTitle.TextXAlignment = Enum.TextXAlignment.Left
	resTitle.TextScaled = true
	resTitle.ZIndex = 97
	resTitle.Parent = resultsFrame
	AnimeButton.applyCleanFont(resTitle, Enum.FontWeight.ExtraBold)
	AnimeButton.applyTextStroke(resTitle, 1.6, 0.2, STROKE_DARK)
	local rtc = Instance.new("UITextSizeConstraint", resTitle); rtc.MaxTextSize = 22

	local resScroll = Instance.new("ScrollingFrame")
	resScroll.Position = UDim2.fromOffset(12, 44)
	resScroll.Size = UDim2.new(1, -24, 1, -54)
	resScroll.BackgroundTransparency = 1
	resScroll.BorderSizePixel = 0
	resScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	resScroll.CanvasSize = UDim2.new()
	resScroll.ScrollBarThickness = 5
	resScroll.ZIndex = 97
	resScroll.Parent = resultsFrame

	local resGrid = Instance.new("UIGridLayout")
	resGrid.CellSize = UDim2.fromOffset(164, 176)
	resGrid.CellPadding = UDim2.fromOffset(10, 10)
	resGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	resGrid.SortOrder = Enum.SortOrder.LayoutOrder
	resGrid.Parent = resScroll

	--------------------------------------------------------------------------------
	-- RATES DETAIL POPUP (11-Unit Grid Cards from Registry)
	--------------------------------------------------------------------------------
	local ratesPopup = Instance.new("Frame")
	ratesPopup.Name = "RatesDetailPopup"
	ratesPopup.AnchorPoint = Vector2.new(0.5, 0.5)
	ratesPopup.Position = UDim2.fromScale(0.5, 0.5)
	ratesPopup.Size = UDim2.fromScale(0.94, 0.90)
	ratesPopup.BackgroundColor3 = Color3.fromRGB(11, 15, 30)
	ratesPopup.BorderSizePixel = 0
	ratesPopup.Visible = false
	ratesPopup.Active = true
	ratesPopup.ZIndex = 105
	ratesPopup.Parent = panel
	corner(ratesPopup, 0, 14)
	borderStroke(ratesPopup, Color3.fromRGB(152, 71, 223), 2.4, 0.1)

	local ratesTitle = Instance.new("TextLabel")
	ratesTitle.Position = UDim2.fromOffset(18, 12)
	ratesTitle.Size = UDim2.fromOffset(360, 30)
	ratesTitle.BackgroundTransparency = 1
	ratesTitle.Text = "CHI TIẾT TỶ LỆ TRIỆU HỒI"
	ratesTitle.TextColor3 = WHITE
	ratesTitle.TextXAlignment = Enum.TextXAlignment.Left
	ratesTitle.TextScaled = true
	ratesTitle.ZIndex = 106
	ratesTitle.Parent = ratesPopup
	AnimeButton.applyCleanFont(ratesTitle, Enum.FontWeight.ExtraBold)
	AnimeButton.applyTextStroke(ratesTitle, 1.6, 0.2, STROKE_DARK)
	local rateCap = Instance.new("UITextSizeConstraint", ratesTitle); rateCap.MaxTextSize = 22

	local ratesClose = Instance.new("TextButton")
	ratesClose.AnchorPoint = Vector2.new(1, 0)
	ratesClose.Position = UDim2.new(1, -12, 0, 10)
	ratesClose.Size = UDim2.fromOffset(38, 38)
	ratesClose.ZIndex = 107
	ratesClose.Parent = ratesPopup
	AnimeButton.apply(ratesClose, "Red", { text = "X", textSize = 18, minTextSize = 12, cornerRadius = 10, padX = 4, padY = 4, zIndex = 107 })
	ratesClose.Activated:Connect(function() ratesPopup.Visible = false end)

	local ratesScroll = Instance.new("ScrollingFrame")
	ratesScroll.Position = UDim2.fromOffset(14, 52)
	ratesScroll.Size = UDim2.new(1, -28, 1, -64)
	ratesScroll.BackgroundTransparency = 1
	ratesScroll.BorderSizePixel = 0
	ratesScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	ratesScroll.CanvasSize = UDim2.new()
	ratesScroll.ScrollBarThickness = 5
	ratesScroll.ZIndex = 106
	ratesScroll.Parent = ratesPopup

	local ratesGrid = Instance.new("UIGridLayout")
	ratesGrid.CellSize = UDim2.fromOffset(186, 162)
	ratesGrid.CellPadding = UDim2.fromOffset(10, 10)
	ratesGrid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	ratesGrid.SortOrder = Enum.SortOrder.LayoutOrder
	ratesGrid.Parent = ratesScroll

	local function populateGrid(targetScroll, entries, isResult)
		for _, ch in ipairs(targetScroll:GetChildren()) do
			if ch:IsA("Frame") then ch:Destroy() end
		end
		for idx, entry in ipairs(entries) do
			local info = units[entry.id]
			if not info then continue end
			local tint = RARITY_COLORS[info.rarity] or RARITY_COLORS.Rare
			local card = Instance.new("Frame")
			card.LayoutOrder = idx
			card.BackgroundColor3 = WHITE
			card.BorderSizePixel = 0
			card.ZIndex = targetScroll.ZIndex + 1
			card.Parent = targetScroll
			corner(card, 0, 11)
			local g = Instance.new("UIGradient", card)
			g.Rotation = 80
			g.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, tint:Lerp(Color3.fromRGB(16, 22, 48), 0.52)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 12, 26)),
			})
			local cs = borderStroke(card, tint, if info.rarity == "Secret" or info.rarity == "Mythic" then 2.2 else 1.6)
			CrystalTheme.applyRarityGradient(cs, info.rarity)

			CrystalTheme.heroPortrait(card, towers:FindFirstChild(entry.id))
			local p = card:FindFirstChild("HeroPortrait")
			if p then
				p.Size = UDim2.fromScale(1, 0.62)
				p.ZIndex = card.ZIndex + 1
			end

			local n = Instance.new("TextLabel")
			n.Position = UDim2.fromScale(0.05, 0.63)
			n.Size = UDim2.fromScale(0.90, 0.16)
			n.BackgroundTransparency = 1
			n.TextColor3 = WHITE
			n.TextScaled = true
			n.Text = info.name
			n.ZIndex = card.ZIndex + 2
			n.Parent = card
			AnimeButton.applyCleanFont(n, Enum.FontWeight.Bold)
			AnimeButton.applyTextStroke(n, 1.4, 0.25, STROKE_DARK)
			local nc = Instance.new("UITextSizeConstraint", n); nc.MaxTextSize = 15

			local r = Instance.new("TextLabel")
			r.Position = UDim2.fromScale(0.05, 0.80)
			r.Size = UDim2.fromScale(0.50, 0.14)
			r.BackgroundTransparency = 1
			r.TextColor3 = tint
			r.TextXAlignment = Enum.TextXAlignment.Left
			r.TextScaled = true
			r.Text = string.upper(info.rarity)
			r.ZIndex = card.ZIndex + 2
			r.Parent = card
			AnimeButton.applyCleanFont(r, Enum.FontWeight.Bold)
			CrystalTheme.applyRarityGradient(r, info.rarity)
			local rc = Instance.new("UITextSizeConstraint", r); rc.MaxTextSize = 12

			local d = Instance.new("TextLabel")
			d.Position = UDim2.fromScale(0.54, 0.80)
			d.Size = UDim2.fromScale(0.42, 0.14)
			d.BackgroundTransparency = 1
			d.TextColor3 = if isResult and entry.detail == "NEW" then Color3.fromRGB(112, 249, 192) else Color3.fromRGB(255, 224, 130)
			d.TextXAlignment = Enum.TextXAlignment.Right
			d.TextScaled = true
			d.Text = entry.detail
			d.ZIndex = card.ZIndex + 2
			d.Parent = card
			AnimeButton.applyCleanFont(d, Enum.FontWeight.Bold)
			local dc = Instance.new("UITextSizeConstraint", d); dc.MaxTextSize = 12
		end
	end

	--------------------------------------------------------------------------------
	-- SERVER INTERACTION (Preserves 100% existing backend & Cosmic Cinematic)
	--------------------------------------------------------------------------------
	local state, busy, showingResults = nil, false, false
	local finishReveal = nil
	local lastCount = 1
	local animationMode = "Full"
	local lastRateEntries = {}

	btnFx.Activated:Connect(function()
		animationMode = if animationMode == "Full" then "Short" elseif animationMode == "Short" then "Skip" else "Full"
		AnimeButton.setText(btnFx, if animationMode == "Full" then "HIỆU ỨNG: BẬT" elseif animationMode == "Short" then "HIỆU ỨNG: NGẮN" else "HIỆU ỨNG: TẮT")
	end)

	local function refreshState(data)
		state = data
		balanceLbl.Text = formatGems(data.gems or 0) .. " Gems"
		updateLegendaryPity(data.legendary or 0, 50)
		updateMythicPity(data.mythic or 0, 200)
		if secretRateLbl and data.rates and type(data.rates.AllMight) == "number" then
			secretRateLbl.Text = string.format("SECRET • %.2f%%", data.rates.AllMight)
		end
		statusLbl.Text = "Mythic Pity ưu tiên khi trùng mốc • Secret không có Pity"
	end

	local function invoke(count, sequence)
		local ok, result = pcall(function() return summon:InvokeServer(count, sequence) end)
		return if ok and type(result) == "table" then result else { error = "Connection" }
	end

	local function showBanner()
		if busy then return end
		busy = true
		local data = invoke(0)
		busy = false
		if data.error then statusLbl.Text = tostring(data.error); return end
		refreshState(data)
		showingResults = false
		resultsFrame.Visible = false
		showcase.Visible = true
		pitySection.Visible = true
		ratesPopup.Visible = false
		AnimeButton.setColor(btnOne, "Blue")
		AnimeButton.setText(btnOne, "TRIỆU HỒI x1", "50")
		AnimeButton.setColor(btnTen, "Blue")
		AnimeButton.setText(btnTen, "TRIỆU HỒI x10", "500")
		AnimeButton.setColor(btnRates, "Purple")
		AnimeButton.setText(btnRates, "CHI TIẾT TỶ LỆ")
		btnRates.Visible = true
		btnFx.Visible = true

		lastRateEntries = {}
		for id, chance in pairs(data.rates or {}) do
			if units[id] then
				table.insert(lastRateEntries, { id = id, detail = string.format("%.2f%%", chance) })
			end
		end
		table.sort(lastRateEntries, function(a, b)
			local ra = CrystalTheme.rarityRank[units[a.id].rarity] or 0
			local rb = CrystalTheme.rarityRank[units[b.id].rarity] or 0
			if ra ~= rb then return ra > rb end
			return units[a.id].name < units[b.id].name
		end)
	end

	local function pull(count)
		if busy or not state then return end
		busy = true
		AnimeButton.setEnabled(btnOne, false)
		AnimeButton.setEnabled(btnTen, false)
		local data = invoke(count, (state.sequence or 0) + 1)
		busy = false
		AnimeButton.setEnabled(btnOne, true)
		AnimeButton.setEnabled(btnTen, true)
		if data.error then
			statusLbl.Text = if data.error == "NotEnoughGems" then "Không đủ Gems!" else tostring(data.error)
			return
		end
		refreshState(data)
		showingResults = true
		lastCount = count
		local entries = {}
		for _, reward in ipairs(data.results or {}) do
			table.insert(entries, {
				id = reward.id,
				detail = if reward.shards == 0 then "NEW" else ("+" .. tostring(reward.shards) .. " Shards"),
			})
		end
		local completed = false
		local function finish()
			if completed then return end
			completed = true
			finishReveal = nil
			actionRow.Visible = true
			showcase.Visible = false
			pitySection.Visible = false
			resultsFrame.Visible = true
			AnimeButton.setColor(btnOne, "Green")
			AnimeButton.setText(btnOne, "TIẾP TỤC", "")
			AnimeButton.setColor(btnTen, "Blue")
			AnimeButton.setText(btnTen, string.format("TRIỆU HỒI x%d", count), tostring(count * 50))
			AnimeButton.setColor(btnRates, "Yellow")
			AnimeButton.setText(btnRates, "BỘ SƯU TẬP")
			populateGrid(resScroll, entries, true)
		end
		if animationMode == "Skip" or #entries == 0 then finish(); return end
		actionRow.Visible = false
		finishReveal = cinematic.play(entries, units, animationMode, finish, {
			count = count,
			onSummonAgain = function() pull(count) end,
		})
		if not finishReveal then finish() end
	end

	btnOne.Activated:Connect(function()
		if showingResults then showBanner() else pull(1) end
	end)
	btnTen.Activated:Connect(function()
		pull(if showingResults then lastCount else 10)
	end)
	btnRates.Activated:Connect(function()
		if showingResults then
			AnimeButton.closeModal(panel, panelScale, 1, backdrop)
			collection.open()
		else
			populateGrid(ratesScroll, lastRateEntries, false)
			ratesPopup.Visible = true
		end
	end)
	closeBtn.Activated:Connect(function()
		if finishReveal then finishReveal() end
		ratesPopup.Visible = false
		AnimeButton.closeModal(panel, panelScale, 1, backdrop)
	end)

	local function open()
		if player:GetAttribute("DeckMatchId") then return end
		AnimeButton.openModal(panel, panelScale, 1, backdrop)
		showBanner()
	end

	local function connectButton(item)
		if item:IsA("GuiButton") and (item.Name == "SummonButton" or item.Name == "Btn_Summon" or item.Name == "PlusButton") then
			item.Activated:Connect(open)
		end
	end
	for _, item in player.PlayerGui:GetDescendants() do connectButton(item) end
	player.PlayerGui.DescendantAdded:Connect(connectButton)

	ProximityPromptService.PromptTriggered:Connect(function(prompt, who)
		local lobby = workspace:FindFirstChild("MainLobby")
		if who == player and lobby and prompt:IsDescendantOf(lobby)
			and prompt:HasTag("DeckOfficialSummonPrompt") then
			open()
		end
	end)

	local function updateGems()
		local amount = player:GetAttribute("DeckGems")
		if type(amount) == "number" and gemsLabel then
			gemsLabel.Text = "◇ " .. formatGems(amount)
		end
	end
	player:GetAttributeChangedSignal("DeckGems"):Connect(updateGems)
	updateGems()

	return { open = open, panel = panel }
end

return Banner
