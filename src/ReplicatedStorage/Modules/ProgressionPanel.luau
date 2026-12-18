-- ProgressionPanel.luau: Premium Anime Tower Defense Progression Views
-- Supports: All / Daily / Weekly Quests (2-column + Search + Detail + Claim),
-- Achievements, 7-Day Daily Rewards Grid, and 11-Unit Collection-style Unit Index.
-- Caller owns all claim/refresh I/O. Zero backend logic changes.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local CrystalTheme = nil
pcall(function()
	local mods = ReplicatedStorage:FindFirstChild("Modules")
	local mod = mods and mods:FindFirstChild("CrystalMenuTheme")
	if mod then CrystalTheme = require(mod) end
end)

local Panel = {}

--------------------------------------------------------------------------------
-- LOCAL THEME & UI HELPERS (Self-contained to avoid conflicts with shared themes)
--------------------------------------------------------------------------------
local PALETTE = {
	bgDeep   = Color3.fromRGB(10, 13, 22),
	bgPanel  = Color3.fromRGB(15, 20, 34),
	bgCard   = Color3.fromRGB(20, 26, 42),
	bgCardHi = Color3.fromRGB(28, 36, 58),
	bgInput  = Color3.fromRGB(12, 16, 28),
	border   = Color3.fromRGB(52, 64, 92),
	textMain = Color3.fromRGB(248, 250, 255),
	textSub  = Color3.fromRGB(168, 182, 210),
	textMute = Color3.fromRGB(115, 128, 156),
	gold     = Color3.fromRGB(250, 204, 21),
	goldDeep = Color3.fromRGB(180, 120, 14),
	cyan     = Color3.fromRGB(56, 189, 248),
	purple   = Color3.fromRGB(168, 85, 247),
	red      = Color3.fromRGB(248, 113, 113),
	green    = Color3.fromRGB(74, 222, 128),
	greenDeep= Color3.fromRGB(22, 128, 66),
	blue     = Color3.fromRGB(96, 165, 250),
}

local CATEGORY_META = {
	daily        = { label = "Daily Quest",  color = PALETTE.cyan,   dark = Color3.fromRGB(12, 34, 52) },
	weekly       = { label = "Weekly Quest", color = PALETTE.purple, dark = Color3.fromRGB(32, 18, 56) },
	achievements = { label = "Achievement",  color = PALETTE.red,    dark = Color3.fromRGB(48, 18, 26) },
}

local RARITY_RANK = { Secret = 5, Mythic = 4, Legendary = 3, Epic = 2, Rare = 1 }
local RARITY_COLOR = {
	Secret    = Color3.fromRGB(255, 224, 130),
	Mythic    = Color3.fromRGB(255, 170, 255),
	Legendary = Color3.fromRGB(250, 204, 21),
	Epic      = Color3.fromRGB(168, 85, 247),
	Rare      = Color3.fromRGB(56, 189, 248),
}

local function corner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 8)
	c.Parent = parent
	return c
end

local function stroke(parent, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = color
	s.Thickness = thickness or 1.5
	s.Transparency = transparency or 0
	s.Parent = parent
	return s
end

local function textStroke(parent, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Color = Color3.fromRGB(6, 8, 14)
	s.Thickness = thickness or 1.6
	s.Transparency = transparency or 0.15
	s.Parent = parent
	return s
end

local function grad(parent, c0, c1, rot)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new(c0, c1)
	g.Rotation = rot or 90
	g.Parent = parent
	return g
end

local function pad(parent, t, b, l, r)
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, t or 0)
	p.PaddingBottom = UDim.new(0, b or t or 0)
	p.PaddingLeft = UDim.new(0, l or t or 0)
	p.PaddingRight = UDim.new(0, r or l or t or 0)
	p.Parent = parent
	return p
end

local function formatCountdown(targetUtc)
	if type(targetUtc) ~= "number" then return nil end
	local rem = math.max(0, math.floor(targetUtc - os.time()))
	local days = math.floor(rem / 86400)
	local hours = math.floor((rem % 86400) / 3600)
	local mins = math.floor((rem % 3600) / 60)
	if days > 0 then
		return string.format("%dd %dh", days, hours)
	elseif hours > 0 then
		return string.format("%dh %02dm", hours, mins)
	else
		return string.format("%dm", math.max(1, mins))
	end
end

local function formatNumber(n)
	if type(n) ~= "number" then return tostring(n or "0") end
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

local function bindHover(btn, normalCol, hoverCol)
	local sc = Instance.new("UIScale")
	sc.Parent = btn
	btn.MouseEnter:Connect(function()
		if not btn.Interactable then return end
		TweenService:Create(sc, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1.02 }):Play()
		if hoverCol then
			TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = hoverCol }):Play()
		end
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		if normalCol then
			TweenService:Create(btn, TweenInfo.new(0.12), { BackgroundColor3 = normalCol }):Play()
		end
	end)
	btn.MouseButton1Down:Connect(function()
		if not btn.Interactable then return end
		TweenService:Create(sc, TweenInfo.new(0.08), { Scale = 0.97 }):Play()
	end)
	btn.MouseButton1Up:Connect(function()
		TweenService:Create(sc, TweenInfo.new(0.1), { Scale = 1.01 }):Play()
	end)
end

-- Drawn crisp Crystal Gem icon (safe, zero broken emoji/font boxes!)
local function createGemIcon(parent, sizePx, pos)
	local holder = Instance.new("Frame")
	holder.Name = "GemIcon"
	holder.Size = UDim2.fromOffset(sizePx, sizePx)
	holder.Position = pos or UDim2.new(0, 0, 0.5, 0)
	holder.AnchorPoint = Vector2.new(0, 0.5)
	holder.BackgroundTransparency = 1
	holder.Parent = parent

	local glow = Instance.new("Frame")
	glow.Size = UDim2.fromScale(1, 1)
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
	glow.BackgroundTransparency = 0.72
	glow.BorderSizePixel = 0
	glow.Parent = holder
	corner(glow, 99)

	local outer = Instance.new("Frame")
	outer.Size = UDim2.fromScale(0.66, 0.66)
	outer.AnchorPoint = Vector2.new(0.5, 0.5)
	outer.Position = UDim2.fromScale(0.5, 0.5)
	outer.Rotation = 45
	outer.BackgroundColor3 = Color3.new(1, 1, 1)
	outer.BorderSizePixel = 0
	outer.Parent = holder
	corner(outer, math.max(2, math.floor(sizePx * 0.14)))
	grad(outer, Color3.fromRGB(165, 243, 252), Color3.fromRGB(147, 51, 234), 45)
	stroke(outer, Color3.fromRGB(224, 242, 254), math.max(1, sizePx * 0.06), 0.1)

	local shine = Instance.new("Frame")
	shine.Size = UDim2.fromScale(0.32, 0.32)
	shine.AnchorPoint = Vector2.new(0.5, 0.5)
	shine.Position = UDim2.fromScale(0.38, 0.38)
	shine.BackgroundColor3 = Color3.new(1, 1, 1)
	shine.BackgroundTransparency = 0.2
	shine.BorderSizePixel = 0
	shine.Parent = outer
	corner(shine, 2)

	return holder
end

-- Drawn crisp XP Star icon
local function createXpIcon(parent, sizePx)
	local holder = Instance.new("Frame")
	holder.Name = "XpIcon"
	holder.Size = UDim2.fromOffset(sizePx, sizePx)
	holder.AnchorPoint = Vector2.new(0.5, 0.5)
	holder.Position = UDim2.fromScale(0.5, 0.42)
	holder.BackgroundColor3 = Color3.fromRGB(250, 204, 21)
	holder.BorderSizePixel = 0
	holder.Parent = parent
	corner(holder, 99)
	grad(holder, Color3.fromRGB(254, 240, 138), Color3.fromRGB(234, 179, 8), 90)
	stroke(holder, Color3.fromRGB(255, 251, 235), 1.5, 0.15)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.FredokaOne
	lbl.TextSize = math.max(11, math.floor(sizePx * 0.42))
	lbl.TextColor3 = Color3.fromRGB(58, 32, 6)
	lbl.Text = "XP"
	lbl.Parent = holder
	return holder
end

-- Helper: render 3D unit portrait inside a ViewportFrame
local function populatePortrait(container, unitId)
	local towers = ReplicatedStorage:FindFirstChild("Towers")
	local template = towers and towers:FindFirstChild(unitId)
	if not template or not template:IsA("Model") then return nil end

	local vp = Instance.new("ViewportFrame")
	vp.Name = "UnitPortrait"
	vp.Size = UDim2.fromScale(1, 1)
	vp.BackgroundTransparency = 1
	vp.Ambient = Color3.fromRGB(210, 220, 240)
	vp.LightColor = Color3.fromRGB(255, 255, 255)
	vp.LightDirection = Vector3.new(1, -1, -1.5)
	vp.Parent = container

	local world = Instance.new("WorldModel")
	world.Parent = vp

	local clone = template:Clone()
	for _, d in ipairs(clone:GetDescendants()) do
		if d:IsA("LuaSourceContainer") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
			d.CastShadow = false
		end
	end
	clone.Parent = world

	local cf, size = clone:GetBoundingBox()
	local pivotOffset = clone:GetPivot():ToObjectSpace(cf)
	clone:PivotTo(CFrame.Angles(0, math.rad(165), 0) * pivotOffset:Inverse())

	local cam = Instance.new("Camera")
	cam.FieldOfView = 42
	local maxDim = math.max(size.X, size.Y, size.Z, 3)
	cam.CFrame = CFrame.lookAt(Vector3.new(0, size.Y * 0.18, maxDim * 1.48), Vector3.new(0, size.Y * 0.12, 0))
	cam.Parent = vp
	vp.CurrentCamera = cam
	return vp
end

--------------------------------------------------------------------------------
-- 1. TWO-COLUMN QUEST & ACHIEVEMENT VIEW (All / Daily / Weekly / Achievements)
--------------------------------------------------------------------------------
local function mountQuests(root, kind, data, onClaim, theme)
	local accent = (theme and theme.accent) or (CATEGORY_META[kind] and CATEGORY_META[kind].color) or PALETTE.gold
	local accentDark = (theme and theme.dark) or Color3.fromRGB(24, 30, 50)
	local rows = data.rows or {}

	local isMobile = root.AbsoluteSize.X > 0 and root.AbsoluteSize.X < 620
	local selectedRow = rows[1]
	local searchQuery = ""
	local cardRefs = {}
	local claimingKey = nil

	-- LEFT COLUMN: Search + Scrollable Quest Cards
	local leftCol = Instance.new("Frame")
	leftCol.Name = "QuestListColumn"
	leftCol.Size = if isMobile then UDim2.fromScale(1, 1) else UDim2.new(0.475, -6, 1, 0)
	leftCol.Position = UDim2.fromScale(0, 0)
	leftCol.BackgroundTransparency = 1
	leftCol.Parent = root

	-- Search Bar
	local searchWrap = Instance.new("Frame")
	searchWrap.Name = "SearchBar"
	searchWrap.Size = UDim2.new(1, 0, 0, 36)
	searchWrap.BackgroundColor3 = PALETTE.bgInput
	searchWrap.BorderSizePixel = 0
	searchWrap.Parent = leftCol
	corner(searchWrap, 8)
	stroke(searchWrap, PALETTE.border, 1.3, 0.25)

	local searchTag = Instance.new("TextLabel")
	searchTag.Size = UDim2.fromOffset(26, 36)
	searchTag.Position = UDim2.fromOffset(8, 0)
	searchTag.BackgroundTransparency = 1
	searchTag.Font = Enum.Font.GothamBold
	searchTag.TextSize = 12
	searchTag.TextColor3 = PALETTE.textMute
	searchTag.Text = "Q"
	searchTag.Parent = searchWrap

	local searchBox = Instance.new("TextBox")
	searchBox.Name = "SearchInput"
	searchBox.Position = UDim2.fromOffset(32, 0)
	searchBox.Size = UDim2.new(1, -40, 1, 0)
	searchBox.BackgroundTransparency = 1
	searchBox.ClearTextOnFocus = false
	searchBox.Font = Enum.Font.GothamMedium
	searchBox.TextSize = 13
	searchBox.TextXAlignment = Enum.TextXAlignment.Left
	searchBox.TextColor3 = PALETTE.textMain
	searchBox.PlaceholderColor3 = PALETTE.textMute
	searchBox.PlaceholderText = if kind == "achievements" then "Search achievements..." else "Search quests..."
	searchBox.Text = ""
	searchBox.Parent = searchWrap

	-- Scrollable Quest List
	local listFrame = Instance.new("ScrollingFrame")
	listFrame.Name = "QuestScroll"
	listFrame.Position = UDim2.fromOffset(0, 44)
	listFrame.Size = UDim2.new(1, 0, 1, -44)
	listFrame.BackgroundColor3 = Color3.fromRGB(11, 15, 26)
	listFrame.BackgroundTransparency = 0.25
	listFrame.BorderSizePixel = 0
	listFrame.CanvasSize = UDim2.new()
	listFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
	listFrame.ScrollingDirection = Enum.ScrollingDirection.Y
	listFrame.ScrollBarThickness = 4
	listFrame.ScrollBarImageColor3 = accent
	listFrame.Parent = leftCol
	corner(listFrame, 10)
	stroke(listFrame, PALETTE.border, 1.2, 0.45)
	pad(listFrame, 8, 10, 8, 10)

	local listLayout = Instance.new("UIListLayout")
	listLayout.SortOrder = Enum.SortOrder.LayoutOrder
	listLayout.Padding = UDim.new(0, 8)
	listLayout.Parent = listFrame

	-- RIGHT COLUMN: Quest Detail Panel
	local rightCol = Instance.new("Frame")
	rightCol.Name = "QuestDetailColumn"
	rightCol.Size = if isMobile then UDim2.fromScale(1, 1) else UDim2.new(0.525, -6, 1, 0)
	rightCol.Position = if isMobile then UDim2.fromScale(0, 0) else UDim2.new(0.475, 6, 0, 0)
	rightCol.BackgroundColor3 = PALETTE.bgPanel
	rightCol.BorderSizePixel = 0
	rightCol.Visible = not isMobile
	rightCol.Parent = root
	corner(rightCol, 12)
	local detailStroke = stroke(rightCol, accent, 1.8, 0.15)
	local detailGrad = grad(rightCol, accentDark:Lerp(PALETTE.bgPanel, 0.35), PALETTE.bgDeep, 135)
	pad(rightCol, 16, 16, 18, 18)

	local function rowKey(r)
		return (r.group or kind) .. ":" .. tostring(r.id)
	end

	local function renderDetail(row)
		for _, ch in ipairs(rightCol:GetChildren()) do
			if not ch:IsA("UICorner") and not ch:IsA("UIStroke") and not ch:IsA("UIGradient") and not ch:IsA("UIPadding") then
				ch:Destroy()
			end
		end

		if isMobile then
			local backBtn = Instance.new("TextButton")
			backBtn.Size = UDim2.fromOffset(124, 28)
			backBtn.Position = UDim2.fromOffset(0, 0)
			backBtn.BackgroundColor3 = PALETTE.bgCardHi
			backBtn.Font = Enum.Font.GothamBold
			backBtn.TextSize = 12
			backBtn.TextColor3 = PALETTE.textMain
			backBtn.Text = "< Back to List"
			backBtn.AutoButtonColor = false
			backBtn.Parent = rightCol
			corner(backBtn, 7)
			stroke(backBtn, accent, 1.2, 0.3)
			backBtn.Activated:Connect(function()
				rightCol.Visible = false
				leftCol.Visible = true
			end)
		end

		if not row then
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.fromScale(1, 1)
			empty.BackgroundTransparency = 1
			empty.Font = Enum.Font.GothamBold
			empty.TextSize = 16
			empty.TextColor3 = PALETTE.textMute
			empty.Text = "Select a quest to view details"
			empty.Parent = rightCol
			return
		end

		local rGroup = row.group or kind
		local catMeta = CATEGORY_META[rGroup] or { label = "Quest", color = accent, dark = accentDark }
		local activeColor = if kind == "all" then catMeta.color else accent
		local activeDark = if kind == "all" then catMeta.dark else accentDark

		detailStroke.Color = activeColor
		detailGrad.Color = ColorSequence.new(activeDark:Lerp(PALETTE.bgPanel, 0.35), PALETTE.bgDeep)

		local yOff = if isMobile then 34 else 0

		-- Top meta row: Category label (left) + Reset countdown pill (right)
		local topRow = Instance.new("Frame")
		topRow.Position = UDim2.fromOffset(0, yOff)
		topRow.Size = UDim2.new(1, 0, 0, 24)
		topRow.BackgroundTransparency = 1
		topRow.Parent = rightCol

		local catLbl = Instance.new("TextLabel")
		catLbl.Size = UDim2.new(0.55, 0, 1, 0)
		catLbl.BackgroundTransparency = 1
		catLbl.Font = Enum.Font.GothamBold
		catLbl.TextSize = 13
		catLbl.TextXAlignment = Enum.TextXAlignment.Left
		catLbl.TextColor3 = activeColor
		catLbl.Text = catMeta.label
		catLbl.Parent = topRow

		local resetsAt = row.resetsAt or data.resetsAt
		local countdown = formatCountdown(resetsAt)
		if countdown then
			local pill = Instance.new("Frame")
			pill.AnchorPoint = Vector2.new(1, 0.5)
			pill.Position = UDim2.new(1, 0, 0.5, 0)
			pill.Size = UDim2.fromOffset(138, 22)
			pill.BackgroundColor3 = PALETTE.bgInput
			pill.BorderSizePixel = 0
			pill.Parent = topRow
			corner(pill, 99)
			stroke(pill, PALETTE.border, 1.1, 0.3)

			local pLbl = Instance.new("TextLabel")
			pLbl.Size = UDim2.fromScale(1, 1)
			pLbl.BackgroundTransparency = 1
			pLbl.Font = Enum.Font.GothamMedium
			pLbl.TextSize = 11
			pLbl.TextColor3 = PALETTE.textSub
			pLbl.Text = "Resets in " .. countdown
			pLbl.Parent = pill
		end

		-- Large Quest Title
		local titleLbl = Instance.new("TextLabel")
		titleLbl.Position = UDim2.fromOffset(0, yOff + 28)
		titleLbl.Size = UDim2.new(1, 0, 0, 34)
		titleLbl.BackgroundTransparency = 1
		titleLbl.Font = Enum.Font.FredokaOne
		titleLbl.TextSize = 25
		titleLbl.TextXAlignment = Enum.TextXAlignment.Left
		titleLbl.TextTruncate = Enum.TextTruncate.AtEnd
		titleLbl.TextColor3 = PALETTE.textMain
		titleLbl.Text = tostring(row.title or "Quest")
		titleLbl.Parent = rightCol
		textStroke(titleLbl, 2.0, 0.15)

		-- Full Description
		local descLbl = Instance.new("TextLabel")
		descLbl.Position = UDim2.fromOffset(0, yOff + 64)
		descLbl.Size = UDim2.new(1, 0, 0, 32)
		descLbl.BackgroundTransparency = 1
		descLbl.Font = Enum.Font.GothamMedium
		descLbl.TextSize = 13
		descLbl.TextWrapped = true
		descLbl.TextXAlignment = Enum.TextXAlignment.Left
		descLbl.TextYAlignment = Enum.TextYAlignment.Top
		descLbl.TextColor3 = PALETTE.textSub
		descLbl.Text = tostring(row.description or row.title or "")
		descLbl.Parent = rightCol

		-- Progress Box Card
		local progress = math.max(0, tonumber(row.progress) or 0)
		local target = math.max(1, tonumber(row.target) or 1)
		local ratio = math.clamp(progress / target, 0, 1)
		local pct = math.floor(ratio * 100 + 0.5)
		local remaining = math.max(0, target - progress)

		local progBox = Instance.new("Frame")
		progBox.Name = "ProgressBox"
		progBox.Position = UDim2.fromOffset(0, yOff + 104)
		progBox.Size = UDim2.new(1, 0, 0, 82)
		progBox.BackgroundColor3 = PALETTE.bgInput
		progBox.BorderSizePixel = 0
		progBox.Parent = rightCol
		corner(progBox, 10)
		stroke(progBox, PALETTE.border, 1.2, 0.35)
		pad(progBox, 10, 10, 12, 12)

		local pctLbl = Instance.new("TextLabel")
		pctLbl.Size = UDim2.new(0.55, 0, 0, 20)
		pctLbl.BackgroundTransparency = 1
		pctLbl.Font = Enum.Font.GothamBold
		pctLbl.TextSize = 13
		pctLbl.TextXAlignment = Enum.TextXAlignment.Left
		pctLbl.TextColor3 = activeColor
		pctLbl.Text = string.format("Progress  %d%%", pct)
		pctLbl.Parent = progBox

		local fracLbl = Instance.new("TextLabel")
		fracLbl.AnchorPoint = Vector2.new(1, 0)
		fracLbl.Position = UDim2.new(1, 0, 0, 0)
		fracLbl.Size = UDim2.new(0.45, 0, 0, 20)
		fracLbl.BackgroundTransparency = 1
		fracLbl.Font = Enum.Font.GothamBold
		fracLbl.TextSize = 14
		fracLbl.TextXAlignment = Enum.TextXAlignment.Right
		fracLbl.TextColor3 = PALETTE.textMain
		fracLbl.Text = string.format("%s / %s", formatNumber(progress), formatNumber(target))
		fracLbl.Parent = progBox

		local barBg = Instance.new("Frame")
		barBg.Position = UDim2.fromOffset(0, 28)
		barBg.Size = UDim2.new(1, 0, 0, 12)
		barBg.BackgroundColor3 = Color3.fromRGB(26, 33, 52)
		barBg.BorderSizePixel = 0
		barBg.ClipsDescendants = true
		barBg.Parent = progBox
		corner(barBg, 99)

		local barFill = Instance.new("Frame")
		barFill.Size = UDim2.fromScale(ratio, 1)
		barFill.BackgroundColor3 = Color3.new(1, 1, 1)
		barFill.BorderSizePixel = 0
		barFill.Parent = barBg
		corner(barFill, 99)
		grad(barFill, activeColor, activeColor:Lerp(Color3.new(1, 1, 1), 0.35), 0)

		local remLbl = Instance.new("TextLabel")
		remLbl.Position = UDim2.fromOffset(0, 46)
		remLbl.Size = UDim2.new(1, 0, 0, 18)
		remLbl.BackgroundTransparency = 1
		remLbl.Font = Enum.Font.GothamMedium
		remLbl.TextSize = 11
		remLbl.TextXAlignment = Enum.TextXAlignment.Left
		if row.claimed then
			remLbl.TextColor3 = PALETTE.green
			remLbl.Text = "Completed & reward claimed"
		elseif remaining == 0 then
			remLbl.TextColor3 = PALETTE.green
			remLbl.Text = "Objective complete! Ready to claim."
		else
			remLbl.TextColor3 = PALETTE.textMute
			remLbl.Text = string.format("%s more to go", formatNumber(remaining))
		end
		remLbl.Parent = progBox

		-- Rewards Section
		local rewHeader = Instance.new("TextLabel")
		rewHeader.Position = UDim2.fromOffset(0, yOff + 198)
		rewHeader.Size = UDim2.new(1, 0, 0, 20)
		rewHeader.BackgroundTransparency = 1
		rewHeader.Font = Enum.Font.GothamBold
		rewHeader.TextSize = 13
		rewHeader.TextXAlignment = Enum.TextXAlignment.Left
		rewHeader.TextColor3 = activeColor
		rewHeader.Text = "Rewards"
		rewHeader.Parent = rightCol

		local rewRow = Instance.new("Frame")
		rewRow.Position = UDim2.fromOffset(0, yOff + 224)
		rewRow.Size = UDim2.new(1, 0, 0, 88)
		rewRow.BackgroundTransparency = 1
		rewRow.Parent = rightCol

		local rewLayout = Instance.new("UIListLayout")
		rewLayout.FillDirection = Enum.FillDirection.Horizontal
		rewLayout.Padding = UDim.new(0, 12)
		rewLayout.Parent = rewRow

		-- Gems Item Card
		if type(row.reward) == "number" and row.reward > 0 then
			local gemCard = Instance.new("Frame")
			gemCard.Name = "GemRewardCard"
			gemCard.Size = UDim2.fromOffset(82, 86)
			gemCard.BackgroundColor3 = PALETTE.bgCard
			gemCard.BorderSizePixel = 0
			gemCard.Parent = rewRow
			corner(gemCard, 10)
			stroke(gemCard, PALETTE.cyan, 2.0, 0.1)
			grad(gemCard, Color3.fromRGB(30, 48, 86), Color3.fromRGB(16, 18, 36), 135)

			local gemIcon = createGemIcon(gemCard, 40, UDim2.fromScale(0.5, 0.40))
			gemIcon.AnchorPoint = Vector2.new(0.5, 0.5)

			local amt = Instance.new("TextLabel")
			amt.AnchorPoint = Vector2.new(0.5, 1)
			amt.Position = UDim2.new(0.5, 0, 1, -6)
			amt.Size = UDim2.new(1, -8, 0, 22)
			amt.BackgroundTransparency = 1
			amt.Font = Enum.Font.FredokaOne
			amt.TextSize = 16
			amt.TextColor3 = PALETTE.gold
			amt.Text = "+" .. formatNumber(row.reward)
			amt.Parent = gemCard
			textStroke(amt, 1.8, 0.1)
		end

		-- Optional XP Item Card (only when server provides real XP value)
		if type(row.xp) == "number" and row.xp > 0 then
			local xpCard = Instance.new("Frame")
			xpCard.Name = "XpRewardCard"
			xpCard.Size = UDim2.fromOffset(82, 86)
			xpCard.BackgroundColor3 = PALETTE.bgCard
			xpCard.BorderSizePixel = 0
			xpCard.Parent = rewRow
			corner(xpCard, 10)
			stroke(xpCard, PALETTE.gold, 2.0, 0.1)
			grad(xpCard, Color3.fromRGB(64, 48, 20), Color3.fromRGB(22, 18, 12), 135)

			createXpIcon(xpCard, 36)

			local amt = Instance.new("TextLabel")
			amt.AnchorPoint = Vector2.new(0.5, 1)
			amt.Position = UDim2.new(0.5, 0, 1, -6)
			amt.Size = UDim2.new(1, -8, 0, 22)
			amt.BackgroundTransparency = 1
			amt.Font = Enum.Font.FredokaOne
			amt.TextSize = 15
			amt.TextColor3 = PALETTE.gold
			amt.Text = "+" .. formatNumber(row.xp) .. " XP"
			amt.Parent = xpCard
			textStroke(amt, 1.8, 0.1)
		end

		-- Large Bottom Claim Action Button
		local isReady = (not row.claimed) and (progress >= target)
		local isClaiming = (claimingKey == rowKey(row))
		local claimBtn = Instance.new("TextButton")
		claimBtn.Name = "ClaimActionButton"
		claimBtn.AnchorPoint = Vector2.new(0.5, 1)
		claimBtn.Position = UDim2.new(0.5, 0, 1, 0)
		claimBtn.Size = UDim2.new(1, 0, 0, 48)
		claimBtn.BorderSizePixel = 0
		claimBtn.AutoButtonColor = false
		claimBtn.Font = Enum.Font.FredokaOne
		claimBtn.TextSize = 20
		claimBtn.Parent = rightCol
		corner(claimBtn, 10)
		textStroke(claimBtn, 2.0, 0.12)

		if row.claimed then
			claimBtn.BackgroundColor3 = Color3.fromRGB(22, 46, 36)
			claimBtn.TextColor3 = PALETTE.green
			claimBtn.Text = "[OK]  CLAIMED"
			claimBtn.Interactable = false
			stroke(claimBtn, PALETTE.green, 1.5, 0.45)
		elseif isClaiming then
			claimBtn.BackgroundColor3 = Color3.fromRGB(48, 56, 78)
			claimBtn.TextColor3 = PALETTE.gold
			claimBtn.Text = "CLAIMING..."
			claimBtn.Interactable = false
			stroke(claimBtn, PALETTE.gold, 1.5, 0.3)
		elseif isReady and onClaim then
			claimBtn.BackgroundColor3 = Color3.new(1, 1, 1)
			claimBtn.TextColor3 = PALETTE.textMain
			claimBtn.Text = "CLAIM REWARD"
			claimBtn.Interactable = true
			grad(claimBtn, Color3.fromRGB(52, 211, 153), Color3.fromRGB(22, 163, 74), 90)
			stroke(claimBtn, Color3.fromRGB(167, 243, 208), 2.2, 0.1)
			bindHover(claimBtn)
			claimBtn.Activated:Connect(function()
				if claimingKey then return end
				claimingKey = rowKey(row)
				renderDetail(row)
				local ok, nextData = pcall(onClaim, rGroup, row.id, row.period or data.period)
				claimingKey = nil
				if not root.Parent then return end
				if ok and type(nextData) == "table" and type(nextData.rows) == "table" then
					Panel.mount(root.Parent, kind, nextData, onClaim, theme)
				else
					renderDetail(row)
				end
			end)
		else
			claimBtn.BackgroundColor3 = Color3.fromRGB(46, 52, 68)
			claimBtn.TextColor3 = PALETTE.textSub
			claimBtn.Text = if isReady and not onClaim then "REWARDS LOCKED" else "In Progress"
			claimBtn.Interactable = false
			stroke(claimBtn, Color3.fromRGB(82, 92, 118), 1.5, 0.25)
		end
	end

	local function refreshList()
		for _, ch in ipairs(listFrame:GetChildren()) do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		table.clear(cardRefs)

		local q = string.lower(searchQuery)
		local visibleCount = 0
		local firstVisible = nil

		for idx, row in ipairs(rows) do
			local rGroup = row.group or kind
			local catMeta = CATEGORY_META[rGroup] or { label = "Quest", color = accent, dark = accentDark }
			local haystack = string.lower(tostring(row.title or "") .. " " .. tostring(row.description or "") .. " " .. catMeta.label)
			if q ~= "" and not string.find(haystack, q, 1, true) then
				continue
			end
			visibleCount += 1
			if not firstVisible then firstVisible = row end

			local isSel = (selectedRow ~= nil and rowKey(selectedRow) == rowKey(row))
			local progress = math.max(0, tonumber(row.progress) or 0)
			local target = math.max(1, tonumber(row.target) or 1)
			local ratio = math.clamp(progress / target, 0, 1)
			local isReady = (not row.claimed) and (progress >= target)
			local cardColor = if kind == "all" then catMeta.color else accent

			local card = Instance.new("TextButton")
			card.Name = "QuestCard_" .. tostring(row.id)
			card.LayoutOrder = idx
			card.Size = UDim2.new(1, 0, 0, 92)
			card.Text = ""
			card.AutoButtonColor = false
			card.BackgroundColor3 = if isSel then PALETTE.bgCardHi else PALETTE.bgCard
			card.BorderSizePixel = 0
			card.Parent = listFrame
			corner(card, 10)
			local cStroke = stroke(card, if isSel then cardColor elseif isReady then PALETTE.green else PALETTE.border, if isSel then 2.2 else 1.2, if isSel then 0.05 else 0.35)
			if isSel then
				grad(card, catMeta.dark:Lerp(PALETTE.bgCardHi, 0.45), PALETTE.bgPanel, 0)
			end
			pad(card, 8, 8, 12, 12)

			-- Optional Achievement Medal Badge on left
			local leftInset = 0
			if rGroup == "achievements" then
				leftInset = 44
				local medal = Instance.new("Frame")
				medal.Size = UDim2.fromOffset(36, 36)
				medal.Position = UDim2.new(0, 0, 0.45, 0)
				medal.AnchorPoint = Vector2.new(0, 0.5)
				medal.BackgroundColor3 = if row.claimed or isReady then Color3.fromRGB(64, 46, 16) else Color3.fromRGB(22, 26, 38)
				medal.BorderSizePixel = 0
				medal.Parent = card
				corner(medal, 8)
				stroke(medal, if row.claimed or isReady then PALETTE.gold else PALETTE.border, 1.5, if row.claimed or isReady then 0.1 else 0.45)

				local mLbl = Instance.new("TextLabel")
				mLbl.Size = UDim2.fromScale(1, 1)
				mLbl.BackgroundTransparency = 1
				mLbl.Font = Enum.Font.FredokaOne
				mLbl.TextSize = 16
				mLbl.TextColor3 = if row.claimed or isReady then PALETTE.gold else PALETTE.textMute
				mLbl.Text = if row.claimed then "OK" else "A+"
				mLbl.Parent = medal
			end

			-- Top Row: Category + Reset Pill (Left) | Reward Pill (Right)
			local topLine = Instance.new("Frame")
			topLine.Position = UDim2.fromOffset(leftInset, 0)
			topLine.Size = UDim2.new(1, -leftInset, 0, 20)
			topLine.BackgroundTransparency = 1
			topLine.Parent = card

			local cLbl = Instance.new("TextLabel")
			cLbl.Size = UDim2.new(0.42, 0, 1, 0)
			cLbl.BackgroundTransparency = 1
			cLbl.Font = Enum.Font.GothamBold
			cLbl.TextSize = 11
			cLbl.TextXAlignment = Enum.TextXAlignment.Left
			cLbl.TextColor3 = cardColor
			cLbl.Text = catMeta.label
			cLbl.Parent = topLine

			local cd = formatCountdown(row.resetsAt or data.resetsAt)
			if cd then
				local cdLbl = Instance.new("TextLabel")
				cdLbl.Position = UDim2.fromScale(0.36, 0)
				cdLbl.Size = UDim2.fromOffset(66, 18)
				cdLbl.BackgroundColor3 = PALETTE.bgInput
				cdLbl.Font = Enum.Font.GothamMedium
				cdLbl.TextSize = 10
				cdLbl.TextColor3 = PALETTE.textSub
				cdLbl.Text = cd
				cdLbl.Parent = topLine
				corner(cdLbl, 99)
			end

			-- Compact Gem Reward Pill on Right
			local rewPill = Instance.new("Frame")
			rewPill.AnchorPoint = Vector2.new(1, 0.5)
			rewPill.Position = UDim2.new(1, 0, 0.5, 0)
			rewPill.Size = UDim2.fromOffset(68, 20)
			rewPill.BackgroundColor3 = PALETTE.bgInput
			rewPill.BorderSizePixel = 0
			rewPill.Parent = topLine
			corner(rewPill, 99)
			stroke(rewPill, PALETTE.cyan, 1.0, 0.5)

			createGemIcon(rewPill, 14, UDim2.new(0, 5, 0.5, 0))
			local rVal = Instance.new("TextLabel")
			rVal.Position = UDim2.fromOffset(22, 0)
			rVal.Size = UDim2.new(1, -26, 1, 0)
			rVal.BackgroundTransparency = 1
			rVal.Font = Enum.Font.GothamBold
			rVal.TextSize = 11
			rVal.TextXAlignment = Enum.TextXAlignment.Left
			rVal.TextColor3 = PALETTE.textMain
			rVal.Text = formatNumber(row.reward or 0)
			rVal.Parent = rewPill

			-- Quest Title
			local tLbl = Instance.new("TextLabel")
			tLbl.Position = UDim2.fromOffset(leftInset, 21)
			tLbl.Size = UDim2.new(1, -leftInset, 0, 20)
			tLbl.BackgroundTransparency = 1
			tLbl.Font = Enum.Font.GothamBold
			tLbl.TextSize = 15
			tLbl.TextXAlignment = Enum.TextXAlignment.Left
			tLbl.TextTruncate = Enum.TextTruncate.AtEnd
			tLbl.TextColor3 = PALETTE.textMain
			tLbl.Text = tostring(row.title or "Quest")
			tLbl.Parent = card

			-- Short Description
			local dLbl = Instance.new("TextLabel")
			dLbl.Position = UDim2.fromOffset(leftInset, 41)
			dLbl.Size = UDim2.new(1, -leftInset - 66, 0, 15)
			dLbl.BackgroundTransparency = 1
			dLbl.Font = Enum.Font.GothamMedium
			dLbl.TextSize = 11
			dLbl.TextXAlignment = Enum.TextXAlignment.Left
			dLbl.TextTruncate = Enum.TextTruncate.AtEnd
			dLbl.TextColor3 = PALETTE.textMute
			dLbl.Text = tostring(row.description or "")
			dLbl.Parent = card

			-- Progress Track + Fraction
			local track = Instance.new("Frame")
			track.AnchorPoint = Vector2.new(0, 1)
			track.Position = UDim2.new(0, leftInset, 1, -2)
			track.Size = UDim2.new(1, -leftInset - 72, 0, 7)
			track.BackgroundColor3 = Color3.fromRGB(28, 36, 56)
			track.BorderSizePixel = 0
			track.ClipsDescendants = true
			track.Parent = card
			corner(track, 99)

			local fill = Instance.new("Frame")
			fill.Size = UDim2.fromScale(ratio, 1)
			fill.BackgroundColor3 = if row.claimed or isReady then PALETTE.green else cardColor
			fill.BorderSizePixel = 0
			fill.Parent = track
			corner(fill, 99)

			local countLbl = Instance.new("TextLabel")
			countLbl.AnchorPoint = Vector2.new(1, 1)
			countLbl.Position = UDim2.new(1, 0, 1, 0)
			countLbl.Size = UDim2.fromOffset(68, 16)
			countLbl.BackgroundTransparency = 1
			countLbl.Font = Enum.Font.GothamBold
			countLbl.TextSize = 11
			countLbl.TextXAlignment = Enum.TextXAlignment.Right
			countLbl.TextColor3 = if row.claimed then PALETTE.green elseif isReady then PALETTE.gold else PALETTE.textSub
			countLbl.Text = if row.claimed then "CLAIMED" elseif isReady then "READY!" else string.format("%s / %s", formatNumber(progress), formatNumber(target))
			countLbl.Parent = card

			card.MouseEnter:Connect(function()
				if not isSel then
					TweenService:Create(cStroke, TweenInfo.new(0.12), { Color = cardColor, Transparency = 0.15 }):Play()
				end
			end)
			card.MouseLeave:Connect(function()
				if not isSel then
					TweenService:Create(cStroke, TweenInfo.new(0.12), { Color = if isReady then PALETTE.green else PALETTE.border, Transparency = 0.35 }):Play()
				end
			end)
			card.Activated:Connect(function()
				selectedRow = row
				if isMobile then
					leftCol.Visible = false
					rightCol.Visible = true
				end
				refreshList()
				renderDetail(row)
			end)
		end

		if visibleCount == 0 then
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.new(1, 0, 0, 48)
			empty.BackgroundTransparency = 1
			empty.Font = Enum.Font.GothamMedium
			empty.TextSize = 13
			empty.TextColor3 = PALETTE.textMute
			empty.Text = "No quests match your search."
			empty.Parent = listFrame
		elseif not selectedRow then
			selectedRow = firstVisible
		end
	end

	searchBox:GetPropertyChangedSignal("Text"):Connect(function()
		searchQuery = searchBox.Text
		refreshList()
	end)

	refreshList()
	renderDetail(selectedRow)
end

--------------------------------------------------------------------------------
-- 2. 7-DAY DAILY REWARDS GRID (attendance)
--------------------------------------------------------------------------------
local function mountDailyRewards(root, data, onClaim, theme)
	local rows = data.rows or {}
	local availableRow = nil
	for _, r in ipairs(rows) do
		if r.status == "Available" then availableRow = r; break end
	end

	-- Top Status Banner
	local banner = Instance.new("Frame")
	banner.Size = UDim2.new(1, 0, 0, 46)
	banner.BackgroundColor3 = PALETTE.bgPanel
	banner.BorderSizePixel = 0
	banner.Parent = root
	corner(banner, 10)
	stroke(banner, PALETTE.gold, 1.5, 0.25)
	grad(banner, Color3.fromRGB(36, 32, 18), PALETTE.bgPanel, 0)
	pad(banner, 0, 0, 14, 14)

	local bTitle = Instance.new("TextLabel")
	bTitle.Size = UDim2.new(0.55, 0, 1, 0)
	bTitle.BackgroundTransparency = 1
	bTitle.Font = Enum.Font.FredokaOne
	bTitle.TextSize = 18
	bTitle.TextXAlignment = Enum.TextXAlignment.Left
	bTitle.TextColor3 = PALETTE.gold
	bTitle.Text = "7-DAY LOGIN REWARDS"
	bTitle.Parent = banner
	textStroke(bTitle, 1.6, 0.15)

	local cd = formatCountdown(data.nextClaimAt)
	local bSub = Instance.new("TextLabel")
	bSub.AnchorPoint = Vector2.new(1, 0)
	bSub.Position = UDim2.new(1, 0, 0, 0)
	bSub.Size = UDim2.new(0.45, 0, 1, 0)
	bSub.BackgroundTransparency = 1
	bSub.Font = Enum.Font.GothamBold
	bSub.TextSize = 12
	bSub.TextXAlignment = Enum.TextXAlignment.Right
	bSub.TextColor3 = if availableRow then PALETTE.green else PALETTE.textSub
	bSub.Text = if availableRow then ("Day " .. tostring(availableRow.day) .. " Ready to Claim!")
		elseif cd then ("Next reward in " .. cd) else "Check back tomorrow (00:00 UTC)"
	bSub.Parent = banner

	-- 7-Card Grid Area
	local gridWrap = Instance.new("ScrollingFrame")
	gridWrap.Position = UDim2.fromOffset(0, 56)
	gridWrap.Size = UDim2.new(1, 0, 1, -118)
	gridWrap.BackgroundTransparency = 1
	gridWrap.BorderSizePixel = 0
	gridWrap.CanvasSize = UDim2.new()
	gridWrap.AutomaticCanvasSize = Enum.AutomaticSize.Y
	gridWrap.ScrollBarThickness = 4
	gridWrap.Parent = root

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.24, -6, 0, 136)
	grid.CellPadding = UDim2.fromOffset(10, 10)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
	grid.Parent = gridWrap
	pad(gridWrap, 4, 8, 4, 4)

	local pending = false
	for _, row in ipairs(rows) do
		local isDay7 = (row.day == 7)
		local isAvail = (row.status == "Available")
		local isClaimed = (row.status == "Claimed")

		local card = Instance.new("TextButton")
		card.Name = "DayCard_" .. tostring(row.day)
		card.LayoutOrder = row.day
		card.Text = ""
		card.AutoButtonColor = false
		card.BackgroundColor3 = if isDay7 then Color3.fromRGB(40, 32, 16) else PALETTE.bgCard
		card.BorderSizePixel = 0
		card.Parent = gridWrap
		corner(card, 12)

		local rimColor = if isAvail then PALETTE.green
			elseif isDay7 then PALETTE.gold
			elseif isClaimed then Color3.fromRGB(48, 120, 78)
			else PALETTE.border
		stroke(card, rimColor, if isAvail or isDay7 then 2.4 else 1.4, if isAvail or isDay7 then 0.05 else 0.35)
		if isDay7 then
			grad(card, Color3.fromRGB(78, 56, 16), Color3.fromRGB(22, 18, 12), 135)
		elseif isAvail then
			grad(card, Color3.fromRGB(16, 62, 46), Color3.fromRGB(14, 24, 38), 135)
		end

		local dayLbl = Instance.new("TextLabel")
		dayLbl.Position = UDim2.fromOffset(0, 8)
		dayLbl.Size = UDim2.new(1, 0, 0, 20)
		dayLbl.BackgroundTransparency = 1
		dayLbl.Font = Enum.Font.FredokaOne
		dayLbl.TextSize = if isDay7 then 16 else 14
		dayLbl.TextColor3 = if isDay7 then PALETTE.gold elseif isAvail then PALETTE.green else PALETTE.textSub
		dayLbl.Text = if isDay7 then "DAY 7  GRAND" else ("DAY " .. tostring(row.day))
		dayLbl.Parent = card

		local gem = createGemIcon(card, if isDay7 then 48 else 40, UDim2.fromScale(0.5, 0.48))
		gem.AnchorPoint = Vector2.new(0.5, 0.5)

		local amtLbl = Instance.new("TextLabel")
		amtLbl.AnchorPoint = Vector2.new(0.5, 1)
		amtLbl.Position = UDim2.new(0.5, 0, 1, -28)
		amtLbl.Size = UDim2.new(1, -12, 0, 22)
		amtLbl.BackgroundTransparency = 1
		amtLbl.Font = Enum.Font.FredokaOne
		amtLbl.TextSize = if isDay7 then 18 else 16
		amtLbl.TextColor3 = PALETTE.gold
		amtLbl.Text = "+" .. formatNumber(row.reward) .. " Gems"
		amtLbl.Parent = card
		textStroke(amtLbl, 1.6, 0.15)

		local stLbl = Instance.new("TextLabel")
		stLbl.AnchorPoint = Vector2.new(0.5, 1)
		stLbl.Position = UDim2.new(0.5, 0, 1, -8)
		stLbl.Size = UDim2.new(0.86, 0, 0, 18)
		stLbl.BackgroundColor3 = if isClaimed then Color3.fromRGB(20, 52, 36)
			elseif isAvail then PALETTE.greenDeep
			else PALETTE.bgInput
		stLbl.Font = Enum.Font.GothamBold
		stLbl.TextSize = 10
		stLbl.TextColor3 = if isClaimed or isAvail then PALETTE.textMain else PALETTE.textMute
		stLbl.Text = if isClaimed then "CLAIMED" elseif isAvail then "AVAILABLE" else "LOCKED"
		stLbl.Parent = card
		corner(stLbl, 99)

		if isAvail and onClaim then
			bindHover(card)
			card.Activated:Connect(function()
				if pending then return end
				pending = true
				local ok, nextData = pcall(onClaim, "attendance", row.id, data.period)
				pending = false
				if ok and root.Parent and type(nextData) == "table" and type(nextData.rows) == "table" then
					Panel.mount(root.Parent, "attendance", nextData, onClaim, theme)
				end
			end)
		end
	end

	-- Bottom Main Claim Button
	local claimBtn = Instance.new("TextButton")
	claimBtn.Name = "DailyClaimButton"
	claimBtn.AnchorPoint = Vector2.new(0.5, 1)
	claimBtn.Position = UDim2.new(0.5, 0, 1, 0)
	claimBtn.Size = UDim2.new(0.58, 0, 0, 48)
	claimBtn.BorderSizePixel = 0
	claimBtn.AutoButtonColor = false
	claimBtn.Font = Enum.Font.FredokaOne
	claimBtn.TextSize = 20
	claimBtn.Parent = root
	corner(claimBtn, 10)
	textStroke(claimBtn, 1.8, 0.12)

	if availableRow and onClaim then
		claimBtn.BackgroundColor3 = Color3.new(1, 1, 1)
		claimBtn.TextColor3 = PALETTE.textMain
		claimBtn.Text = string.format("CLAIM DAY %d  (+%d GEMS)", availableRow.day, availableRow.reward)
		grad(claimBtn, Color3.fromRGB(52, 211, 153), Color3.fromRGB(22, 163, 74), 90)
		stroke(claimBtn, Color3.fromRGB(167, 243, 208), 2.0, 0.1)
		bindHover(claimBtn)
		claimBtn.Activated:Connect(function()
			if pending then return end
			pending = true
			claimBtn.Interactable = false
			claimBtn.Text = "CLAIMING..."
			local ok, nextData = pcall(onClaim, "attendance", availableRow.id, data.period)
			pending = false
			if not root.Parent then return end
			if ok and type(nextData) == "table" and type(nextData.rows) == "table" then
				Panel.mount(root.Parent, "attendance", nextData, onClaim, theme)
			else
				claimBtn.Interactable = true
				claimBtn.Text = string.format("CLAIM DAY %d  (+%d GEMS)", availableRow.day, availableRow.reward)
			end
		end)
	else
		claimBtn.BackgroundColor3 = Color3.fromRGB(42, 48, 66)
		claimBtn.TextColor3 = PALETTE.textSub
		claimBtn.Interactable = false
		claimBtn.Text = if cd then ("NEXT CLAIM IN " .. string.upper(cd)) else "DAILY REWARD CLAIMED"
		stroke(claimBtn, PALETTE.border, 1.4, 0.3)
	end
end

--------------------------------------------------------------------------------
-- 3. 11-UNIT COLLECTION-STYLE UNIT INDEX (index)
--------------------------------------------------------------------------------
local function mountUnitIndex(root, data, theme)
	local sorted = table.clone(data.rows or {})
	table.sort(sorted, function(a, b)
		local ra, rb = RARITY_RANK[a.rarity] or 0, RARITY_RANK[b.rarity] or 0
		if ra ~= rb then return ra > rb end
		return tostring(a.id) < tostring(b.id)
	end)

	local isMobile = root.AbsoluteSize.X > 0 and root.AbsoluteSize.X < 620
	local selected = sorted[1]

	-- Left: Collection Progress + Unit Grid
	local leftCol = Instance.new("Frame")
	leftCol.Name = "IndexGridCol"
	leftCol.Size = if isMobile then UDim2.fromScale(1, 1) else UDim2.new(0.56, -6, 1, 0)
	leftCol.BackgroundTransparency = 1
	leftCol.Parent = root

	local progHeader = Instance.new("Frame")
	progHeader.Size = UDim2.new(1, 0, 0, 38)
	progHeader.BackgroundColor3 = PALETTE.bgPanel
	progHeader.BorderSizePixel = 0
	progHeader.Parent = leftCol
	corner(progHeader, 8)
	stroke(progHeader, PALETTE.blue, 1.4, 0.3)
	pad(progHeader, 0, 0, 12, 12)

	local colLbl = Instance.new("TextLabel")
	colLbl.Size = UDim2.new(0.55, 0, 1, 0)
	colLbl.BackgroundTransparency = 1
	colLbl.Font = Enum.Font.FredokaOne
	colLbl.TextSize = 16
	colLbl.TextXAlignment = Enum.TextXAlignment.Left
	colLbl.TextColor3 = PALETTE.textMain
	colLbl.Text = string.format("UNIT INDEX  %d / %d", data.collected or 0, data.total or #sorted)
	colLbl.Parent = progHeader

	local colBarBg = Instance.new("Frame")
	colBarBg.AnchorPoint = Vector2.new(1, 0.5)
	colBarBg.Position = UDim2.new(1, 0, 0.5, 0)
	colBarBg.Size = UDim2.new(0.42, 0, 0, 10)
	colBarBg.BackgroundColor3 = PALETTE.bgInput
	colBarBg.BorderSizePixel = 0
	colBarBg.ClipsDescendants = true
	colBarBg.Parent = progHeader
	corner(colBarBg, 99)

	local colFill = Instance.new("Frame")
	colFill.Size = UDim2.fromScale(math.clamp((data.collected or 0) / math.max(1, data.total or 1), 0, 1), 1)
	colFill.BackgroundColor3 = PALETTE.blue
	colFill.BorderSizePixel = 0
	colFill.Parent = colBarBg
	corner(colFill, 99)

	local gridScroll = Instance.new("ScrollingFrame")
	gridScroll.Position = UDim2.fromOffset(0, 46)
	gridScroll.Size = UDim2.new(1, 0, 1, -46)
	gridScroll.BackgroundColor3 = Color3.fromRGB(11, 15, 26)
	gridScroll.BackgroundTransparency = 0.25
	gridScroll.BorderSizePixel = 0
	gridScroll.CanvasSize = UDim2.new()
	gridScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	gridScroll.ScrollBarThickness = 4
	gridScroll.ScrollBarImageColor3 = PALETTE.blue
	gridScroll.Parent = leftCol
	corner(gridScroll, 10)
	stroke(gridScroll, PALETTE.border, 1.2, 0.4)
	pad(gridScroll, 8, 10, 8, 10)

	local gLayout = Instance.new("UIGridLayout")
	gLayout.CellSize = UDim2.fromOffset(116, 128)
	gLayout.CellPadding = UDim2.fromOffset(8, 8)
	gLayout.SortOrder = Enum.SortOrder.LayoutOrder
	gLayout.Parent = gridScroll

	-- Right: Selected Unit Detail Panel
	local rightCol = Instance.new("Frame")
	rightCol.Name = "IndexDetailCol"
	rightCol.Size = if isMobile then UDim2.fromScale(1, 1) else UDim2.new(0.44, -6, 1, 0)
	rightCol.Position = if isMobile then UDim2.fromScale(0, 0) else UDim2.new(0.56, 6, 0, 0)
	rightCol.BackgroundColor3 = PALETTE.bgPanel
	rightCol.BorderSizePixel = 0
	rightCol.Visible = not isMobile
	rightCol.Parent = root
	corner(rightCol, 12)
	local dStroke = stroke(rightCol, PALETTE.blue, 1.8, 0.2)
	pad(rightCol, 14, 14, 16, 16)

	local function renderUnitDetail(row)
		for _, ch in ipairs(rightCol:GetChildren()) do
			if not ch:IsA("UICorner") and not ch:IsA("UIStroke") and not ch:IsA("UIGradient") and not ch:IsA("UIPadding") then
				ch:Destroy()
			end
		end
		if not row then return end

		local rCol = RARITY_COLOR[row.rarity] or PALETTE.cyan
		dStroke.Color = rCol
		if CrystalTheme and CrystalTheme.applyRarityGradient then
			CrystalTheme.applyRarityGradient(dStroke, row.rarity)
		end

		local yOff = 0
		if isMobile then
			local back = Instance.new("TextButton")
			back.Size = UDim2.fromOffset(120, 26)
			back.BackgroundColor3 = PALETTE.bgCardHi
			back.Font = Enum.Font.GothamBold
			back.TextSize = 11
			back.TextColor3 = PALETTE.textMain
			back.Text = "< Back to Index"
			back.Parent = rightCol
			corner(back, 6)
			back.Activated:Connect(function() rightCol.Visible = false; leftCol.Visible = true end)
			yOff = 32
		end

		local nameLbl = Instance.new("TextLabel")
		nameLbl.Position = UDim2.fromOffset(0, yOff)
		nameLbl.Size = UDim2.new(1, 0, 0, 28)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Font = Enum.Font.FredokaOne
		nameLbl.TextSize = 23
		nameLbl.TextXAlignment = Enum.TextXAlignment.Left
		nameLbl.TextColor3 = PALETTE.textMain
		nameLbl.Text = if row.owned then tostring(row.name) else "???"
		nameLbl.Parent = rightCol
		textStroke(nameLbl, 1.8, 0.15)

		local rarityLbl = Instance.new("TextLabel")
		rarityLbl.Position = UDim2.fromOffset(0, yOff + 28)
		rarityLbl.Size = UDim2.new(1, 0, 0, 20)
		rarityLbl.BackgroundTransparency = 1
		rarityLbl.Font = Enum.Font.GothamBold
		rarityLbl.TextSize = 13
		rarityLbl.TextXAlignment = Enum.TextXAlignment.Left
		rarityLbl.TextColor3 = rCol
		local rateStr = if type(row.summonRate) == "number" then string.format("  |  Rate %.2f%%", row.summonRate) else ""
		rarityLbl.Text = string.upper(tostring(row.rarity or "RARE")) .. rateStr
		rarityLbl.Parent = rightCol
		textStroke(rarityLbl, 1.3, 0.2)
		if CrystalTheme and CrystalTheme.applyRarityGradient then
			CrystalTheme.applyRarityGradient(rarityLbl, row.rarity)
		end

		-- Preview Box
		local stageBox = Instance.new("Frame")
		stageBox.Position = UDim2.fromOffset(0, yOff + 56)
		stageBox.Size = UDim2.new(1, 0, 0, 178)
		stageBox.BackgroundColor3 = PALETTE.bgInput
		stageBox.BorderSizePixel = 0
		stageBox.ClipsDescendants = true
		stageBox.Parent = rightCol
		corner(stageBox, 10)
		stroke(stageBox, rCol, 1.4, 0.35)

		if row.owned then
			populatePortrait(stageBox, row.id)
		else
			local qMark = Instance.new("TextLabel")
			qMark.Size = UDim2.fromScale(1, 1)
			qMark.BackgroundTransparency = 1
			qMark.Font = Enum.Font.FredokaOne
			qMark.TextSize = 72
			qMark.TextColor3 = PALETTE.textMute
			qMark.Text = "?"
			qMark.Parent = stageBox
		end

		-- Stat Cards (only real owned stats; locked message otherwise)
		if row.owned then
			local statsRow = Instance.new("Frame")
			statsRow.Position = UDim2.fromOffset(0, yOff + 244)
			statsRow.Size = UDim2.new(1, 0, 0, 56)
			statsRow.BackgroundTransparency = 1
			statsRow.Parent = rightCol
			local sLayout = Instance.new("UIListLayout")
			sLayout.FillDirection = Enum.FillDirection.Horizontal
			sLayout.HorizontalFlex = Enum.UIFlexAlignment.Fill
			sLayout.Padding = UDim.new(0, 8)
			sLayout.Parent = statsRow

			for _, st in ipairs({
				{ "DAMAGE", tostring(row.damage or "-"), PALETTE.red },
				{ "SPA", if row.spa then string.format("%.1fs", row.spa) else "-", PALETTE.cyan },
				{ "RANGE", tostring(row.range or "-"), PALETTE.gold },
			}) do
				local box = Instance.new("Frame")
				box.Size = UDim2.fromScale(0, 1)
				box.BackgroundColor3 = PALETTE.bgCard
				box.BorderSizePixel = 0
				box.Parent = statsRow
				corner(box, 8)
				stroke(box, st[3], 1.2, 0.35)

				local k = Instance.new("TextLabel")
				k.Position = UDim2.fromOffset(0, 6)
				k.Size = UDim2.new(1, 0, 0, 14)
				k.BackgroundTransparency = 1
				k.Font = Enum.Font.GothamBold
				k.TextSize = 10
				k.TextColor3 = st[3]
				k.Text = st[1]
				k.Parent = box

				local v = Instance.new("TextLabel")
				v.Position = UDim2.fromOffset(0, 22)
				v.Size = UDim2.new(1, 0, 0, 26)
				v.BackgroundTransparency = 1
				v.Font = Enum.Font.FredokaOne
				v.TextSize = 18
				v.TextColor3 = PALETTE.textMain
				v.Text = st[2]
				v.Parent = box
			end

			local foot = Instance.new("TextLabel")
			foot.Position = UDim2.fromOffset(0, yOff + 308)
			foot.Size = UDim2.new(1, 0, 0, 22)
			foot.BackgroundTransparency = 1
			foot.Font = Enum.Font.GothamBold
			foot.TextSize = 12
			foot.TextXAlignment = Enum.TextXAlignment.Left
			foot.TextColor3 = PALETTE.textSub
			foot.Text = string.format("Type: %s   |   Placement Limit: %s", tostring(row.attackType or "-"), tostring(row.placementLimit or "-"))
			foot.Parent = rightCol
		else
			local locked = Instance.new("TextLabel")
			locked.Position = UDim2.fromOffset(0, yOff + 250)
			locked.Size = UDim2.new(1, 0, 0, 44)
			locked.BackgroundColor3 = PALETTE.bgInput
			locked.Font = Enum.Font.GothamBold
			locked.TextSize = 13
			locked.TextWrapped = true
			locked.TextColor3 = PALETTE.textMute
			locked.Text = "Not yet discovered. Summon from the Banner to unlock!"
			locked.Parent = rightCol
			corner(locked, 8)
		end
	end

	for idx, row in ipairs(sorted) do
		local rCol = RARITY_COLOR[row.rarity] or PALETTE.cyan
		local tile = Instance.new("TextButton")
		tile.Name = "IndexTile_" .. tostring(row.id)
		tile.LayoutOrder = idx
		tile.Text = ""
		tile.AutoButtonColor = false
		tile.BackgroundColor3 = if row.owned then PALETTE.bgCard else Color3.fromRGB(14, 17, 28)
		tile.BorderSizePixel = 0
		tile.ClipsDescendants = true
		tile.Parent = gridScroll
		corner(tile, 10)
		local tStroke = stroke(tile, rCol, 2.0, if row.owned then 0.08 else 0.5)
		if CrystalTheme and CrystalTheme.applyRarityGradient then
			CrystalTheme.applyRarityGradient(tStroke, row.rarity)
		end

		if row.owned then
			local vpWrap = Instance.new("Frame")
			vpWrap.Size = UDim2.new(1, 0, 1, -28)
			vpWrap.BackgroundTransparency = 1
			vpWrap.Parent = tile
			populatePortrait(vpWrap, row.id)
		else
			local q = Instance.new("TextLabel")
			q.Size = UDim2.new(1, 0, 1, -28)
			q.BackgroundTransparency = 1
			q.Font = Enum.Font.FredokaOne
			q.TextSize = 40
			q.TextColor3 = PALETTE.textMute
			q.Text = "?"
			q.Parent = tile
		end

		local footer = Instance.new("Frame")
		footer.AnchorPoint = Vector2.new(0, 1)
		footer.Position = UDim2.fromScale(0, 1)
		footer.Size = UDim2.new(1, 0, 0, 32)
		footer.BackgroundColor3 = Color3.fromRGB(8, 10, 18)
		footer.BackgroundTransparency = 0.2
		footer.BorderSizePixel = 0
		footer.Parent = tile

		local nLbl = Instance.new("TextLabel")
		nLbl.Position = UDim2.fromOffset(4, 2)
		nLbl.Size = UDim2.new(1, -8, 0, 15)
		nLbl.BackgroundTransparency = 1
		nLbl.Font = Enum.Font.GothamBold
		nLbl.TextSize = 11
		nLbl.TextTruncate = Enum.TextTruncate.AtEnd
		nLbl.TextColor3 = if row.owned then PALETTE.textMain else PALETTE.textMute
		nLbl.Text = if row.owned then tostring(row.name) else "???"
		nLbl.Parent = footer

		local rLbl = Instance.new("TextLabel")
		rLbl.Position = UDim2.fromOffset(4, 16)
		rLbl.Size = UDim2.new(1, -8, 0, 13)
		rLbl.BackgroundTransparency = 1
		rLbl.Font = Enum.Font.GothamBold
		rLbl.TextSize = 9
		rLbl.TextColor3 = rCol
		rLbl.Text = string.upper(tostring(row.rarity or "RARE"))
		rLbl.Parent = footer
		if CrystalTheme and CrystalTheme.applyRarityGradient then
			CrystalTheme.applyRarityGradient(rLbl, row.rarity)
		end

		tile.Activated:Connect(function()
			selected = row
			if isMobile then leftCol.Visible = false; rightCol.Visible = true end
			renderUnitDetail(row)
		end)
	end

	renderUnitDetail(selected)
end

--------------------------------------------------------------------------------
-- PUBLIC ENTRYPOINT (100% compatible with Codex tests & LobbyView!)
--------------------------------------------------------------------------------
function Panel.mount(container, kind, data, onClaim, theme)
	local previous = container:FindFirstChild("ProgressionPanel")
	if previous then previous:Destroy() end

	local root = Instance.new("Frame")
	root.Name = "ProgressionPanel"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = container

	if kind == "index" then
		mountUnitIndex(root, data, theme)
	elseif kind == "attendance" then
		mountDailyRewards(root, data, onClaim, theme)
	else
		mountQuests(root, kind, data, onClaim, theme)
	end
	return root
end

return Panel
