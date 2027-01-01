-- AnimeButtonStyle.luau: Standardized Clean Vietnamese Typography & 3D Glossy Game Button System
-- ReplicatedStorage.Modules.AnimeButtonStyle
-- Non-italic GothamBold/GothamBlack typography, thin rounded stroke (1.6px), soft drop-shadow,
-- generous UIPadding (16px/8px), UITextSizeConstraint, selected-state support, and 1.03x/0.97x tweens.

local TweenService = game:GetService("TweenService")

local Style = {}

Style.OUTER_BORDER = Color3.fromRGB(16, 18, 28)
Style.TEXT_COLOR   = Color3.fromRGB(255, 255, 255)
Style.TEXT_OUTLINE = Color3.fromRGB(15, 18, 28)

Style.PALETTES = {
	Green = {
		top    = Color3.fromRGB(36, 148, 48),
		mid    = Color3.fromRGB(68, 198, 62),
		bottom = Color3.fromRGB(118, 240, 96),
		inner  = Color3.fromRGB(196, 255, 174),
		border = Color3.fromRGB(18, 52, 24),
	},
	Purple = {
		top    = Color3.fromRGB(98, 38, 168),
		mid    = Color3.fromRGB(142, 68, 218),
		bottom = Color3.fromRGB(194, 122, 252),
		inner  = Color3.fromRGB(232, 196, 255),
		border = Color3.fromRGB(36, 16, 64),
	},
	Yellow = {
		top    = Color3.fromRGB(218, 140, 0),
		mid    = Color3.fromRGB(246, 188, 28),
		bottom = Color3.fromRGB(255, 226, 96),
		inner  = Color3.fromRGB(255, 248, 196),
		border = Color3.fromRGB(64, 40, 8),
	},
	Red = {
		top    = Color3.fromRGB(164, 40, 48),
		mid    = Color3.fromRGB(224, 66, 68),
		bottom = Color3.fromRGB(250, 108, 108),
		inner  = Color3.fromRGB(255, 182, 182),
		border = Color3.fromRGB(62, 16, 22),
	},
	Blue = {
		top    = Color3.fromRGB(34, 94, 196),
		mid    = Color3.fromRGB(52, 148, 232),
		bottom = Color3.fromRGB(88, 212, 252),
		inner  = Color3.fromRGB(182, 244, 255),
		border = Color3.fromRGB(16, 38, 78),
	},
	Disabled = {
		top    = Color3.fromRGB(48, 52, 66),
		mid    = Color3.fromRGB(68, 74, 92),
		bottom = Color3.fromRGB(92, 98, 118),
		inner  = Color3.fromRGB(132, 138, 158),
		border = Color3.fromRGB(22, 24, 34),
	},
}

-- Clean non-italic font helper supporting full Vietnamese diacritics clearly
function Style.applyCleanFont(lbl: TextLabel | TextButton | TextBox, weight: Enum.FontWeight?)
	local w = weight or Enum.FontWeight.ExtraBold
	local ok = pcall(function()
		lbl.FontFace = Font.new("rbxasset://fonts/families/GothamSSm.json", w, Enum.FontStyle.Normal)
	end)
	if not ok then
		lbl.Font = Enum.Font.GothamBold
	end
end

function Style.applyTextStroke(lbl: GuiObject, thickness: number?, transparency: number?, color: Color3?)
	local existing = lbl:FindFirstChild("CleanTextStroke")
	if existing then existing:Destroy() end
	local s = Instance.new("UIStroke")
	s.Name = "CleanTextStroke"
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Color = color or Style.TEXT_OUTLINE
	s.Thickness = thickness or 1.6
	s.Transparency = if transparency ~= nil then transparency else 0.22
	s.Parent = lbl
	return s
end

local function makeGradientSeq(pal, brighten)
	local b = brighten or 0
	local function adjust(c)
		if b > 0 then
			return c:Lerp(Color3.new(1, 1, 1), b)
		elseif b < 0 then
			return c:Lerp(Color3.fromRGB(10, 12, 20), -b)
		end
		return c
	end
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, adjust(pal.top)),
		ColorSequenceKeypoint.new(0.52, adjust(pal.mid)),
		ColorSequenceKeypoint.new(1, adjust(pal.bottom)),
	})
end

local function createGemMini(parent, sizePx)
	local holder = Instance.new("Frame")
	holder.Name = "GemMini"
	holder.Size = UDim2.fromOffset(sizePx, sizePx)
	holder.BackgroundTransparency = 1
	holder.Parent = parent

	local outer = Instance.new("Frame")
	outer.Size = UDim2.fromScale(0.72, 0.72)
	outer.AnchorPoint = Vector2.new(0.5, 0.5)
	outer.Position = UDim2.fromScale(0.5, 0.5)
	outer.Rotation = 45
	outer.BackgroundColor3 = Color3.new(1, 1, 1)
	outer.BorderSizePixel = 0
	outer.Parent = holder
	Instance.new("UICorner", outer).CornerRadius = UDim.new(0, 3)
	local og = Instance.new("UIGradient", outer)
	og.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(224, 248, 255)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(74, 214, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(168, 85, 247)),
	})
	og.Rotation = 45
	local os = Instance.new("UIStroke", outer)
	os.Color = Color3.fromRGB(240, 250, 255)
	os.Thickness = 1.2
	return holder
end

Style.createGemMini = createGemMini

local function getPalette(colorKey)
	return Style.PALETTES[colorKey] or Style.PALETTES.Blue
end

-- Apply standardized clean button style to any TextButton
function Style.apply(btn: TextButton, colorKey: string, opts: {
	text: string?,
	textSize: number?,
	minTextSize: number?,
	cornerRadius: number?,
	shadowOffset: number?,
	borderThickness: number?,
	padX: number?,
	padY: number?,
	priceText: string?,
	zIndex: number?,
}?)
	opts = opts or {}
	local pal = getPalette(colorKey)
	local radius = math.clamp(opts.cornerRadius or 11, 8, 16)
	local shadowOff = opts.shadowOffset or 3
	local borderThick = opts.borderThickness or 2.0
	local baseZ = opts.zIndex or math.max(btn.ZIndex, 2)
	local labelText = opts.text or btn.Text
	local isCompactBtn = (btn.Size.X.Offset > 0 and btn.Size.X.Offset <= 60)
	local padX = opts.padX or (if isCompactBtn then 6 else 16)
	local padY = opts.padY or (if isCompactBtn then 4 else 8)
	local maxSize = opts.textSize or 21
	local minSize = opts.minTextSize or (if maxSize <= 18 then 12 else 14)

	-- Clean any legacy strokes/gradients/children from CrystalMenuTheme or prior runs
	for _, ch in ipairs(btn:GetChildren()) do
		if ch.Name == "AnimeShadow" or ch.Name == "AnimeFace"
			or ch.Name == "CrystalGradient" or ch.Name == "CrystalRim"
			or ch.Name == "BevelShadow" or ch.Name == "CrystalTitle"
			or ch:IsA("UIStroke") or ch:IsA("UIGradient") or ch:IsA("UICorner") then
			ch:Destroy()
		end
	end

	btn.AutoButtonColor = false
	btn.BackgroundTransparency = 1
	btn.BorderSizePixel = 0
	btn.Text = ""
	btn.ZIndex = baseZ
	btn:SetAttribute("AnimeColorKey", colorKey)
	btn:SetAttribute("AnimeShadowOffset", shadowOff)
	btn:SetAttribute("AnimeSelected", nil)

	-- Soft drop shadow below button
	local shadow = Instance.new("Frame")
	shadow.Name = "AnimeShadow"
	shadow.Size = UDim2.new(1, 0, 1, -shadowOff)
	shadow.Position = UDim2.fromOffset(0, shadowOff)
	shadow.BackgroundColor3 = Color3.fromRGB(6, 8, 16)
	shadow.BackgroundTransparency = 0.35
	shadow.BorderSizePixel = 0
	shadow.ZIndex = baseZ
	shadow.Parent = btn
	Instance.new("UICorner", shadow).CornerRadius = UDim.new(0, radius)

	-- Button Face
	local face = Instance.new("Frame")
	face.Name = "AnimeFace"
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Size = UDim2.new(1, 0, 1, -shadowOff)
	face.Position = UDim2.new(0.5, 0, 0.5, -shadowOff * 0.5)
	face.BackgroundColor3 = Color3.new(1, 1, 1)
	face.BorderSizePixel = 0
	face.ZIndex = baseZ + 1
	face.Parent = btn
	Instance.new("UICorner", face).CornerRadius = UDim.new(0, radius)

	local faceScale = Instance.new("UIScale")
	faceScale.Name = "AnimScale"
	faceScale.Scale = 1
	faceScale.Parent = face

	-- Clean 2px Outer Border
	local outerStroke = Instance.new("UIStroke")
	outerStroke.Name = "OuterBorder"
	outerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	outerStroke.LineJoinMode = Enum.LineJoinMode.Round
	outerStroke.Color = pal.border or Style.OUTER_BORDER
	outerStroke.Thickness = borderThick
	outerStroke.Parent = face

	-- Vertical 3-stop gradient
	local bgGrad = Instance.new("UIGradient")
	bgGrad.Name = "BgGradient"
	bgGrad.Rotation = 90
	bgGrad.Color = makeGradientSeq(pal, 0)
	bgGrad.Parent = face

	-- Inner highlight rim + soft top highlight
	local innerRim = Instance.new("Frame")
	innerRim.Name = "InnerHighlight"
	innerRim.AnchorPoint = Vector2.new(0.5, 0.5)
	innerRim.Position = UDim2.fromScale(0.5, 0.5)
	innerRim.Size = UDim2.new(1, -4, 1, -4)
	innerRim.BackgroundTransparency = 1
	innerRim.ZIndex = baseZ + 2
	innerRim.Parent = face
	Instance.new("UICorner", innerRim).CornerRadius = UDim.new(0, math.max(4, radius - 2))
	local innerStroke = Instance.new("UIStroke")
	innerStroke.Name = "InnerStroke"
	innerStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	innerStroke.LineJoinMode = Enum.LineJoinMode.Round
	innerStroke.Color = pal.inner
	innerStroke.Thickness = 1.4
	innerStroke.Transparency = 0.30
	innerStroke.Parent = innerRim

	local topGloss = Instance.new("Frame")
	topGloss.Name = "TopGloss"
	topGloss.Position = UDim2.fromOffset(3, 2)
	topGloss.Size = UDim2.new(1, -6, 0.38, 0)
	topGloss.BackgroundColor3 = Color3.new(1, 1, 1)
	topGloss.BorderSizePixel = 0
	topGloss.ZIndex = baseZ + 2
	topGloss.Parent = face
	Instance.new("UICorner", topGloss).CornerRadius = UDim.new(0, math.max(4, radius - 3))
	local glossGrad = Instance.new("UIGradient", topGloss)
	glossGrad.Rotation = 90
	glossGrad.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.76),
		NumberSequenceKeypoint.new(1, 1.0),
	})

	-- Content holder with required UIPadding (min 16px Left/Right, 8px Top/Bottom)
	local hasPrice = opts.priceText ~= nil and opts.priceText ~= ""
	local content = Instance.new("Frame")
	content.Name = "ContentArea"
	content.Size = UDim2.fromScale(1, 1)
	content.BackgroundTransparency = 1
	content.ZIndex = baseZ + 3
	content.Parent = face

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, padX)
	padding.PaddingRight = UDim.new(0, if hasPrice then 10 else padX)
	padding.PaddingTop = UDim.new(0, padY)
	padding.PaddingBottom = UDim.new(0, padY)
	padding.Parent = content

	local textWrap = Instance.new("Frame")
	textWrap.Name = "TextWrap"
	textWrap.Position = UDim2.fromScale(0, 0)
	textWrap.Size = if hasPrice then UDim2.new(0.60, -6, 1, 0) else UDim2.fromScale(1, 1)
	textWrap.BackgroundTransparency = 1
	textWrap.ZIndex = baseZ + 4
	textWrap.Parent = content

	-- Soft 1-2px drop-shadow TextLabel behind main text
	local shadowLbl = Instance.new("TextLabel")
	shadowLbl.Name = "TitleShadow"
	shadowLbl.Position = UDim2.fromOffset(0, 2)
	shadowLbl.Size = UDim2.fromScale(1, 1)
	shadowLbl.BackgroundTransparency = 1
	shadowLbl.Text = labelText
	shadowLbl.TextColor3 = Color3.fromRGB(8, 10, 18)
	shadowLbl.TextTransparency = 0.58
	shadowLbl.TextXAlignment = Enum.TextXAlignment.Center
	shadowLbl.TextYAlignment = Enum.TextYAlignment.Center
	shadowLbl.TextScaled = true
	shadowLbl.ZIndex = baseZ + 4
	shadowLbl.Parent = textWrap
	Style.applyCleanFont(shadowLbl, Enum.FontWeight.ExtraBold)
	local sCap = Instance.new("UITextSizeConstraint", shadowLbl)
	sCap.MinTextSize = minSize
	sCap.MaxTextSize = maxSize

	-- Main crisp non-italic TextLabel with thin 1.6px rounded UIStroke
	local title = Instance.new("TextLabel")
	title.Name = "AnimeTitle"
	title.Size = UDim2.fromScale(1, 1)
	title.BackgroundTransparency = 1
	title.Text = labelText
	title.TextColor3 = Style.TEXT_COLOR
	title.TextXAlignment = Enum.TextXAlignment.Center
	title.TextYAlignment = Enum.TextYAlignment.Center
	title.TextScaled = true
	title.ZIndex = baseZ + 5
	title.Parent = textWrap
	Style.applyCleanFont(title, Enum.FontWeight.ExtraBold)

	local cap = Instance.new("UITextSizeConstraint", title)
	cap.MinTextSize = minSize
	cap.MaxTextSize = maxSize

	Style.applyTextStroke(title, 1.6, 0.24, pal.border or Style.TEXT_OUTLINE)

	-- Optional right-side Price Pill (for Summon x1 / x10 buttons)
	if hasPrice then
		local pill = Instance.new("Frame")
		pill.Name = "PricePill"
		pill.AnchorPoint = Vector2.new(1, 0.5)
		pill.Position = UDim2.new(1, 0, 0.5, 0)
		pill.Size = UDim2.new(0.38, 0, 1, 2)
		pill.BackgroundColor3 = Color3.fromRGB(14, 18, 32)
		pill.BackgroundTransparency = 0.12
		pill.BorderSizePixel = 0
		pill.ZIndex = baseZ + 4
		pill.Parent = content
		Instance.new("UICorner", pill).CornerRadius = UDim.new(1, 0)
		local ps = Instance.new("UIStroke", pill)
		ps.Color = Color3.fromRGB(72, 198, 255)
		ps.Thickness = 1.4
		ps.Transparency = 0.30

		local gem = createGemMini(pill, 18)
		gem.AnchorPoint = Vector2.new(1, 0.5)
		gem.Position = UDim2.new(1, -7, 0.5, 0)
		gem.ZIndex = baseZ + 5

		local pLbl = Instance.new("TextLabel")
		pLbl.Name = "PriceLabel"
		pLbl.Position = UDim2.fromOffset(8, 0)
		pLbl.Size = UDim2.new(1, -30, 1, 0)
		pLbl.BackgroundTransparency = 1
		pLbl.TextColor3 = Style.TEXT_COLOR
		pLbl.TextScaled = true
		pLbl.TextXAlignment = Enum.TextXAlignment.Right
		pLbl.TextYAlignment = Enum.TextYAlignment.Center
		pLbl.Text = tostring(opts.priceText)
		pLbl.ZIndex = baseZ + 5
		pLbl.Parent = pill
		Style.applyCleanFont(pLbl, Enum.FontWeight.Bold)
		local pc = Instance.new("UITextSizeConstraint", pLbl)
		pc.MinTextSize = 11
		pc.MaxTextSize = 17
		Style.applyTextStroke(pLbl, 1.4, 0.25, Style.TEXT_OUTLINE)
	end

	-- Uniform Hover (1.03x) & Click (0.97x) animations
	if not btn:GetAttribute("AnimeButtonBound") then
		btn:SetAttribute("AnimeButtonBound", true)
		local hovered = false
		local pressed = false
		local activeTween = nil

		local function getRefs()
			local f = btn:FindFirstChild("AnimeFace")
			local s = btn:FindFirstChild("AnimeShadow")
			local sc = f and f:FindFirstChild("AnimScale")
			local gr = f and f:FindFirstChild("BgGradient")
			local key = btn:GetAttribute("AnimeColorKey") or "Blue"
			local off = btn:GetAttribute("AnimeShadowOffset") or 3
			return f, s, sc, gr, getPalette(key), off
		end

		local function currentBaseBright()
			local sel = btn:GetAttribute("AnimeSelected")
			if sel == false then return -0.38 end
			return 0
		end

		local function playScale(sc, target, dur, style, dir)
			if not sc then return end
			if activeTween then activeTween:Cancel() end
			activeTween = TweenService:Create(sc, TweenInfo.new(dur, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), { Scale = target })
			activeTween:Play()
		end

		local function onHoverStart()
			if not btn.Interactable then return end
			hovered = true
			local _, _, sc, gr, p = getRefs()
			if gr then gr.Color = makeGradientSeq(p, currentBaseBright() + 0.10) end
			if not pressed then
				playScale(sc, 1.03, 0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			end
		end

		local function onHoverEnd()
			hovered = false
			pressed = false
			local f, s, sc, gr, p, off = getRefs()
			if gr then
				gr.Color = makeGradientSeq(if btn.Interactable then p else Style.PALETTES.Disabled, currentBaseBright())
			end
			if f then
				TweenService:Create(f, TweenInfo.new(0.11), { Position = UDim2.new(0.5, 0, 0.5, -off * 0.5) }):Play()
			end
			if s then
				TweenService:Create(s, TweenInfo.new(0.11), { BackgroundTransparency = 0.35 }):Play()
			end
			playScale(sc, 1.0, 0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end

		local function onPressDown()
			if not btn.Interactable then return end
			pressed = true
			local f, s, sc, _, _, off = getRefs()
			playScale(sc, 0.97, 0.07, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			if f then
				TweenService:Create(f, TweenInfo.new(0.07), { Position = UDim2.new(0.5, 0, 0.5, -off * 0.5 + 2) }):Play()
			end
			if s then
				TweenService:Create(s, TweenInfo.new(0.07), { BackgroundTransparency = 0.60 }):Play()
			end
		end

		local function onPressUp()
			if not pressed then return end
			pressed = false
			local f, s, sc, _, _, off = getRefs()
			if f then
				TweenService:Create(f, TweenInfo.new(0.11), { Position = UDim2.new(0.5, 0, 0.5, -off * 0.5) }):Play()
			end
			if s then
				TweenService:Create(s, TweenInfo.new(0.11), { BackgroundTransparency = 0.35 }):Play()
			end
			playScale(sc, if hovered and btn.Interactable then 1.03 else 1.0, 0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		end

		btn.MouseEnter:Connect(onHoverStart)
		btn.MouseLeave:Connect(onHoverEnd)
		btn.SelectionGained:Connect(onHoverStart)
		btn.SelectionLost:Connect(onHoverEnd)
		btn.MouseButton1Down:Connect(onPressDown)
		btn.MouseButton1Up:Connect(onPressUp)
		btn.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then onPressDown() end
		end)
		btn.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch then onPressUp() end
		end)
	end

	return face, title
end

function Style.setText(btn: TextButton, newText: string, newPrice: string?)
	local face = btn:FindFirstChild("AnimeFace")
	local content = face and face:FindFirstChild("ContentArea")
	local wrap = content and content:FindFirstChild("TextWrap")
	local title = (wrap and wrap:FindFirstChild("AnimeTitle")) or (face and face:FindFirstChild("AnimeTitle", true))
	local shadowLbl = wrap and wrap:FindFirstChild("TitleShadow")
	if title and title:IsA("TextLabel") then
		title.Text = newText
		btn.Text = ""
	else
		btn.Text = newText
	end
	if shadowLbl and shadowLbl:IsA("TextLabel") then
		shadowLbl.Text = newText
	end
	if newPrice ~= nil then
		local pill = content and content:FindFirstChild("PricePill")
		if pill then
			pill.Visible = newPrice ~= ""
			local pLbl = pill:FindFirstChild("PriceLabel")
			if pLbl and pLbl:IsA("TextLabel") then pLbl.Text = newPrice end
		end
		if wrap then
			wrap.Size = if newPrice ~= "" then UDim2.new(0.60, -6, 1, 0) else UDim2.fromScale(1, 1)
		end
	end
end

function Style.setColor(btn: TextButton, colorKey: string)
	local pal = getPalette(colorKey)
	btn:SetAttribute("AnimeColorKey", colorKey)
	local face = btn:FindFirstChild("AnimeFace")
	if not face then return end
	local sel = btn:GetAttribute("AnimeSelected")
	local bright = if sel == false then -0.38 else 0
	local grad = face:FindFirstChild("BgGradient")
	if grad then grad.Color = makeGradientSeq(pal, bright) end
	local inner = face:FindFirstChild("InnerHighlight")
	local st = inner and inner:FindFirstChild("InnerStroke")
	if st then st.Color = pal.inner end
	local outer = face:FindFirstChild("OuterBorder")
	if outer and outer:IsA("UIStroke") and sel ~= true then
		outer.Color = pal.border or Style.OUTER_BORDER
	end
end

-- Clear visual distinction for toggle/tab choices like NORMAL vs HARD
function Style.setSelected(btn: TextButton, isSelected: boolean)
	btn:SetAttribute("AnimeSelected", isSelected)
	local face = btn:FindFirstChild("AnimeFace")
	if not face then return end
	local key = btn:GetAttribute("AnimeColorKey") or "Blue"
	local pal = if btn.Interactable then getPalette(key) else Style.PALETTES.Disabled
	local grad = face:FindFirstChild("BgGradient")
	if grad then
		grad.Color = makeGradientSeq(pal, if isSelected then 0.06 else -0.42)
	end
	local outer = face:FindFirstChild("OuterBorder")
	if outer and outer:IsA("UIStroke") then
		outer.Color = if isSelected then Color3.fromRGB(255, 244, 168) else Color3.fromRGB(36, 42, 60)
		outer.Thickness = if isSelected then 2.5 else 1.6
	end
	local inner = face:FindFirstChild("InnerHighlight")
	local st = inner and inner:FindFirstChild("InnerStroke")
	if st then
		st.Transparency = if isSelected then 0.10 else 0.72
	end
	local title = face:FindFirstChild("AnimeTitle", true)
	if title and title:IsA("TextLabel") then
		title.TextTransparency = if isSelected then 0 else 0.28
	end
end

function Style.setEnabled(btn: TextButton, enabled: boolean)
	btn.Interactable = enabled
	local face = btn:FindFirstChild("AnimeFace")
	if not face then return end
	local key = btn:GetAttribute("AnimeColorKey") or "Blue"
	local pal = if enabled then getPalette(key) else Style.PALETTES.Disabled
	local grad = face:FindFirstChild("BgGradient")
	if grad then grad.Color = makeGradientSeq(pal, 0) end
	local inner = face:FindFirstChild("InnerHighlight")
	local st = inner and inner:FindFirstChild("InnerStroke")
	if st then st.Color = pal.inner end
	local title = face:FindFirstChild("AnimeTitle", true)
	if title and title:IsA("TextLabel") then
		title.TextTransparency = if enabled then 0 else 0.35
	end
end

function Style.openModal(target: GuiObject, scaleObj: UIScale, targetScale: number?, backdrop: Frame?)
	local finalScale = targetScale or 1
	target.Visible = true
	if backdrop then
		backdrop.Visible = true
		backdrop.BackgroundTransparency = 1
		TweenService:Create(backdrop, TweenInfo.new(0.22), { BackgroundTransparency = 0.45 }):Play()
	end
	if target:IsA("CanvasGroup") then
		target.GroupTransparency = 1
		TweenService:Create(target, TweenInfo.new(0.22), { GroupTransparency = 0 }):Play()
	end
	scaleObj.Scale = finalScale * 0.88
	local pop = TweenService:Create(scaleObj, TweenInfo.new(0.20, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = finalScale * 1.02 })
	pop:Play()
	pop.Completed:Once(function(st)
		if st == Enum.PlaybackState.Completed and scaleObj.Parent then
			TweenService:Create(scaleObj, TweenInfo.new(0.10, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut), { Scale = finalScale }):Play()
		end
	end)
end

function Style.closeModal(target: GuiObject, scaleObj: UIScale, targetScale: number?, backdrop: Frame?, onDone: (() -> ())?)
	local baseScale = targetScale or 1
	if backdrop then
		TweenService:Create(backdrop, TweenInfo.new(0.18), { BackgroundTransparency = 1 }):Play()
	end
	if target:IsA("CanvasGroup") then
		TweenService:Create(target, TweenInfo.new(0.18), { GroupTransparency = 1 }):Play()
	end
	local tw = TweenService:Create(scaleObj, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = baseScale * 0.90 })
	tw:Play()
	tw.Completed:Once(function(st)
		if st ~= Enum.PlaybackState.Completed then return end
		target.Visible = false
		if backdrop then backdrop.Visible = false end
		scaleObj.Scale = baseScale
		if onDone then onDone() end
	end)
end

return Style
