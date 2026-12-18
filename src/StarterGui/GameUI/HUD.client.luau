--!strict
-- HUD.client.luau: Complete Anime Tower Defense Battle HUD
-- Top HUD (Base HP, Wave Progress, Enemies), Skip Wave, Real Damage Indicators,
-- Unified Notifications, Battle Settings, and Victory / Defeat Result Screen.
-- StarterGui.GameUI.HUD

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local RE_SkipWave = Remotes:WaitForChild("SkipWave") :: RemoteEvent
local RE_ReturnLobby = Remotes:WaitForChild("TeleportToLobby") :: RemoteEvent
local RE_RequestReplay = Remotes:WaitForChild("RequestReplay") :: RemoteEvent

local MatchResult = require(Modules:WaitForChild("MatchResult"))
local Theme = require(Modules:WaitForChild("BattleUITheme"))
local C = Theme.Colors

local player = Players.LocalPlayer
local screenGui = script.Parent :: ScreenGui
if not screenGui:IsA("ScreenGui") then
	local playerGui = player:WaitForChild("PlayerGui")
	screenGui = Instance.new("ScreenGui")
	screenGui.Name = "GameUI"
	screenGui.Parent = playerGui
end
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 12
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets

-- Clean any stale dynamic children if re-run
for _, name in ipairs({"TopHUDContainer", "WaveTransitionCard", "ToastContainer", "ResultModalBackdrop", "BattleSettingsModal"}) do
	local old = screenGui:FindFirstChild(name)
	if old then old:Destroy() end
end

local matchStartClock = 0
local lastBaseHp: number? = nil
local lowHpWarned = false
local lastWaveShown = 0
local maxIntermission = 10
local shownResultId: any = nil

--------------------------------------------------------------------------------
-- 1. TOP HUD (Top-Left Base HP | Top-Center Wave Progress | Top-Right Enemies + Settings)
--------------------------------------------------------------------------------
local topHud = Instance.new("Frame")
topHud.Name = "TopHUDContainer"
topHud.Size = UDim2.new(1, -24, 0, 68)
topHud.Position = UDim2.new(0.5, 0, 0, 8)
topHud.AnchorPoint = Vector2.new(0.5, 0)
topHud.BackgroundTransparency = 1
topHud.Visible = false
topHud.Parent = screenGui

-- A) TOP-LEFT: BASE HP CARD
local hpCard = Instance.new("Frame")
hpCard.Name = "BaseHPCard"
hpCard.Size = UDim2.new(0.24, 0, 0, 56)
hpCard.Position = UDim2.new(0, 0, 0, 0)
hpCard.Parent = topHud
local hpStroke = Theme.stylePanel(hpCard, C.Green, 11)
local hpSizeLimit = Instance.new("UISizeConstraint")
hpSizeLimit.MinSize = Vector2.new(150, 50)
hpSizeLimit.MaxSize = Vector2.new(250, 60)
hpSizeLimit.Parent = hpCard
Theme.padding(hpCard, 7, 7, 10, 10)

local hpHeaderRow = Instance.new("Frame")
hpHeaderRow.Size = UDim2.new(1, 0, 0, 22)
hpHeaderRow.BackgroundTransparency = 1
hpHeaderRow.Parent = hpCard

local hpIcon = Instance.new("TextLabel")
hpIcon.Size = UDim2.fromOffset(22, 22)
hpIcon.BackgroundTransparency = 1
hpIcon.Font = Theme.Fonts.Title
hpIcon.TextSize = 16
hpIcon.TextColor3 = C.Green
hpIcon.Text = "❤"
hpIcon.Parent = hpHeaderRow

local hpTitle = Instance.new("TextLabel")
hpTitle.Position = UDim2.fromOffset(24, 0)
hpTitle.Size = UDim2.new(0.42, 0, 1, 0)
hpTitle.BackgroundTransparency = 1
hpTitle.Font = Theme.Fonts.Bold
hpTitle.TextSize = 11
hpTitle.TextXAlignment = Enum.TextXAlignment.Left
hpTitle.TextColor3 = C.TextSub
hpTitle.Text = "BASE HP"
hpTitle.Parent = hpHeaderRow

local hpValueLabel = Instance.new("TextLabel")
hpValueLabel.Name = "HPValue"
hpValueLabel.AnchorPoint = Vector2.new(1, 0)
hpValueLabel.Position = UDim2.new(1, 0, 0, 0)
hpValueLabel.Size = UDim2.new(0.45, 0, 1, 0)
hpValueLabel.BackgroundTransparency = 1
hpValueLabel.Font = Theme.Fonts.Title
hpValueLabel.TextSize = 15
hpValueLabel.TextXAlignment = Enum.TextXAlignment.Right
hpValueLabel.TextColor3 = C.TextMain
hpValueLabel.Text = "20 / 20"
hpValueLabel.Parent = hpHeaderRow
Theme.textStroke(hpValueLabel, C.StrokeDark, 1.5)

local hpBarBg = Instance.new("Frame")
hpBarBg.AnchorPoint = Vector2.new(0, 1)
hpBarBg.Position = UDim2.new(0, 0, 1, 0)
hpBarBg.Size = UDim2.new(1, 0, 0, 11)
hpBarBg.BackgroundColor3 = C.BgInput
hpBarBg.BorderSizePixel = 0
hpBarBg.ClipsDescendants = true
hpBarBg.Parent = hpCard
Theme.corner(hpBarBg, 99)

local hpBarFill = Instance.new("Frame")
hpBarFill.Name = "Fill"
hpBarFill.Size = UDim2.fromScale(1, 1)
hpBarFill.BackgroundColor3 = C.Green
hpBarFill.BorderSizePixel = 0
hpBarFill.Parent = hpBarBg
Theme.corner(hpBarFill, 99)

-- B) TOP-CENTER: WAVE & STAGE PROGRESS CARD
local waveCard = Instance.new("Frame")
waveCard.Name = "WaveCenterCard"
waveCard.AnchorPoint = Vector2.new(0.5, 0)
waveCard.Position = UDim2.new(0.5, 0, 0, 0)
waveCard.Size = UDim2.new(0.32, 0, 0, 62)
waveCard.Parent = topHud
local waveStroke = Theme.stylePanel(waveCard, C.Purple, 12)
local waveSizeLimit = Instance.new("UISizeConstraint")
waveSizeLimit.MinSize = Vector2.new(200, 54)
waveSizeLimit.MaxSize = Vector2.new(360, 66)
waveSizeLimit.Parent = waveCard
Theme.padding(waveCard, 6, 7, 14, 14)

local waveScale = Instance.new("UIScale")
waveScale.Scale = 1
waveScale.Parent = waveCard

local waveTopRow = Instance.new("Frame")
waveTopRow.Size = UDim2.new(1, 0, 0, 22)
waveTopRow.BackgroundTransparency = 1
waveTopRow.Parent = waveCard

local waveTitleLabel = Instance.new("TextLabel")
waveTitleLabel.Name = "WaveTitle"
waveTitleLabel.Size = UDim2.new(0.68, 0, 1, 0)
waveTitleLabel.BackgroundTransparency = 1
waveTitleLabel.Font = Theme.Fonts.Title
waveTitleLabel.TextScaled = true
waveTitleLabel.TextXAlignment = Enum.TextXAlignment.Left
waveTitleLabel.TextColor3 = C.TextMain
waveTitleLabel.Text = "WAVE 01 / 05"
waveTitleLabel.Parent = waveTopRow
Theme.textStroke(waveTitleLabel, C.StrokeDark, 1.8)

local bossTag = Instance.new("TextLabel")
bossTag.Name = "BossTag"
bossTag.AnchorPoint = Vector2.new(1, 0.5)
bossTag.Position = UDim2.new(1, 0, 0.5, 0)
bossTag.Size = UDim2.fromOffset(64, 18)
bossTag.BackgroundColor3 = C.RedDark
bossTag.Font = Theme.Fonts.Bold
bossTag.TextSize = 10
bossTag.TextColor3 = C.TextMain
bossTag.Text = "☠ BOSS"
bossTag.Visible = false
bossTag.Parent = waveTopRow
Theme.corner(bossTag, 5)
Theme.stroke(bossTag, C.Red, 1.2, 0.1)

local stageMetaLabel = Instance.new("TextLabel")
stageMetaLabel.Name = "StageMeta"
stageMetaLabel.Position = UDim2.new(0, 0, 0, 22)
stageMetaLabel.Size = UDim2.new(1, 0, 0, 14)
stageMetaLabel.BackgroundTransparency = 1
stageMetaLabel.Font = Theme.Fonts.Medium
stageMetaLabel.TextSize = 11
stageMetaLabel.TextXAlignment = Enum.TextXAlignment.Left
stageMetaLabel.TextColor3 = C.TextSub
stageMetaLabel.Text = "The Void · Normal"
stageMetaLabel.Parent = waveCard

local waveProgBg = Instance.new("Frame")
waveProgBg.AnchorPoint = Vector2.new(0, 1)
waveProgBg.Position = UDim2.new(0, 0, 1, 0)
waveProgBg.Size = UDim2.new(1, 0, 0, 8)
waveProgBg.BackgroundColor3 = C.BgInput
waveProgBg.BorderSizePixel = 0
waveProgBg.ClipsDescendants = true
waveProgBg.Parent = waveCard
Theme.corner(waveProgBg, 99)

local waveProgFill = Instance.new("Frame")
waveProgFill.Name = "Fill"
waveProgFill.Size = UDim2.fromScale(0.2, 1)
waveProgFill.BackgroundColor3 = Color3.new(1, 1, 1)
waveProgFill.BorderSizePixel = 0
waveProgFill.Parent = waveProgBg
Theme.corner(waveProgFill, 99)
Theme.gradient(waveProgFill, C.Purple, C.Cyan, 0)

-- C) TOP-RIGHT: ENEMIES CARD + COMPACT SETTINGS BUTTON
local rightGroup = Instance.new("Frame")
rightGroup.Name = "TopRightGroup"
rightGroup.AnchorPoint = Vector2.new(1, 0)
rightGroup.Position = UDim2.new(1, 0, 0, 0)
rightGroup.Size = UDim2.new(0.28, 0, 0, 56)
rightGroup.BackgroundTransparency = 1
rightGroup.Parent = topHud

local settingsBtn = Instance.new("TextButton")
settingsBtn.Name = "BattleSettingsButton"
settingsBtn.AnchorPoint = Vector2.new(1, 0)
settingsBtn.Position = UDim2.new(1, 0, 0, 0)
settingsBtn.Size = UDim2.fromOffset(44, 44)
settingsBtn.Text = "⚙"
settingsBtn.Font = Theme.Fonts.Title
settingsBtn.TextSize = 22
settingsBtn.TextColor3 = C.TextMain
settingsBtn.AutoButtonColor = false
settingsBtn.Parent = rightGroup
Theme.stylePanel(settingsBtn, C.Border, 10)
Theme.bindButtonAnim(settingsBtn, 1.07, 0.93)

local enemyCard = Instance.new("Frame")
enemyCard.Name = "EnemiesCard"
enemyCard.AnchorPoint = Vector2.new(1, 0)
enemyCard.Position = UDim2.new(1, -52, 0, 0)
enemyCard.Size = UDim2.new(1, -52, 0, 56)
enemyCard.Parent = rightGroup
Theme.stylePanel(enemyCard, C.Red, 11)
local enemySizeLimit = Instance.new("UISizeConstraint")
enemySizeLimit.MinSize = Vector2.new(130, 50)
enemySizeLimit.MaxSize = Vector2.new(220, 60)
enemySizeLimit.Parent = enemyCard
Theme.padding(enemyCard, 7, 7, 10, 10)

local enemyTitle = Instance.new("TextLabel")
enemyTitle.Size = UDim2.new(1, 0, 0, 16)
enemyTitle.BackgroundTransparency = 1
enemyTitle.Font = Theme.Fonts.Bold
enemyTitle.TextSize = 11
enemyTitle.TextXAlignment = Enum.TextXAlignment.Left
enemyTitle.TextColor3 = C.Red
enemyTitle.Text = "👾  ENEMIES"
enemyTitle.Parent = enemyCard

local enemyCountLabel = Instance.new("TextLabel")
enemyCountLabel.Name = "EnemyCounts"
enemyCountLabel.Position = UDim2.new(0, 0, 0, 19)
enemyCountLabel.Size = UDim2.new(1, 0, 0, 22)
enemyCountLabel.BackgroundTransparency = 1
enemyCountLabel.Font = Theme.Fonts.Title
enemyCountLabel.TextScaled = true
enemyCountLabel.TextXAlignment = Enum.TextXAlignment.Left
enemyCountLabel.TextColor3 = C.TextMain
enemyCountLabel.Text = "0 Alive  ·  0 Left"
enemyCountLabel.Parent = enemyCard
Theme.textStroke(enemyCountLabel, C.StrokeDark, 1.5)

--------------------------------------------------------------------------------
-- 2. WAVE TRANSITION & SKIP WAVE PANEL (Slide-In Card below Top-Center)
--------------------------------------------------------------------------------
local skipCard = Instance.new("Frame")
skipCard.Name = "WaveTransitionCard"
skipCard.AnchorPoint = Vector2.new(0.5, 0)
skipCard.Position = UDim2.new(0.5, 0, 0, 78)
skipCard.Size = UDim2.fromOffset(276, 66)
skipCard.Visible = false
skipCard.Parent = screenGui
Theme.stylePanel(skipCard, C.Cyan, 12)
Theme.padding(skipCard, 8, 8, 12, 12)

local skipCardScale = Instance.new("UIScale")
skipCardScale.Scale = 1
skipCardScale.Parent = skipCard

local nextWaveLabel = Instance.new("TextLabel")
nextWaveLabel.Name = "NextWaveTitle"
nextWaveLabel.Size = UDim2.new(0.54, 0, 0, 18)
nextWaveLabel.BackgroundTransparency = 1
nextWaveLabel.Font = Theme.Fonts.Bold
nextWaveLabel.TextSize = 11
nextWaveLabel.TextXAlignment = Enum.TextXAlignment.Left
nextWaveLabel.TextColor3 = C.Cyan
nextWaveLabel.Text = "NEXT WAVE · WAVE 01"
nextWaveLabel.Parent = skipCard

local timerLabel = Instance.new("TextLabel")
timerLabel.Name = "TimerSeconds"
timerLabel.Position = UDim2.new(0, 0, 0, 18)
timerLabel.Size = UDim2.new(0.54, 0, 0, 22)
timerLabel.BackgroundTransparency = 1
timerLabel.Font = Theme.Fonts.Title
timerLabel.TextSize = 20
timerLabel.TextXAlignment = Enum.TextXAlignment.Left
timerLabel.TextColor3 = C.Gold
timerLabel.Text = "10s"
timerLabel.Parent = skipCard
Theme.textStroke(timerLabel, C.StrokeDark, 1.6)

local timerBarBg = Instance.new("Frame")
timerBarBg.AnchorPoint = Vector2.new(0, 1)
timerBarBg.Position = UDim2.new(0, 0, 1, 0)
timerBarBg.Size = UDim2.new(0.52, 0, 0, 5)
timerBarBg.BackgroundColor3 = C.BgInput
timerBarBg.BorderSizePixel = 0
timerBarBg.Parent = skipCard
Theme.corner(timerBarBg, 99)

local timerBarFill = Instance.new("Frame")
timerBarFill.Size = UDim2.fromScale(1, 1)
timerBarFill.BackgroundColor3 = C.Gold
timerBarFill.BorderSizePixel = 0
timerBarFill.Parent = timerBarBg
Theme.corner(timerBarFill, 99)

local skipBtn = Instance.new("TextButton")
skipBtn.Name = "SkipWaveButton"
skipBtn.AnchorPoint = Vector2.new(1, 0.5)
skipBtn.Position = UDim2.new(1, 0, 0.5, 0)
skipBtn.Size = UDim2.fromOffset(112, 38)
skipBtn.BackgroundColor3 = Color3.new(1, 1, 1)
skipBtn.BorderSizePixel = 0
skipBtn.AutoButtonColor = false
skipBtn.Font = Theme.Fonts.Title
skipBtn.TextSize = 14
skipBtn.TextColor3 = C.TextMain
skipBtn.Text = "⏭ SKIP WAVE"
skipBtn.Parent = skipCard
Theme.corner(skipBtn, 8)
local skipBtnGrad = Theme.gradient(skipBtn, C.Cyan, C.Purple, 0)
Theme.stroke(skipBtn, C.Cyan, 1.6, 0.1)
Theme.textStroke(skipBtn, C.StrokeDark, 1.6)
Theme.bindButtonAnim(skipBtn, 1.05, 0.94)

local skipCooldown = false
skipBtn.Activated:Connect(function()
	if skipCooldown or not skipCard.Visible then return end
	skipCooldown = true
	skipBtn.Active = false
	skipBtn.Text = "SKIPPING..."
	skipBtnGrad.Color = ColorSequence.new(C.BgPanel, C.BgDark)
	RE_SkipWave:FireServer()
	task.delay(0.9, function()
		skipCooldown = false
		skipBtn.Active = true
		skipBtn.Text = "⏭ SKIP WAVE"
		skipBtnGrad.Color = ColorSequence.new(C.Cyan, C.Purple)
	end)
end)

--------------------------------------------------------------------------------
-- 3. UNIFIED IN-BATTLE TOAST NOTIFICATIONS (Non-blocking, Max 3 Visible)
--------------------------------------------------------------------------------
local toastContainer = Instance.new("Frame")
toastContainer.Name = "ToastContainer"
toastContainer.AnchorPoint = Vector2.new(1, 0)
toastContainer.Position = UDim2.new(1, -14, 0, 76)
toastContainer.Size = UDim2.fromOffset(260, 190)
toastContainer.BackgroundTransparency = 1
toastContainer.Parent = screenGui

local toastLayout = Instance.new("UIListLayout")
toastLayout.SortOrder = Enum.SortOrder.LayoutOrder
toastLayout.Padding = UDim.new(0, 6)
toastLayout.HorizontalAlignment = Enum.HorizontalAlignment.Right
toastLayout.Parent = toastContainer

local TOAST_STYLES = {
	Success = {icon = "✓", color = C.Green},
	Warning = {icon = "⚠", color = C.Gold},
	Error   = {icon = "!", color = C.Red},
	Boss    = {icon = "☠", color = C.Red},
	Info    = {icon = "★", color = C.Cyan},
	Wave    = {icon = "★", color = C.Gold},
}

local toastOrder = 0
local function pushToast(kind: string, title: string, subtitle: string?)
	-- Cap to 3 visible toasts so screen never gets cluttered
	local existing = {}
	for _, ch in ipairs(toastContainer:GetChildren()) do
		if ch:IsA("Frame") then table.insert(existing, ch) end
	end
	if #existing >= 3 then
		existing[1]:Destroy()
	end

	toastOrder += 1
	local st = TOAST_STYLES[kind] or TOAST_STYLES.Info

	local toast = Instance.new("Frame")
	toast.Name = "Toast_" .. toastOrder
	toast.LayoutOrder = toastOrder
	toast.Size = UDim2.new(1, 0, 0, if subtitle and subtitle ~= "" then 48 else 36)
	toast.Parent = toastContainer
	Theme.stylePanel(toast, st.color, 9)

	local accentBar = Instance.new("Frame")
	accentBar.Size = UDim2.new(0, 4, 1, -8)
	accentBar.Position = UDim2.fromOffset(4, 4)
	accentBar.BackgroundColor3 = st.color
	accentBar.BorderSizePixel = 0
	accentBar.Parent = toast
	Theme.corner(accentBar, 99)

	local ic = Instance.new("TextLabel")
	ic.Position = UDim2.fromOffset(14, 0)
	ic.Size = UDim2.new(0, 22, 1, 0)
	ic.BackgroundTransparency = 1
	ic.Font = Theme.Fonts.Title
	ic.TextSize = 16
	ic.TextColor3 = st.color
	ic.Text = st.icon
	ic.Parent = toast

	local tLbl = Instance.new("TextLabel")
	tLbl.Position = UDim2.fromOffset(40, if subtitle and subtitle ~= "" then 5 else 0)
	tLbl.Size = UDim2.new(1, -48, 0, if subtitle and subtitle ~= "" then 18 else 36)
	tLbl.BackgroundTransparency = 1
	tLbl.Font = Theme.Fonts.Bold
	tLbl.TextSize = 13
	tLbl.TextXAlignment = Enum.TextXAlignment.Left
	tLbl.TextColor3 = C.TextMain
	tLbl.Text = title
	tLbl.Parent = toast

	if subtitle and subtitle ~= "" then
		local sLbl = Instance.new("TextLabel")
		sLbl.Position = UDim2.fromOffset(40, 24)
		sLbl.Size = UDim2.new(1, -48, 0, 16)
		sLbl.BackgroundTransparency = 1
		sLbl.Font = Theme.Fonts.Medium
		sLbl.TextSize = 11
		sLbl.TextXAlignment = Enum.TextXAlignment.Left
		sLbl.TextColor3 = C.TextSub
		sLbl.Text = subtitle
		sLbl.Parent = toast
	end

	Theme.popIn(toast, 0.2)
	task.delay(2.6, function()
		if not toast.Parent then return end
		local sc = toast:FindFirstChildOfClass("UIScale")
		if sc then
			local out = TweenService:Create(sc, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.01})
			out:Play()
			out.Completed:Once(function() if toast.Parent then toast:Destroy() end end)
		else
			toast:Destroy()
		end
	end)
end

Theme.onNotify(pushToast)

--------------------------------------------------------------------------------
-- 4. IN-BATTLE SETTINGS MODAL (Real Supported Toggles Only, Non-Disruptive)
--------------------------------------------------------------------------------
local settingsModal = Instance.new("Frame")
settingsModal.Name = "BattleSettingsModal"
settingsModal.AnchorPoint = Vector2.new(0.5, 0.5)
settingsModal.Position = UDim2.fromScale(0.5, 0.5)
settingsModal.Size = UDim2.fromOffset(310, 224)
settingsModal.Visible = false
settingsModal.ZIndex = 40
settingsModal.Parent = screenGui
Theme.stylePanel(settingsModal, C.Purple, 14)
Theme.padding(settingsModal, 14, 14, 16, 16)

local sTitle = Instance.new("TextLabel")
sTitle.Size = UDim2.new(0.8, 0, 0, 26)
sTitle.BackgroundTransparency = 1
sTitle.Font = Theme.Fonts.Title
sTitle.TextSize = 20
sTitle.TextXAlignment = Enum.TextXAlignment.Left
sTitle.TextColor3 = C.TextMain
sTitle.Text = "⚙  BATTLE SETTINGS"
sTitle.ZIndex = 41
sTitle.Parent = settingsModal

local sClose = Instance.new("TextButton")
sClose.AnchorPoint = Vector2.new(1, 0)
sClose.Position = UDim2.new(1, 0, 0, 0)
sClose.Size = UDim2.fromOffset(28, 28)
sClose.BackgroundColor3 = C.RedDark
sClose.Font = Theme.Fonts.Bold
sClose.TextSize = 14
sClose.TextColor3 = C.TextMain
sClose.Text = "X"
sClose.ZIndex = 42
sClose.Parent = settingsModal
Theme.corner(sClose, 7)
Theme.bindButtonAnim(sClose, 1.08, 0.92)
sClose.Activated:Connect(function() settingsModal.Visible = false end)

local togglesHolder = Instance.new("Frame")
togglesHolder.Position = UDim2.fromOffset(0, 42)
togglesHolder.Size = UDim2.new(1, 0, 1, -42)
togglesHolder.BackgroundTransparency = 1
togglesHolder.ZIndex = 41
togglesHolder.Parent = settingsModal
local tLayout = Instance.new("UIListLayout")
tLayout.Padding = UDim.new(0, 10)
tLayout.Parent = togglesHolder

local function makeToggleRow(key: string, labelText: string, defaultOn: boolean)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 42)
	row.BackgroundColor3 = C.BgCard
	row.BorderSizePixel = 0
	row.ZIndex = 42
	row.Parent = togglesHolder
	Theme.corner(row, 8)
	Theme.stroke(row, C.Border, 1.2, 0.3)

	local lbl = Instance.new("TextLabel")
	lbl.Position = UDim2.fromOffset(12, 0)
	lbl.Size = UDim2.new(0.62, 0, 1, 0)
	lbl.BackgroundTransparency = 1
	lbl.Font = Theme.Fonts.Bold
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = C.TextMain
	lbl.Text = labelText
	lbl.ZIndex = 43
	lbl.Parent = row

	local state = Theme.getSetting(key, defaultOn)
	Theme.setSetting(key, state)

	local btn = Instance.new("TextButton")
	btn.AnchorPoint = Vector2.new(1, 0.5)
	btn.Position = UDim2.new(1, -10, 0.5, 0)
	btn.Size = UDim2.fromOffset(66, 26)
	btn.Font = Theme.Fonts.Bold
	btn.TextSize = 12
	btn.TextColor3 = C.TextMain
	btn.AutoButtonColor = false
	btn.ZIndex = 43
	btn.Parent = row
	Theme.corner(btn, 6)
	Theme.bindButtonAnim(btn, 1.06, 0.94)

	local function paint()
		btn.Text = if state then "ON" else "OFF"
		btn.BackgroundColor3 = if state then C.GreenDark else C.BgInput
	end
	paint()
	btn.Activated:Connect(function()
		state = not state
		Theme.setSetting(key, state)
		paint()
	end)
end

makeToggleRow("Sound", "🔊  Sound Effects", true)
makeToggleRow("DamageNumbers", "⚡  Damage Numbers", true)
makeToggleRow("VFX", "★  Skill VFX", true)

settingsBtn.Activated:Connect(function()
	if settingsModal.Visible then
		settingsModal.Visible = false
	else
		Theme.popIn(settingsModal, 0.2)
	end
end)

--------------------------------------------------------------------------------
-- 5. VICTORY & DEFEAT RESULT SCREEN (Real Match Stats + Replay & Return Lobby)
--------------------------------------------------------------------------------
local resultBackdrop = Instance.new("Frame")
resultBackdrop.Name = "ResultModalBackdrop"
resultBackdrop.Size = UDim2.fromScale(1, 1)
resultBackdrop.BackgroundColor3 = Color3.fromRGB(6, 9, 16)
resultBackdrop.BackgroundTransparency = 0.38
resultBackdrop.Visible = false
resultBackdrop.ZIndex = 50
resultBackdrop.Parent = screenGui

local resultCard = Instance.new("Frame")
resultCard.Name = "ResultCard"
resultCard.AnchorPoint = Vector2.new(0.5, 0.5)
resultCard.Position = UDim2.fromScale(0.5, 0.5)
resultCard.Size = UDim2.new(0.42, 0, 0.44, 0)
resultCard.ZIndex = 51
resultCard.Parent = resultBackdrop
local resultStroke = Theme.stylePanel(resultCard, C.Gold, 16)
local resultSizeLimit = Instance.new("UISizeConstraint")
resultSizeLimit.MinSize = Vector2.new(330, 250)
resultSizeLimit.MaxSize = Vector2.new(470, 310)
resultSizeLimit.Parent = resultCard
Theme.padding(resultCard, 18, 18, 22, 22)

local resultTitle = Instance.new("TextLabel")
resultTitle.Name = "ResultTitle"
resultTitle.Size = UDim2.new(1, 0, 0, 44)
resultTitle.BackgroundTransparency = 1
resultTitle.Font = Theme.Fonts.Title
resultTitle.TextScaled = true
resultTitle.TextColor3 = C.Gold
resultTitle.Text = "VICTORY!"
resultTitle.ZIndex = 52
resultTitle.Parent = resultCard
Theme.textStroke(resultTitle, C.StrokeDark, 3)

local resultSub = Instance.new("TextLabel")
resultSub.Name = "ResultSubtitle"
resultSub.Position = UDim2.fromOffset(0, 46)
resultSub.Size = UDim2.new(1, 0, 0, 22)
resultSub.BackgroundTransparency = 1
resultSub.Font = Theme.Fonts.Medium
resultSub.TextSize = 13
resultSub.TextColor3 = C.TextSub
resultSub.Text = "All waves cleared!"
resultSub.ZIndex = 52
resultSub.Parent = resultCard

-- 3-column real match stats row (Waves Cleared | Match Time | Base HP)
local statsGrid = Instance.new("Frame")
statsGrid.Position = UDim2.fromOffset(0, 82)
statsGrid.Size = UDim2.new(1, 0, 0, 74)
statsGrid.BackgroundTransparency = 1
statsGrid.ZIndex = 52
statsGrid.Parent = resultCard
local sgLayout = Instance.new("UIListLayout")
sgLayout.FillDirection = Enum.FillDirection.Horizontal
sgLayout.HorizontalFlex = Enum.UIFlexAlignment.Fill
sgLayout.Padding = UDim.new(0, 10)
sgLayout.Parent = statsGrid

local function makeResultStatBox(caption: string, accent: Color3)
	local box = Instance.new("Frame")
	box.Size = UDim2.fromScale(0, 1)
	box.BackgroundColor3 = C.BgCard
	box.BorderSizePixel = 0
	box.ZIndex = 53
	box.Parent = statsGrid
	Theme.corner(box, 10)
	Theme.stroke(box, accent, 1.4, 0.35)

	local cap = Instance.new("TextLabel")
	cap.Position = UDim2.fromOffset(0, 10)
	cap.Size = UDim2.new(1, 0, 0, 16)
	cap.BackgroundTransparency = 1
	cap.Font = Theme.Fonts.Bold
	cap.TextSize = 10
	cap.TextColor3 = C.TextSub
	cap.Text = caption
	cap.ZIndex = 54
	cap.Parent = box

	local val = Instance.new("TextLabel")
	val.Position = UDim2.fromOffset(0, 28)
	val.Size = UDim2.new(1, 0, 0, 34)
	val.BackgroundTransparency = 1
	val.Font = Theme.Fonts.Title
	val.TextSize = 20
	val.TextColor3 = accent
	val.Text = "-"
	val.ZIndex = 54
	val.Parent = box
	Theme.textStroke(val, C.StrokeDark, 1.6)
	return val
end

local resWaveVal = makeResultStatBox("WAVES", C.Cyan)
local resTimeVal = makeResultStatBox("TIME", C.Gold)
local resHpVal   = makeResultStatBox("BASE HP", C.Green)

-- Action buttons row: RETURN TO LOBBY & REPLAY
local resultBtns = Instance.new("Frame")
resultBtns.AnchorPoint = Vector2.new(0.5, 1)
resultBtns.Position = UDim2.new(0.5, 0, 1, 0)
resultBtns.Size = UDim2.new(1, 0, 0, 46)
resultBtns.BackgroundTransparency = 1
resultBtns.ZIndex = 52
resultBtns.Parent = resultCard
local rbLayout = Instance.new("UIListLayout")
rbLayout.FillDirection = Enum.FillDirection.Horizontal
rbLayout.HorizontalFlex = Enum.UIFlexAlignment.Fill
rbLayout.Padding = UDim.new(0, 12)
rbLayout.Parent = resultBtns

local function makeResultButton(text: string, c0: Color3, c1: Color3, strokeCol: Color3, remote: RemoteEvent)
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromScale(0, 1)
	b.BackgroundColor3 = Color3.new(1, 1, 1)
	b.BorderSizePixel = 0
	b.AutoButtonColor = false
	b.Font = Theme.Fonts.Title
	b.TextSize = 16
	b.TextColor3 = C.TextMain
	b.Text = text
	b.ZIndex = 54
	b.Parent = resultBtns
	Theme.corner(b, 10)
	Theme.gradient(b, c0, c1, 0)
	Theme.stroke(b, strokeCol, 1.8, 0.15)
	Theme.textStroke(b, C.StrokeDark, 1.8)
	Theme.bindButtonAnim(b, 1.04, 0.95)
	b.Activated:Connect(function()
		if not resultBackdrop.Visible then return end
		resultBackdrop.Visible = false
		remote:FireServer()
	end)
	return b
end

makeResultButton("🏠  RETURN LOBBY", C.BgPanel, C.BgDark, C.Border, RE_ReturnLobby)
makeResultButton("↻  REPLAY", C.Purple, C.Cyan, C.Cyan, RE_RequestReplay)

--------------------------------------------------------------------------------
-- 6. REAL FLOATING DAMAGE INDICATORS (Observes real Enemy HP drops, zero fake DMG)
--------------------------------------------------------------------------------
local activePopups = 0
local MAX_POPUPS = 18

local function spawnDamageNumber(anchorPart: BasePart, amount: number)
	if not Theme.getSetting("DamageNumbers", true) then return end
	if amount <= 0 or activePopups >= MAX_POPUPS or not anchorPart.Parent then return end
	activePopups += 1

	local bb = Instance.new("BillboardGui")
	bb.Name = "DamagePopup"
	bb.Adornee = anchorPart
	bb.Size = UDim2.fromOffset(76, 26)
	bb.StudsOffset = Vector3.new((math.random() - 0.5) * 1.6, 2.2 + math.random() * 0.6, (math.random() - 0.5) * 1.2)
	bb.AlwaysOnTop = true
	bb.Parent = screenGui

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.fromScale(1, 1)
	lbl.BackgroundTransparency = 1
	lbl.Font = Theme.Fonts.Title
	lbl.TextScaled = true
	lbl.TextColor3 = C.Gold
	lbl.Text = "-" .. Theme.formatNumber(amount)
	lbl.Parent = bb
	Theme.textStroke(lbl, C.StrokeDark, 2)

	TweenService:Create(bb, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		StudsOffset = bb.StudsOffset + Vector3.new(0, 1.8, 0),
	}):Play()
	local fade = TweenService:Create(lbl, TweenInfo.new(0.65, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		TextTransparency = 1,
	})
	fade:Play()
	fade.Completed:Once(function()
		activePopups = math.max(0, activePopups - 1)
		if bb.Parent then bb:Destroy() end
	end)
end

local watchedEnemies = setmetatable({}, {__mode = "k"})

local function watchEnemy(model: Instance)
	if not model:IsA("Model") or watchedEnemies[model] then return end
	watchedEnemies[model] = true
	local conns: {RBXScriptConnection} = {}

	local function resolveAnchor(): BasePart?
		local a = model.PrimaryPart or model:FindFirstChild("Head") or model:FindFirstChildWhichIsA("BasePart")
		return if a and a:IsA("BasePart") then a else nil
	end

	local function bindHumanoid(hum: Humanoid)
		local lastHp = hum.Health
		table.insert(conns, hum.HealthChanged:Connect(function(cur: number)
			if cur < lastHp then
				local anchor = resolveAnchor()
				if anchor then
					spawnDamageNumber(anchor, math.floor(lastHp - cur + 0.5))
				end
			end
			lastHp = cur
		end))
	end

	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum then
		bindHumanoid(hum)
	else
		table.insert(conns, model.ChildAdded:Connect(function(ch)
			if ch:IsA("Humanoid") then bindHumanoid(ch) end
		end))
	end

	model.Destroying:Once(function()
		watchedEnemies[model] = nil
		for _, c in ipairs(conns) do c:Disconnect() end
	end)
end

task.spawn(function()
	local enemiesFolder = workspace:WaitForChild("Enemies", 15)
	if enemiesFolder then
		for _, e in ipairs(enemiesFolder:GetChildren()) do watchEnemy(e) end
		enemiesFolder.ChildAdded:Connect(watchEnemy)
	end
end)

--------------------------------------------------------------------------------
-- 7. ATTRIBUTE SYNC WITH GAME MANAGER (Zero Hard-Coded Waves/HP!)
--------------------------------------------------------------------------------
local function isParticipant(): boolean
	return player:GetAttribute("DeckMatchId") ~= nil
end

local function updateVisibility()
	local started = isParticipant() and workspace:GetAttribute("MatchStarted") == true
	local phase = workspace:GetAttribute("GamePhase") or "WaitingForStart"
	local show = started and phase ~= "WaitingForStart" and phase ~= "Lobby" and phase ~= "Countdown"
	topHud.Visible = show
	if not show then
		settingsModal.Visible = false
	elseif matchStartClock == 0 then
		matchStartClock = os.clock()
	end
end

local function updateHealth()
	local hp = tonumber(workspace:GetAttribute("BaseHealth")) or 20
	local maxHp = math.max(1, tonumber(workspace:GetAttribute("MaxBaseHealth")) or 20)
	local ratio = math.clamp(hp / maxHp, 0, 1)

	hpValueLabel.Text = string.format("%d / %d", math.max(0, math.floor(hp)), math.floor(maxHp))
	TweenService:Create(hpBarFill, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromScale(ratio, 1),
	}):Play()

	local isLow = ratio <= 0.30
	local barCol = if isLow then C.Red elseif ratio <= 0.60 then C.Gold else C.Green
	hpBarFill.BackgroundColor3 = barCol
	hpIcon.TextColor3 = barCol
	hpStroke.Color = barCol

	if isLow and not lowHpWarned and isParticipant() and workspace:GetAttribute("MatchStarted") == true then
		lowHpWarned = true
		pushToast("Error", "BASE HP LOW!", string.format("Only %d / %d HP remaining!", math.floor(hp), math.floor(maxHp)))
	elseif not isLow then
		lowHpWarned = false
	end
	lastBaseHp = hp
end

local function updateWave()
	local curWave = tonumber(workspace:GetAttribute("CurrentWave")) or 1
	local totalWaves = tonumber(workspace:GetAttribute("TotalWaves")) or 5
	local stageName = workspace:GetAttribute("StageName") or workspace:GetAttribute("WorldId") or "The Void"
	local diffMode = workspace:GetAttribute("DifficultyMode") or "Normal"

	local isEndless = totalWaves >= 900
	if isEndless then
		waveTitleLabel.Text = string.format("WAVE %02d / ∞", curWave)
		waveProgFill.Size = UDim2.fromScale(1, 1)
	else
		waveTitleLabel.Text = string.format("WAVE %02d / %02d", curWave, totalWaves)
		local ratio = math.clamp(curWave / math.max(1, totalWaves), 0, 1)
		TweenService:Create(waveProgFill, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = UDim2.fromScale(ratio, 1),
		}):Play()
	end

	stageMetaLabel.Text = string.format("%s  ·  %s", tostring(stageName), tostring(diffMode))
	local isBossWave = (not isEndless) and (curWave > 0) and (curWave == totalWaves)
	bossTag.Visible = isBossWave
	waveStroke.Color = if isBossWave then C.Red else C.Purple
	nextWaveLabel.Text = string.format("NEXT WAVE · WAVE %02d", curWave)

	if curWave > 0 and curWave ~= lastWaveShown then
		lastWaveShown = curWave
		waveScale.Scale = 1.09
		TweenService:Create(waveScale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		if isBossWave and isParticipant() then
			pushToast("Boss", "BOSS WAVE INCOMING!", string.format("Wave %d — Final Stand!", curWave))
		end
	end
end

local function updateEnemies()
	local alive = tonumber(workspace:GetAttribute("AliveEnemies")) or 0
	local toSpawn = tonumber(workspace:GetAttribute("RemainingToSpawn")) or 0
	enemyCountLabel.Text = string.format("%d Alive  ·  %d Left", alive, toSpawn)
end

local function updateIntermission()
	local started = isParticipant() and workspace:GetAttribute("MatchStarted") == true
	local phase = workspace:GetAttribute("GamePhase") or "WaitingForStart"
	local timer = tonumber(workspace:GetAttribute("IntermissionTime")) or 0

	if started and phase == "Intermission" and timer > 0 then
		if timer > maxIntermission then maxIntermission = timer end
		timerLabel.Text = string.format("%ds", math.ceil(timer))
		local ratio = math.clamp(timer / math.max(1, maxIntermission), 0, 1)
		TweenService:Create(timerBarFill, TweenInfo.new(0.25, Enum.EasingStyle.Linear), {
			Size = UDim2.fromScale(ratio, 1),
		}):Play()
		if not skipCard.Visible then
			Theme.popIn(skipCard, 0.22)
		end
	else
		skipCard.Visible = false
		maxIntermission = 10
	end
end

local function formatElapsed(sec: number): string
	local m = math.floor(sec / 60)
	local s = math.floor(sec % 60)
	return string.format("%02d:%02d", m, s)
end

local function updatePhase()
	local phase = workspace:GetAttribute("GamePhase") or "WaitingForStart"
	local curWave = tonumber(workspace:GetAttribute("CurrentWave")) or 1
	local totalWaves = tonumber(workspace:GetAttribute("TotalWaves")) or 5
	local reward = tonumber(workspace:GetAttribute("WaveReward")) or 0

	updateVisibility()

	if phase == "WaitingForStart" or phase == "Countdown" then
		matchStartClock = 0
		lastWaveShown = 0
		lowHpWarned = false
	end

	if isParticipant() and phase == "WaveClear" then
		pushToast("Wave", string.format("Wave %d Cleared!", curWave), string.format("Reward: +%s", Theme.formatYen(reward)))
	end

	local resultId = workspace:GetAttribute("DeckResultMatchId")
	local ownResultId = player:GetAttribute("DeckResultMatchId")
	if (phase ~= "Victory" and phase ~= "Defeat") or ownResultId ~= resultId then
		resultBackdrop.Visible = false
		return
	end
	if not MatchResult.eligible(phase, resultId, ownResultId, shownResultId) then return end
	shownResultId = resultId

	local elapsed = if matchStartClock > 0 then math.max(1, os.clock() - matchStartClock) else 0
	local hp = tonumber(workspace:GetAttribute("BaseHealth")) or 0
	local maxHp = tonumber(workspace:GetAttribute("MaxBaseHealth")) or 20
	local stageName = workspace:GetAttribute("StageName") or workspace:GetAttribute("WorldId") or "The Void"

	resWaveVal.Text = if totalWaves >= 900 then string.format("%d", curWave) else string.format("%d / %d", curWave, totalWaves)
	resTimeVal.Text = formatElapsed(elapsed)
	resHpVal.Text = string.format("%d / %d", math.max(0, math.floor(hp)), math.floor(maxHp))

	if phase == "Victory" then
		resultTitle.Text = "★  VICTORY!  ★"
		resultTitle.TextColor3 = C.Gold
		resultStroke.Color = C.Gold
		resultSub.Text = string.format("%s defended! All enemy waves eliminated.", tostring(stageName))
		resHpVal.TextColor3 = C.Green
	else
		resultTitle.Text = "DEFEAT"
		resultTitle.TextColor3 = C.Red
		resultStroke.Color = C.Red
		resultSub.Text = string.format("Base fell on Wave %d at %s. Regroup and try again!", curWave, tostring(stageName))
		resHpVal.TextColor3 = C.Red
	end

	resultBackdrop.Visible = true
	Theme.popIn(resultCard, 0.28)
end

workspace:GetAttributeChangedSignal("MatchStarted"):Connect(function()
	if workspace:GetAttribute("MatchStarted") == true then matchStartClock = os.clock() end
	updateVisibility()
	updateIntermission()
end)
workspace:GetAttributeChangedSignal("BaseHealth"):Connect(updateHealth)
workspace:GetAttributeChangedSignal("MaxBaseHealth"):Connect(updateHealth)
workspace:GetAttributeChangedSignal("CurrentWave"):Connect(updateWave)
workspace:GetAttributeChangedSignal("TotalWaves"):Connect(updateWave)
workspace:GetAttributeChangedSignal("StageName"):Connect(updateWave)
workspace:GetAttributeChangedSignal("DifficultyMode"):Connect(updateWave)
workspace:GetAttributeChangedSignal("AliveEnemies"):Connect(updateEnemies)
workspace:GetAttributeChangedSignal("RemainingToSpawn"):Connect(updateEnemies)
workspace:GetAttributeChangedSignal("IntermissionTime"):Connect(updateIntermission)
workspace:GetAttributeChangedSignal("GamePhase"):Connect(function()
	updatePhase()
	updateIntermission()
end)
player:GetAttributeChangedSignal("DeckMatchId"):Connect(function()
	updatePhase()
	updateIntermission()
end)
player:GetAttributeChangedSignal("DeckResultMatchId"):Connect(updatePhase)
workspace:GetAttributeChangedSignal("DeckResultMatchId"):Connect(updatePhase)

updateVisibility()
updateHealth()
updateWave()
updateEnemies()
updateIntermission()
updatePhase()

print("[AnimeCrusadersHUD] Complete Redesigned Battle HUD Online!")
