-- PlayerProgressionViews.luau: Premium Stat Cards, Match History Cards + Detail, Level Bar & Tutorial
local TweenService = game:GetService("TweenService")
local Views = {}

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
	cyan     = Color3.fromRGB(56, 189, 248),
	gold     = Color3.fromRGB(250, 204, 21),
	green    = Color3.fromRGB(74, 222, 128),
	red      = Color3.fromRGB(248, 113, 113),
	purple   = Color3.fromRGB(168, 85, 247),
	indigo   = Color3.fromRGB(129, 140, 248),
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
	s.Thickness = thickness or 1.4
	s.Transparency = transparency or 0.2
	s.Parent = parent
	return s
end

local function textStroke(parent, thickness)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Color = Color3.fromRGB(6, 8, 14)
	s.Thickness = thickness or 1.6
	s.Transparency = 0.15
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

local function formatNumber(n)
	if type(n) ~= "number" then return tostring(n or "-") end
	local s = tostring(math.floor(n))
	return (s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

local function textItem(parent, text, height, button)
	local item = Instance.new(button and "TextButton" or "TextLabel")
	item.Size = UDim2.new(1, -8, 0, height)
	item.BackgroundColor3 = PALETTE.bgCard
	item.TextColor3 = PALETTE.textMain
	item.Font = Enum.Font.GothamMedium
	item.TextSize = 14
	item.TextWrapped = true
	item.Text = text
	item.Parent = parent
	corner(item, 8)
	stroke(item, PALETTE.border, 1.2, 0.3)
	return item
end

--------------------------------------------------------------------------------
-- 1. LEVEL BAR BINDING (Preserved 100% compatible with existing LevelLabel)
--------------------------------------------------------------------------------
function Views.bindLevel(label, fill, onLevelUp)
	local lastLevel, tween, flash
	local originalColor = label.TextColor3
	local function update(view)
		label.Text = if view.required == 0 then ("Level %d  |  MAX"):format(view.level)
			else ("Level %d  [%d/%d XP]"):format(view.level, view.xp, view.required)
		local fraction = if view.required > 0 then math.clamp(view.xp / view.required, 0, 1) else 1
		if tween then tween:Cancel() end
		tween = TweenService:Create(fill, TweenInfo.new(0.25), {
			Size = UDim2.new(fraction, 0, fill.Size.Y.Scale, fill.Size.Y.Offset),
		})
		tween:Play()
		if lastLevel and view.level > lastLevel then
			if flash then flash:Cancel() end
			label.TextColor3 = PALETTE.gold
			flash = TweenService:Create(label, TweenInfo.new(0.55), { TextColor3 = originalColor })
			flash:Play()
			if onLevelUp then onLevelUp(view.level) end
		end
		lastLevel = view.level
	end
	return update, function()
		if tween then tween:Cancel() end
		if flash then flash:Cancel() end
		label.TextColor3 = originalColor
	end
end

--------------------------------------------------------------------------------
-- 2. PLAYER STATISTICS — PREMIUM STAT CARDS GRID
--------------------------------------------------------------------------------
function Views.mountStatistics(parent, view)
	view = view or {}
	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "StatisticsView"
	scroll.Size = UDim2.fromScale(1, 1)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.CanvasSize = UDim2.new()
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.ScrollBarThickness = 4
	scroll.ScrollBarImageColor3 = PALETTE.cyan
	scroll.Parent = parent
	pad(scroll, 4, 10, 4, 6)

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.new(0.32, -4, 0, 96)
	grid.CellPadding = UDim2.fromOffset(10, 10)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = scroll

	local fields = {
		{ "TOTAL MATCHES",    if view.matches ~= nil then formatNumber(view.matches) else "-",       "MT", PALETTE.cyan },
		{ "VICTORIES",        if view.victories ~= nil then formatNumber(view.victories) else "-",   "W",  PALETTE.green },
		{ "DEFEATS",          if view.defeats ~= nil then formatNumber(view.defeats) else "-",       "L",  PALETTE.red },
		{ "WIN RATE",         if type(view.winRate) == "number" then string.format("%.1f%%", view.winRate * 100) else "-", "%", PALETTE.gold },
		{ "ENEMY KILLS",      if view.kills ~= nil then formatNumber(view.kills) else "-",           "KL", PALETTE.red },
		{ "BOSS KILLS",       if view.bosses ~= nil then formatNumber(view.bosses) else "-",         "BS", PALETTE.purple },
		{ "UNITS PLACED",     if view.placements ~= nil then formatNumber(view.placements) else "-", "PL", PALETTE.cyan },
		{ "SUMMON COUNT",     if view.summons ~= nil then formatNumber(view.summons) else "-",       "SM", PALETTE.gold },
		{ "UNITS OWNED",      if view.owned ~= nil then tostring(view.owned) else "-",               "UN", PALETTE.indigo },
		{ "PLAY TIME",        if type(view.playSeconds) == "number" then string.format("%.1fh", view.playSeconds / 3600) else "-", "TM", PALETTE.cyan },
	}

	for order, f in ipairs(fields) do
		local card = Instance.new("Frame")
		card.Name = "StatCard_" .. order
		card.LayoutOrder = order
		card.BackgroundColor3 = PALETTE.bgCard
		card.BorderSizePixel = 0
		card.Parent = scroll
		corner(card, 10)
		stroke(card, f[4], 1.5, 0.3)
		grad(card, f[4]:Lerp(PALETTE.bgCard, 0.84), PALETTE.bgDeep, 135)
		pad(card, 10, 10, 12, 12)

		local badge = Instance.new("TextLabel")
		badge.Size = UDim2.fromOffset(30, 30)
		badge.BackgroundColor3 = f[4]:Lerp(PALETTE.bgDeep, 0.72)
		badge.Font = Enum.Font.FredokaOne
		badge.TextSize = 13
		badge.TextColor3 = f[4]
		badge.Text = f[3]
		badge.Parent = card
		corner(badge, 8)
		stroke(badge, f[4], 1.2, 0.3)

		local title = Instance.new("TextLabel")
		title.Position = UDim2.fromOffset(38, 4)
		title.Size = UDim2.new(1, -40, 0, 20)
		title.BackgroundTransparency = 1
		title.Font = Enum.Font.GothamBold
		title.TextSize = 11
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.TextColor3 = PALETTE.textSub
		title.Text = f[1]
		title.Parent = card

		local val = Instance.new("TextLabel")
		val.AnchorPoint = Vector2.new(0, 1)
		val.Position = UDim2.new(0, 0, 1, 0)
		val.Size = UDim2.new(1, 0, 0, 36)
		val.BackgroundTransparency = 1
		val.Font = Enum.Font.FredokaOne
		val.TextSize = 26
		val.TextXAlignment = Enum.TextXAlignment.Left
		val.TextColor3 = PALETTE.textMain
		val.Text = f[2]
		val.Parent = card
		textStroke(val, 1.8)
	end

	return scroll
end

--------------------------------------------------------------------------------
-- 3. MATCH HISTORY — TWO-COLUMN MATCH CARDS + DETAIL PANEL
--------------------------------------------------------------------------------
function Views.mountHistory(parent, rows)
	rows = rows or {}
	local root = Instance.new("Frame")
	root.Name = "MatchHistoryView"
	root.Size = UDim2.fromScale(1, 1)
	root.BackgroundTransparency = 1
	root.Parent = parent

	local isMobile = parent.AbsoluteSize.X > 0 and parent.AbsoluteSize.X < 620
	local outcomes = { "All Results", "Victory", "Defeat" }
	local modes = { "All Modes", "Fixed", "DDA" }
	local outcomeIdx, modeIdx = 1, 1
	local selectedRow = rows[1]

	-- Left Column: Filters + Scrollable Match Cards
	local leftCol = Instance.new("Frame")
	leftCol.Size = if isMobile then UDim2.fromScale(1, 1) else UDim2.new(0.50, -6, 1, 0)
	leftCol.BackgroundTransparency = 1
	leftCol.Parent = root

	local filterBar = Instance.new("Frame")
	filterBar.Size = UDim2.new(1, 0, 0, 34)
	filterBar.BackgroundTransparency = 1
	filterBar.Parent = leftCol
	local fbLayout = Instance.new("UIListLayout")
	fbLayout.FillDirection = Enum.FillDirection.Horizontal
	fbLayout.HorizontalFlex = Enum.UIFlexAlignment.Fill
	fbLayout.Padding = UDim.new(0, 8)
	fbLayout.Parent = filterBar

	local function makeFilterBtn(initialText)
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromScale(0, 1)
		b.BackgroundColor3 = PALETTE.bgCard
		b.Font = Enum.Font.GothamBold
		b.TextSize = 12
		b.TextColor3 = PALETTE.textMain
		b.Text = initialText
		b.AutoButtonColor = false
		b.Parent = filterBar
		corner(b, 8)
		stroke(b, PALETTE.indigo, 1.3, 0.3)
		return b
	end

	local outcomeBtn = makeFilterBtn("Result: " .. outcomes[1])
	local modeBtn = makeFilterBtn("Mode: " .. modes[1])

	local list = Instance.new("ScrollingFrame")
	list.Position = UDim2.fromOffset(0, 42)
	list.Size = UDim2.new(1, 0, 1, -42)
	list.BackgroundColor3 = Color3.fromRGB(11, 15, 26)
	list.BackgroundTransparency = 0.25
	list.BorderSizePixel = 0
	list.CanvasSize = UDim2.new()
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.ScrollBarThickness = 4
	list.ScrollBarImageColor3 = PALETTE.indigo
	list.Parent = leftCol
	corner(list, 10)
	stroke(list, PALETTE.border, 1.2, 0.4)
	pad(list, 8, 10, 8, 10)

	local lLayout = Instance.new("UIListLayout")
	lLayout.SortOrder = Enum.SortOrder.LayoutOrder
	lLayout.Padding = UDim.new(0, 8)
	lLayout.Parent = list

	-- Right Column: Match Detail Panel
	local rightCol = Instance.new("Frame")
	rightCol.Size = if isMobile then UDim2.fromScale(1, 1) else UDim2.new(0.50, -6, 1, 0)
	rightCol.Position = if isMobile then UDim2.fromScale(0, 0) else UDim2.new(0.50, 6, 0, 0)
	rightCol.BackgroundColor3 = PALETTE.bgPanel
	rightCol.BorderSizePixel = 0
	rightCol.Visible = not isMobile
	rightCol.Parent = root
	corner(rightCol, 12)
	local dStroke = stroke(rightCol, PALETTE.indigo, 1.8, 0.2)
	pad(rightCol, 16, 16, 18, 18)

	local function renderDetail(row)
		for _, ch in ipairs(rightCol:GetChildren()) do
			if not ch:IsA("UICorner") and not ch:IsA("UIStroke") and not ch:IsA("UIGradient") and not ch:IsA("UIPadding") then
				ch:Destroy()
			end
		end
		if isMobile then
			local back = Instance.new("TextButton")
			back.Size = UDim2.fromOffset(124, 28)
			back.BackgroundColor3 = PALETTE.bgCardHi
			back.Font = Enum.Font.GothamBold
			back.TextSize = 11
			back.TextColor3 = PALETTE.textMain
			back.Text = "< Back to History"
			back.Parent = rightCol
			corner(back, 6)
			back.Activated:Connect(function() rightCol.Visible = false; leftCol.Visible = true end)
		end
		if not row then
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.fromScale(1, 1)
			empty.BackgroundTransparency = 1
			empty.Font = Enum.Font.GothamBold
			empty.TextSize = 15
			empty.TextColor3 = PALETTE.textMute
			empty.Text = "No match selected"
			empty.Parent = rightCol
			return
		end

		local isWin = (row.outcome == "Victory")
		local accent = if isWin then PALETTE.green else PALETTE.red
		dStroke.Color = accent
		local yOff = if isMobile then 34 else 0

		local head = Instance.new("TextLabel")
		head.Position = UDim2.fromOffset(0, yOff)
		head.Size = UDim2.new(1, 0, 0, 30)
		head.BackgroundTransparency = 1
		head.Font = Enum.Font.FredokaOne
		head.TextSize = 24
		head.TextXAlignment = Enum.TextXAlignment.Left
		head.TextColor3 = accent
		head.Text = string.upper(tostring(row.outcome or "MATCH"))
		head.Parent = rightCol
		textStroke(head, 1.8)

		local sub = Instance.new("TextLabel")
		sub.Position = UDim2.fromOffset(0, yOff + 32)
		sub.Size = UDim2.new(1, 0, 0, 20)
		sub.BackgroundTransparency = 1
		sub.Font = Enum.Font.GothamBold
		sub.TextSize = 12
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.TextColor3 = PALETTE.textSub
		sub.Text = string.format("%s  |  Act %s  |  %s  |  %s",
			tostring(row.world or "-"), tostring(row.act or "-"),
			tostring(row.difficulty or "-"), tostring(row.mode or "-"))
		sub.Parent = rightCol

		local duration = if type(row.endedAt) == "number" and type(row.startedAt) == "number"
			then string.format("%.0fs", math.max(0, row.endedAt - row.startedAt)) else "-"

		local rewardsList = {}
		for k, v in pairs(row.rewards or {}) do
			table.insert(rewardsList, string.format("%s %s", tostring(k), tostring(v)))
		end
		table.sort(rewardsList)
		local rewardStr = if #rewardsList > 0 then table.concat(rewardsList, ", ") else "-"

		local ddaList = {}
		for _, m in ipairs(row.multipliers or {}) do table.insert(ddaList, string.format("%.2f", m)) end
		local ddaStr = if #ddaList > 0 then table.concat(ddaList, ", ") else "-"

		local detailGrid = Instance.new("Frame")
		detailGrid.Position = UDim2.fromOffset(0, yOff + 64)
		detailGrid.Size = UDim2.new(1, 0, 1, -(yOff + 64))
		detailGrid.BackgroundTransparency = 1
		detailGrid.Parent = rightCol
		local dl = Instance.new("UIListLayout")
		dl.Padding = UDim.new(0, 6)
		dl.Parent = detailGrid

		for _, item in ipairs({
			{ "Wave Reached", tostring(row.wave or "-") },
			{ "Enemy Kills",  if row.kills ~= nil then formatNumber(row.kills) else "-" },
			{ "Bosses",       if row.bosses ~= nil then formatNumber(row.bosses) else "-" },
			{ "Damage Dealt", if row.damage ~= nil then formatNumber(row.damage) else "-" },
			{ "XP Earned",    if row.xp ~= nil then formatNumber(row.xp) else "-" },
			{ "Duration",     duration },
			{ "Rewards",      rewardStr },
			{ "DDA Multipliers", ddaStr },
		}) do
			local rFrame = Instance.new("Frame")
			rFrame.Size = UDim2.new(1, 0, 0, 26)
			rFrame.BackgroundColor3 = PALETTE.bgInput
			rFrame.BorderSizePixel = 0
			rFrame.Parent = detailGrid
			corner(rFrame, 6)
			pad(rFrame, 0, 0, 10, 10)

			local kLbl = Instance.new("TextLabel")
			kLbl.Size = UDim2.new(0.44, 0, 1, 0)
			kLbl.BackgroundTransparency = 1
			kLbl.Font = Enum.Font.GothamBold
			kLbl.TextSize = 11
			kLbl.TextXAlignment = Enum.TextXAlignment.Left
			kLbl.TextColor3 = PALETTE.textMute
			kLbl.Text = item[1]
			kLbl.Parent = rFrame

			local vLbl = Instance.new("TextLabel")
			vLbl.AnchorPoint = Vector2.new(1, 0)
			vLbl.Position = UDim2.new(1, 0, 0, 0)
			vLbl.Size = UDim2.new(0.56, 0, 1, 0)
			vLbl.BackgroundTransparency = 1
			vLbl.Font = Enum.Font.GothamBold
			vLbl.TextSize = 12
			vLbl.TextXAlignment = Enum.TextXAlignment.Right
			vLbl.TextTruncate = Enum.TextTruncate.AtEnd
			vLbl.TextColor3 = PALETTE.textMain
			vLbl.Text = item[2]
			vLbl.Parent = rFrame
		end
	end

	local function refresh()
		for _, ch in ipairs(list:GetChildren()) do
			if ch:IsA("GuiObject") then ch:Destroy() end
		end
		local visible = 0
		local firstVisible = nil
		for idx, row in ipairs(rows) do
			if (outcomeIdx == 1 or row.outcome == outcomes[outcomeIdx]) and (modeIdx == 1 or row.mode == modes[modeIdx]) then
				visible += 1
				if not firstVisible then firstVisible = row end
				local isWin = (row.outcome == "Victory")
				local accent = if isWin then PALETTE.green else PALETTE.red
				local isSel = (selectedRow == row)

				local card = Instance.new("TextButton")
				card.LayoutOrder = idx
				card.Size = UDim2.new(1, 0, 0, 68)
				card.Text = ""
				card.AutoButtonColor = false
				card.BackgroundColor3 = if isSel then PALETTE.bgCardHi else PALETTE.bgCard
				card.BorderSizePixel = 0
				card.Parent = list
				corner(card, 9)
				stroke(card, if isSel then accent else PALETTE.border, if isSel then 2 else 1.2, if isSel then 0.1 else 0.35)

				local strip = Instance.new("Frame")
				strip.Size = UDim2.new(0, 5, 1, -12)
				strip.Position = UDim2.fromOffset(6, 6)
				strip.BackgroundColor3 = accent
				strip.BorderSizePixel = 0
				strip.Parent = card
				corner(strip, 99)

				local top = Instance.new("TextLabel")
				top.Position = UDim2.fromOffset(18, 8)
				top.Size = UDim2.new(0.65, 0, 0, 22)
				top.BackgroundTransparency = 1
				top.Font = Enum.Font.FredokaOne
				top.TextSize = 17
				top.TextXAlignment = Enum.TextXAlignment.Left
				top.TextColor3 = accent
				top.Text = string.upper(tostring(row.outcome or "MATCH"))
				top.Parent = card

				local modeTag = Instance.new("TextLabel")
				modeTag.AnchorPoint = Vector2.new(1, 0)
				modeTag.Position = UDim2.new(1, -10, 0, 10)
				modeTag.Size = UDim2.fromOffset(58, 20)
				modeTag.BackgroundColor3 = PALETTE.bgInput
				modeTag.Font = Enum.Font.GothamBold
				modeTag.TextSize = 10
				modeTag.TextColor3 = if row.mode == "DDA" then PALETTE.purple else PALETTE.cyan
				modeTag.Text = tostring(row.mode or "-")
				modeTag.Parent = card
				corner(modeTag, 99)

				local meta = Instance.new("TextLabel")
				meta.Position = UDim2.fromOffset(18, 36)
				meta.Size = UDim2.new(1, -28, 0, 18)
				meta.BackgroundTransparency = 1
				meta.Font = Enum.Font.GothamMedium
				meta.TextSize = 11
				meta.TextXAlignment = Enum.TextXAlignment.Left
				meta.TextColor3 = PALETTE.textSub
				meta.Text = string.format("%s · Act %s · Wave %s · Kills %s",
					tostring(row.world or "-"), tostring(row.act or "-"),
					tostring(row.wave or "-"), tostring(row.kills or "-"))
				meta.Parent = card

				card.Activated:Connect(function()
					selectedRow = row
					if isMobile then leftCol.Visible = false; rightCol.Visible = true end
					refresh()
					renderDetail(row)
				end)
			end
		end
		if visible == 0 then
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.new(1, 0, 0, 48)
			empty.BackgroundTransparency = 1
			empty.Font = Enum.Font.GothamMedium
			empty.TextSize = 13
			empty.TextColor3 = PALETTE.textMute
			empty.Text = "No matches recorded yet."
			empty.Parent = list
		elseif not selectedRow then
			selectedRow = firstVisible
		end
	end

	outcomeBtn.Activated:Connect(function()
		outcomeIdx = outcomeIdx % #outcomes + 1
		outcomeBtn.Text = "Result: " .. outcomes[outcomeIdx]
		refresh()
	end)
	modeBtn.Activated:Connect(function()
		modeIdx = modeIdx % #modes + 1
		modeBtn.Text = "Mode: " .. modes[modeIdx]
		refresh()
	end)

	refresh()
	renderDetail(selectedRow)
	return root
end

--------------------------------------------------------------------------------
-- 4. TUTORIAL OVERLAY (Preserved compatible with Codex Tutorial state machine)
--------------------------------------------------------------------------------
function Views.mountTutorial(parent, view, target, onSkip, onReplay)
	local panel = Instance.new("Frame")
	panel.Size = UDim2.fromScale(1, 1)
	panel.BackgroundTransparency = 1
	panel.Parent = parent
	local stack = Instance.new("UIListLayout")
	stack.Padding = UDim.new(0, 10)
	stack.Parent = panel
	local highlight
	if view and view.hint then
		local hint = textItem(panel, ("Step %d / %d  —  %s"):format(view.index or 1, view.total or 1, view.hint), 52, false)
		hint.TextColor3 = PALETTE.cyan
		local track = Instance.new("Frame")
		track.Size = UDim2.new(1, -8, 0, 8)
		track.BackgroundColor3 = PALETTE.bgInput
		track.Parent = panel
		corner(track, 99)
		local fill = Instance.new("Frame")
		fill.Size = UDim2.fromScale(((view.index or 1) - 1) / math.max(1, view.total or 1), 1)
		fill.BackgroundColor3 = PALETTE.cyan
		fill.BorderSizePixel = 0
		fill.Parent = track
		corner(fill, 99)
		local skipBtn = textItem(panel, "Skip Tutorial", 38, true)
		skipBtn.Activated:Connect(onSkip)
		if target then
			highlight = Instance.new("UIStroke")
			highlight.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			highlight.Color, highlight.Thickness = PALETTE.gold, 2
			highlight.Parent = target
		end
	else
		local repBtn = textItem(panel, "Replay Tutorial", 38, true)
		repBtn.Activated:Connect(onReplay)
	end
	panel.Destroying:Once(function() if highlight then highlight:Destroy() end end)
	return panel
end

return Views
