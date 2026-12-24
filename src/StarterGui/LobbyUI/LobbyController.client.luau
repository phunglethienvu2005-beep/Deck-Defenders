-- StarterGui/LobbyUI/LobbyController.client.luau
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local SocialService = game:GetService("SocialService")

local player = Players.LocalPlayer
local pGui = player:WaitForChild("PlayerGui")
local playerGui = pGui

local Modules = ReplicatedStorage:WaitForChild("Modules")
local CrystalTheme = require(Modules:WaitForChild("CrystalMenuTheme"))
local UnitLoadout = require(Modules:WaitForChild("UnitLoadout"))
local HttpService = game:GetService("HttpService")
local StageData = require(Modules:WaitForChild("StageData"))
local WaveData = require(Modules:WaitForChild("WaveData"))

local Remotes = ReplicatedStorage:WaitForChild("Remotes")
local RF_GetLobbyData   = Remotes:WaitForChild("GetLobbyData")
local RE_PartyUpdate    = Remotes:WaitForChild("PartyUpdate")
local RE_PartyAction    = Remotes:WaitForChild("PartyAction")
local RE_StartMatch     = Remotes:WaitForChild("StartMatch")
local RE_Matchmaking    = Remotes:WaitForChild("Matchmaking")
local RE_TeleportNotice = Remotes:WaitForChild("TeleportNotice")

local FONT_TITLE = Enum.Font.FredokaOne
local FONT_BODY = Enum.Font.GothamBold

local COLOR_BG_DARK    = Color3.fromRGB(15, 18, 30)
local COLOR_CARD       = Color3.fromRGB(24, 28, 48)
local COLOR_CARD_LIGHT = Color3.fromRGB(34, 40, 68)
local COLOR_BORDER     = Color3.fromRGB(0, 200, 255)
local COLOR_GREEN      = Color3.fromRGB(46, 204, 113)
local COLOR_PURPLE     = Color3.fromRGB(155, 89, 182)
local COLOR_YELLOW     = Color3.fromRGB(241, 196, 15)
local COLOR_RED        = Color3.fromRGB(231, 76, 60)
local COLOR_CYAN       = Color3.fromRGB(52, 152, 219)

local lobbyData = nil
local currentParty = nil
local selectedMode = "Story"
local selectedWorldId = "world_1"
local selectedActNum = 1
local selectedDiff = "Normal"

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AnimeCrusadersLobbyUI"
screenGui.ResetOnSpawn = false
screenGui.DisplayOrder = 10
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = pGui

local rootFrame = Instance.new("Frame")
rootFrame.Name = "Root"
rootFrame.Size = UDim2.new(1, 0, 1, 0)
rootFrame.BackgroundTransparency = 1
rootFrame.Parent = screenGui

local function createCorner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 8)
	c.Parent = parent
	return c
end

local function createStroke(parent, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color = color or COLOR_BORDER
	s.Thickness = thickness or 1.5
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

local function addHoverEffect(button, defaultColor, hoverColor)
	button.MouseEnter:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.15), { BackgroundColor3 = hoverColor }):Play()
	end)
	button.MouseLeave:Connect(function()
		TweenService:Create(button, TweenInfo.new(0.15), { BackgroundColor3 = defaultColor }):Play()
	end)
end

-- =====================================================================
-- 1. MÀN HÌNH CHÍNH (MAIN MENU)
-- =====================================================================
local mainMenu = Instance.new("Frame")
mainMenu.Name = "MainMenu"
mainMenu.Size = UDim2.new(1, 0, 1, 0)
mainMenu.BackgroundTransparency = 1
mainMenu.Parent = rootFrame

-- Left Menu Bar
local leftBar = Instance.new("Frame")
leftBar.Name = "LeftBar"
leftBar.Size = UDim2.new(0, 140, 0, 480)
leftBar.Position = UDim2.new(0, 18, 0.5, -240)
leftBar.BackgroundTransparency = 1
leftBar.Visible = false -- An thanh menu trai cu, da dung AnimeLobbyHUD
leftBar.Parent = mainMenu

local leftLayout = Instance.new("UIListLayout")
leftLayout.Padding = UDim.new(0, 8)
leftLayout.SortOrder = Enum.SortOrder.LayoutOrder
leftLayout.Parent = leftBar

local leftButtons = { "Store", "Units", "Items", "Events", "PLAY", "Areas", "Summon", "Trade", "Quests" }
local btnPlayRef = nil

for i, name in ipairs(leftButtons) do
	local isPlay = (name == "PLAY")
	local btn = Instance.new("TextButton")
	btn.Name = "Btn_" .. name
	btn.Size = isPlay and UDim2.new(1, 15, 0, 52) or UDim2.new(1, 0, 0, 42)
	btn.BackgroundColor3 = isPlay and COLOR_CYAN or COLOR_CARD
	btn.Font = FONT_TITLE
	btn.Text = isPlay and "⚔️ PLAY" or name
	btn.TextColor3 = isPlay and Color3.new(1, 1, 1) or Color3.fromRGB(220, 230, 255)
	btn.TextSize = isPlay and 22 or 16
	btn.LayoutOrder = i
	btn.Parent = leftBar
	createCorner(btn, 10)
	createStroke(btn, isPlay and Color3.fromRGB(0, 255, 230) or COLOR_BORDER, isPlay and 2.5 or 1)

	if isPlay then
		btnPlayRef = btn
		addHoverEffect(btn, COLOR_CYAN, Color3.fromRGB(41, 128, 185))
	else
		addHoverEffect(btn, COLOR_CARD, COLOR_CARD_LIGHT)
	end
end

-- Right Menu Bar
local rightBar = Instance.new("Frame")
rightBar.Name = "RightBar"
rightBar.Size = UDim2.new(0, 130, 0, 220)
rightBar.Position = UDim2.new(1, -148, 0.5, -110)
rightBar.BackgroundTransparency = 1
rightBar.Visible = false -- An thanh menu phai cu, da dung AnimeLobbyHUD
rightBar.Parent = mainMenu

local rightLayout = Instance.new("UIListLayout")
rightLayout.Padding = UDim.new(0, 8)
rightLayout.SortOrder = Enum.SortOrder.LayoutOrder
rightLayout.Parent = rightBar

local rightButtons = { "Battlepass", "Guilds", "Profile", "Wiki" }
for i, name in ipairs(rightButtons) do
	local btn = Instance.new("TextButton")
	btn.Name = "Btn_" .. name
	btn.Size = UDim2.new(1, 0, 0, 42)
	btn.BackgroundColor3 = COLOR_CARD
	btn.Font = FONT_TITLE
	btn.Text = name
	btn.TextColor3 = Color3.fromRGB(220, 230, 255)
	btn.TextSize = 16
	btn.LayoutOrder = i
	btn.Parent = rightBar
	createCorner(btn, 10)
	createStroke(btn, COLOR_BORDER, 1)
	addHoverEffect(btn, COLOR_CARD, COLOR_CARD_LIGHT)
end

-- Bottom Bar: Equipped Units Hotbar (Can giua, khong khung vien de khop voi AnimeLobbyHUD)
local bottomBar = Instance.new("Frame")
bottomBar.Name = "BottomBar"
bottomBar.Size = UDim2.new(0, 530, 0, 86)
bottomBar.Position = UDim2.new(0.5, 0, 0.962, 0)
bottomBar.AnchorPoint = Vector2.new(0.5, 1)
bottomBar.BackgroundTransparency = 1
bottomBar.Visible = true -- Hien thi thanh nhan vat trong ca Lobby va Tran dau
bottomBar.Parent = mainMenu

-- Reserve separate rows for currency, six slots and progression.
task.defer(function()
    local hud = pGui:WaitForChild("AnimeLobbyHUD", 10)
    if not hud then return end
    local xp = hud:FindFirstChild("LevelProgressBar")
    local money = hud:FindFirstChild("TopCurrencyBar")
    local slotsScale = Instance.new("UIScale", bottomBar)
    local moneyScale = money and Instance.new("UIScale", money)
    if money then
        money.Size = UDim2.fromOffset(346, 46)
        for _, pill in money:GetChildren() do
            local amount = pill:FindFirstChild("AmountLabel")
            if amount then
                pill.Size = UDim2.fromOffset(if pill.Name == "GemsPill" then 190 else 142, 40)
                amount.TextScaled, amount.TextWrapped = false, false
                local function fitAmount()
                    local width = amount.AbsoluteSize.X / moneyScale.Scale - 3
                    local fontSize = 18
                    while fontSize > 9 and game:GetService("TextService"):GetTextSize(amount.Text, fontSize, amount.Font, Vector2.new(1000,40)).X > width do
                        fontSize -= 1
                    end
                    amount.TextSize = fontSize
                end
                amount:GetPropertyChangedSignal("Text"):Connect(fitAmount)
                fitAmount()
            end
        end
    end
    if xp then
        xp.Position = UDim2.new(.5,0,1,-5)
        xp.Size = UDim2.new(.55,0,0,20)
        local label = xp:FindFirstChild("LevelLabel")
        if label then label.Position, label.AnchorPoint, label.Size = UDim2.new(), Vector2.zero, UDim2.fromScale(1,1) end
    end
    local function fitHud()
        local size = rootFrame.AbsoluteSize
        if size.X <= 0 or size.Y <= 0 then return end
        local scale = math.min(1, size.X * .65 / 530, size.Y / 475)
        slotsScale.Scale = scale
        local gap = if hud.Enabled and xp and xp.Visible then 34 else 12
        bottomBar.Position = UDim2.new(.5,0,1,-gap)
        if money then
            moneyScale.Scale = math.min(1, size.X * .62 / 346, size.Y / 400)
            money.Position = UDim2.new(.5,0,1,-gap - math.ceil(86 * scale) - 6)
        end
    end
    rootFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitHud)
    hud:GetPropertyChangedSignal("Enabled"):Connect(fitHud)
    if xp then xp:GetPropertyChangedSignal("Visible"):Connect(fitHud) end
    fitHud()
    local notice = Instance.new("TextLabel")
    notice.Name, notice.Visible = "FeatureNotice", false
    notice.AnchorPoint, notice.Position = Vector2.new(.5,0), UDim2.fromScale(.5,.05)
    notice.Size = UDim2.new(.55,0,0,32)
    notice.BackgroundColor3, notice.TextColor3 = Color3.fromRGB(17,24,47), Color3.fromRGB(255,229,156)
    notice.Font, notice.TextScaled = Enum.Font.FredokaOne, true
    notice.ZIndex, notice.Parent = 30, hud
    Instance.new("UITextSizeConstraint", notice).MaxTextSize = 17
    Instance.new("UISizeConstraint", notice).MaxSize = Vector2.new(365,32)
    createCorner(notice, 9)
    createStroke(notice, Color3.fromRGB(95,152,222), 1)
    local noticeId = 0
    for _, key in {"Store","Items","Events","Areas","Trade","Battlepass","Guilds","Wiki"} do
        local button = hud:FindFirstChild(key.."Button", true)
        if button and button:IsA("GuiButton") then
            local badge = Instance.new("TextLabel")
            badge.Name = "ComingSoon"
            badge.Text, badge.TextScaled, badge.Font = "SOON", true, Enum.Font.GothamBold
            badge.Size = UDim2.fromScale(if key == "Store" then .36 else .68, .25)
            badge.Position = UDim2.fromScale(1,0)
            badge.AnchorPoint = Vector2.new(1,0)
            badge.BackgroundColor3, badge.TextColor3 = Color3.fromRGB(21,27,49), Color3.fromRGB(255,220,136)
            badge.ZIndex, badge.Parent = button.ZIndex + 10, button
            createCorner(badge, 4)
            button.Activated:Connect(function()
                noticeId += 1
                local id = noticeId
                notice.Text, notice.Visible = key .. "  ·  Tính năng chưa mở", true
                task.delay(2, function()
                    if id == noticeId and notice.Parent then notice.Visible = false end
                end)
            end)
        end
    end
end)

-- Currencies Box (Left) - An vi da co CurrencyRow tren AnimeLobbyHUD
local currencyBox = Instance.new("Frame")
currencyBox.Name = "Currencies"
currencyBox.Size = UDim2.new(0, 165, 1, -14)
currencyBox.Position = UDim2.new(0, 8, 0, 7)
currencyBox.BackgroundColor3 = COLOR_CARD
currencyBox.Visible = false -- An vi da co CurrencyRow cua AnimeLobbyHUD
currencyBox.Parent = bottomBar
createCorner(currencyBox, 10)
createStroke(currencyBox, Color3.fromRGB(40, 50, 75), 1)

-- Cash Box (Yen - Top Row)
local cashBox = Instance.new("Frame")
cashBox.Name = "CashBox"
cashBox.Size = UDim2.new(1, -10, 0, 36)
cashBox.Position = UDim2.new(0, 5, 0, 5)
cashBox.BackgroundColor3 = Color3.fromRGB(18, 22, 38)
cashBox.Parent = currencyBox
createCorner(cashBox, 6)
createStroke(cashBox, Color3.fromRGB(241, 196, 15), 1)

local cashIcon = Instance.new("TextLabel")
cashIcon.Name = "CashIcon"
cashIcon.Size = UDim2.new(0, 26, 1, 0)
cashIcon.Position = UDim2.new(0, 4, 0, 0)
cashIcon.BackgroundTransparency = 1
cashIcon.Font = FONT_TITLE
cashIcon.Text = "¥"
cashIcon.TextColor3 = Color3.fromRGB(255, 230, 80)
cashIcon.TextSize = 22
cashIcon.Parent = cashBox

local cashLabel = Instance.new("TextLabel")
cashLabel.Name = "CashLabel"
cashLabel.Size = UDim2.new(1, -34, 1, 0)
cashLabel.Position = UDim2.new(0, 30, 0, 0)
cashLabel.BackgroundTransparency = 1
cashLabel.Font = FONT_TITLE
cashLabel.Text = "2,500"
cashLabel.TextColor3 = Color3.fromRGB(255, 230, 80)
cashLabel.TextSize = 20
cashLabel.TextXAlignment = Enum.TextXAlignment.Left
cashLabel.Parent = cashBox

-- Sync Yen from leaderstats
local function syncYenDisplay()
	local ls = player:WaitForChild("leaderstats", 5)
	if ls then
		local yen = ls:WaitForChild("Yen", 5)
		if yen then
			cashLabel.Text = tostring(yen.Value)
			yen.Changed:Connect(function(v)
				cashLabel.Text = tostring(v)
			end)
		end
	end
end
task.spawn(syncYenDisplay)

local function formatGems(amount: number): string
	local digits = string.format("%.0f", amount):reverse()
	local grouped = digits:gsub("(%d%d%d)", "%1,"):reverse()
	return (grouped:gsub("^,", ""))
end

-- Bottom Row: Gems & Gold
local gemsLabel = Instance.new("TextLabel")
gemsLabel.Name = "GemsLabel"
gemsLabel.Size = UDim2.new(0.5, -4, 0, 32)
gemsLabel.Position = UDim2.new(0, 6, 0, 46)
gemsLabel.BackgroundTransparency = 1
gemsLabel.Font = FONT_TITLE
gemsLabel.Text = "💎 850"
gemsLabel.TextColor3 = Color3.fromRGB(0, 240, 255)
gemsLabel.TextScaled = true
local gemsTextSize = Instance.new("UITextSizeConstraint")
gemsTextSize.MaxTextSize = 13
gemsTextSize.Parent = gemsLabel
gemsLabel.TextXAlignment = Enum.TextXAlignment.Left
gemsLabel.Parent = currencyBox

local goldLabel = Instance.new("TextLabel")
goldLabel.Name = "GoldLabel"
goldLabel.Size = UDim2.new(0.5, -4, 0, 32)
goldLabel.Position = UDim2.new(0.5, 4, 0, 46)
goldLabel.BackgroundTransparency = 1
goldLabel.Font = FONT_TITLE
goldLabel.Text = "🪙 15k"
goldLabel.TextColor3 = Color3.fromRGB(255, 215, 0)
goldLabel.TextSize = 13
goldLabel.TextXAlignment = Enum.TextXAlignment.Left
goldLabel.Parent = currencyBox

-- Equipped Units Frame (Centered)
local equippedFrame = Instance.new("Frame")
equippedFrame.Name = "EquippedUnits"
equippedFrame.Size = UDim2.new(0, 520, 0, 84)
equippedFrame.AnchorPoint = Vector2.new(0.5, 0.5)
equippedFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
equippedFrame.BackgroundTransparency = 1
equippedFrame.Parent = bottomBar

local eqLayout = Instance.new("UIListLayout")
eqLayout.FillDirection = Enum.FillDirection.Horizontal
eqLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
eqLayout.VerticalAlignment = Enum.VerticalAlignment.Center
eqLayout.Padding = UDim.new(0, 8)
eqLayout.Parent = equippedFrame

-- Helper to set up 3D Viewport in slot
local function setupSlotViewport(slot, unitName)
	local vf = slot:FindFirstChild("ModelPreview")
	if not vf then
		vf = Instance.new("ViewportFrame")
		vf.Name = "ModelPreview"
		vf.Size = UDim2.new(1, -4, 1, -4)
		vf.Position = UDim2.fromOffset(2, 2)
		vf.BackgroundTransparency = 1
		vf.BorderSizePixel = 0
		vf.ZIndex = 2
		vf.Parent = slot
		createCorner(vf, 10)
	end

	for _, c in ipairs(vf:GetChildren()) do
		if c:IsA("Model") or c:IsA("Camera") then
			c:Destroy()
		end
	end

	local towersFolder = ReplicatedStorage:WaitForChild("Towers", 5)
	local source = towersFolder and towersFolder:FindFirstChild(unitName)
	if not source then return end

	local m = source:Clone()
	m.Name = unitName
	for _, part in ipairs(m:GetDescendants()) do
		if part:IsA("BasePart") then
			part.Anchored = true
			part.CanCollide = false
			part.CanQuery = false
			part.CanTouch = false
			part.CastShadow = false
		elseif part:IsA("Script") or part:IsA("LocalScript") then
			part:Destroy()
		end
	end
	m.Parent = vf

	local cam = Instance.new("Camera")
	cam.Name = "SlotCamera"
	cam.FieldOfView = 38
	cam.Parent = vf
	vf.CurrentCamera = cam

	local h = m:FindFirstChild("Head") or m.PrimaryPart
	if h then
		local faceDir = h.CFrame.LookVector
		local camPos = h.Position + faceDir * 2.95 + Vector3.new(0, -0.05, 0)
		local targetPos = h.Position + Vector3.new(0, -0.25, 0)
		cam.CFrame = CFrame.lookAt(camPos, targetPos)
	end
end

local unitSlotCards = {}
local RARITY_SLOT_STYLES = {
	Rare      = {stroke = Color3.fromRGB(56, 189, 248),  top = Color3.fromRGB(22, 54, 92),  bot = Color3.fromRGB(10, 18, 34)},
	Epic      = {stroke = Color3.fromRGB(168, 85, 247),  top = Color3.fromRGB(56, 28, 92),  bot = Color3.fromRGB(14, 16, 34)},
	Legendary = {stroke = Color3.fromRGB(255, 209, 102), top = Color3.fromRGB(78, 56, 18),  bot = Color3.fromRGB(18, 16, 26)},
	Mythic    = {stroke = Color3.fromRGB(255, 255, 255), top = Color3.fromRGB(52, 24, 72),  bot = Color3.fromRGB(14, 18, 36)},
	Secret    = {stroke = Color3.fromRGB(255, 48, 65), top = Color3.fromRGB(72, 10, 22),  bot = Color3.fromRGB(8, 8, 14)},
}
local SLOT_CONFIGS = {
	IceHero = {stroke = Color3.fromRGB(56, 189, 248), bg = Color3.fromRGB(18, 32, 56)},
	CrimsonHero = {stroke = Color3.fromRGB(248, 113, 113), bg = Color3.fromRGB(48, 22, 28)},
}

for i = 1, 6 do
	local cfg = i <= UnitLoadout.unlockedSlots
	local slot = Instance.new("Frame")
	slot.Name = "Slot" .. i
	slot.Size = UDim2.new(0, 82, 0, 84)
	slot.BackgroundColor3 = Color3.fromRGB(18, 28, 48)
	slot.BackgroundTransparency = 0.08
	slot.Parent = equippedFrame
	createCorner(slot, 12)
	local slotGrad = Instance.new("UIGradient")
	slotGrad.Color = ColorSequence.new(Color3.fromRGB(30, 44, 72), Color3.fromRGB(14, 21, 38))
	slotGrad.Rotation = 90
	slotGrad.Parent = slot
	local stroke = createStroke(slot, Color3.fromRGB(56, 86, 130), cfg and 2.2 or 1.2)

	-- Top-left Key badge
	local keyBadge = Instance.new("TextLabel")
	keyBadge.Name = "KeyLabel"
	keyBadge.Size = UDim2.new(0, 18, 0, 18)
	keyBadge.Position = UDim2.new(0, 4, 0, 4)
	keyBadge.BackgroundColor3 = Color3.fromRGB(10, 14, 25)
	keyBadge.BackgroundTransparency = 0.3
	keyBadge.Font = FONT_TITLE
	keyBadge.Text = tostring(i)
	keyBadge.TextColor3 = Color3.new(1, 1, 1)
	keyBadge.TextSize = 13
	keyBadge.ZIndex = 3
	keyBadge.Parent = slot
	createCorner(keyBadge, 4)

	if cfg then
		-- Level Tag top-right
		local lvlLabel = Instance.new("TextLabel")
		lvlLabel.Name = "LvlLabel"
		lvlLabel.Size = UDim2.new(0, 40, 0, 16)
		lvlLabel.Position = UDim2.new(1, -44, 0, 4)
		lvlLabel.BackgroundTransparency = 1
		lvlLabel.Font = FONT_BODY
		lvlLabel.Text = "Lvl 1"
		lvlLabel.TextColor3 = Color3.fromRGB(255, 255, 200)
		lvlLabel.TextSize = 12
		lvlLabel.TextXAlignment = Enum.TextXAlignment.Right
		lvlLabel.ZIndex = 3
		lvlLabel.Parent = slot

		-- 3D Viewport
		-- Models are mounted from the server-confirmed Loadout.

		-- Bottom dark vignette so gold price & unit name always pop clearly
		local vignette = Instance.new("Frame")
		vignette.Name = "CardVignette"
		vignette.AnchorPoint = Vector2.new(0, 1)
		vignette.Position = UDim2.fromScale(0, 1)
		vignette.Size = UDim2.new(1, 0, 0.44, 0)
		vignette.BackgroundColor3 = Color3.fromRGB(6, 10, 18)
		vignette.BorderSizePixel = 0
		vignette.ZIndex = 3
		vignette.Parent = slot
		createCorner(vignette, 10)
		local vigGrad = Instance.new("UIGradient")
		vigGrad.Rotation = 90
		vigGrad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.45, 0.35),
			NumberSequenceKeypoint.new(1, 0.08),
		})
		vigGrad.Parent = vignette

		-- Price Tag bottom
		local priceLabel = Instance.new("TextLabel")
		priceLabel.Name = "PriceLabel"
		priceLabel.Size = UDim2.new(1, -6, 0, 17)
		priceLabel.Position = UDim2.new(0, 3, 1, -31)
		priceLabel.BackgroundTransparency = 1
		priceLabel.Font = FONT_TITLE
		priceLabel.Text = ""
		priceLabel.TextColor3 = Color3.fromRGB(255, 214, 92)
		priceLabel.TextSize = 13
		priceLabel.ZIndex = 4
		priceLabel.Parent = slot
		local pStroke = Instance.new("UIStroke", priceLabel)
		pStroke.Color = Color3.fromRGB(6, 8, 16)
		pStroke.Thickness = 1.8

		-- Unit Name bottom line
		local unitNameLbl = Instance.new("TextLabel")
		unitNameLbl.Name = "UnitNameLabel"
		unitNameLbl.Size = UDim2.new(1, -6, 0, 14)
		unitNameLbl.Position = UDim2.new(0, 3, 1, -15)
		unitNameLbl.BackgroundTransparency = 1
		unitNameLbl.Font = FONT_TITLE
		unitNameLbl.Text = ""
		unitNameLbl.TextScaled = true
		unitNameLbl.TextColor3 = Color3.new(1, 1, 1)
		unitNameLbl.ZIndex = 4
		unitNameLbl.Parent = slot
		local uStroke = Instance.new("UIStroke", unitNameLbl)
		uStroke.Color = Color3.fromRGB(6, 8, 16)
		uStroke.Thickness = 1.6

		unitSlotCards[i] = {slot = slot, tag = lvlLabel, price = priceLabel, nameLbl = unitNameLbl, stroke = stroke, grad = slotGrad}
	else
		-- Empty/Locked Slot
		local lockIcon = Instance.new("TextLabel")
		lockIcon.Name = "LockIcon"
		lockIcon.Size = UDim2.new(1, 0, 1, 0)
		lockIcon.Position = UDim2.new(0, 0, 0, 0)
		lockIcon.BackgroundTransparency = 1
		lockIcon.Font = FONT_BODY
		lockIcon.Text = "🔒"
		lockIcon.TextColor3 = Color3.fromRGB(75, 90, 120)
		lockIcon.TextSize = 20
		lockIcon.Parent = slot

		local emptyTag = Instance.new("TextLabel")
		emptyTag.Name = "LevelTag"
		emptyTag.Size = UDim2.new(1, 0, 0, 16)
		emptyTag.Position = UDim2.new(0, 0, 1, -16)
		emptyTag.BackgroundTransparency = 1
		emptyTag.Font = FONT_BODY
		emptyTag.Text = "EMPTY"
		emptyTag.TextColor3 = Color3.fromRGB(80, 95, 125)
		emptyTag.TextSize = 10
		emptyTag.Parent = slot

		unitSlotCards[i] = { slot = slot, tag = emptyTag }
	end
end

-- =====================================================================
-- 2. MÀN HÌNH DANH SÁCH CHẾ ĐỘ (MODE SELECT)
-- =====================================================================
local modeDrawer = Instance.new("Frame")
modeDrawer.Name = "ModeSelectDrawer"
modeDrawer.Size = UDim2.new(0, 290, 0.88, 0)
modeDrawer.Position = UDim2.new(0, -320, 0.06, 0) -- Slide in/out
modeDrawer.BackgroundColor3 = COLOR_BG_DARK
modeDrawer.Visible = false
modeDrawer.Parent = rootFrame
createCorner(modeDrawer, 16)
createStroke(modeDrawer, COLOR_BORDER, 2)

local drawerTitle = Instance.new("TextLabel")
drawerTitle.Name = "DrawerTitle"
drawerTitle.Size = UDim2.new(1, -40, 0, 45)
drawerTitle.Position = UDim2.new(0, 16, 0, 10)
drawerTitle.BackgroundTransparency = 1
drawerTitle.Font = FONT_TITLE
drawerTitle.Text = "⚔️ GAME MODES"
drawerTitle.TextColor3 = Color3.fromRGB(0, 240, 255)
drawerTitle.TextSize = 22
drawerTitle.TextXAlignment = Enum.TextXAlignment.Left
drawerTitle.Parent = modeDrawer

local closeDrawerBtn = Instance.new("TextButton")
closeDrawerBtn.Name = "CloseDrawer"
closeDrawerBtn.Size = UDim2.new(0, 32, 0, 32)
closeDrawerBtn.Position = UDim2.new(1, -42, 0, 14)
closeDrawerBtn.BackgroundColor3 = COLOR_RED
closeDrawerBtn.Font = FONT_TITLE
closeDrawerBtn.Text = "X"
closeDrawerBtn.TextColor3 = Color3.new(1, 1, 1)
closeDrawerBtn.TextSize = 16
closeDrawerBtn.Parent = modeDrawer
createCorner(closeDrawerBtn, 8)

-- Search Box
local searchBox = Instance.new("TextBox")
searchBox.Name = "SearchBox"
searchBox.Size = UDim2.new(1, -32, 0, 36)
searchBox.Position = UDim2.new(0, 16, 0, 60)
searchBox.BackgroundColor3 = COLOR_CARD
searchBox.Font = FONT_BODY
searchBox.PlaceholderText = "🔍 Search mode..."
searchBox.PlaceholderColor3 = Color3.fromRGB(130, 145, 175)
searchBox.Text = ""
searchBox.TextColor3 = Color3.new(1, 1, 1)
searchBox.TextSize = 14
searchBox.ClearTextOnFocus = false
searchBox.Parent = modeDrawer
createCorner(searchBox, 8)
createStroke(searchBox, Color3.fromRGB(60, 80, 120), 1)

local modeScroll = Instance.new("ScrollingFrame")
modeScroll.Name = "ModeScroll"
modeScroll.Size = UDim2.new(1, -24, 1, -115)
modeScroll.Position = UDim2.new(0, 12, 0, 105)
modeScroll.BackgroundTransparency = 1
modeScroll.ScrollBarThickness = 5
modeScroll.ScrollBarImageColor3 = COLOR_BORDER
modeScroll.Parent = modeDrawer

local modeLayout = Instance.new("UIListLayout")
modeLayout.Padding = UDim.new(0, 8)
modeLayout.SortOrder = Enum.SortOrder.LayoutOrder
modeLayout.Parent = modeScroll

local function createModeCategory(title, order)
	local cat = Instance.new("TextLabel")
	cat.Size = UDim2.new(1, 0, 0, 24)
	cat.BackgroundTransparency = 1
	cat.Font = FONT_TITLE
	cat.Text = title
	cat.TextColor3 = Color3.fromRGB(255, 215, 0)
	cat.TextSize = 14
	cat.TextXAlignment = Enum.TextXAlignment.Left
	cat.LayoutOrder = order
	cat.Parent = modeScroll
	return cat
end

local modeButtons = {}
local function renderModeList()
	for _, child in ipairs(modeScroll:GetChildren()) do
		if child:IsA("GuiObject") and not child:IsA("UIListLayout") then
			child:Destroy()
		end
	end

	local order = 1
	createModeCategory("— PROGRESSIVE MODES —", order)
	order += 1

	for _, m in ipairs(StageData.MODES.PROGRESSIVE) do
		local btn = Instance.new("TextButton")
		btn.Name = "Mode_" .. m.id
		btn.Size = UDim2.new(1, -8, 0, 48)
		btn.BackgroundColor3 = COLOR_CARD
		btn.Font = FONT_TITLE
		btn.Text = "  " .. m.name
		btn.TextColor3 = Color3.new(1, 1, 1)
		btn.TextSize = 15
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.LayoutOrder = order
		btn.Parent = modeScroll
		createCorner(btn, 8)
		createStroke(btn, COLOR_BORDER, 1)
		addHoverEffect(btn, COLOR_CARD, COLOR_CARD_LIGHT)

		btn.MouseButton1Click:Connect(function()
			selectedMode = m.id
			openStageSelect()
		end)
		order += 1
	end

	createModeCategory("— REWARDS MODES —", order)
	order += 1

	for _, m in ipairs(StageData.MODES.REWARDS) do
		local btn = Instance.new("TextButton")
		btn.Name = "Mode_" .. m.id
		btn.Size = UDim2.new(1, -8, 0, 48)
		btn.BackgroundColor3 = COLOR_CARD
		btn.Font = FONT_TITLE
		btn.Text = "  " .. m.name
		btn.TextColor3 = Color3.fromRGB(220, 230, 255)
		btn.TextSize = 15
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.LayoutOrder = order
		btn.Parent = modeScroll
		createCorner(btn, 8)
		createStroke(btn, Color3.fromRGB(80, 100, 150), 1)
		addHoverEffect(btn, COLOR_CARD, COLOR_CARD_LIGHT)

		btn.MouseButton1Click:Connect(function()
			selectedMode = m.id
			openStageSelect()
		end)
		order += 1
	end

	modeScroll.CanvasSize = UDim2.new(0, 0, 0, order * 55)
end

-- =====================================================================
-- 3. MÀN HÌNH CHỌN STAGE (STAGE SELECT MODAL)
-- =====================================================================
local stageModal = Instance.new("Frame")
stageModal.Name = "StageSelectModal"
stageModal.Size = UDim2.new(0, 880, 0, 520)
stageModal.Position = UDim2.new(0.5, -440, 0.5, -260)
stageModal.BackgroundColor3 = COLOR_BG_DARK
stageModal.Visible = false
stageModal.Parent = rootFrame
createCorner(stageModal, 16)
createStroke(stageModal, COLOR_BORDER, 2.5)

-- Header Tabs & Close
local stageHeader = Instance.new("Frame")
stageHeader.Name = "StageHeader"
stageHeader.Size = UDim2.new(1, 0, 0, 52)
stageHeader.BackgroundTransparency = 1
stageHeader.Parent = stageModal

local tabsContainer = Instance.new("Frame")
tabsContainer.Name = "Tabs"
tabsContainer.Size = UDim2.new(0, 480, 1, 0)
tabsContainer.Position = UDim2.new(0, 20, 0, 0)
tabsContainer.BackgroundTransparency = 1
tabsContainer.Parent = stageHeader

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 12)
tabLayout.Parent = tabsContainer

local tabs = { "Story", "Legend Stages", "Raids" }
for _, tabName in ipairs(tabs) do
	local tBtn = Instance.new("TextButton")
	tBtn.Name = "Tab_" .. tabName
	tBtn.Size = UDim2.new(0, 140, 0, 38)
	tBtn.Position = UDim2.new(0, 0, 0.5, -19)
	tBtn.BackgroundColor3 = (tabName == "Story") and COLOR_CYAN or COLOR_CARD
	tBtn.Font = FONT_TITLE
	tBtn.Text = tabName
	tBtn.TextColor3 = Color3.new(1, 1, 1)
	tBtn.TextSize = 16
	tBtn.Parent = tabsContainer
	createCorner(tBtn, 8)
end

local closeStageBtn = Instance.new("TextButton")
closeStageBtn.Name = "CloseStage"
closeStageBtn.Size = UDim2.new(0, 36, 0, 36)
closeStageBtn.Position = UDim2.new(1, -48, 0, 8)
closeStageBtn.BackgroundColor3 = COLOR_RED
closeStageBtn.Font = FONT_TITLE
closeStageBtn.Text = "X"
closeStageBtn.TextColor3 = Color3.new(1, 1, 1)
closeStageBtn.TextSize = 18
closeStageBtn.Parent = stageHeader
createCorner(closeStageBtn, 8)

-- 3 Cột (Left: Worlds, Center: Acts, Right: Details)
local columnsContainer = Instance.new("Frame")
columnsContainer.Name = "Columns"
columnsContainer.Size = UDim2.new(1, -36, 1, -125)
columnsContainer.Position = UDim2.new(0, 18, 0, 58)
columnsContainer.BackgroundTransparency = 1
columnsContainer.Parent = stageModal

-- Cột Trái: Worlds
local worldColumn = Instance.new("ScrollingFrame")
worldColumn.Name = "WorldColumn"
worldColumn.Size = UDim2.new(0, 250, 1, 0)
worldColumn.BackgroundColor3 = COLOR_CARD
worldColumn.ScrollBarThickness = 4
worldColumn.ScrollBarImageColor3 = COLOR_BORDER
worldColumn.Parent = columnsContainer
createCorner(worldColumn, 10)
createStroke(worldColumn, Color3.fromRGB(60, 80, 120), 1)

local worldLayout = Instance.new("UIListLayout")
worldLayout.Padding = UDim.new(0, 8)
worldLayout.Parent = worldColumn

-- Cột Giữa: Acts
local actColumn = Instance.new("ScrollingFrame")
actColumn.Name = "ActColumn"
actColumn.Size = UDim2.new(0, 240, 1, 0)
actColumn.Position = UDim2.new(0, 260, 0, 0)
actColumn.BackgroundColor3 = COLOR_CARD
actColumn.ScrollBarThickness = 4
actColumn.ScrollBarImageColor3 = COLOR_BORDER
actColumn.Parent = columnsContainer
createCorner(actColumn, 10)
createStroke(actColumn, Color3.fromRGB(60, 80, 120), 1)

local actLayout = Instance.new("UIListLayout")
actLayout.Padding = UDim.new(0, 8)
actLayout.Parent = actColumn

-- Cột Phải: Preview, Difficulty, Rewards, Stats
local detailColumn = Instance.new("Frame")
detailColumn.Name = "DetailColumn"
detailColumn.Size = UDim2.new(1, -512, 1, 0)
detailColumn.Position = UDim2.new(0, 512, 0, 0)
detailColumn.BackgroundColor3 = COLOR_CARD
detailColumn.Parent = columnsContainer
createCorner(detailColumn, 10)
createStroke(detailColumn, Color3.fromRGB(60, 80, 120), 1)

-- Map Preview Image
local previewImage = Instance.new("ImageLabel")
previewImage.Name = "MapPreview"
previewImage.Size = UDim2.new(1, -16, 0, 120)
previewImage.Position = UDim2.new(0, 8, 0, 8)
previewImage.BackgroundColor3 = Color3.fromRGB(10, 15, 25)
previewImage.Image = "rbxassetid://10723415"
previewImage.ScaleType = Enum.ScaleType.Crop
previewImage.Parent = detailColumn
createCorner(previewImage, 8)

-- Difficulty Switch
local diffContainer = Instance.new("Frame")
diffContainer.Name = "Difficulty"
diffContainer.Size = UDim2.new(1, -16, 0, 36)
diffContainer.Position = UDim2.new(0, 8, 0, 134)
diffContainer.BackgroundTransparency = 1
diffContainer.Parent = detailColumn

local btnNormal = Instance.new("TextButton")
btnNormal.Name = "BtnNormal"
btnNormal.Size = UDim2.new(0.48, 0, 1, 0)
btnNormal.BackgroundColor3 = COLOR_CYAN
btnNormal.Font = FONT_TITLE
btnNormal.Text = "NORMAL"
btnNormal.TextColor3 = Color3.new(1, 1, 1)
btnNormal.TextSize = 14
btnNormal.Parent = diffContainer
createCorner(btnNormal, 6)

local btnHard = Instance.new("TextButton")
btnHard.Name = "BtnHard"
btnHard.Size = UDim2.new(0.48, 0, 1, 0)
btnHard.Position = UDim2.new(0.52, 0, 0, 0)
btnHard.BackgroundColor3 = COLOR_BG_DARK
btnHard.Font = FONT_TITLE
btnHard.Text = "🔒 HARD"
btnHard.TextColor3 = Color3.fromRGB(180, 180, 180)
btnHard.TextSize = 14
btnHard.Parent = diffContainer
createCorner(btnHard, 6)

-- Rewards Box
local rewardsBox = Instance.new("Frame")
rewardsBox.Name = "RewardsBox"
rewardsBox.Size = UDim2.new(1, -16, 0, 80)
rewardsBox.Position = UDim2.new(0, 8, 0, 176)
rewardsBox.BackgroundColor3 = COLOR_BG_DARK
rewardsBox.Parent = detailColumn
createCorner(rewardsBox, 8)

local rTitle = Instance.new("TextLabel")
rTitle.Size = UDim2.new(1, -10, 0, 20)
rTitle.Position = UDim2.new(0, 6, 0, 4)
rTitle.BackgroundTransparency = 1
rTitle.Font = FONT_TITLE
rTitle.Text = "🎁 REWARDS"
rTitle.TextColor3 = Color3.fromRGB(255, 215, 0)
rTitle.TextSize = 13
rTitle.TextXAlignment = Enum.TextXAlignment.Left
rTitle.Parent = rewardsBox

local rDetails = Instance.new("TextLabel")
rDetails.Name = "RewardText"
rDetails.Size = UDim2.new(1, -12, 0, 48)
rDetails.Position = UDim2.new(0, 6, 0, 24)
rDetails.BackgroundTransparency = 1
rDetails.Font = FONT_BODY
rDetails.Text = "💎 +45 Gems   🪙 +250 Gold   ⭐ +300 EXP\n📦 1x Sand Scroll"
rDetails.TextColor3 = Color3.fromRGB(220, 230, 255)
rDetails.TextSize = 12
rDetails.TextXAlignment = Enum.TextXAlignment.Left
rDetails.TextYAlignment = Enum.TextYAlignment.Top
rDetails.Parent = rewardsBox

-- Stats Row: Best Time & Clears
local statsLabel = Instance.new("TextLabel")
statsLabel.Name = "StatsLabel"
statsLabel.Size = UDim2.new(1, -16, 0, 26)
statsLabel.Position = UDim2.new(0, 8, 1, -34)
statsLabel.BackgroundTransparency = 1
statsLabel.Font = FONT_BODY
statsLabel.Text = "⏱ Best Time: 06:42   |   🏆 Clears: 24"
statsLabel.TextColor3 = Color3.fromRGB(0, 240, 255)
statsLabel.TextSize = 12
statsLabel.Parent = detailColumn

-- Bottom Buttons Row (Back, Matchmaking, Select Stage)
local stageBottomBar = Instance.new("Frame")
stageBottomBar.Name = "StageBottomBar"
stageBottomBar.Size = UDim2.new(1, -36, 0, 52)
stageBottomBar.Position = UDim2.new(0, 18, 1, -60)
stageBottomBar.BackgroundTransparency = 1
stageBottomBar.Parent = stageModal

local btnBack = Instance.new("TextButton")
btnBack.Name = "BtnBack"
btnBack.Size = UDim2.new(0, 120, 0, 44)
btnBack.BackgroundColor3 = COLOR_CARD
btnBack.Font = FONT_TITLE
btnBack.Text = "⬅ BACK"
btnBack.TextColor3 = Color3.new(1, 1, 1)
btnBack.TextSize = 16
btnBack.Parent = stageBottomBar
createCorner(btnBack, 8)
createStroke(btnBack, COLOR_BORDER, 1)

local btnMatchmaking = Instance.new("TextButton")
btnMatchmaking.Name = "BtnMatchmaking"
btnMatchmaking.Size = UDim2.new(0, 200, 0, 44)
btnMatchmaking.Position = UDim2.new(0, 135, 0, 0)
btnMatchmaking.BackgroundColor3 = COLOR_PURPLE
btnMatchmaking.Font = FONT_TITLE
btnMatchmaking.Text = "🌐 MATCHMAKING"
btnMatchmaking.TextColor3 = Color3.new(1, 1, 1)
btnMatchmaking.TextSize = 16
btnMatchmaking.Parent = stageBottomBar
createCorner(btnMatchmaking, 8)
addHoverEffect(btnMatchmaking, COLOR_PURPLE, Color3.fromRGB(142, 68, 173))

local btnSelectStage = Instance.new("TextButton")
btnSelectStage.Name = "BtnSelectStage"
btnSelectStage.Size = UDim2.new(0, 240, 0, 44)
btnSelectStage.Position = UDim2.new(1, -240, 0, 0)
btnSelectStage.BackgroundColor3 = COLOR_GREEN
btnSelectStage.Font = FONT_TITLE
btnSelectStage.Text = "SELECT STAGE ➔"
btnSelectStage.TextColor3 = Color3.new(1, 1, 1)
btnSelectStage.TextSize = 18
btnSelectStage.Parent = stageBottomBar
createCorner(btnSelectStage, 8)
addHoverEffect(btnSelectStage, COLOR_GREEN, Color3.fromRGB(39, 174, 96))

-- =====================================================================
-- 4. MÀN HÌNH PHÒNG CHỜ (PARTY LOBBY)
-- =====================================================================
local partyModal = Instance.new("Frame")
partyModal.Name = "PartyModal"
partyModal.Size = UDim2.new(0, 920, 0, 560)
partyModal.Position = UDim2.new(0.5, -460, 0.5, -280)
partyModal.BackgroundColor3 = COLOR_BG_DARK
partyModal.Visible = false
partyModal.Parent = rootFrame
createCorner(partyModal, 16)
createStroke(partyModal, COLOR_BORDER, 2.5)

-- Party Header
local partyHeader = Instance.new("Frame")
partyHeader.Name = "PartyHeader"
partyHeader.Size = UDim2.new(1, -36, 0, 70)
partyHeader.Position = UDim2.new(0, 18, 0, 14)
partyHeader.BackgroundColor3 = COLOR_CARD
partyHeader.Parent = partyModal
createCorner(partyHeader, 10)
createStroke(partyHeader, Color3.fromRGB(60, 80, 120), 1)

local pModeBadge = Instance.new("TextLabel")
pModeBadge.Name = "ModeBadge"
pModeBadge.Size = UDim2.new(0, 90, 0, 24)
pModeBadge.Position = UDim2.new(0, 12, 0, 10)
pModeBadge.BackgroundColor3 = COLOR_PURPLE
pModeBadge.Font = FONT_TITLE
pModeBadge.Text = "STORY"
pModeBadge.TextColor3 = Color3.new(1, 1, 1)
pModeBadge.TextSize = 12
pModeBadge.Parent = partyHeader
createCorner(pModeBadge, 6)

local pMapTitle = Instance.new("TextLabel")
pMapTitle.Name = "MapTitle"
pMapTitle.Size = UDim2.new(1, -220, 0, 28)
pMapTitle.Position = UDim2.new(0, 110, 0, 8)
pMapTitle.BackgroundTransparency = 1
pMapTitle.Font = FONT_TITLE
pMapTitle.Text = "Hidden Sand Village - Act 1"
pMapTitle.TextColor3 = Color3.new(1, 1, 1)
pMapTitle.TextSize = 20
pMapTitle.TextXAlignment = Enum.TextXAlignment.Left
pMapTitle.Parent = partyHeader

local pSubDetails = Instance.new("TextLabel")
pSubDetails.Name = "SubDetails"
pSubDetails.Size = UDim2.new(1, -220, 0, 20)
pSubDetails.Position = UDim2.new(0, 12, 0, 40)
pSubDetails.BackgroundTransparency = 1
pSubDetails.Font = FONT_BODY
pSubDetails.Text = "Difficulty: NORMAL   |   Rewards: 💎 45   🪙 250   |   Max Waves: 15"
pSubDetails.TextColor3 = Color3.fromRGB(0, 240, 255)
pSubDetails.TextSize = 13
pSubDetails.TextXAlignment = Enum.TextXAlignment.Left
pSubDetails.Parent = partyHeader

local pPlayerCount = Instance.new("TextLabel")
pPlayerCount.Name = "PlayerCount"
pPlayerCount.Size = UDim2.new(0, 130, 0, 32)
pPlayerCount.Position = UDim2.new(1, -142, 0, 18)
pPlayerCount.BackgroundColor3 = Color3.fromRGB(15, 20, 35)
pPlayerCount.Font = FONT_TITLE
pPlayerCount.Text = "👥 1/4 Players"
pPlayerCount.TextColor3 = Color3.fromRGB(0, 255, 170)
pPlayerCount.TextSize = 14
pPlayerCount.Parent = partyHeader
createCorner(pPlayerCount, 8)

-- 4 Player Slots Container
local slotsContainer = Instance.new("Frame")
slotsContainer.Name = "SlotsContainer"
slotsContainer.Size = UDim2.new(1, -36, 0, 370)
slotsContainer.Position = UDim2.new(0, 18, 0, 95)
slotsContainer.BackgroundTransparency = 1
slotsContainer.Parent = partyModal

local slotsLayout = Instance.new("UIGridLayout")
slotsLayout.CellSize = UDim2.new(0, 210, 0, 365)
slotsLayout.CellPadding = UDim2.new(0, 14, 0, 0)
slotsLayout.Parent = slotsContainer

local partySlotUI = {}
for i = 1, 4 do
	local card = Instance.new("Frame")
	card.Name = "PartySlot_" .. i
	card.BackgroundColor3 = COLOR_CARD
	card.Parent = slotsContainer
	createCorner(card, 12)
	local stroke = createStroke(card, COLOR_BORDER, 1.5)

	-- Leader tag
	local leaderTag = Instance.new("TextLabel")
	leaderTag.Name = "LeaderTag"
	leaderTag.Size = UDim2.new(0, 90, 0, 22)
	leaderTag.Position = UDim2.new(0.5, -45, 0, 8)
	leaderTag.BackgroundColor3 = COLOR_YELLOW
	leaderTag.Font = FONT_TITLE
	leaderTag.Text = "👑 LEADER"
	leaderTag.TextColor3 = Color3.fromRGB(20, 20, 20)
	leaderTag.TextSize = 12
	leaderTag.Visible = false
	leaderTag.Parent = card
	createCorner(leaderTag, 6)

	-- Avatar Thumbnail
	local avatar = Instance.new("ImageLabel")
	avatar.Name = "Avatar"
	avatar.Size = UDim2.new(0, 84, 0, 84)
	avatar.Position = UDim2.new(0.5, -42, 0, 36)
	avatar.BackgroundColor3 = Color3.fromRGB(15, 20, 35)
	avatar.Image = ""
	avatar.Parent = card
	createCorner(avatar, 42)
	createStroke(avatar, COLOR_BORDER, 2)

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "NameLabel"
	nameLabel.Size = UDim2.new(1, -12, 0, 22)
	nameLabel.Position = UDim2.new(0, 6, 0, 126)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Font = FONT_TITLE
	nameLabel.Text = "PlayerName"
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextSize = 15
	nameLabel.Parent = card

	-- Equipped Units Box (6 mini cards)
	local unitsBox = Instance.new("Frame")
	unitsBox.Name = "UnitsBox"
	unitsBox.Size = UDim2.new(1, -16, 0, 185)
	unitsBox.Position = UDim2.new(0, 8, 0, 155)
	unitsBox.BackgroundColor3 = COLOR_BG_DARK
	unitsBox.Parent = card
	createCorner(unitsBox, 8)

	local miniGrid = Instance.new("UIGridLayout")
	miniGrid.CellSize = UDim2.new(0, 56, 0, 84)
	miniGrid.CellPadding = UDim2.new(0, 8, 0, 6)
	miniGrid.Parent = unitsBox

	local unitCards = {}
	for uIdx = 1, 6 do
		local uCard = Instance.new("Frame")
		uCard.BackgroundColor3 = COLOR_CARD
		uCard.Parent = unitsBox
		createCorner(uCard, 6)

		local uName = Instance.new("TextLabel")
		uName.Size = UDim2.new(1, 0, 0, 16)
		uName.BackgroundTransparency = 1
		uName.Font = FONT_BODY
		uName.Text = "Lv.1"
		uName.TextColor3 = Color3.fromRGB(0, 240, 255)
		uName.TextSize = 10
		uName.Parent = uCard

		local uCost = Instance.new("TextLabel")
		uCost.Size = UDim2.new(1, 0, 0, 16)
		uCost.Position = UDim2.new(0, 0, 1, -16)
		uCost.BackgroundTransparency = 1
		uCost.Font = FONT_BODY
		uCost.Text = "500¥"
		uCost.TextColor3 = Color3.fromRGB(255, 215, 0)
		uCost.TextSize = 10
		uCost.Parent = uCard

		unitCards[uIdx] = { card = uCard, name = uName, cost = uCost }
	end

	-- Invite Button for empty slot
	local inviteBtn = Instance.new("TextButton")
	inviteBtn.Name = "InviteBtn"
	inviteBtn.Size = UDim2.new(0, 120, 0, 50)
	inviteBtn.Position = UDim2.new(0.5, -60, 0.5, -25)
	inviteBtn.BackgroundColor3 = COLOR_GREEN
	inviteBtn.Font = FONT_TITLE
	inviteBtn.Text = "➕ INVITE"
	inviteBtn.TextColor3 = Color3.new(1, 1, 1)
	inviteBtn.TextSize = 16
	inviteBtn.Visible = false
	inviteBtn.Parent = card
	createCorner(inviteBtn, 10)

	inviteBtn.Activated:Connect(function()
		pcall(function()
			SocialService:PromptGameInvite(player)
		end)
	end)

	partySlotUI[i] = {
		card = card,
		stroke = stroke,
		leaderTag = leaderTag,
		avatar = avatar,
		nameLabel = nameLabel,
		unitsBox = unitsBox,
		unitCards = unitCards,
		inviteBtn = inviteBtn
	}
end

-- Party Action Buttons
local partyActionBar = Instance.new("Frame")
partyActionBar.Name = "PartyActionBar"
partyActionBar.Size = UDim2.new(1, -36, 0, 55)
partyActionBar.Position = UDim2.new(0, 18, 1, -68)
partyActionBar.BackgroundTransparency = 1
partyActionBar.Parent = partyModal

local pActionLayout = Instance.new("UIListLayout")
pActionLayout.FillDirection = Enum.FillDirection.Horizontal
pActionLayout.Padding = UDim.new(0, 10)
pActionLayout.Parent = partyActionBar

local function makeActionBtn(name, text, color, hoverColor, width)
	local btn = Instance.new("TextButton")
	btn.Name = name
	btn.Size = UDim2.new(0, width or 130, 0, 48)
	btn.BackgroundColor3 = color
	btn.Font = FONT_TITLE
	btn.Text = text
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.TextSize = 16
	btn.Parent = partyActionBar
	createCorner(btn, 10)
	return btn
end

local btnStartGame  = makeActionBtn("BtnStart", "⚔️ BẮT ĐẦU (START)", COLOR_GREEN, Color3.fromRGB(39, 174, 96), 220)
local btnChangeMap  = makeActionBtn("BtnChangeMap", "🗺 ĐỔI MAP", COLOR_PURPLE, Color3.fromRGB(142, 68, 173), 135)
local btnChangeMode = makeActionBtn("BtnChangeMode", "🎮 ĐỔI CHẾ ĐỘ", COLOR_YELLOW, Color3.fromRGB(212, 172, 13), 140)
btnChangeMode.TextColor3 = Color3.fromRGB(20, 20, 20)
local btnInvite     = makeActionBtn("BtnInvite", "➕ MỜI", COLOR_CYAN, Color3.fromRGB(41, 128, 185), 110)
local btnLeaveParty = makeActionBtn("BtnLeave", "🚪 RỜI PHÒNG", COLOR_RED, Color3.fromRGB(192, 57, 43), 135)
local btnCloseParty = makeActionBtn("BtnClose", "✖ ĐÓNG", Color3.fromRGB(60, 70, 95), Color3.fromRGB(80, 90, 120), 100)

partyModal.AnchorPoint = Vector2.new(0, 0.5)
partyModal.Position = UDim2.fromScale(0.043, 0.53)
partyModal.Size = UDim2.fromOffset(670, 620)
CrystalTheme.surface(partyModal, CrystalTheme.blue, false)
local partyScale = Instance.new("UIScale")
partyScale.Parent = partyModal
local function fitParty()
	local size = rootFrame.AbsoluteSize
	if size.X > 0 and size.Y > 0 then
		local compact = size.X < 1000
        partyModal.AnchorPoint = Vector2.new(if compact then .5 else 0, .5)
        partyModal.Position = UDim2.fromScale(if compact then .5 else .043, .5)
        partyScale.Scale = math.min(size.X * (if compact then .95 else .55) / 670, size.Y * .96 / 620)
	end
end
rootFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitParty)
fitParty()
partyHeader.Size = UDim2.new(1, -36, 0, 145)
partyHeader.ClipsDescendants = true
CrystalTheme.surface(partyHeader, CrystalTheme.blue, false)
pModeBadge.Position = UDim2.fromOffset(12, 10)
pMapTitle.Position = UDim2.fromOffset(12, 80)
pMapTitle.Size = UDim2.new(1, -24, 0, 32)
pMapTitle.TextSize = 25
pMapTitle.TextWrapped = true
pSubDetails.Position = UDim2.fromOffset(12, 114)
pSubDetails.Size = UDim2.new(1, -24, 0, 22)
pSubDetails.TextSize, pPlayerCount.TextSize, pModeBadge.TextSize = 17, 17, 15
for _, label in ipairs({pModeBadge, pMapTitle, pSubDetails, pPlayerCount}) do
	CrystalTheme.label(label)
	label.ZIndex = partyHeader.ZIndex + 4
end
local partyRewards = Instance.new("Frame")
partyRewards.Name = "PartyRewards"
partyRewards.Position = UDim2.fromOffset(18, 167)
partyRewards.Size = UDim2.new(1, -36, 0, 55)
CrystalTheme.surface(partyRewards, CrystalTheme.blue, false)
partyRewards.Parent = partyModal
CrystalTheme.battleRewardCards(partyRewards)
local partyHeroTemplates = ReplicatedStorage:FindFirstChild("Towers")
slotsContainer.Position = UDim2.fromOffset(18, 230)
slotsContainer.Size = UDim2.new(1, -36, 0, 283)
slotsLayout:Destroy()
local rosterLayout = Instance.new("UIListLayout")
rosterLayout.Padding = UDim.new(0, 5)
rosterLayout.SortOrder = Enum.SortOrder.LayoutOrder
rosterLayout.Parent = slotsContainer
for index, ui in ipairs(partySlotUI) do
	ui.card.LayoutOrder = index
	ui.card.Size = UDim2.new(1, 0, 0, 39)
	CrystalTheme.surface(ui.card, CrystalTheme.blue, false)
	ui.avatar.Size = UDim2.fromOffset(46, 46)
	ui.avatar.Position = UDim2.fromOffset(10, 10)
	ui.nameLabel.Position = UDim2.fromOffset(66, 9)
	ui.nameLabel.Size = UDim2.fromOffset(148, 22)
	ui.nameLabel.TextXAlignment = Enum.TextXAlignment.Left
	ui.nameLabel.TextTruncate = Enum.TextTruncate.AtEnd
	ui.leaderTag.Position = UDim2.fromOffset(66, 33)
	ui.leaderTag.Size = UDim2.fromOffset(97, 17)
	ui.leaderTag.Text = "◆ PARTY LEADER"
	ui.leaderTag.TextSize = 13
    ui.leaderTag.Size = UDim2.fromOffset(132,20)
    ui.nameLabel.TextSize = 17
	ui.unitsBox.Position = UDim2.fromOffset(221, 4)
	ui.unitsBox.Size = UDim2.fromOffset(402, 58)
	ui.unitsBox:FindFirstChildOfClass("UIGridLayout"):Destroy()
	local loadout = Instance.new("UIListLayout")
	loadout.FillDirection = Enum.FillDirection.Horizontal
	loadout.SortOrder = Enum.SortOrder.LayoutOrder
	loadout.Padding = UDim.new(0, 5)
	loadout.Parent = ui.unitsBox
	for slot, unit in ipairs(ui.unitCards) do
		unit.card.LayoutOrder = slot
		unit.name.Position = UDim2.fromOffset(4, 5)
		unit.name.Size = UDim2.new(1, -8, 0, 25)
		unit.name.TextWrapped = true
		unit.cost.Position = UDim2.new(0, 4, 1, -18)
		unit.cost.Size = UDim2.new(1, -8, 0, 15)
	end
	ui.inviteBtn.AnchorPoint = Vector2.new(1, 0.5)
	ui.inviteBtn.Position = UDim2.new(1, -10, 0.5, 0)
	ui.inviteBtn.Size = UDim2.fromOffset(98, 27)
	ui.inviteBtn.Text = "+ INVITE"
	CrystalTheme.button(ui.inviteBtn, CrystalTheme.green, true)
end
partyActionBar.Position = UDim2.new(0, 18, 1, -103)
partyActionBar.Size = UDim2.new(1, -36, 0, 49)
btnStartGame.Text, btnChangeMap.Text, btnChangeMode.Text = "START", "CHANGE MAP", "CHANGE MODE"
btnStartGame.TextSize = 26
btnChangeMap.TextSize, btnChangeMode.TextSize = 19, 19
btnStartGame.Size = UDim2.fromOffset(225, 48)
btnChangeMap.Size = UDim2.fromOffset(194, 48)
btnChangeMode.Size = UDim2.fromOffset(194, 48)
CrystalTheme.button(btnStartGame, CrystalTheme.green, true)
CrystalTheme.button(btnChangeMap, CrystalTheme.purple, true)
CrystalTheme.button(btnChangeMode, CrystalTheme.gold, true)
for index, button in ipairs({btnInvite, btnLeaveParty, btnCloseParty}) do
	button.Parent = partyModal
	button.AnchorPoint = Vector2.new(1, 1)
	button.Position = UDim2.new(1, -18 - (3 - index) * 152, 1, -9)
	button.Size = UDim2.fromOffset(144, 36)
    button.TextSize = 18
	button.Text = ({"INVITE", "LEAVE PARTY", "CLOSE"})[index]
	CrystalTheme.button(button, index == 3 and CrystalTheme.red or CrystalTheme.slate, true)
end
partyModal:GetPropertyChangedSignal("Visible"):Connect(function()
	if not partyModal.Visible then return end
	if not partyHeader:FindFirstChild("VoidPreview") then CrystalTheme.mapPreview(partyHeader) end
	fitParty()
	local target = partyScale.Scale
	partyScale.Scale = target * 0.97
	TweenService:Create(partyScale, TweenInfo.new(0.20, Enum.EasingStyle.Quad), {Scale = target}):Play()
end)

-- =====================================================================
-- 5. MÀN HÌNH CHỜ TELEPORT (LOADING OVERLAY)
-- =====================================================================
local teleportOverlay = Instance.new("Frame")
teleportOverlay.Name = "TeleportOverlay"
teleportOverlay.Size = UDim2.new(1, 0, 1, 0)
teleportOverlay.BackgroundColor3 = Color3.fromRGB(10, 12, 20)
teleportOverlay.BackgroundTransparency = 0.1
teleportOverlay.Visible = false
teleportOverlay.ZIndex = 50
teleportOverlay.Parent = rootFrame

local tTitle = Instance.new("TextLabel")
tTitle.Size = UDim2.new(1, 0, 0, 40)
tTitle.Position = UDim2.new(0, 0, 0.4, -40)
tTitle.BackgroundTransparency = 1
tTitle.Font = FONT_TITLE
tTitle.Text = "🚀 ĐANG KẾT NỐI VÀO TRẬN ĐẤU..."
tTitle.TextColor3 = Color3.fromRGB(0, 255, 230)
tTitle.TextSize = 28
tTitle.ZIndex = 51
tTitle.Parent = teleportOverlay

local tStageInfo = Instance.new("TextLabel")
tStageInfo.Name = "StageInfo"
tStageInfo.Size = UDim2.new(1, 0, 0, 30)
tStageInfo.Position = UDim2.new(0, 0, 0.4, 10)
tStageInfo.BackgroundTransparency = 1
tStageInfo.Font = FONT_TITLE
tStageInfo.Text = "Hidden Sand Village - Act 1 [NORMAL]"
tStageInfo.TextColor3 = Color3.fromRGB(255, 215, 0)
tStageInfo.TextSize = 20
tStageInfo.ZIndex = 51
tStageInfo.Parent = teleportOverlay

local tipCard = Instance.new("Frame")
tipCard.Size = UDim2.new(0, 600, 0, 60)
tipCard.Position = UDim2.new(0.5, -300, 0.75, 0)
tipCard.BackgroundColor3 = COLOR_CARD
tipCard.ZIndex = 51
tipCard.Parent = teleportOverlay
createCorner(tipCard, 10)
createStroke(tipCard, COLOR_BORDER, 1)

local tipText = Instance.new("TextLabel")
tipText.Name = "TipText"
tipText.Size = UDim2.new(1, -20, 1, 0)
tipText.Position = UDim2.new(0, 10, 0, 0)
tipText.BackgroundTransparency = 1
tipText.Font = FONT_BODY
tipText.Text = "Mẹo: Đặt Ice Hero ở các góc cua để làm chậm tối đa lượng quái!"
tipText.TextColor3 = Color3.fromRGB(220, 230, 255)
tipText.TextSize = 14
tipText.TextWrapped = true
tipText.ZIndex = 52
tipText.Parent = tipCard

local closeTeleportBtn = Instance.new("TextButton")
closeTeleportBtn.Name = "CloseTeleport"
closeTeleportBtn.Size = UDim2.new(0, 36, 0, 36)
closeTeleportBtn.Position = UDim2.new(1, -48, 0, 16)
closeTeleportBtn.BackgroundColor3 = COLOR_RED
closeTeleportBtn.Font = FONT_TITLE
closeTeleportBtn.Text = "X"
closeTeleportBtn.TextColor3 = Color3.new(1, 1, 1)
closeTeleportBtn.TextSize = 18
closeTeleportBtn.ZIndex = 53
closeTeleportBtn.Parent = teleportOverlay
createCorner(closeTeleportBtn, 8)

closeTeleportBtn.MouseButton1Click:Connect(function()
	teleportOverlay.Visible = false
end)

-- =====================================================================
-- LOGIC & CẬP NHẬT GIAO DIỆN
-- =====================================================================

local function updateEquippedUI()
	local slots = UnitLoadout.slots(player:GetAttribute("DeckLoadout"))
	local encoded = player:GetAttribute("DeckOwnedUnits")
	local owned = if typeof(encoded) == "string" then HttpService:JSONDecode(encoded) else {}
	for i = 1, UnitLoadout.unlockedSlots do
		local id = slots[i]
		local ui = unitSlotCards[i]
		local unit = id and UnitLoadout.units[id]
		local rStyle = unit and RARITY_SLOT_STYLES[unit.rarity]
		if ui.unit ~= id then
			ui.unit = id
			local old = ui.slot:FindFirstChild("ModelPreview")
			if old then old:Destroy() end
			if unit then setupSlotViewport(ui.slot, id) end
		end
		if rStyle then
			ui.slot.BackgroundColor3 = Color3.new(1, 1, 1)
			if ui.grad then ui.grad.Color = ColorSequence.new(rStyle.top, rStyle.bot) end
			ui.stroke.Color = rStyle.stroke
			ui.stroke.Thickness = if unit.rarity == "Secret" or unit.rarity == "Mythic" then 3.2 else 2.8
			CrystalTheme.applyRarityGradient(ui.stroke, unit.rarity)
		else
			ui.slot.BackgroundColor3 = Color3.new(1, 1, 1)
			if ui.grad then ui.grad.Color = ColorSequence.new(Color3.fromRGB(24, 34, 56), Color3.fromRGB(12, 18, 32)) end
			ui.stroke.Color = Color3.fromRGB(52, 68, 98)
			ui.stroke.Thickness = 1.5
			CrystalTheme.applyRarityGradient(ui.stroke, nil)
		end
		ui.tag.Text = unit and ("Lv." .. tostring(owned[id])) or ""
		ui.price.Text = unit and (tostring(unit.price) .. " ¥") or ""
		if ui.nameLbl then
			ui.nameLbl.Text = unit and unit.name or "EMPTY"
			ui.nameLbl.TextColor3 = if unit then Color3.new(1, 1, 1) else Color3.fromRGB(100, 118, 152)
		end
	end
end
player:GetAttributeChangedSignal("DeckLoadout"):Connect(updateEquippedUI)
player:GetAttributeChangedSignal("DeckOwnedUnits"):Connect(updateEquippedUI)
updateEquippedUI()

local function updateStageDetails()
	local world = StageData.GetWorld(selectedWorldId)
	local act = StageData.GetAct(selectedWorldId, selectedActNum)
	if not world or not act then return end

	previewImage.Image = world.previewImage or "rbxassetid://10723415"

	local r = act.rewards[selectedDiff] or act.rewards.Normal
	local dropStr = ""
	if r.drops and #r.drops > 0 then
		dropStr = string.format("\n📦 %dx %s", r.drops[1].qty, r.drops[1].name)
	end
	rDetails.Text = string.format("💎 +%d Gems   🪙 +%d Gold   ⭐ +%d EXP%s", r.gems, r.gold, r.exp, dropStr)

	btnNormal.BackgroundColor3 = (selectedDiff == "Normal") and COLOR_CYAN or COLOR_BG_DARK
	local hardUnlocked = StageData.IsActUnlocked(lobbyData and lobbyData.profile, selectedWorldId, selectedActNum, "Hard")
	if hardUnlocked then
		btnHard.Text = "HARD"
		btnHard.TextColor3 = Color3.new(1, 1, 1)
		btnHard.BackgroundColor3 = (selectedDiff == "Hard") and COLOR_RED or COLOR_BG_DARK
	else
		btnHard.Text = "🔒 HARD"
		btnHard.TextColor3 = Color3.fromRGB(150, 150, 150)
		btnHard.BackgroundColor3 = COLOR_BG_DARK
	end
end

local function renderActsList()
	for _, child in ipairs(actColumn:GetChildren()) do
		if child:IsA("GuiObject") and not child:IsA("UIListLayout") then child:Destroy() end
	end

	local world = StageData.GetWorld(selectedWorldId)
	if not world then return end

	for i, act in ipairs(world.acts) do
		local unlocked = StageData.IsActUnlocked(lobbyData and lobbyData.profile, selectedWorldId, act.act, "Normal")
		local btn = Instance.new("TextButton")
		btn.Name = "Act_" .. act.act
		btn.Size = UDim2.new(1, -8, 0, 52)
		btn.BackgroundColor3 = (selectedActNum == act.act) and COLOR_CARD_LIGHT or COLOR_CARD
		btn.Font = FONT_TITLE
		btn.Text = ""
		btn.Parent = actColumn
		createCorner(btn, 8)
		createStroke(btn, (selectedActNum == act.act) and COLOR_BORDER or Color3.fromRGB(60, 80, 120), 1.5)

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, -70, 0, 24)
		title.Position = UDim2.new(0, 10, 0, 4)
		title.BackgroundTransparency = 1
		title.Font = FONT_TITLE
		title.Text = (act.isInfinite and "∞ " or ("Act " .. act.act .. ": ")) .. act.name
		title.TextColor3 = unlocked and Color3.new(1, 1, 1) or Color3.fromRGB(160, 160, 160)
		title.TextSize = 14
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Parent = btn

		local sub = Instance.new("TextLabel")
		sub.Size = UDim2.new(1, -70, 0, 18)
		sub.Position = UDim2.new(0, 10, 0, 26)
		sub.BackgroundTransparency = 1
		sub.Font = FONT_BODY
		sub.Text = string.format("Waves: %s | Req: Lv.%d",
			if act.isInfinite then "Endless" else tostring(StageData.GetPlayableWaves(act, WaveData.GetTotalWaves())), act.levelReq or 1)
		sub.TextColor3 = Color3.fromRGB(0, 240, 255)
		sub.TextSize = 11
		sub.TextXAlignment = Enum.TextXAlignment.Left
		sub.Parent = btn

		local status = Instance.new("TextLabel")
		status.Size = UDim2.new(0, 58, 0, 22)
		status.Position = UDim2.new(1, -64, 0.5, -11)
		status.BackgroundColor3 = unlocked and Color3.fromRGB(20, 80, 50) or Color3.fromRGB(80, 20, 20)
		status.Font = FONT_TITLE
		status.Text = unlocked and "OPEN" or "🔒 LOCK"
		status.TextColor3 = unlocked and Color3.fromRGB(0, 255, 170) or Color3.fromRGB(255, 120, 120)
		status.TextSize = 11
		status.Parent = btn
		createCorner(status, 4)

		btn.MouseButton1Click:Connect(function()
			if unlocked then
				selectedActNum = act.act
				renderActsList()
				updateStageDetails()
			end
		end)
	end

	actColumn.CanvasSize = UDim2.new(0, 0, 0, #world.acts * 60)
end

local function renderWorldsList()
	for _, child in ipairs(worldColumn:GetChildren()) do
		if child:IsA("GuiObject") and not child:IsA("UIListLayout") then child:Destroy() end
	end

	local worlds = StageData.GetAllWorlds()
	for i, w in ipairs(worlds) do
		local btn = Instance.new("TextButton")
		btn.Name = "World_" .. w.id
		btn.Size = UDim2.new(1, -8, 0, 60)
		btn.BackgroundColor3 = (selectedWorldId == w.id) and COLOR_CARD_LIGHT or COLOR_CARD
		btn.Font = FONT_TITLE
		btn.Text = ""
		btn.Parent = worldColumn
		createCorner(btn, 8)
		createStroke(btn, (selectedWorldId == w.id) and COLOR_BORDER or Color3.fromRGB(60, 80, 120), 1.5)

		local title = Instance.new("TextLabel")
		title.Size = UDim2.new(1, -12, 0, 24)
		title.Position = UDim2.new(0, 8, 0, 6)
		title.BackgroundTransparency = 1
		title.Font = FONT_TITLE
		title.Text = "World " .. i .. ": " .. w.name
		title.TextColor3 = Color3.fromRGB(255, 215, 0)
		title.TextSize = 14
		title.TextXAlignment = Enum.TextXAlignment.Left
		title.Parent = btn

		local prog = Instance.new("TextLabel")
		prog.Size = UDim2.new(1, -12, 0, 20)
		prog.Position = UDim2.new(0, 8, 0, 30)
		prog.BackgroundTransparency = 1
		prog.Font = FONT_BODY
		prog.Text = "Progress: ALL CLEARED ⭐"
		prog.TextColor3 = Color3.fromRGB(0, 255, 170)
		prog.TextSize = 12
		prog.TextXAlignment = Enum.TextXAlignment.Left
		prog.Parent = btn

		btn.MouseButton1Click:Connect(function()
			selectedWorldId = w.id
			selectedActNum = 1
			renderWorldsList()
			renderActsList()
			updateStageDetails()
		end)
	end

	worldColumn.CanvasSize = UDim2.new(0, 0, 0, #worlds * 68)
end

function openStageSelect()
	modeDrawer.Visible = false
	stageModal.Visible = true
	renderWorldsList()
	renderActsList()
	updateStageDetails()
end

local function updatePartyUI(partyData)
	currentParty = partyData
	if not partyData then return end

	local s = partyData.stage or {}
	local world = StageData.GetWorld(s.worldId or "world_1")
	local act = StageData.GetAct(s.worldId or "world_1", s.act or 1)

	pModeBadge.Text = string.upper(s.mode or "STORY")
	pMapTitle.Text = string.format("%s - %s", world and world.name or "World", act and act.name or ("Act " .. tostring(s.act or 1)))
	pSubDetails.Text = string.format("Difficulty: %s   |   Max Waves: %s", s.difficulty or "NORMAL",
		if act and act.isInfinite then "Endless" else tostring(act and StageData.GetPlayableWaves(act, WaveData.GetTotalWaves()) or WaveData.GetTotalWaves()))
	pPlayerCount.Text = string.format("👥 %d/4 Players", #partyData.members)

	local isLeader = (partyData.leaderUserId == player.UserId)
	btnStartGame.Visible = isLeader
	btnChangeMap.Visible = isLeader
	btnChangeMode.Visible = isLeader

	for slotIdx = 1, 4 do
		local member = partyData.members[slotIdx]
		local ui = partySlotUI[slotIdx]
		ui.card.Size = UDim2.new(1, 0, 0, if member then 66 else 39)
		ui.nameLabel.Position = UDim2.fromOffset(if member then 66 else 12, 9)
		if member then
			ui.leaderTag.Visible = member.isLeader
			ui.card.CrystalRim.Color = member.isLeader and CrystalTheme.gold or CrystalTheme.ice
			ui.nameLabel.Text = member.displayName or member.name
			ui.avatar.Visible = true
			if ui.avatarUserId ~= member.userId then
				ui.avatarUserId = member.userId
				ui.avatar.Image = ""
				task.spawn(function()
					local ok, url = pcall(Players.GetUserThumbnailAsync, Players, member.userId,
						Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
					if ok and ui.avatarUserId == member.userId then ui.avatar.Image = url end
				end)
			end
			ui.unitsBox.Visible = true
			ui.inviteBtn.Visible = false

			local occupied = 0
			for _, item in ipairs(member.equippedUnits or {}) do
				if item then occupied += 1 end
			end
			local compact = occupied >= 3
			for uIdx = 1, UnitLoadout.slotCount do
				local uData = member.equippedUnits and member.equippedUnits[uIdx]
				local c = ui.unitCards[uIdx]
				local heroId = uData and uData.id
				c.card.Size = UDim2.fromOffset(if compact then 62 elseif heroId then 97 else 33, 58)
				if c.heroId ~= heroId then
					c.heroId = heroId
					local old = c.card:FindFirstChild("HeroPortrait")
					if old then old:Destroy() end
					if heroId and partyHeroTemplates then
						CrystalTheme.heroPortrait(c.card, partyHeroTemplates:FindFirstChild(heroId))
						c.name.ZIndex, c.cost.ZIndex = c.card.ZIndex + 2, c.card.ZIndex + 2
						CrystalTheme.label(c.name)
						CrystalTheme.label(c.cost)
					end
				end
				if uData then
					local tint = uData.id == "CrimsonHero" and CrystalTheme.red or CrystalTheme.ice
					CrystalTheme.surface(c.card, tint, false)
					local portrait = c.card:FindFirstChild("HeroPortrait")
					if portrait then portrait.Size = UDim2.fromOffset(if compact then 62 else 39, if compact then 40 else 58) end
					c.name.Position = if compact then UDim2.fromOffset(1, 33) else UDim2.fromOffset(39, 4)
					c.name.Size = if compact then UDim2.fromOffset(60, 15) else UDim2.fromOffset(55, 32)
					c.name.Text = (uData.name or heroId) .. (if compact then "" else "\nLv. " .. tostring(uData.level or 1))
					c.name.TextSize = if compact then 10 else 12
                c.name.TextScaled = true
                local cap = c.name:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint", c.name)
                cap.MaxTextSize = c.name.TextSize
					c.cost.Position = if compact then UDim2.fromOffset(1, 47) else UDim2.fromOffset(39, 38)
					c.cost.Size = if compact then UDim2.fromOffset(60, 10) else UDim2.fromOffset(55, 16)
					c.cost.TextSize = if compact then 10 else 13
					c.cost.Text = tostring(uData.cost) .. " ¥"
				else
					CrystalTheme.surface(c.card, CrystalTheme.slate, false)
					c.name.Position = UDim2.fromOffset(0, 0)
					c.name.Size = UDim2.fromScale(1, 1)
					c.name.Text = "+"
					c.name.TextScaled = false
                c.name.TextSize = 20
					c.cost.Text = ""
				end
			end
		else
			ui.leaderTag.Visible = false
			ui.avatarUserId = nil
			ui.card.CrystalRim.Color = CrystalTheme.slate
			ui.nameLabel.Text = "Empty slot"
			ui.avatar.Visible = false
			ui.unitsBox.Visible = false
			ui.inviteBtn.Visible = true
		end
	end
end

-- =====================================================================
-- SỰ KIỆN NÚT BẤM (BUTTON CONNECTIONS)
-- =====================================================================
local function openGameModeDrawer()
	renderModeList()
	modeDrawer.Position = UDim2.new(0, -320, 0.06, 0)
	modeDrawer.Visible = true
	TweenService:Create(modeDrawer, TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = UDim2.new(0, 160, 0.06, 0)
	}):Play()
end

if btnPlayRef then
	btnPlayRef.MouseButton1Click:Connect(openGameModeDrawer)
end

-- Nut Play da duoc chuyen sang AnimePlayMenuUI moi quan ly

closeDrawerBtn.MouseButton1Click:Connect(function()
	local t = TweenService:Create(modeDrawer, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
		Position = UDim2.new(0, -320, 0.06, 0)
	})
	t:Play()
	t.Completed:Connect(function() modeDrawer.Visible = false end)
end)

closeStageBtn.MouseButton1Click:Connect(function()
	stageModal.Visible = false
end)

btnBack.MouseButton1Click:Connect(function()
	stageModal.Visible = false
	modeDrawer.Visible = true
end)

btnNormal.MouseButton1Click:Connect(function()
	selectedDiff = "Normal"
	updateStageDetails()
end)

btnHard.MouseButton1Click:Connect(function()
	if StageData.IsActUnlocked(lobbyData and lobbyData.profile, selectedWorldId, selectedActNum, "Hard") then
		selectedDiff = "Hard"
		updateStageDetails()
	end
end)

btnMatchmaking.MouseButton1Click:Connect(function()
	stageModal.Visible = false
	RE_Matchmaking:FireServer(selectedMode, selectedWorldId, selectedActNum, selectedDiff)
	partyModal.Visible = true
end)

btnSelectStage.MouseButton1Click:Connect(function()
	stageModal.Visible = false
	RE_PartyAction:FireServer("SetStage", {
		mode = selectedMode,
		worldId = selectedWorldId,
		act = selectedActNum,
		difficulty = selectedDiff
	})
	partyModal.Visible = true
end)

btnStartGame.Activated:Connect(function()
	RE_StartMatch:FireServer()
end)

btnChangeMap.Activated:Connect(function()
	partyModal.Visible = false
	playerGui:SetAttribute("DeckPlayPage", "Story")
end)

btnChangeMode.Activated:Connect(function()
	partyModal.Visible = false
	playerGui:SetAttribute("DeckPlayPage", "Modes")
end)

btnInvite.Activated:Connect(function()
	pcall(function()
		SocialService:PromptGameInvite(player)
	end)
end)

btnLeaveParty.Activated:Connect(function()
	RE_PartyAction:FireServer("Leave")
	partyModal.Visible = false
end)

btnCloseParty.Activated:Connect(function()
	partyModal.Visible = false
end)

-- Search Filter
searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q = string.lower(searchBox.Text)
	for _, child in ipairs(modeScroll:GetChildren()) do
		if child:IsA("TextButton") then
			local match = string.find(string.lower(child.Text), q) ~= nil
			child.Visible = match
		end
	end
end)

-- =====================================================================
-- REMOTE EVENT LISTENERS
-- =====================================================================
RE_PartyUpdate.OnClientEvent:Connect(function(payload)
	updatePartyUI(payload)
end)

playerGui:GetAttributeChangedSignal("DeckPartyOpen"):Connect(function()
	local open = playerGui:GetAttribute("DeckPartyOpen")
	if open == nil then return end
	playerGui:SetAttribute("DeckPartyOpen", nil)
	if not open or currentParty then partyModal.Visible = open end
end)

RE_TeleportNotice.OnClientEvent:Connect(function(info)
	partyModal.Visible = false
	stageModal.Visible = false
	modeDrawer.Visible = false
	mainMenu.Visible = false

	tStageInfo.Text = string.format("%s [%s]", info.mapName or "Battle", string.upper(info.difficulty or "Normal"))
	tipText.Text = "Mẹo: " .. (info.tip or "Hợp tác ăn ý để vượt qua mọi đợt quái!")
	teleportOverlay.BackgroundTransparency = 0.1
	teleportOverlay.Visible = true

	-- Tu dong fade out sau 2.5s
	task.delay(2.5, function()
		if teleportOverlay and teleportOverlay.Visible then
			local fade = TweenService:Create(teleportOverlay, TweenInfo.new(0.4), { BackgroundTransparency = 1 })
			fade:Play()
			fade.Completed:Connect(function()
				teleportOverlay.Visible = false
				teleportOverlay.BackgroundTransparency = 0.1
			end)
		end
	end)
end)

-- Lang nghe trang thai vi tri tu Server (Lobby vs Battle)
local collection = require(Modules:WaitForChild("UnitCollectionView")).mount(screenGui, player, RE_PartyAction)
do
	local summon = Remotes:WaitForChild("DeckSummon")
	local cinematic = require(Modules:WaitForChild("SummonCinematic"))
	local units = require(Modules.UnitLoadout).units
	local towers = ReplicatedStorage:WaitForChild("Towers")
	local panel = Instance.new("CanvasGroup")
	panel.Name = "SummonWindow"
	local function fitSummon()
        local size = rootFrame.AbsoluteSize
        panel.Size = UDim2.fromOffset(math.min(size.X * .95, size.Y * 1.65, 1080), math.min(size.Y * .95, size.X * .93, 690))
    end
    rootFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitSummon)
    fitSummon()
	panel.Position = UDim2.fromScale(0.5, 0.5)
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.BackgroundColor3 = Color3.fromRGB(26, 17, 49)
	panel.ZIndex = 85
	panel.Visible = false
	local dim = Instance.new("Frame")
    dim.Name, dim.Size = "SummonBackdrop", UDim2.fromScale(1,1)
    dim.BackgroundColor3, dim.BackgroundTransparency = Color3.fromRGB(3,6,19), .25
    dim.ZIndex, dim.Active, dim.Visible, dim.Parent = 84, true, false, screenGui
    panel.Parent = screenGui
    task.defer(function()
        local hud = pGui:WaitForChild("AnimeLobbyHUD", 10)
        local play = pGui:WaitForChild("AnimePlayMenuUI", 10)
        local modes = play and play:FindFirstChild("PlayModeOverlay")
        local stages = play and play:FindFirstChild("StageSelectModal")
        local hidden = {}
        local function syncOverlay()
            dim.Visible = panel.Visible
            local covered = panel.Visible or partyModal.Visible or (modes and modes.Visible) or (stages and stages.Visible)
            if covered and not player:GetAttribute("DeckMatchId") then
                for _, node in {bottomBar, hud and hud:FindFirstChild("LeftMenu"), hud and hud:FindFirstChild("RightMenu"), hud and hud:FindFirstChild("LevelProgressBar"), hud and hud:FindFirstChild("TopCurrencyBar")} do
                    if node.Visible then
                        hidden[node] = true
                        node.Visible = false
                    end
                end
            else
                for node in hidden do
                    if node.Parent and (node.Name ~= "TopCurrencyBar" or not player:GetAttribute("DeckMatchId")) then node.Visible = true end
                end
                table.clear(hidden)
            end
        end
        for _, node in {panel, partyModal, modes, stages} do
            node:GetPropertyChangedSignal("Visible"):Connect(syncOverlay)
        end
        player:GetAttributeChangedSignal("DeckMatchId"):Connect(syncOverlay)
        syncOverlay()
    end)
	createCorner(panel, 16)
	createStroke(panel, Color3.fromRGB(179, 129, 255), 2)
	local gradient = Instance.new("UIGradient")
	gradient.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(98, 75, 143))
	gradient.Rotation = 85
	    -- Keep the gradient on the backdrop so it cannot dim text or action buttons.
    panel.BackgroundColor3 = Color3.fromRGB(10,14,32)
    local sky = Instance.new("Frame")
    sky.Size, sky.BackgroundColor3, sky.ZIndex = UDim2.fromScale(1,1), Color3.new(1,1,1), 85
    sky.Parent = panel
    createCorner(sky,16)
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(24,48,87)),
        ColorSequenceKeypoint.new(.55, Color3.fromRGB(12,15,35)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(57,27,91)),
    })
    gradient.Rotation, gradient.Parent = 28, sky
    panel.Active = true
	local header = Instance.new("Frame")
	header.Name = "HeaderBand"
	header.Position = UDim2.fromScale(0.02, 0.012)
	header.Size = UDim2.fromScale(0.96, 0.11)
	header.BackgroundColor3 = Color3.fromRGB(27, 40, 68)
	header.BackgroundTransparency = 0.15
	header.BorderSizePixel = 0
	header.ZIndex = 86
	header.Parent = panel; createCorner(header, 12)
	createStroke(header, Color3.fromRGB(62, 90, 130), 1)
	local headerGradient = Instance.new("UIGradient")
	headerGradient.Color = ColorSequence.new(Color3.fromRGB(150, 214, 255), Color3.fromRGB(114, 69, 179))
	headerGradient.Parent = header
	local footer = Instance.new("Frame")
	footer.Name = "InfoBand"
	footer.Position = UDim2.fromScale(0.02, 0.733)
	footer.Size = UDim2.fromScale(0.96, 0.135)
	footer.BackgroundColor3 = Color3.fromRGB(12, 18, 40)
	footer.BackgroundTransparency = 0
	footer.BorderSizePixel = 0
	footer.ZIndex = 86
	footer.Parent = panel; createCorner(footer, 12)
	createStroke(footer, Color3.fromRGB(52, 64, 92), 1)

	local function label(parent, name, caption, pos, size, color)
		local item = Instance.new("TextLabel")
		item.Name, item.Text, item.Position, item.Size = name, caption, pos, size
		item.Font, item.TextScaled, item.TextWrapped = FONT_TITLE, true, true
		item.TextColor3 = color or Color3.fromRGB(247, 237, 255)
		item.BackgroundTransparency = 1
		item.ZIndex = 87
		item.Parent = parent
		return item
	end
	local function button(name, caption, x, y, width, color)
		local item = Instance.new("TextButton")
		item.Name, item.Text = name, caption
		item.Position, item.Size = UDim2.fromScale(x, y), UDim2.fromScale(width, 0.095)
		item.BackgroundColor3, item.TextColor3 = color, Color3.new(1, 1, 1)
		item.TextScaled, item.Font, item.ZIndex = true, FONT_TITLE, 88
		item.Parent = panel
		createCorner(item, 9)
		createStroke(item, color:Lerp(Color3.new(1, 1, 1), 0.45), 1.5)
		local gloss = Instance.new("UIGradient")
		gloss.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(218, 230, 255))
		gloss.Rotation = 90
		gloss.Parent = item
        item.TextStrokeColor3, item.TextStrokeTransparency = Color3.fromRGB(8,13,38), .32
        local pad = Instance.new("UIPadding", item)
        pad.PaddingTop, pad.PaddingBottom = UDim.new(.13,0), UDim.new(.13,0)
        pad.PaddingLeft, pad.PaddingRight = UDim.new(.045,0), UDim.new(.045,0)
        Instance.new("UITextSizeConstraint", item).MaxTextSize = 24
		addHoverEffect(item, color, color:Lerp(Color3.new(1, 1, 1), 0.22))
		return item
	end
	local title = label(panel, "Title", "✦ SUMMON", UDim2.fromScale(.035, .025), UDim2.fromScale(.28, .08), Color3.fromRGB(255, 213, 132))
	local balance = label(panel, "Gems", "", UDim2.fromScale(.575, .03), UDim2.fromScale(.30, .068))
	local close = button("Close", "×", .89, .025, .08, Color3.fromRGB(119, 60, 152))
	local status = label(panel, "Status", "", UDim2.fromScale(.04, .73), UDim2.fromScale(.92, .13))
	local first = button("SummonOne", "SUMMON ×1 · 50 Gems", .04, .88, .44, Color3.fromRGB(19, 122, 228))
	local ten = button("SummonTen", "SUMMON ×10 · 500 Gems", .52, .88, .44, Color3.fromRGB(147, 60, 239))
    local viewCollection = button("ViewCollection", "COLLECTION", .75, .755, .21, Color3.fromRGB(32, 124, 145))
	local reduced = button("ReducedMotion", "HIỆU ỨNG: BẬT", .04, .135, .27, Color3.fromRGB(65, 47, 108))
	viewCollection.Visible = false
	reduced.Position = UDim2.fromScale(.323, .028)
    reduced.Size = UDim2.fromScale(.24, .079)
    local animationMode = "Full"
	reduced.Activated:Connect(function()
		animationMode = if animationMode == "Full" then "Short" elseif animationMode == "Short" then "Skip" else "Full"
		reduced.Text = if animationMode == "Full" then "HIỆU ỨNG: BẬT" elseif animationMode == "Short" then "HIỆU ỨNG: NGẮN" else "HIỆU ỨNG: BỎ QUA"
	end)
	local cards = Instance.new("ScrollingFrame")
	cards.Name = "BannerCards"
	cards.Position, cards.Size = UDim2.fromScale(.04, .14), UDim2.fromScale(.92, .575)
	cards.CanvasSize, cards.AutomaticCanvasSize = UDim2.new(), Enum.AutomaticSize.Y
	cards.BackgroundTransparency, cards.ScrollBarThickness, cards.ZIndex = 1, 5, 86
	cards.Parent = panel
	local grid = Instance.new("UIGridLayout")
	grid.CellSize, grid.CellPadding = UDim2.new(.23, 0, .91, 0), UDim2.new(.018, 0, .035, 0)
	grid.Parent = cards
	local colors = {Rare = Color3.fromRGB(56, 189, 248), Epic = Color3.fromRGB(168, 85, 247),
		Legendary = Color3.fromRGB(255, 209, 102), Mythic = Color3.fromRGB(255, 255, 255),
		Secret = Color3.fromRGB(255, 48, 65)}
	local state, busy, showingResults
	local finishReveal
	local lastCount = 1

	local function cap(item, size)
        local limit = item:FindFirstChildOfClass("UITextSizeConstraint") or Instance.new("UITextSizeConstraint",item)
        limit.MaxTextSize = size
        item.TextScaled = true
    end
    cap(title, 26)
    title.TextXAlignment = Enum.TextXAlignment.Left
    cap(balance, 17)
    cap(reduced, 14)
    cap(viewCollection, 15)
    cap(first, 19)
    cap(ten, 19)
    status.Position, status.Size = UDim2.fromScale(.038,.813), UDim2.fromScale(.685,.044)
    status.Font, status.TextColor3 = Enum.Font.GothamMedium, Color3.fromRGB(185,201,224)
    cap(status, 13)
    viewCollection.Position, viewCollection.Size = UDim2.fromScale(.74,.756), UDim2.fromScale(.225,.095)
    local function pity(name, x, color)
        local row = label(footer,name,"",UDim2.fromScale(x,.02),UDim2.fromScale(.46,.44),color)
        row.Font = Enum.Font.GothamBold
        cap(row, 15)
        local track = Instance.new("Frame")
        track.Position, track.Size = UDim2.fromScale(x,.51), UDim2.new(.46,0,0,4)
        track.BackgroundColor3, track.ZIndex, track.Parent = Color3.fromRGB(50,62,86),87,footer
        createCorner(track,4)
        local fill = Instance.new("Frame")
        fill.BackgroundColor3, fill.ZIndex, fill.Parent = color,88,track
        createCorner(fill,4)
        return function(count, target)
            row.Text = string.format("%s   %d/%d", name, count, target)
            fill.Size = UDim2.fromScale(math.clamp(count/target,0,1),1)
        end
    end
    local legendary = pity("Legendary", .02, Color3.fromRGB(255,206,97))
    local mythic = pity("Mythic", .52, Color3.fromRGB(212,166,255))
    local single = false
    local function fitGrid()
        local size = cards.AbsoluteSize
        if size.X < 10 or size.Y < 10 then return end
        local gap = math.max(6, math.floor(size.Y * .036))
        local columns = if single then 1 elseif showingResults and size.X >= 620 then 5 else 4
        local width = math.floor((size.X - 16 - gap*(columns-1))/columns)
        local height = if single then size.Y-8 else math.floor((size.Y-8-gap)/2)
        grid.CellSize = UDim2.fromOffset(width,height)
        grid.CellPadding = UDim2.fromOffset(gap,gap)
        grid.FillDirectionMaxCells = columns
        cards.ScrollingEnabled = not single
    end
    cards:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitGrid)
    cards.AutomaticCanvasSize = Enum.AutomaticSize.None
    cards.ScrollBarImageColor3 = Color3.fromRGB(131,186,238)
    cards.ScrollingDirection = Enum.ScrollingDirection.Y
    grid.HorizontalAlignment = Enum.HorizontalAlignment.Center
    grid.SortOrder = Enum.SortOrder.LayoutOrder
    local pad = Instance.new("UIPadding",cards)
    pad.PaddingTop, pad.PaddingRight = UDim.new(0,4), UDim.new(0,5)
    grid:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        cards.CanvasSize = UDim2.fromOffset(0,grid.AbsoluteContentSize.Y+8)
    end)
    -- Frame the visible rig, not invisible hitboxes or the original bust crop.
    local function frameHero(view)
        local model = view:FindFirstChildOfClass("Model")
        local camera = view.CurrentCamera
        if not model or not camera then return end
        local basis = camera.CFrame.Rotation
        local lo, hi = Vector3.one*math.huge, -Vector3.one*math.huge
        local points = {}
        for _, part in model:GetDescendants() do
            if part:IsA("BasePart") and part.Transparency < 1 then
                local cf = basis:ToObjectSpace(part.CFrame)
                for x=-1,1,2 do for y=-1,1,2 do for z=-1,1,2 do
                    local pt = cf * (part.Size * Vector3.new(x,y,z) * .5)
                    lo, hi = lo:Min(pt), hi:Max(pt)
                    table.insert(points,pt)
                end end end
            end
        end
        if #points == 0 then return end
        local center = (lo + hi)*.5
        local function fit()
            local size = view.AbsoluteSize
            if size.X <= 0 or size.Y <= 0 then return end
            local tan = math.tan(math.rad(camera.FieldOfView*.5))
            local distance = 0
            for _,pt in points do
                local p = pt-center
                distance = math.max(distance,p.Z+1.04*math.max(math.abs(p.Y),math.abs(p.X)*size.Y/size.X)/tan)
            end
            camera.CFrame = basis * CFrame.new(center + Vector3.zAxis*distance)
        end
        view:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
        fit()
    end
    local function draw(entries, staggered)
        single = showingResults and #entries == 1
        title.Text = if showingResults then "RESULTS" else "SUMMON"
        footer.Size = UDim2.fromScale(if showingResults then .71 else .96,.135)
        status.Size = UDim2.fromScale(if showingResults then .68 else .92,.044)
        fitGrid()
        for _, child in cards:GetChildren() do if child:IsA("Frame") then child:Destroy() end end
		for index, entry in ipairs(entries) do
			local info = units[entry.id]
			local tint = colors[info.rarity] or colors.Rare
			local card = Instance.new("Frame")
			card.LayoutOrder = index
			card.BackgroundColor3 = if info.rarity == "Secret" then Color3.fromRGB(30, 6, 14) else tint:Lerp(Color3.fromRGB(18, 12, 34), .85)
			card.ZIndex = 86
			card.Parent = cards
			createCorner(card, 10)
            card.BackgroundColor3 = Color3.new(1,1,1)
            local wash = Instance.new("UIGradient",card)
            wash.Rotation = if single then 18 else 82
            wash.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, tint:Lerp(Color3.fromRGB(15,20,46), .46)),
                ColorSequenceKeypoint.new(.68, Color3.fromRGB(19,23,49)),
                ColorSequenceKeypoint.new(1, Color3.fromRGB(7,10,25)),
            })
			local cStroke = createStroke(card, tint, if info.rarity == "Secret" or info.rarity == "Mythic" then 2.4 else 1.6)
			CrystalTheme.applyRarityGradient(cStroke, info.rarity)
			CrystalTheme.heroPortrait(card, towers:FindFirstChild(entry.id))
			local portrait = card:FindFirstChild("HeroPortrait")
			if portrait then
                portrait.Size = if single then UDim2.fromScale(.44,.96) else UDim2.fromScale(1,if showingResults then .54 else .62)
                portrait.Position = if single then UDim2.fromScale(.02,.02) else UDim2.new()
                portrait.ZIndex = 87
                if showingResults then frameHero(portrait) end
            end
            local ink = if info.rarity == "Epic" then Color3.fromRGB(205,160,255) elseif info.rarity == "Secret" then Color3.fromRGB(255,106,110) else tint
            local name = label(card,"Name",info.name,UDim2.fromScale(.04,.62),UDim2.fromScale(.92,.18))
            local rarity = label(card,"Rarity",string.upper(info.rarity),UDim2.fromScale(.035,.805),UDim2.fromScale(.51,.15),ink)
            local detail = label(card,"Detail",entry.detail,UDim2.fromScale(.55,.805),UDim2.fromScale(.42,.15),Color3.fromRGB(253,216,135))
            rarity.Font, detail.Font = Enum.Font.GothamBold, Enum.Font.GothamBold
            CrystalTheme.applyRarityGradient(rarity, info.rarity)
            cap(name, if single then 27 else 18)
            cap(rarity, if single then 17 else 13)
            cap(detail, if single then 16 else 13)
            if single then
                local halo = Instance.new("Frame")
                halo.AnchorPoint, halo.Position = Vector2.new(.5,.5), UDim2.fromScale(.24,.5)
                halo.Size = UDim2.fromScale(.41,.84)
                halo.BackgroundColor3, halo.BackgroundTransparency = tint,.87
                halo.ZIndex, halo.Parent = 86,card
                Instance.new("UIAspectRatioConstraint",halo).DominantAxis = Enum.DominantAxis.Height
                Instance.new("UICorner",halo).CornerRadius = UDim.new(.5,0)
                createStroke(halo,tint,1.5).Transparency = .46
                rarity.Position, rarity.Size = UDim2.fromScale(.49,.19), UDim2.fromScale(.47,.11)
                name.Position, name.Size = UDim2.fromScale(.49,.315), UDim2.fromScale(.48,.21)
                name.TextXAlignment, rarity.TextXAlignment = Enum.TextXAlignment.Left, Enum.TextXAlignment.Left
                detail.Position, detail.Size = UDim2.fromScale(.49,.63), UDim2.fromScale(if entry.detail=="NEW" then .18 else .46,.16)
                detail.TextColor3 = if entry.detail=="NEW" then Color3.fromRGB(112,249,192) else Color3.fromRGB(255,215,139)
                detail.BackgroundColor3, detail.BackgroundTransparency = detail.TextColor3,.9
                createCorner(detail,7)
                createStroke(detail,detail.TextColor3,1).Transparency=.6
                local inset = Instance.new("UIPadding",detail)
                inset.PaddingLeft, inset.PaddingRight = UDim.new(.05,0), UDim.new(.05,0)
            elseif showingResults then
                name.Position, name.Size = UDim2.fromScale(.035,.535), UDim2.fromScale(.93,.17)
                rarity.Position, rarity.Size = UDim2.fromScale(.03,.72), UDim2.fromScale(.94,.115)
                detail.Position, detail.Size = UDim2.fromScale(.02,.85), UDim2.fromScale(.96,.12)
            end
            if staggered then
				card.Visible = false
				task.delay((index - 1) * 0.08, function()
					if card.Parent then card.Visible = true end
				end)
			end
		end
		cards.CanvasPosition = Vector2.zero
	end
	local function refreshState(data)
		state = data
		balance.Text = "◇ " .. formatGems(data.gems) .. " Gems"
		legendary(data.legendary,50)
        mythic(data.mythic,200)
        status.Text = "Mythic ưu tiên ở lượt bảo hiểm"
	end
	local function invoke(count, sequence)
		local ok, result = pcall(function() return summon:InvokeServer(count, sequence) end)
		return if ok and type(result) == "table" then result else {error = "Connection"}
	end
	local function banner()
		if busy then return end
		busy = true
		local data = invoke(0)
		busy = false
		if data.error then status.Text = data.error; return end
		refreshState(data)
		showingResults = false
		viewCollection.Visible = false
		first.Text, ten.Text, ten.Visible = "SUMMON ×1 · 50 Gems", "SUMMON ×10 · 500 Gems", true
		local entries = {}
		for id, chance in pairs(data.rates) do
			local fmt = if chance < 0.1 then string.format("%.2f%%", chance) else string.format("%.2f%%", chance)
			table.insert(entries, {id = id, detail = fmt})
		end
		table.sort(entries, function(a, b)
			local ra = CrystalTheme.rarityRank[units[a.id].rarity] or 0
			local rb = CrystalTheme.rarityRank[units[b.id].rarity] or 0
			if ra ~= rb then return ra > rb end
			return units[a.id].name < units[b.id].name
		end)
		draw(entries)
	end
	local function pull(count)
		if busy or not state then return end
		busy = true
		local data = invoke(count, state.sequence + 1)
		busy = false
		if data.error then
			status.Text = if data.error == "NotEnoughGems" then "Not Enough Gems!" else data.error
			return
		end
		refreshState(data)
		showingResults = true
		lastCount = count
		local entries = {}
		for _, reward in ipairs(data.results) do
			local entry = {id = reward.id, detail = if reward.shards == 0 then "NEW" else "DUPLICATE +" .. reward.shards .. " Shards"}
			table.insert(entries, entry)
		end
		local completed = false
		local function finish()
			if completed then return end
			completed = true
			finishReveal = nil
			viewCollection.Visible, first.Visible, ten.Visible = true, true, true
			first.Text = "CONTINUE"
			ten.Text = string.format("SUMMON AGAIN ×%d · %d Gems", count, count * 50)
			draw(entries, count > 1)
		end
		if animationMode == "Skip" or #entries == 0 then finish(); return end
		first.Visible, ten.Visible = false, false
		finishReveal = cinematic.play(entries, units, animationMode, finish, {
			count = count,
			onSummonAgain = function() pull(count) end,
		})
		if not finishReveal then finish() end
	end
	viewCollection.Activated:Connect(function()
		panel.Visible = false
		collection.open()
	end)
	first.Activated:Connect(function() if showingResults then banner() else pull(1) end end)
	ten.Activated:Connect(function() pull(if showingResults then lastCount else 10) end)
	close.Activated:Connect(function()
		if finishReveal then finishReveal() end
		panel.Visible = false
	end)
	local function open()
		if player:GetAttribute("DeckMatchId") then return end
		panel.Visible, panel.GroupTransparency = true, 1
		TweenService:Create(panel, TweenInfo.new(.22), {GroupTransparency = 0}):Play()
		banner()
	end
	local function connectButton(item)
		if item:IsA("GuiButton") and (item.Name == "SummonButton" or item.Name == "Btn_Summon" or item.Name == "PlusButton") then
			item.Activated:Connect(open)
		end
	end
	for _, item in player.PlayerGui:GetDescendants() do connectButton(item) end
	player.PlayerGui.DescendantAdded:Connect(connectButton)
	game:GetService("ProximityPromptService").PromptTriggered:Connect(function(prompt, who)
		local lobby = workspace:FindFirstChild("MainLobby")
		if who == player and lobby and prompt:IsDescendantOf(lobby)
			and prompt:HasTag("DeckOfficialSummonPrompt") then
			open()
		end
	end)
	local function updateGems()
		local amount = player:GetAttribute("DeckGems")
		if type(amount) == "number" then gemsLabel.Text = "◇ " .. formatGems(amount) end
	end
	player:GetAttributeChangedSignal("DeckGems"):Connect(updateGems)
	updateGems()
end
local RE_LocationChanged = Remotes:WaitForChild("LocationChanged")
RE_LocationChanged.OnClientEvent:Connect(function(loc)
	if loc == "LoadoutEmpty" then
		pSubDetails.Text = "Each player must equip at least one unit."
	elseif loc == "Battle" then
		collection.setLobby(false)
		teleportOverlay.Visible = false
		mainMenu.Visible = true
		leftBar.Visible = false
		rightBar.Visible = false
		bottomBar.Visible = true
		if currencyBox then currencyBox.Visible = false end
		modeDrawer.Visible = false
		stageModal.Visible = false
		partyModal.Visible = false
		local animeHud = playerGui:FindFirstChild("AnimeLobbyHUD")
		if animeHud then animeHud.Enabled = false end
	elseif loc == "Lobby" then
		collection.setLobby(true)
		mainMenu.Visible = true
		leftBar.Visible = false
		rightBar.Visible = false
		bottomBar.Visible = true -- Thanh nhan vat luon hien thi trong ca Lobby
		teleportOverlay.Visible = false
		local animeHud = playerGui:FindFirstChild("AnimeLobbyHUD")
		if animeHud then animeHud.Enabled = true end
	end
end)

local RE_MatchStarted = Remotes:FindFirstChild("MatchStarted")
if RE_MatchStarted then
	RE_MatchStarted.OnClientEvent:Connect(function()
		local animeHud = playerGui:FindFirstChild("AnimeLobbyHUD")
		teleportOverlay.Visible = false
		mainMenu.Visible = true
		leftBar.Visible = false
		rightBar.Visible = false
		bottomBar.Visible = true
		if currencyBox then currencyBox.Visible = false end
		if animeHud then animeHud.Enabled = false end
	end)
end

local RE_MatchCountdown = Remotes:FindFirstChild("MatchCountdown")
if RE_MatchCountdown then
	RE_MatchCountdown.OnClientEvent:Connect(function()
		local animeHud = playerGui:FindFirstChild("AnimeLobbyHUD")
		teleportOverlay.Visible = false
		mainMenu.Visible = true
		leftBar.Visible = false
		rightBar.Visible = false
		bottomBar.Visible = true
		if currencyBox then currencyBox.Visible = false end
		if animeHud then animeHud.Enabled = false end
	end)
end

-- Khởi tạo dữ liệu ban đầu từ Server
task.spawn(function()
	local ok, res = pcall(function()
		return RF_GetLobbyData:InvokeServer()
	end)

	if ok and res then
		lobbyData = res
		for _, act in ipairs(StageData.GetWorld("world_1").acts) do
			for _, difficulty in ipairs({"Normal", "Hard"}) do
				playerGui:SetAttribute("DeckUnlock" .. act.act .. difficulty,
					StageData.IsActUnlocked(res.profile, "world_1", act.act, difficulty))
			end
		end
		if res.profile then
			gemsLabel.Text = "💎 " .. formatGems(res.profile.gems or 0)
			goldLabel.Text = "🪙 " .. tostring(res.profile.gold or 0)
			updateEquippedUI()

			-- Dong bo len AnimeLobbyHUD
			local animeHud = playerGui:FindFirstChild("AnimeLobbyHUD")
			if animeHud then
				local cRow = animeHud:FindFirstChild("CurrencyRow")
				if cRow then
					local gBox = cRow:FindFirstChild("GemsDisplay")
					local oBox = cRow:FindFirstChild("GoldDisplay")
					if gBox and gBox:FindFirstChild("AmountLabel") then
						gBox.AmountLabel.Text = "💠 " .. formatGems(res.profile.gems or 0)
					end
					if oBox and oBox:FindFirstChild("AmountLabel") then
						oBox.AmountLabel.Text = "🪙 " .. tostring(res.profile.gold or 2500)
					end
				end

				local lBar = animeHud:FindFirstChild("LevelProgressBar")
				if lBar and player:GetAttribute("DeckXPRequired") == nil then
					local lLabel = lBar:FindFirstChild("LevelLabel")
					local fill = lBar:FindFirstChild("Fill")
					local lvl = res.profile.level or 1
					local exp = res.profile.exp or 0
					if lLabel then
						lLabel.Text = string.format("Level %d  [%d XP]", lvl, exp)
					end
					if fill then
						fill.Size = UDim2.fromScale(0, 1)
					end
				end
			end
		end
		if res.party then
			updatePartyUI(res.party)
		end
	end
end)

print("[LobbyUI] Anime Crusaders X Client UI Initialized.")

if game:GetService("RunService"):IsStudio() then
	task.defer(function()
		local view = require(ReplicatedStorage.Modules:WaitForChild("ProgressionLobbyView"))
		view.connect(player, Remotes:WaitForChild("DeckProgression"))
	end)
end
