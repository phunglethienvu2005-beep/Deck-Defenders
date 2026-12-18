-- BattleUITheme.luau: Shared Anime Tower Defense Battle UI Theme, Animation & Notification Bus
-- ReplicatedStorage.Modules.BattleUITheme

local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")

local Theme = {}

--------------------------------------------------------------------------------
-- COLOR PALETTE (Consistent Anime Tower Defense Modern Dark Theme)
--------------------------------------------------------------------------------
Theme.Colors = {
	BgDark = Color3.fromRGB(17, 24, 39),      -- #111827
	BgPanel = Color3.fromRGB(30, 41, 59),     -- #1E293B
	BgCard = Color3.fromRGB(22, 31, 48),
	BgInput = Color3.fromRGB(15, 21, 34),
	Border = Color3.fromRGB(56, 72, 102),
	Purple = Color3.fromRGB(139, 92, 246),    -- #8B5CF6
	PurpleDark = Color3.fromRGB(91, 45, 198),
	Cyan = Color3.fromRGB(56, 189, 248),      -- #38BDF8
	CyanDark = Color3.fromRGB(14, 116, 178),
	Gold = Color3.fromRGB(255, 209, 102),     -- #FFD166
	GoldDark = Color3.fromRGB(185, 130, 28),
	Green = Color3.fromRGB(74, 222, 128),     -- #4ADE80
	GreenDark = Color3.fromRGB(22, 148, 72),
	Red = Color3.fromRGB(248, 113, 113),      -- #F87171
	RedDark = Color3.fromRGB(175, 42, 52),
	TextMain = Color3.fromRGB(255, 255, 255), -- #FFFFFF
	TextSub = Color3.fromRGB(203, 213, 225),  -- #CBD5E1
	StrokeDark = Color3.fromRGB(8, 12, 22),
}

Theme.RarityColors = {
	Rare = Color3.fromRGB(56, 189, 248),
	Epic = Color3.fromRGB(168, 85, 247),
	Legendary = Color3.fromRGB(255, 209, 102),
	Mythic = Color3.fromRGB(244, 63, 94),
	Secret = Color3.fromRGB(255, 244, 196),
}

Theme.Fonts = {
	Title = Enum.Font.FredokaOne,
	Bold = Enum.Font.GothamBold,
	Medium = Enum.Font.GothamMedium,
}

--------------------------------------------------------------------------------
-- UI PRIMITIVE HELPERS
--------------------------------------------------------------------------------
function Theme.corner(parent: Instance, radius: number?): UICorner
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = parent
	return c
end

function Theme.stroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.Colors.Border
	s.Thickness = thickness or 1.6
	s.Transparency = transparency or 0.15
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	return s
end

function Theme.textStroke(parent: Instance, color: Color3?, thickness: number?, transparency: number?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = color or Theme.Colors.StrokeDark
	s.Thickness = thickness or 1.8
	s.Transparency = transparency or 0.12
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.Parent = parent
	return s
end

function Theme.gradient(parent: Instance, c0: Color3, c1: Color3, rotation: number?): UIGradient
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, c0),
		ColorSequenceKeypoint.new(1, c1),
	})
	g.Rotation = rotation or 90
	g.Parent = parent
	return g
end

function Theme.padding(parent: Instance, top: number, bottom: number, left: number, right: number): UIPadding
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, top)
	p.PaddingBottom = UDim.new(0, bottom)
	p.PaddingLeft = UDim.new(0, left)
	p.PaddingRight = UDim.new(0, right)
	p.Parent = parent
	return p
end

function Theme.stylePanel(frame: GuiObject, accent: Color3?, radius: number?)
	frame.BackgroundColor3 = Color3.new(1, 1, 1)
	frame.BackgroundTransparency = 0.08
	frame.BorderSizePixel = 0
	Theme.corner(frame, radius or 12)
	Theme.gradient(frame, Theme.Colors.BgPanel, Theme.Colors.BgDark, 90)
	return Theme.stroke(frame, accent or Theme.Colors.Border, 1.8, 0.2)
end

--------------------------------------------------------------------------------
-- ANIMATION HELPERS (UIScale Hover/Press, Pop In, Slide In, Number Format)
--------------------------------------------------------------------------------
function Theme.bindButtonAnim(button: GuiButton, hoverScale: number?, pressScale: number?)
	local scale = button:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Scale = 1
		scale.Parent = button
	end
	local hS = hoverScale or 1.05
	local pS = pressScale or 0.94
	local tiHover = TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	local tiPress = TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	local conns = {}
	table.insert(conns, button.MouseEnter:Connect(function()
		if button.Active then TweenService:Create(scale, tiHover, {Scale = hS}):Play() end
	end))
	table.insert(conns, button.MouseLeave:Connect(function()
		TweenService:Create(scale, tiPress, {Scale = 1}):Play()
	end))
	table.insert(conns, button.MouseButton1Down:Connect(function()
		if button.Active then TweenService:Create(scale, tiPress, {Scale = pS}):Play() end
	end))
	table.insert(conns, button.MouseButton1Up:Connect(function()
		TweenService:Create(scale, tiHover, {Scale = if button.Active then hS else 1}):Play()
	end))
	return conns
end

function Theme.popIn(guiObj: GuiObject, dur: number?)
	local scale = guiObj:FindFirstChildOfClass("UIScale")
	if not scale then
		scale = Instance.new("UIScale")
		scale.Parent = guiObj
	end
	scale.Scale = 0.86
	guiObj.Visible = true
	local tw = TweenService:Create(scale, TweenInfo.new(dur or 0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1})
	tw:Play()
	return tw
end

function Theme.formatNumber(n: number): string
	if type(n) ~= "number" then return tostring(n or "0") end
	if n >= 1000000 then
		return string.format("%.2fM", n / 1000000)
	elseif n >= 10000 then
		return string.format("%.1fK", n / 1000)
	else
		local s = tostring(math.floor(n))
		return s:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", "")
	end
end

function Theme.formatYen(n: number): string
	return "¥" .. Theme.formatNumber(n)
end

--------------------------------------------------------------------------------
-- UNIFIED IN-BATTLE NOTIFICATION BUS (Client-only)
--------------------------------------------------------------------------------
local notifyHandlers = {}

function Theme.onNotify(callback)
	table.insert(notifyHandlers, callback)
	return function()
		local idx = table.find(notifyHandlers, callback)
		if idx then table.remove(notifyHandlers, idx) end
	end
end

function Theme.notify(kind: string, title: string, subtitle: string?)
	for _, fn in ipairs(notifyHandlers) do
		task.spawn(fn, kind, title, subtitle)
	end
end

--------------------------------------------------------------------------------
-- CLIENT BATTLE SETTINGS HELPERS (Backed by real Player Attributes)
--------------------------------------------------------------------------------
function Theme.getSetting(key: string, defaultVal: boolean): boolean
	local p = Players.LocalPlayer
	if not p then return defaultVal end
	local val = p:GetAttribute("BattleSetting_" .. key)
	if type(val) == "boolean" then return val end
	return defaultVal
end

function Theme.setSetting(key: string, value: boolean)
	local p = Players.LocalPlayer
	if p then
		p:SetAttribute("BattleSetting_" .. key, value)
	end
end

return Theme
