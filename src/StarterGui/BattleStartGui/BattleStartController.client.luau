-- BattleStartController.client.luau: Redesigned Start Battle Panel & Animated 3-2-1 Countdown
-- StarterGui.BattleStartGui.BattleStartController

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local player = Players.LocalPlayer
local gui = script.Parent :: ScreenGui
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets

-- Hide legacy flat Studio button/countdown elements without destroying them (keeps compatibility)
local legacyStart = gui:FindFirstChild("StartButton")
if legacyStart and legacyStart:IsA("GuiObject") then legacyStart.Visible = false end
local legacyCount = gui:FindFirstChild("CountdownFrame")
if legacyCount and legacyCount:IsA("GuiObject") then legacyCount.Visible = false end
local legacyNotice = gui:FindFirstChild("NoticeLabel")
if legacyNotice and legacyNotice:IsA("GuiObject") then legacyNotice.Visible = false end

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local Modules = ReplicatedStorage:WaitForChild("Modules")
local UnitLoadout = require(Modules:WaitForChild("UnitLoadout"))
local Theme = require(Modules:WaitForChild("BattleUITheme"))

local RE_RequestStartMatch = Remotes:WaitForChild("RequestStartMatch")
local RE_MatchCountdown    = Remotes:WaitForChild("MatchCountdown")
local RE_MatchStarted      = Remotes:WaitForChild("MatchStarted")
local RE_ResetBattleUI     = Remotes:WaitForChild("ResetBattleUI")
local RE_LocationChanged   = Remotes:WaitForChild("LocationChanged")

local C = Theme.Colors
local currentLocation = "Lobby"
local nextStartRequest = 0
local startRequested = false

-- Forward legacy NoticeLabel updates to unified BattleUITheme notification bus
if legacyNotice and legacyNotice:IsA("TextLabel") then
	legacyNotice:GetPropertyChangedSignal("Visible"):Connect(function()
		if legacyNotice.Visible then
			legacyNotice.Visible = false
			Theme.notify("Warning", "Battle Notice", legacyNotice.Text)
		end
	end)
end

local function playCue(soundId: string, volume: number, pitch: number)
	if not Theme.getSetting("Sound", true) then return end
	local s = Instance.new("Sound")
	s.SoundId = soundId
	s.Volume = volume
	s.PlaybackSpeed = pitch
	s.Parent = gui
	s:Play()
	task.delay(1.8, function() if s.Parent then s:Destroy() end end)
end

--------------------------------------------------------------------------------
-- 1. START BATTLE CARD (World, Act, Difficulty, Waves + Gradient START Button)
--------------------------------------------------------------------------------
local startCard = Instance.new("Frame")
startCard.Name = "StartBattleCard"
startCard.AnchorPoint = Vector2.new(0.5, 0)
startCard.Position = UDim2.new(0.5, 0, 0.04, 0)
startCard.Size = UDim2.new(0.32, 0, 0.21, 0)
startCard.Visible = false
startCard.Parent = gui
Theme.stylePanel(startCard, C.Purple, 14)

local cardSizeConstraint = Instance.new("UISizeConstraint")
cardSizeConstraint.MinSize = Vector2.new(280, 128)
cardSizeConstraint.MaxSize = Vector2.new(430, 168)
cardSizeConstraint.Parent = startCard
Theme.padding(startCard, 12, 12, 16, 16)

local startCardScale = Instance.new("UIScale")
startCardScale.Scale = 1
startCardScale.Parent = startCard

-- Top header row: World & Stage name + Difficulty pill
local headerRow = Instance.new("Frame")
headerRow.Size = UDim2.new(1, 0, 0, 26)
headerRow.BackgroundTransparency = 1
headerRow.Parent = startCard

local stageTitle = Instance.new("TextLabel")
stageTitle.Name = "StageTitle"
stageTitle.Size = UDim2.new(0.68, 0, 1, 0)
stageTitle.BackgroundTransparency = 1
stageTitle.Font = Theme.Fonts.Title
stageTitle.TextScaled = true
stageTitle.TextXAlignment = Enum.TextXAlignment.Left
stageTitle.TextColor3 = C.TextMain
stageTitle.Text = "The Void · Act 1"
stageTitle.Parent = headerRow
Theme.textStroke(stageTitle, C.StrokeDark, 1.8)

local diffBadge = Instance.new("TextLabel")
diffBadge.Name = "DiffBadge"
diffBadge.AnchorPoint = Vector2.new(1, 0.5)
diffBadge.Position = UDim2.new(1, 0, 0.5, 0)
diffBadge.Size = UDim2.new(0.28, 0, 0.85, 0)
diffBadge.BackgroundColor3 = C.PurpleDark
diffBadge.Font = Theme.Fonts.Bold
diffBadge.TextScaled = true
diffBadge.TextColor3 = C.TextMain
diffBadge.Text = "NORMAL"
diffBadge.Parent = headerRow
Theme.corner(diffBadge, 6)
Theme.stroke(diffBadge, C.Purple, 1.4, 0.1)

-- Subtitle row: Waves & Base HP info from real server attributes
local metaLabel = Instance.new("TextLabel")
metaLabel.Name = "MatchMetaLabel"
metaLabel.Position = UDim2.new(0, 0, 0, 30)
metaLabel.Size = UDim2.new(1, 0, 0, 20)
metaLabel.BackgroundTransparency = 1
metaLabel.Font = Theme.Fonts.Medium
metaLabel.TextSize = 13
metaLabel.TextXAlignment = Enum.TextXAlignment.Left
metaLabel.TextColor3 = C.TextSub
metaLabel.Text = "5 Waves  ·  20 Base HP  ·  Prepare your squad"
metaLabel.Parent = startCard

-- Prominent START BATTLE Button
local startBtn = Instance.new("TextButton")
startBtn.Name = "ModernStartButton"
startBtn.AnchorPoint = Vector2.new(0.5, 1)
startBtn.Position = UDim2.new(0.5, 0, 1, 0)
startBtn.Size = UDim2.new(1, 0, 0, 48)
startBtn.BackgroundColor3 = Color3.new(1, 1, 1)
startBtn.BorderSizePixel = 0
startBtn.AutoButtonColor = false
startBtn.Text = ""
startBtn.ClipsDescendants = true
startBtn.Parent = startCard
Theme.corner(startBtn, 10)
local startBtnGrad = Theme.gradient(startBtn, C.Purple, C.Cyan, 0)
local startBtnStroke = Theme.stroke(startBtn, C.Cyan, 2, 0.1)
Theme.bindButtonAnim(startBtn, 1.03, 0.96)

local startBtnLabel = Instance.new("TextLabel")
startBtnLabel.Size = UDim2.fromScale(1, 1)
startBtnLabel.BackgroundTransparency = 1
startBtnLabel.Font = Theme.Fonts.Title
startBtnLabel.TextSize = 22
startBtnLabel.TextColor3 = C.TextMain
startBtnLabel.Text = "⚔  START BATTLE"
startBtnLabel.ZIndex = 3
startBtnLabel.Parent = startBtn
Theme.textStroke(startBtnLabel, C.StrokeDark, 2.2)

-- Subtle light sheen bar that sweeps across the START button on hover
local sheen = Instance.new("Frame")
sheen.Size = UDim2.new(0.22, 0, 1.4, 0)
sheen.Position = UDim2.new(-0.35, 0, -0.2, 0)
sheen.Rotation = 18
sheen.BackgroundColor3 = Color3.new(1, 1, 1)
sheen.BackgroundTransparency = 0.78
sheen.BorderSizePixel = 0
sheen.ZIndex = 2
sheen.Parent = startBtn

startBtn.MouseEnter:Connect(function()
	if not startBtn.Active then return end
	sheen.Position = UDim2.new(-0.35, 0, -0.2, 0)
	TweenService:Create(sheen, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(1.25, 0, -0.2, 0),
	}):Play()
end)

--------------------------------------------------------------------------------
-- 2. ANIMATED COUNTDOWN 3 → 2 → 1 → BATTLE START!
--------------------------------------------------------------------------------
local countdownOverlay = Instance.new("Frame")
countdownOverlay.Name = "ModernCountdownOverlay"
countdownOverlay.AnchorPoint = Vector2.new(0.5, 0.5)
countdownOverlay.Position = UDim2.fromScale(0.5, 0.42)
countdownOverlay.Size = UDim2.fromOffset(320, 180)
countdownOverlay.BackgroundTransparency = 1
countdownOverlay.Visible = false
countdownOverlay.Parent = gui

local pulseRing = Instance.new("Frame")
pulseRing.Name = "EnergyRing"
pulseRing.AnchorPoint = Vector2.new(0.5, 0.5)
pulseRing.Position = UDim2.fromScale(0.5, 0.5)
pulseRing.Size = UDim2.fromOffset(120, 120)
pulseRing.BackgroundTransparency = 1
pulseRing.Parent = countdownOverlay
Theme.corner(pulseRing, 999)
local ringStroke = Theme.stroke(pulseRing, C.Cyan, 4, 0.15)

local countLabel = Instance.new("TextLabel")
countLabel.Name = "CountdownText"
countLabel.AnchorPoint = Vector2.new(0.5, 0.5)
countLabel.Position = UDim2.fromScale(0.5, 0.48)
countLabel.Size = UDim2.fromScale(1, 0.78)
countLabel.BackgroundTransparency = 1
countLabel.Font = Theme.Fonts.Title
countLabel.TextScaled = true
countLabel.TextColor3 = C.Gold
countLabel.Text = "3"
countLabel.ZIndex = 3
countLabel.Parent = countdownOverlay
local countTextStroke = Theme.textStroke(countLabel, C.StrokeDark, 4)
local countScale = Instance.new("UIScale")
countScale.Scale = 1
countScale.Parent = countLabel

local countBarBg = Instance.new("Frame")
countBarBg.AnchorPoint = Vector2.new(0.5, 1)
countBarBg.Position = UDim2.new(0.5, 0, 1, -8)
countBarBg.Size = UDim2.new(0.62, 0, 0, 6)
countBarBg.BackgroundColor3 = C.BgDark
countBarBg.BackgroundTransparency = 0.25
countBarBg.BorderSizePixel = 0
countBarBg.Parent = countdownOverlay
Theme.corner(countBarBg, 99)

local countBarFill = Instance.new("Frame")
countBarFill.Size = UDim2.fromScale(1, 1)
countBarFill.BackgroundColor3 = C.Cyan
countBarFill.BorderSizePixel = 0
countBarFill.Parent = countBarBg
Theme.corner(countBarFill, 99)

local function playCountdownStep(text: string, color: Color3, barRatio: number, isBanner: boolean?)
	countdownOverlay.Visible = true
	countLabel.Text = text
	countLabel.TextColor3 = color
	countLabel.TextTransparency = 0
	countTextStroke.Transparency = 0.08
	countScale.Scale = if isBanner then 0.65 else 1.55

	pulseRing.Size = UDim2.fromOffset(if isBanner then 140 else 95, if isBanner then 140 else 95)
	ringStroke.Color = color
	ringStroke.Transparency = 0.05

	countBarBg.Visible = not isBanner
	countBarFill.BackgroundColor3 = color
	countBarFill.Size = UDim2.fromScale(barRatio, 1)

	TweenService:Create(countScale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Scale = 1,
	}):Play()

	TweenService:Create(pulseRing, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = UDim2.fromOffset(if isBanner then 260 else 195, if isBanner then 260 else 195),
	}):Play()
	TweenService:Create(ringStroke, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Transparency = 1,
	}):Play()

	if isBanner then
		playCue("rbxassetid://5094293479", 0.55, 1.08)
		task.delay(0.72, function()
			if countLabel.Text == text then
				local fade = TweenService:Create(countLabel, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
					TextTransparency = 1,
				})
				fade:Play()
				fade.Completed:Once(function()
					if countLabel.Text == text then countdownOverlay.Visible = false end
				end)
			end
		end)
	else
		playCue("rbxassetid://463010917", 0.42, 0.95 + (1 - barRatio) * 0.25)
	end
end

--------------------------------------------------------------------------------
-- 3. STATE SYNC WITH SERVER ATTRIBUTES & REMOTES
--------------------------------------------------------------------------------
local function refreshStartCard()
	local phase = workspace:GetAttribute("GamePhase") or "WaitingForStart"
	local waiting = (phase == "WaitingForStart")
	local show = (currentLocation == "Battle") and waiting

	if not show then
		startCard.Visible = false
		if currentLocation ~= "Battle" or waiting then
			countdownOverlay.Visible = false
		end
		if not waiting then startRequested = false end
		return
	end

	-- Read real stage metadata from workspace attributes
	local worldName = workspace:GetAttribute("StageName") or workspace:GetAttribute("WorldId") or "The Void"
	local actId = workspace:GetAttribute("ActId")
	local diffMode = workspace:GetAttribute("DifficultyMode") or "Normal"
	local totalWaves = workspace:GetAttribute("TotalWaves") or 5
	local maxHp = workspace:GetAttribute("MaxBaseHealth") or 20
	local hasUnits = UnitLoadout.hasUnits(player:GetAttribute("DeckLoadout"))

	if actId and not tostring(worldName):find("Act") then
		stageTitle.Text = string.format("%s · %s", tostring(worldName), tostring(actId))
	else
		stageTitle.Text = tostring(worldName)
	end
	diffBadge.Text = string.upper(tostring(diffMode))
	local waveText = if totalWaves >= 900 then "Endless Waves" else string.format("%d Waves", totalWaves)
	metaLabel.Text = string.format("%s  ·  %d Base HP  ·  Ready to defend", waveText, maxHp)

	if hasUnits then
		startBtn.Active = not startRequested
		startBtnLabel.Text = if startRequested then "STARTING..." else "⚔  START BATTLE"
		startBtnGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, C.Purple),
			ColorSequenceKeypoint.new(1, C.Cyan),
		})
		startBtnStroke.Color = C.Cyan
	else
		startBtn.Active = false
		startBtnLabel.Text = "Equip a unit in Lobby first"
		startBtnGrad.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, C.BgPanel),
			ColorSequenceKeypoint.new(1, C.BgDark),
		})
		startBtnStroke.Color = C.Red
	end

	if not startCard.Visible then
		startCardScale.Scale = 0.88
		startCard.Visible = true
		TweenService:Create(startCardScale, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
			Scale = 1,
		}):Play()
	end
end

startBtn.Activated:Connect(function()
	local now = os.clock()
	if not startCard.Visible or startRequested or now < nextStartRequest then return end
	if not UnitLoadout.hasUnits(player:GetAttribute("DeckLoadout")) then
		Theme.notify("Error", "No Units Equipped", "Equip at least one unit in the Lobby first.")
		return
	end
	startRequested = true
	nextStartRequest = now + 0.8
	startBtn.Active = false
	startBtnLabel.Text = "STARTING..."

	local shrink = TweenService:Create(startCardScale, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Scale = 0.86,
	})
	shrink:Play()
	RE_RequestStartMatch:FireServer()
end)

RE_MatchCountdown.OnClientEvent:Connect(function(count)
	startCard.Visible = false
	if count == 3 then
		playCountdownStep("3", C.Cyan, 1.0, false)
	elseif count == 2 then
		playCountdownStep("2", C.Gold, 0.66, false)
	elseif count == 1 then
		playCountdownStep("1", C.Red, 0.33, false)
	elseif count == 0 then
		countdownOverlay.Visible = false
	end
end)

RE_MatchStarted.OnClientEvent:Connect(function()
	startCard.Visible = false
	startRequested = false
	playCountdownStep("BATTLE START!", C.Green, 0, true)
end)

RE_ResetBattleUI.OnClientEvent:Connect(function()
	startRequested = false
	refreshStartCard()
end)
workspace:GetAttributeChangedSignal("GamePhase"):Connect(refreshStartCard)
workspace:GetAttributeChangedSignal("StageName"):Connect(refreshStartCard)
workspace:GetAttributeChangedSignal("TotalWaves"):Connect(refreshStartCard)
workspace:GetAttributeChangedSignal("DifficultyMode"):Connect(refreshStartCard)
player:GetAttributeChangedSignal("DeckLoadout"):Connect(refreshStartCard)
RE_LocationChanged.OnClientEvent:Connect(function(loc)
	if loc ~= "Lobby" and loc ~= "Battle" then return end
	currentLocation = loc
	startRequested = false
	refreshStartCard()
end)
refreshStartCard()
