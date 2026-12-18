-- ProgressionLobbyView.luau: Premium Anime Tower Defense Progression Hub
-- Features: Stylized Ribbon Header, Dynamic Tab Color Themes, Dimmed+Blurred Lobby Backdrop,
-- All/Daily/Weekly/Achievements/Daily Rewards/Unit Index/Stats/History/Tutorial routing.

local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")

local Panel = require(script.Parent.ProgressionPanel)
local Views = require(script.Parent.PlayerProgressionViews)

local LobbyView = {}

local TAB_DEFS = {
	{ id = "all",          label = "All",          title = "QUESTS",         accent = Color3.fromRGB(250, 204, 21), accent2 = Color3.fromRGB(217, 119, 6),   dark = Color3.fromRGB(48, 38, 12) },
	{ id = "daily",        label = "Daily",        title = "QUESTS",         accent = Color3.fromRGB(56, 189, 248), accent2 = Color3.fromRGB(2, 132, 199),   dark = Color3.fromRGB(12, 34, 52) },
	{ id = "weekly",       label = "Weekly",       title = "QUESTS",         accent = Color3.fromRGB(168, 85, 247), accent2 = Color3.fromRGB(126, 34, 206),  dark = Color3.fromRGB(32, 18, 56) },
	{ id = "achievements", label = "Achieve",      title = "ACHIEVEMENTS",   accent = Color3.fromRGB(248, 113, 113),accent2 = Color3.fromRGB(220, 38, 38),   dark = Color3.fromRGB(48, 18, 24) },
	{ id = "attendance",   label = "Rewards",      title = "DAILY REWARDS",  accent = Color3.fromRGB(52, 211, 153), accent2 = Color3.fromRGB(250, 204, 21),  dark = Color3.fromRGB(14, 42, 34) },
	{ id = "index",        label = "Index",        title = "UNIT INDEX",     accent = Color3.fromRGB(96, 165, 250), accent2 = Color3.fromRGB(37, 99, 235),   dark = Color3.fromRGB(16, 28, 58) },
	{ id = "stats",        label = "Stats",        title = "STATISTICS",     accent = Color3.fromRGB(34, 211, 238), accent2 = Color3.fromRGB(8, 145, 178),   dark = Color3.fromRGB(12, 36, 46) },
	{ id = "history",      label = "History",      title = "MATCH HISTORY",  accent = Color3.fromRGB(129, 140, 248),accent2 = Color3.fromRGB(109, 40, 217),  dark = Color3.fromRGB(22, 22, 56) },
	{ id = "tutorial",     label = "Guide",        title = "TUTORIAL",       accent = Color3.fromRGB(56, 189, 248), accent2 = Color3.fromRGB(99, 102, 241),  dark = Color3.fromRGB(16, 28, 48) },
}

local TAB_BY_ID = {}
for _, def in ipairs(TAB_DEFS) do TAB_BY_ID[def.id] = def end

local function corner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 10)
	c.Parent = parent
	return c
end

local function stroke(parent, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Color = color
	s.Thickness = thickness or 1.6
	s.Transparency = transparency or 0
	s.Parent = parent
	return s
end

local function textStroke(parent, thickness)
	local s = Instance.new("UIStroke")
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Color = Color3.fromRGB(6, 8, 14)
	s.Thickness = thickness or 2.2
	s.Transparency = 0.1
	s.Parent = parent
	return s
end

local function buildAllGoalsData(snapshot)
	local combined = {}
	local goals = snapshot.goals or {}
	for _, grp in ipairs({ "daily", "weekly", "achievements" }) do
		local bucket = goals[grp]
		if bucket and type(bucket.rows) == "table" then
			for _, row in ipairs(bucket.rows) do
				local entry = table.clone(row)
				entry.group = grp
				entry.period = bucket.period
				entry.resetsAt = bucket.resetsAt
				table.insert(combined, entry)
			end
		end
	end
	-- Surface claimable quests first, then in-progress, then claimed
	table.sort(combined, function(a, b)
		local aReady = (not a.claimed) and ((a.progress or 0) >= math.max(1, a.target or 1))
		local bReady = (not b.claimed) and ((b.progress or 0) >= math.max(1, b.target or 1))
		if aReady ~= bReady then return aReady end
		if a.claimed ~= b.claimed then return not a.claimed end
		return false
	end)
	return { rows = combined }
end

function LobbyView.connect(player, remote)
	local gui = player:WaitForChild("PlayerGui")
	local existing = gui:FindFirstChild("DeckProgressionUI")
	if existing then existing:Destroy() end

	local screen = Instance.new("ScreenGui")
	screen.Name = "DeckProgressionUI"
	screen.ResetOnSpawn = false
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.DisplayOrder = 85
	screen.IgnoreGuiInset = true
	screen.Parent = gui

	-- Dimmed Backdrop Scrim
	local backdrop = Instance.new("Frame")
	backdrop.Name = "Backdrop"
	backdrop.Size = UDim2.fromScale(1, 1)
	backdrop.BackgroundColor3 = Color3.fromRGB(5, 8, 16)
	backdrop.BackgroundTransparency = 0.42
	backdrop.BorderSizePixel = 0
	backdrop.Visible = false
	backdrop.Active = true
	backdrop.Parent = screen

	local blurEffect = nil
	local function setBlur(enabled)
		if enabled then
			if not blurEffect or not blurEffect.Parent then
				blurEffect = Lighting:FindFirstChild("DeckProgressionBlur") or Instance.new("BlurEffect")
				blurEffect.Name = "DeckProgressionBlur"
				blurEffect.Size = 0
				blurEffect.Parent = Lighting
			end
			TweenService:Create(blurEffect, TweenInfo.new(0.22), { Size = 14 }):Play()
		else
			if blurEffect and blurEffect.Parent then
				local b = blurEffect
				blurEffect = nil
				local tw = TweenService:Create(b, TweenInfo.new(0.18), { Size = 0 })
				tw:Play()
				tw.Completed:Once(function() if b.Parent then b:Destroy() end end)
			end
		end
	end

	-- Main Centered Modal Window
	local dialog = Instance.new("Frame")
	dialog.Name = "ProgressionWindow"
	dialog.Size = UDim2.fromScale(0.86, 0.80)
	dialog.Position = UDim2.fromScale(0.5, 0.48)
	dialog.AnchorPoint = Vector2.new(0.5, 0.5)
	dialog.BackgroundColor3 = Color3.fromRGB(11, 14, 24)
	dialog.BorderSizePixel = 0
	dialog.Visible = false
	dialog.Parent = screen
	corner(dialog, 16)
	local dialogStroke = stroke(dialog, TAB_DEFS[1].accent, 2.4, 0.1)

	local limit = Instance.new("UISizeConstraint")
	limit.MinSize = Vector2.new(540, 380)
	limit.MaxSize = Vector2.new(1080, 610)
	limit.Parent = dialog

	local dialogScale = Instance.new("UIScale")
	dialogScale.Scale = 1
	dialogScale.Parent = dialog

	local dialogGrad = Instance.new("UIGradient")
	dialogGrad.Color = ColorSequence.new(Color3.fromRGB(17, 22, 38), Color3.fromRGB(9, 12, 20))
	dialogGrad.Rotation = 135
	dialogGrad.Parent = dialog

	-- TOP HEADER BAR (Stylized Anime Ribbon + Tabs + Glowing Close X)
	local topBar = Instance.new("Frame")
	topBar.Name = "TopHeaderBar"
	topBar.Size = UDim2.new(1, 0, 0, 60)
	topBar.BackgroundTransparency = 1
	topBar.ZIndex = 4
	topBar.Parent = dialog

	-- Stylized Anime Ribbon Banner on Top-Left
	local ribbon = Instance.new("Frame")
	ribbon.Name = "HeaderRibbon"
	ribbon.Position = UDim2.fromOffset(-8, -6)
	ribbon.Size = UDim2.fromOffset(238, 50)
	ribbon.BackgroundColor3 = Color3.new(1, 1, 1)
	ribbon.BorderSizePixel = 0
	ribbon.ZIndex = 6
	ribbon.Parent = topBar
	corner(ribbon, 10)
	local ribbonStroke = stroke(ribbon, Color3.fromRGB(12, 14, 22), 2.6, 0)
	local ribbonGrad = Instance.new("UIGradient")
	ribbonGrad.Color = ColorSequence.new(TAB_DEFS[1].accent, TAB_DEFS[1].accent2)
	ribbonGrad.Rotation = 0
	ribbonGrad.Parent = ribbon

	local emblem = Instance.new("Frame")
	emblem.Size = UDim2.fromOffset(18, 18)
	emblem.Position = UDim2.new(0, 14, 0.5, 0)
	emblem.AnchorPoint = Vector2.new(0, 0.5)
	emblem.Rotation = 45
	emblem.BackgroundColor3 = Color3.fromRGB(15, 20, 34)
	emblem.BorderSizePixel = 0
	emblem.ZIndex = 7
	emblem.Parent = ribbon
	corner(emblem, 3)
	stroke(emblem, Color3.new(1, 1, 1), 1.6, 0.1)

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "HeaderTitle"
	titleLabel.Position = UDim2.fromOffset(42, 0)
	titleLabel.Size = UDim2.new(1, -50, 1, 0)
	titleLabel.BackgroundTransparency = 1
	titleLabel.Font = Enum.Font.FredokaOne
	titleLabel.TextSize = 26
	titleLabel.TextScaled = true
	titleLabel.TextXAlignment = Enum.TextXAlignment.Left
	titleLabel.TextColor3 = Color3.new(1, 1, 1)
	titleLabel.Text = "QUESTS"
	titleLabel.ZIndex = 7
	titleLabel.Parent = ribbon
	textStroke(titleLabel, 2.6)
	local titleMax = Instance.new("UITextSizeConstraint")
	titleMax.MaxTextSize = 27
	titleMax.Parent = titleLabel

	-- Glowing Circular Close Button (Top-Right)
	local closeBtn = Instance.new("TextButton")
	closeBtn.Name = "CloseButton"
	closeBtn.AnchorPoint = Vector2.new(1, 0.5)
	closeBtn.Position = UDim2.new(1, 10, 0, 22)
	closeBtn.Size = UDim2.fromOffset(46, 46)
	closeBtn.BackgroundColor3 = Color3.new(1, 1, 1)
	closeBtn.BorderSizePixel = 0
	closeBtn.AutoButtonColor = false
	closeBtn.Font = Enum.Font.FredokaOne
	closeBtn.TextSize = 26
	closeBtn.TextColor3 = Color3.new(1, 1, 1)
	closeBtn.Text = "X"
	closeBtn.ZIndex = 8
	closeBtn.Parent = topBar
	corner(closeBtn, 99)
	local closeStroke = stroke(closeBtn, TAB_DEFS[1].accent, 2.8, 0.05)
	local closeGrad = Instance.new("UIGradient")
	closeGrad.Color = ColorSequence.new(TAB_DEFS[1].accent, TAB_DEFS[1].accent2)
	closeGrad.Rotation = 135
	closeGrad.Parent = closeBtn
	textStroke(closeBtn, 2.2)

	-- Tab Strip between Ribbon and Close Button
	local tabBar = Instance.new("ScrollingFrame")
	tabBar.Name = "TabBar"
	tabBar.Position = UDim2.fromOffset(238, 10)
	tabBar.Size = UDim2.new(1, -288, 0, 42)
	tabBar.BackgroundTransparency = 1
	tabBar.BorderSizePixel = 0
	tabBar.CanvasSize = UDim2.new()
	tabBar.AutomaticCanvasSize = Enum.AutomaticSize.X
	tabBar.ScrollingDirection = Enum.ScrollingDirection.X
	tabBar.ScrollBarThickness = 2
	tabBar.ZIndex = 5
	tabBar.Parent = topBar

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
	tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
	tabLayout.Padding = UDim.new(0, 6)
	tabLayout.Parent = tabBar

	-- Main Content Body
	local body = Instance.new("Frame")
	body.Name = "ContentBody"
	body.Position = UDim2.fromOffset(14, 62)
	body.Size = UDim2.new(1, -28, 1, -76)
	body.BackgroundTransparency = 1
	body.Parent = dialog

	local targets = setmetatable({}, { __mode = "v" })
	local tabButtons = {}
	local activeMode = "all"
	local lastSnapshot = nil
	local lastRequest = -math.huge

	local function closeDialog()
		dialog.Visible = false
		backdrop.Visible = false
		setBlur(false)
		body:ClearAllChildren()
	end

	closeBtn.Activated:Connect(closeDialog)

	local function applyTabTheme(mode)
		local def = TAB_BY_ID[mode] or TAB_DEFS[1]
		titleLabel.Text = def.title
		TweenService:Create(dialogStroke, TweenInfo.new(0.22), { Color = def.accent }):Play()
		TweenService:Create(closeStroke, TweenInfo.new(0.22), { Color = def.accent }):Play()
		ribbonGrad.Color = ColorSequence.new(def.accent, def.accent2)
		closeGrad.Color = ColorSequence.new(def.accent, def.accent2)

		for id, info in pairs(tabButtons) do
			local selected = (id == mode)
			local tDef = TAB_BY_ID[id]
			if selected then
				info.grad.Enabled = true
				info.grad.Color = ColorSequence.new(tDef.accent, tDef.accent2)
				TweenService:Create(info.btn, TweenInfo.new(0.18), { BackgroundColor3 = Color3.new(1, 1, 1) }):Play()
				TweenService:Create(info.stroke, TweenInfo.new(0.18), { Color = Color3.new(1, 1, 1), Transparency = 0.15 }):Play()
				info.btn.TextColor3 = Color3.new(1, 1, 1)
			else
				info.grad.Enabled = false
				TweenService:Create(info.btn, TweenInfo.new(0.18), { BackgroundColor3 = Color3.fromRGB(22, 27, 42) }):Play()
				TweenService:Create(info.stroke, TweenInfo.new(0.18), { Color = Color3.fromRGB(64, 76, 108), Transparency = 0.25 }):Play()
				info.btn.TextColor3 = Color3.fromRGB(205, 215, 236)
			end
		end
	end

	local function request(action, group, id, period)
		local ok, result = pcall(function() return remote:InvokeServer(action, group, id, period) end)
		if not ok then return { error = "Unavailable" } end
		return result
	end

	local function displayError(message)
		body:ClearAllChildren()
		local status = Instance.new("TextLabel")
		status.Size = UDim2.new(1, 0, 0, 56)
		status.BackgroundColor3 = Color3.fromRGB(36, 22, 28)
		status.Font = Enum.Font.GothamBold
		status.TextSize = 15
		status.TextColor3 = Color3.fromRGB(255, 212, 106)
		status.Text = tostring(message)
		status.Parent = body
		corner(status, 10)
		stroke(status, Color3.fromRGB(248, 113, 113), 1.4, 0.25)
	end

	local function render(mode, snapshot)
		if not dialog.Visible or activeMode ~= mode then return end
		lastSnapshot = snapshot
		applyTabTheme(mode)
		body:ClearAllChildren()
		if not snapshot or snapshot.error then
			displayError(snapshot and snapshot.error or "Unavailable")
			return
		end

		local def = TAB_BY_ID[mode] or TAB_DEFS[1]
		local function handleClaim(group, id, period)
			local result = request("claim", group, id, period)
			if not result or result.error then
				displayError(result and result.error or "Claim failed")
				return nil
			end
			lastSnapshot = result
			if mode == "all" then
				return buildAllGoalsData(result)
			end
			return (result.goals and result.goals[group]) or result[group]
		end

		if mode == "all" then
			Panel.mount(body, "all", buildAllGoalsData(snapshot), handleClaim, def)
		elseif (snapshot.goals and snapshot.goals[mode]) or mode == "attendance" or mode == "index" then
			local payload = (snapshot.goals and snapshot.goals[mode]) or snapshot[mode]
			Panel.mount(body, mode, payload, handleClaim, def)
		elseif mode == "stats" then
			Views.mountStatistics(body, snapshot.stats)
		elseif mode == "history" then
			Views.mountHistory(body, snapshot.history)
		elseif mode == "tutorial" then
			local function command(action)
				local result = request(action)
				if result and not result.error then render(mode, result) end
			end
			local tut = snapshot.tutorial or {}
			Views.mountTutorial(body, tut, targets[tut.event], function() command("skip") end, function() command("replay") end)
		end
	end

	local function open(mode)
		if player:GetAttribute("DeckMatchId") then return end
		if os.clock() - lastRequest < 0.15 then return end
		lastRequest = os.clock()
		local wasClosed = not dialog.Visible
		activeMode = mode
		backdrop.Visible = true
		dialog.Visible = true
		setBlur(true)
		applyTabTheme(mode)
		if wasClosed then
			dialogScale.Scale = 0.92
			TweenService:Create(dialogScale, TweenInfo.new(0.20, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
		render(mode, request("snapshot"))
	end

	for order, def in ipairs(TAB_DEFS) do
		local btn = Instance.new("TextButton")
		btn.Name = "Tab_" .. def.id
		btn.LayoutOrder = order
		btn.Size = UDim2.fromOffset(78, 34)
		btn.BackgroundColor3 = Color3.fromRGB(22, 27, 42)
		btn.BorderSizePixel = 0
		btn.AutoButtonColor = false
		btn.Font = Enum.Font.FredokaOne
		btn.TextSize = 14
		btn.TextColor3 = Color3.fromRGB(205, 215, 236)
		btn.Text = def.label
		btn.ZIndex = 6
		btn.Parent = tabBar
		corner(btn, 8)
		local s = stroke(btn, Color3.fromRGB(64, 76, 108), 1.5, 0.25)
		local g = Instance.new("UIGradient")
		g.Enabled = false
		g.Rotation = 90
		g.Parent = btn
		textStroke(btn, 1.5)

		tabButtons[def.id] = { btn = btn, stroke = s, grad = g }
		btn.Activated:Connect(function()
			if activeMode == def.id and dialog.Visible then return end
			activeMode = def.id
			if lastSnapshot and not lastSnapshot.error then
				render(def.id, lastSnapshot)
			else
				open(def.id)
			end
		end)
	end

	-- Hook existing Lobby HUD buttons & Level bar without touching LobbyController
	local hooked = setmetatable({}, { __mode = "k" })
	local function hook(item)
		if hooked[item] then return end
		if item.Name == "LevelLabel" and item:IsA("TextLabel") then
			local fill = item.Parent:FindFirstChild("Fill")
			if fill and fill:IsA("GuiObject") then
				hooked[item] = true
				local update, destroy = Views.bindLevel(item, fill)
				local connections = {}
				local function refresh()
					local level = player:GetAttribute("DeckLevel")
					if level then
						update({
							level = level,
							xp = player:GetAttribute("DeckXP") or 0,
							required = player:GetAttribute("DeckXPRequired") or 0,
						})
					end
				end
				for _, name in ipairs({ "DeckLevel", "DeckXP", "DeckXPRequired" }) do
					table.insert(connections, player:GetAttributeChangedSignal(name):Connect(refresh))
				end
				item.Destroying:Once(function()
					for _, connection in ipairs(connections) do connection:Disconnect() end
					destroy()
				end)
				refresh()
			end
			return
		end
		if not item:IsA("GuiButton") then return end
		local buttons = { QuestsButton = "all", Btn_Quests = "all", ProfileButton = "stats", Btn_Profile = "stats" }
		local mode = buttons[item.Name]
		local tutorialEvent = ({
			UnitsButton = "collectionOpened", Btn_Units = "collectionOpened",
			PlayButton = "playOpened", Btn_PLAY = "playOpened",
		})[item.Name]
		if not mode and not tutorialEvent then return end
		hooked[item] = true
		if tutorialEvent then targets[tutorialEvent] = item end
		item.Activated:Connect(function()
			if mode then
				open(mode)
			else
				local updated = request("tutorialUI", tutorialEvent)
				if activeMode == "tutorial" then render("tutorial", updated) end
			end
		end)
	end

	gui.DescendantAdded:Connect(function(item) task.defer(hook, item) end)
	for _, item in ipairs(gui:GetDescendants()) do hook(item) end

	player:GetAttributeChangedSignal("DeckMatchId"):Connect(function()
		if player:GetAttribute("DeckMatchId") then closeDialog() end
	end)
end

return LobbyView
