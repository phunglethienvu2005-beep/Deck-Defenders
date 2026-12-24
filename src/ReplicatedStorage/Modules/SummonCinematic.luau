-- Cosmic Awakening: one local flight per server-confirmed batch.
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
-- RARITY VISUAL PROFILES (Distinct Aura, Rings, Stars & Colors)
--------------------------------------------------------------------------------
local RARITY_STYLES = {
	Rare = {
		rank = 1,
		color = Color3.fromRGB(64, 196, 255),
		secondary = Color3.fromRGB(130, 235, 255),
		ringCount = 1,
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
		ringCount = 6,
		starCount = 18,
		auraScale = 1.40,
		burstPower = 0.95,
		lightBrightness = 4.6,
		soundPitch = 0.86,
	},
	Secret = {
		rank = 5,
		secret = true,
		color = Color3.fromRGB(255, 18, 38),
		secondary = Color3.fromRGB(255, 93, 83),
		tertiary = Color3.fromRGB(98, 0, 18),
		ringCount = 4,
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
-- Cosmic Awakening. Only local scenery is constructed here, never a clone of the lobby.
local WHITE = Color3.new(1,1,1)
local RAINBOW = {
	Color3.fromRGB(255,48,74), Color3.fromRGB(255,134,30), Color3.fromRGB(255,233,49),
	Color3.fromRGB(55,255,121), Color3.fromRGB(27,244,255), Color3.fromRGB(52,108,255), Color3.fromRGB(188,69,255),
}
local function smooth(x)
	x = math.clamp(x,0,1)
	return x*x*(3-2*x)
end

local function prop(parent, name, pos, size, color, alpha)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Position = name, size, pos
	makeInert(p)
	p.Material, p.Color, p.Transparency = Enum.Material.Neon, color, alpha or 0
	p.Parent = parent
	return p
end

local function socket(part, pos)
	local a = Instance.new("Attachment")
	a.Position = pos
	a.Parent = part
	return a
end

local function ribbon(parent, a, b, color, width)
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a,b
	beam.FaceCamera, beam.LightEmission, beam.LightInfluence = true,0.36,0
	beam.Width0, beam.Width1 = width,width
	beam.Color = ColorSequence.new(color)
	beam.Segments = 14
	beam.Parent = parent
	return beam
end

-- Four cubic arcs in the YZ plane. The local X axis points along the flight.
local function orbit(folder, color, width)
	local hub = prop(folder,"Wavefront",Vector3.zero,Vector3.one,color,1)
	local points, arcs = {}, {}
	for i=1,4 do
		points[i] = socket(hub,Vector3.zero)
	end
	for i=1,4 do
		arcs[i] = ribbon(hub,points[i],points[i%4+1],color,width)
		arcs[i].Segments = 36
		arcs[i].Enabled = false
	end
	local visible = false
	return function(cf, radius, opacity)
		if opacity <= 0 then
			if visible then for _,b in arcs do b.Enabled=false end end
			visible=false
			return
		end
		hub.CFrame=cf
		local stroke=NumberSequence.new(1-math.clamp(opacity,0,1))
		for i,b in arcs do
			local turn=CFrame.Angles((i-1)*math.pi/2,0,0)
			points[i].CFrame=turn*CFrame.new(0,radius,0)*CFrame.Angles(0,-math.pi/2,0)
			b.CurveSize0,b.CurveSize1=radius*0.552285,radius*0.552285
			b.Transparency=stroke
			b.Enabled=true
		end
		visible=true
	end
end

-- Client-local optical maps. Bake once, outside the render callback. Retain only
-- the finished images, shared by all x1 / x10 reveals (~1.5 MiB RGBA).
local glowTexture = "rbxassetid://8708637750" -- Workspace.VFX.Flames.Attachment.Glow
local starTexture = "rbxasset://textures/particles/sparkles_main.dds"
local maps = {}
local waiting = setmetatable({}, {__mode="k"})
local function bake(name, size, sample)
	local pixels = buffer.create(size*size*4)
	local function byte(v) return math.clamp(v*255+0.5,0,255) end
	for y=0,size-1 do
		for x=0,size-1 do
			local r,g,b,a=sample((x+0.5)*2/size-1,(y+0.5)*2/size-1)
			local i=(x+y*size)*4
			buffer.writeu8(pixels,i,byte(r))
			buffer.writeu8(pixels,i+1,byte(g))
			buffer.writeu8(pixels,i+2,byte(b))
			buffer.writeu8(pixels,i+3,byte(a))
		end
		if y%48==47 then task.wait() end
	end
	local dims=Vector2.new(size,size)
	local img=game:GetService("AssetService"):CreateEditableImage({Size=dims})
	if not img then return end
	img:WritePixelsBuffer(Vector2.zero,dims,pixels)
	maps[name]=img
	for label,key in waiting do
		if key==name then
			if label.Parent then
				label.ImageContent=Content.fromObject(img)
				if name=="planet" then label.Parent.Parent.Transparency=1 end
			end
			waiting[label]=nil
		end
	end
end

local function turbulence(x,y,z)
	local n,w=0,1
	for _=1,6 do
		n+=w*math.noise(x,y,z)
		x,y,z,w=x*2.08+7,y*2.08,z*2.08,w*0.53
	end
	return n
end

local function paintPlanet(x,y)
	x,y=x*1.22,y*1.22
	local r=math.sqrt(x*x+y*y)
	local sun=math.max(0,-0.8*x-0.6*y)
	if r>1 then
		return 0.26,0.76,1,math.exp(-23*(r-1))*(0.34+sun*0.64)
	end
	local z=math.sqrt(1-r*r)
	local light=math.clamp(0.45-0.74*x-0.61*y-0.2*z,0,1)
	local field=turbulence(x*4,y*4,z*4)
	local land=smooth((field-0.05)*17)
	local cloud=smooth((turbulence(x*8+field,y*13+2*x*x,z*9+8)-0.04)*1.98)
	local rim=(1-z)^3
	local glint=math.exp(-22*((x+0.53)^2+(y+0.39)^2))
	local red=(0.025+land*(0.16+field*0.23)+cloud+glint*0.7)*light
	local green=(0.26+land*0.31+cloud+glint*0.65)*light
	local blue=(0.67-land*0.38+cloud+glint*0.48)*light
	return red+0.022+rim*sun,green+0.044+rim*(0.4+sun),blue+0.14+rim,1
end

local function paintNebula(x,y)
	local n=turbulence(x*3,y*4,3.5)
	local band=y+x*0.33+0.28*n
	local gas=math.exp(-6*math.abs(band))*math.max(0,0.54+turbulence(x*8,y*9,18))
	local hot=gas^2
	local fade=smooth((1-math.max(math.abs(x),math.abs(y)))*4)
	return 0.12+gas*0.52+hot,0.08+gas*0.34+hot*0.68,0.48+gas*0.7,fade*(0.16+gas*0.82)
end

-- A single alpha mask has no arc endpoints. Its centreline is at 94% of
-- the half-width; the plane compensates for this padding at every radius.
local FLIGHT_RADIUS=0.94
-- Use the existing middle ring as the only source. Resample its radial
-- coordinate on copies so scaling their diameter cannot scale the stroke.
local function ringPose(u,t,i,count)
	local phase=t*3.8+i*math.pi*2/count
	local age=(u-(0.13+(i-1)*0.36/count))/0.5
	return 0.94+smooth(age)*5.7+0.12*math.sin(phase+i),age,phase
end

-- Measure the relative diameters at the matched Epic reference frame.
local function copyScale(i,count)
	local u=0.54
	local t=3.6+4.2*u
	local mid=(count+1)/2
	return ringPose(u,t,i,count)/ringPose(u,t,mid,count)
end

-- All copies reference the same texture. The master occupies the original
-- 512 square. The other UV windows only offset its radial coordinate.
local windows={
	[3]={{512,0,384},{0,0,512},{768,768,256}},
	[7]={{0,512,384},{384,512,384},{768,512,256},{0,0,512},
		{768,384,128},{512,384,128},{640,384,128}},
}

local function bakeFlightSheet()
	local dims=Vector2.new(1024,1024)
	local sheet=game:GetService("AssetService"):CreateEditableImage({Size=dims})
	if not sheet then return end
	for count,tiles in windows do
		for i,tile in tiles do
			local x,y,size=table.unpack(tile)
			if i==4 and count==7 then continue end
			local scale=copyScale(i,count)
			local padding=math.max(scale,0.42)
			local pixels=buffer.create(size*size*4)
			for row=0,size-1 do
				local v=(row+0.5)*2/size-1
				for col=0,size-1 do
					local u=(col+0.5)*2/size-1
					local d=math.abs(math.sqrt(u*u+v*v)*padding-scale*FLIGHT_RADIUS)
					local alpha=1-smooth((d-0.006)/0.017)
					buffer.writeu32(pixels,(row*size+col)*4,16777215+math.floor(alpha*255+0.5)*16777216)
				end
				if row%48==47 then task.wait() end
			end
			sheet:WritePixelsBuffer(Vector2.new(x,y),Vector2.new(size,size),pixels)
		end
	end
	maps.flightRing=sheet
end

local function bakeMaps()
	bake("flare",128,function(x,y)
		return 1,1,1,math.max(0,1-math.sqrt(x*x+y*y))^3
	end)
	bake("vortex",256,function(x,y)
		local r=math.sqrt(x*x+y*y)
		local a=math.atan2(y,x)
		local curl=turbulence(3*x,3*y,1.7)*0.09+0.027*math.sin(a*4+r*13)
		local d=math.abs(r-0.62+curl)
		return 1,1,1,(math.exp(-95*d)+0.66*math.exp(-14*d))*smooth((1-r)*8)
	end)
	-- A radial profile has no angular seam. Keep comet turbulence separate.
	bake("ring",384,function(x,y)
		local d=math.abs(math.sqrt(x*x+y*y)-0.62)
		return 1,1,1,math.exp(-3100*d*d)+0.46*math.exp(-31*d)
	end)
	bake("prism",384,function(x,y)
		local r=math.sqrt(x*x+y*y)
		local a=math.atan2(y,x)/(2*math.pi)%1*7
		local idx=math.floor(a)
		local c=RAINBOW[idx+1]:Lerp(RAINBOW[(idx+1)%7+1],a-idx)
		local d=math.abs(r-0.61)
		return c.R,c.G,c.B,math.exp(-3100*d*d)+0.46*math.exp(-31*d)
	end)
	bake("planet",384,paintPlanet)
	bake("nebula",384,paintNebula)
	bakeFlightSheet()
end
if RunService:IsClient() then
	task.defer(function()
		local ok,err=pcall(bakeMaps)
		if not ok then warn("[Summon] Using imported texture fallback",err) end
	end)
end

local function canvas(anchor,size)
	local gui=Instance.new("BillboardGui")
	gui.Size=UDim2.fromScale(size,size)
	gui.LightInfluence=0
	gui.Brightness=1.3
	gui.Parent=anchor
	return gui
end

local function sprite(gui,name,tint,w,h,opacity)
	local img=Instance.new("ImageLabel")
	img.Name=name
	img.AnchorPoint=Vector2.one*0.5
	img.Position=UDim2.fromScale(0.5,0.5)
	img.Size=UDim2.fromScale(w,h)
	img.BackgroundTransparency=1
	img.ImageColor3=tint
	img.ImageTransparency=1-opacity
	if maps[name] then
		img.ImageContent=Content.fromObject(maps[name])
	else
		waiting[img]=name
		if name=="flare" then img.Image=glowTexture end
	end
	img.Parent=gui
	return img
end

local function spectrumGradient(img,colors)
	local gradient=Instance.new("UIGradient")
	gradient.Color=colors
	gradient.Parent=img
	return gradient
end

local function spectrumOf(colors)
	local keys={}
	for i,c in colors do keys[i]=ColorSequenceKeypoint.new((i-1)/(#colors-1),c) end
	return ColorSequence.new(keys)
end

-- Only the travelling rings use this renderer. A single sheet in the
-- original YZ plane keeps perspective and depth, including at oblique angles.
local function makeFlightRings(space,style,palette)
	local count=#palette
	local mid=(count+1)/2
	local color=palette[mid]
	local plane=prop(space,"Wavefront",Vector3.zero,Vector3.one,color,1)
	local face=Instance.new("SurfaceGui")
	face.Name="FlightRing"
	face.Face=Enum.NormalId.Left
	face.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
	face.CanvasSize=Vector2.new(512,512)
	face.LightInfluence=0
	face.Enabled=false
	face.Parent=plane
	local rings={}
	local function install(i)
		local part=if i==mid then plane else plane:Clone()
		local surface=part.FlightRing
		local tint=if style==RARITY_STYLES.Epic then color else palette[i]
		part.Color=tint
		part.Parent=space
		local label=surface:FindFirstChild("flightRing") or surface.Frame.UIStroke
		local scale=copyScale(i,count)
		if label:IsA("ImageLabel") then
			local x,y,size=table.unpack(windows[count][i])
			label.ImageRectOffset=Vector2.new(x,y)
			label.ImageRectSize=Vector2.new(size,size)
			label.ImageColor3=tint
			scale=math.max(scale,0.42)
		else
			label.Color=tint
			label.Thickness=7/scale
		end
		rings[i]={plane=part,face=surface,image=label,scale=scale}
	end
	local function initialize()
		if maps.flightRing then
			sprite(face,"flightRing",color,1,1,1)
		else
			local circle=Instance.new("Frame")
			circle.AnchorPoint=Vector2.one*0.5
			circle.Position=UDim2.fromScale(0.5,0.5)
			circle.Size=UDim2.fromScale(FLIGHT_RADIUS,FLIGHT_RADIUS)
			circle.BackgroundTransparency=1
			circle.Parent=face
			Instance.new("UICorner",circle).CornerRadius=UDim.new(0.5,0)
			Instance.new("UIStroke",circle)
		end
		install(mid)
		for i=1,count do if i~=mid then install(i) end end
	end

	return function(u,t,pos)
		if u<=0.13 then return end
		if not rings[mid] then initialize() end
		local radius,age,phase=ringPose(u,t,mid,count)
		local opacity=if age>0 and age<1 then math.sin(age*math.pi)^0.7*(0.9+0.1*math.sin(phase*2))*(1-smooth((u-0.76)/0.13)) else 0
		for i,ring in rings do
			ring.face.Enabled=opacity>0
			if opacity<=0 then continue end
			local _,offset,angle=ringPose(u,t,i,count)
			local v=Vector3.new(0,math.cos(angle),math.sin(angle))
			local location=pos-Vector3.new(11.5*offset,offset*0.8,0)+v*0.22
			local cf=CFrame.new(location)*CFrame.Angles(angle,0,0.16)
			local scale=ring.scale
			local size=2*radius*scale/FLIGHT_RADIUS
			ring.plane.Size=Vector3.new(0.01,size,size)
			ring.plane.CFrame=cf*CFrame.new(0.005,0,0)
			if ring.image:IsA("ImageLabel") then ring.image.ImageTransparency=1-opacity else ring.image.Transparency=1-opacity end
		end
	end
end

local function buildCosmos(parent, center, style, camera, flash, mood, blur)
	local folder=Instance.new("Folder")
	folder.Name="CosmicAwakening"
	folder.Parent=parent
	local space=Instance.new("Folder")
	space.Name="DeepSpace"
	space.Parent=folder
	local V=Vector3.new
	local origin=center+V(0,1800,0)
	local planetPos=origin+V(224,12,-12)
	local palette=if style.rainbow then RAINBOW else {style.color,style.secondary,style.color}
	local spectrum=spectrumOf(palette)
	-- Emission is seeded once, in depth layers. No per-star render callbacks.
	local midnight=Color3.fromRGB(3,3,15)
	for _,axis in {Vector3.xAxis,Vector3.yAxis,Vector3.zAxis} do
		for _,sign in {-1,1} do
			prop(space,"Horizon",origin+axis*sign*410,Vector3.one*824-axis*823,midnight)
		end
	end
	local function dust(pos,size,n,texture,color,diam,alpha)
		local plane=prop(space,"Starfield",pos,size,WHITE,1)
		local e=Instance.new("ParticleEmitter")
		e.Texture=texture
		e.Color=ColorSequence.new(color)
		e.Size=NumberSequence.new(diam)
		e.Transparency=NumberSequence.new(alpha)
		e.LightEmission=0.85
		e.LightInfluence=0
		e.Lifetime=NumberRange.new(15)
		e.Speed=NumberRange.new(0)
		e.Rotation=NumberRange.new(-180,180)
		e.Rate=0
		e.Parent=plane
		e:Emit(n)
	end
	for i=1,4 do
		dust(origin+V(90,0,-75*i),V(590,380,65),490,"rbxasset://textures/particles/sparkles_main.dds",WHITE,0.56*i,0.05)
		dust(origin+V(240+i*32,0,0),V(30,320,480),430,"rbxasset://textures/particles/sparkles_main.dds",Color3.fromRGB(172,205,255),1.8,0.04)
	end
	-- Overlapping star nurseries at different depths produce parallax on the turn.
	for i,delta in {V(-15,4,-210),V(132,42,-255),V(314,-18,-115),V(349,16,48)} do
		local anchor=prop(space,"Nebula",origin+delta,Vector3.one,WHITE,1)
		local gas=sprite(canvas(anchor,390),"nebula",if i%2==0 then Color3.fromRGB(118,211,255) else WHITE,1,1,0.96)
		gas.Rotation=i*79
	end
	for i=1,3 do
		local pos=origin+V(48*i,(-1)^i*32,-52-i*14)
		dust(pos,V(260,136,44),125,starTexture,Color3.fromRGB(185,216,255),0.78,0.16)
		local wisps=prop(space,"NearDust",pos,Vector3.one,WHITE,1)
		local gas=sprite(canvas(wisps,173),"nebula",Color3.fromRGB(124,131,245),1,1,0.24)
		gas.Rotation=43*i
	end
	local world=prop(space,"Aster",planetPos,Vector3.one,WHITE,1)
	local globe=canvas(world,74)
	globe.Brightness=1
	sprite(globe,"flare",Color3.fromRGB(44,146,255),1.8,1.8,0.8)
	sprite(globe,"planet",WHITE,1,1,1)
	if not maps.planet then
		world.Shape=Enum.PartType.Ball
		world.Material=Enum.Material.SmoothPlastic
		world.Color=Color3.fromRGB(26,84,172)
		world.Size=Vector3.one*60
		world.Transparency=0
	end
	local limb=socket(world,V(-14,18,19))
	local sunrise=canvas(limb,42)
	sprite(sunrise,"flare",Color3.fromRGB(141,217,255),1,1,0.83)
	sprite(sunrise,"flare",WHITE,1.6,0.032,1)
	local core=prop(space,"Comet",origin,Vector3.one,WHITE,1)
	local optics=canvas(core,10)
	optics.Brightness=1.48
	local glow=sprite(optics,"flare",if style.rainbow then WHITE else style.color,1.6,1.6,1)
	if style.rainbow then spectrumGradient(glow,spectrum) end
	local coils={}
	for i=1,3 do
		local coil=sprite(optics,"vortex",if style.rainbow then WHITE else palette[i],1,1,0.88)
		if style.rainbow then spectrumGradient(coil,spectrum) end
		coils[i]=coil
	end
	sprite(optics,"flare",style.secondary,0.86,0.86,0.64)
	sprite(optics,"flare",WHITE,0.48,0.48,0.67)
	sprite(optics,"flare",WHITE,0.24,0.24,1)
	local flare=sprite(optics,"flare",WHITE,2.6,0.048,1)
	local streak=sprite(optics,"flare",style.secondary,2.1,0.15,0.75)
	local star=Instance.new("PointLight")
	star.Color,star.Range,star.Parent=style.secondary,21,core
	local sparks=Instance.new("ParticleEmitter")
	sparks.Texture="rbxasset://textures/particles/sparkles_main.dds"
	sparks.Speed=NumberRange.new(2,6)
	sparks.Lifetime=NumberRange.new(0.35,0.8)
	sparks.SpreadAngle=Vector2.new(180,180)
	sparks.Color=spectrum
	sparks.LightEmission=1
	sparks.Rate=64
	sparks.Size=NumberSequence.new(0.54,0)
	sparks.Parent=core
	local streams,lines={},{}
	local updateRings=makeFlightRings(space,style,palette)
	for i,c in palette do
		local a,b=socket(core,Vector3.zero),socket(core,Vector3.zero)
		local beam=ribbon(core,a,b,c,0.16)
		beam.Segments=48
		beam.LightEmission=0.96
		beam.Transparency=NumberSequence.new(0.04,0.9)
		beam.Width1=0
		beam.Enabled=false
		local trail=Instance.new("Trail")
		trail.Attachment0,trail.Attachment1=a,socket(core,Vector3.zero)
		trail.Lifetime=0.95
		trail.Texture=glowTexture
		trail.WidthScale=NumberSequence.new(1,0)
		trail.Color=if style.rainbow then spectrum else ColorSequence.new(c,style.secondary)
		trail.Transparency=NumberSequence.new(0.16,1)
		trail.LightEmission=0.88
		trail.FaceCamera=true
		trail.Enabled=false
		trail.Parent=core
		streams[i]={beam=beam,trail=trail}
	end
	local charge=orbit(space,style.secondary,0.17)
	for i=1,30 do
		local a=socket(core,Vector3.zero)
		local b=socket(core,Vector3.zero)
		local line=ribbon(core,a,b,if i%3==0 then style.secondary else WHITE,0.055)
		line.Width1=0
		lines[i]=line
	end
	local column=prop(folder,"Arrival",center,Vector3.one,WHITE,1)
	local shafts={}
	for i=1,11 do
		local b=ribbon(column,socket(column,V(0,0,0)),socket(column,V(0,70,0)),if i==1 then WHITE else palette[(i-2)%#palette+1],1)
		b.Segments=28
		b.LightEmission=0.86
		b.Width0=if i==1 then 0.14 elseif i<=3 then i*0.66 else 0.074
		b.Width1=b.Width0*(if i>3 then 0.05 else 0.72)
		b.Enabled=false
		shafts[i]=b
	end
	local shaftGui=canvas(socket(column,V(0,7,0)),36)
	local shaftGlow=sprite(shaftGui,"flare",if style.rainbow then WHITE else style.color,0.45,2.3,0)
	if style.rainbow then spectrumGradient(shaftGlow,spectrum) end
	local shaftCore=sprite(shaftGui,"flare",WHITE,0.061,2.1,0)
	local shock=sprite(shaftGui,"vortex",style.secondary,0.38,0.94,0)
	local crown=canvas(socket(column,V(0,1.4,0)),17)
	local bloom=sprite(crown,"flare",style.color,1.5,1.5,0)
	local flashRay=sprite(crown,"flare",WHITE,2,0.1,0)
	local beacon=Instance.new("PointLight")
	beacon.Color,beacon.Range,beacon.Brightness=style.color,22,0
	beacon.Parent=socket(column,V(0,1,0))
	local shower=sparks:Clone()
	shower.Rate=0
	shower.Texture=starTexture
	shower.Size=NumberSequence.new(0.67,0)
	shower.Speed=NumberRange.new(8,17)
	shower.SpreadAngle=Vector2.new(70,70)
	shower.Lifetime=NumberRange.new(0.55,1.1)
	shower.Parent=beacon.Parent
	local landed=false
	local waves={orbit(folder,style.color,0.22),orbit(folder,WHITE,0.10),orbit(folder,style.secondary,0.12)}
	-- The same comet and its original trails cross the atmosphere. Keep the
	-- subject in front of the sign, using the surveyed approach above the stairs.

	local helices={}
	for i=1,4 do
		local pivot=prop(folder,"RisingSpiral",center,Vector3.one,WHITE,1)
		local previous
		local arcs={}
		for j=0,9 do
			local angle=j*math.pi/2
			local dir=V(math.cos(angle),0,math.sin(angle))
			local radius=2.35-j*0.14
			local node=socket(pivot,dir*radius+V(0,0.18+j*1.28,0))
			node.Axis=V(-dir.Z,0.81/radius,dir.X).Unit
			if previous then
				local arc=ribbon(pivot,previous,node,palette[(j+i-2)%#palette+1],0.125)
				arc.CurveSize0,arc.CurveSize1=(radius+0.25)*0.55,(radius+0.13)*0.55
				arc.LightEmission=0.76
				arc.Segments=8
				arc.Enabled=false
				arcs[j]=arc
			end
			previous=node
		end
		helices[i]={pivot=pivot,arcs=arcs}
	end
	local motes={}
	for i=1,18 do
		local node=socket(column,Vector3.zero)
		local g=canvas(node,0.92)
		g.Brightness=2
		sprite(g,"flare",palette[(i-1)%#palette+1],1,1,1)
		sprite(g,"flare",WHITE,0.36,0.48,1)
		g.Enabled=false
		motes[i]={node=node,gui=g}
	end
	local function path(u)
		return origin+V(203*(0.32*u+0.68*u*u),11*u+4*math.sin(math.pi*u),-11*u)
	end
	local function update(t)
		local aim,eye,fov
		if t<7.8 then
			local q=smooth((t-1.35)/2.25)
			local u=math.clamp((t-3.6)/4.2,0,1)
			local follow=smooth((t-3.05)/1.48)
			local approach=smooth((u-0.69)/0.31)
			local framing=smooth((u-0.34)/0.34)*(1-smooth((u-0.77)/0.2))
			local pos=path(u)
			local d=0.48+q*2.1+math.sin(t*9)*0.09-follow*0.65
			core.Position=pos
			local diameter=4.5+d*3.35
			optics.Size=UDim2.fromScale(diameter,diameter)
			flare.Rotation=4*math.sin(t*2)
			streak.Rotation=flare.Rotation
			for i,coil in coils do
				local size=(0.26+i*0.105+0.035*math.sin(t*6+i))*(1-follow*0.55)
				coil.Size=UDim2.fromScale(size,size)
				coil.Rotation=i*47+t*(if i==2 then -86 else 63)
			end
			star.Brightness=2+q*7
			eye=pos+V(0,0,29-12*smooth(t/3.4)):Lerp(V(-28+approach*12-7*framing,3-2*framing,14-approach*10),follow)
			aim=pos+V(3.7,0.8-1.5*framing,-1.55)*follow
			fov=46-10*q+follow*19-approach*9
			charge(CFrame.lookAt(pos,eye)*CFrame.Angles(0,math.pi/2,0),1+smooth((t-2.6)/1.4)*12,q*(1-smooth((t-3.4)/0.6)))
			for i,s in streams do
				local angle=t*3.8+i*math.pi*2/#streams
				local v=V(0,math.cos(angle),math.sin(angle))
				local a=s.beam.Attachment0
				a.Position=v*0.61
				s.trail.Attachment1.Position=v*2.05
				s.trail.Enabled=u>0
				s.beam.Enabled=u>0
				s.beam.Attachment1.Position=V(-math.min(58,u*170),0,0)+v*4
				a.Axis=(-Vector3.xAxis+v*0.84).Unit
				s.beam.Attachment1.Axis=(-Vector3.xAxis+v*0.44).Unit
				s.beam.CurveSize0,s.beam.CurveSize1=12*follow,24*follow
			end
			updateRings(u,t,pos)
			for i,line in lines do
				local a=i*2.39996
				local k=(i*0.618+t*(0.6+follow*1.4))%1
				local radial=V(0,math.cos(a),math.sin(a))
				local p=V(math.cos(a),math.sin(a),0)*((1-k)*10+1)
				local offset=p:Lerp(radial*(6+i%10)+V(17-k*44,0,0),follow)
				line.Attachment0.Position=offset
				line.Attachment1.Position=offset+p.Unit:Lerp(-Vector3.xAxis,follow)*(0.32+follow*6)
				line.Transparency=NumberSequence.new(1-math.sin(k*math.pi)*0.68)
			end
		else
			local k=smooth((t-7.8)/3.7)
			local dive=math.clamp((t-7.8)/1.68,0,1)
			local altitude=1-smooth(dive^1.65)
			local strike=smooth((t-9.36)/0.15)*(1-smooth((t-10.05)/0.77))
			local gather=smooth((t-10.79)/0.66)
			local shake=math.exp(-math.abs(t-9.52)*14)*0.14
			local comet=center+V(-3*altitude,0.48+altitude*14,-10*altitude)
			eye=center+V(7*(1-k),3.4+26*(1-k)^2+6*altitude,-15-13*(1-k)-3*math.sin(math.pi*k))+V(math.sin(71*t),math.cos(67*t),0)*shake
			aim=center+V(-3*altitude,2+10*altitude,-10*altitude)
			fov=54-20*k
			if space.Parent then
				core.Parent=folder
				for _,s in streams do
					s.trail:Clear()
					s.beam.Enabled=false
				end
				space:Destroy()
			end
			core.Position=comet
			for i,s in streams do
				local a=t*3+i*2*math.pi/#streams
				local offset=V(math.cos(a),0,math.sin(a))
				s.beam.Attachment0.Position=offset*0.61
				s.trail.Attachment1.Position=offset*2.05
				s.trail.Enabled=dive<1
			end
			optics.Enabled=dive<1
			star.Brightness=if dive<1 then 3 else 0
			sparks.Enabled=dive<1
			for i,h in helices do
				h.pivot.CFrame=CFrame.new(center)*CFrame.Angles(0,t*4+i*math.pi/2,0)
				for j,arc in h.arcs do
					local alpha=strike*smooth((t-9.42-j*0.035)/0.18)*(1-j*0.064)
					arc.Enabled=alpha>0
					if arc.Enabled then arc.Transparency=NumberSequence.new(1-alpha) end
				end
			end
			for i,m in motes do
				local a=i*2.4+t*2.8
				local radius=(3+i%5*0.45)*(1-gather)
				m.gui.Enabled=t>10.76
				m.node.Position=V(math.cos(a)*radius,2.1+math.sin(i*3.7)*radius*0.49,math.sin(a)*radius)
			end
			for i,b in shafts do
				b.Enabled=strike>0
				if i>3 then
					local a=i*math.pi/4+t*3
					local v=V(math.cos(a),0,math.sin(a))
					b.Attachment0.Position=v*1.7
					b.Attachment1.Position=v*4+V(0,30,0)
					b.Attachment0.Axis=(Vector3.yAxis+v:Cross(Vector3.yAxis)*0.95).Unit
					b.Attachment1.Axis=(Vector3.yAxis-v*0.78).Unit
					b.CurveSize0,b.CurveSize1=9,12
				end
				b.Transparency=NumberSequence.new(1-strike*(if i==3 then 0.13 elseif i==2 then 0.32 elseif i==1 then 0.62 else 0.94))
			end
			shaftGlow.ImageTransparency=1-strike
			shaftCore.ImageTransparency=1-strike
			shock.ImageTransparency=1-0.72*strike
			shock.Rotation=4*math.sin(t*5)
			bloom.ImageTransparency=1-math.max(strike,gather*0.84)
			flashRay.ImageTransparency=1-strike^2
			beacon.Brightness=strike*4+gather*2
			shower.Rate=math.floor(115*strike*(1-smooth((t-9.85)/0.52)))
			if not landed and t>=9.48 then
				landed=true
				shower:Emit(72)
			end
			for i,w in waves do
				local age=(t-9.36-i*0.12)/1.6
				w(CFrame.new(center+V(0,0.19+i*0.12,0))*CFrame.Angles(0,t*2,math.pi/2),1+smooth(age)*9,if age>0 and age<1 then math.sin(age*math.pi) else 0)
			end
		end
		local entry=smooth((t-7.57)/0.2)*(1-smooth((t-7.84)/0.31))
		local impact=math.exp(-math.abs(t-9.5)*15)
		blur.Size=entry*6+impact*3
		flash.BackgroundColor3=if t<1 then midnight else style.secondary:Lerp(WHITE,0.52)
		flash.BackgroundTransparency=1-math.max(1-smooth(t/0.85),entry,0.22*impact,0.25*math.exp(-math.abs(t-3.59)*11))
		mood.Contrast=0.10
		mood.Brightness=-0.18*smooth((t-7.6)/0.7)
		mood.Saturation=-0.32*smooth((t-7.6)/0.7)
		camera.CFrame=CFrame.lookAt(eye,aim)
		camera.Focus=CFrame.new(aim)
		camera.FieldOfView=fov
	end
	return {folder=folder,update=update}
end

--------------------------------------------------------------------------------
-- All layers are behind the rig. The dark outer falloff masks the pink lobby
-- locally without changing the stage or the player's lighting settings.
local function buildRarityAura(parent, auraPos, style, height)
	local folder=Instance.new("Folder")
	folder.Name="RarityRevealAura"
	folder.Parent=parent
	local anchor=prop(folder,"AuraAnchor",auraPos,Vector3.one,WHITE,1)
	local gui=canvas(anchor,height*2.5)
	local colors=if style.rainbow then RAINBOW else {style.color,style.secondary,style.color}
	local spectrum=spectrumOf(colors)
	sprite(gui,"flare",Color3.fromRGB(3,4,22),4.5,4.5,1)
	sprite(gui,"flare",Color3.fromRGB(7,4,22),3.5,3.5,1)
	local halo=sprite(gui,"flare",if style.rainbow then WHITE else style.color,1,1,1)
	if style.rainbow then spectrumGradient(halo,spectrum) halo.ImageTransparency=0.54 end
	local swirls={}
	for i=1,style.ringCount+1 do
		local layer=sprite(gui,if style.rainbow then "prism" else "ring",if style.rainbow then WHITE else colors[(i-1)%#colors+1],1,1,0.8)

		swirls[i]=layer
	end
	local glints={}
	for i=1,style.starCount do
		local glint=sprite(gui,"flare",colors[(i-1)%#colors+1],0.04,0.04,1)
		glints[i]=glint
	end
	local wave=sprite(gui,"ring",style.secondary,1,1,1)
	local particles=Instance.new("ParticleEmitter")
	particles.Texture=starTexture
	particles.Color=spectrum
	particles.LightEmission=0.94
	particles.LightInfluence=0
	particles.Size=NumberSequence.new(0.48,0)
	particles.Lifetime=NumberRange.new(0.72,1.55)
	particles.SpreadAngle=Vector2.new(180,180)
	particles.Speed=NumberRange.new(height*0.38,height*0.83)
	particles.Acceleration=Vector3.new(0,3,0)
	particles.Rate=style.starCount*3
	particles.Parent=socket(anchor,Vector3.new(0,0,0.6))
	particles:Emit(46)
	local key=Instance.new("PointLight")
	key.Color=Color3.fromRGB(255,243,228)
	key.Range=height*2.2
	key.Brightness=0.55
	key.Parent=socket(anchor,Vector3.new(height*0.56,height*0.39,-height*0.89))
	local ground=prop(folder,"Contact",auraPos-Vector3.new(0,height*0.52-0.055,0.85),Vector3.new(height,0.04,height),WHITE,1)
	local floor=Instance.new("SurfaceGui")
	floor.Face=Enum.NormalId.Top
	floor.LightInfluence=0
	floor.Parent=ground
	sprite(floor,"flare",Color3.new(0,0,0),1.1,0.88,0.95)
	sprite(floor,"flare",Color3.new(0,0,0),0.83,0.62,0.9)
	local light=Instance.new("PointLight")
	light.Range=height*1.65
	light.Color=style.color
	light.Parent=anchor
	local function update(t)
		local pulse=math.sin(t*3.4)*0.045
		local pop=smooth((t-0.18)/0.86)
		light.Brightness=style.lightBrightness*(0.16+pulse)
		if style.rainbow then light.Color=Color3.fromHSV(t*0.23%1,0.7,1) end
		halo.Size=UDim2.fromScale(1.23+pulse,1.23+pulse)
		wave.Size=UDim2.fromScale(0.25+pop*1.35,0.25+pop*1.35)
		wave.ImageTransparency=pop
		for i,g in glints do
			local age=(i*0.618+t*0.56)%1
			local a=i*2.4+t*0.21
			local radius=0.13+0.23*age
			g.Position=UDim2.fromScale(0.5+radius*math.cos(a),0.5+radius*math.sin(a)-age*0.07)
			g.ImageTransparency=1-math.sin(age*math.pi)
			g.Size=UDim2.fromScale(0.013+0.033*age,0.023+0.055*age)
		end
		for i,layer in swirls do
			local scale=(0.59+i*0.071+pulse)*(0.48+0.52*smooth(t/0.5))
			layer.Size=UDim2.fromScale(scale,scale)
			layer.Rotation=if style.rainbow then i*2+t*16+math.sin(t*2+i)*4 else i*53+t*(if i%2==0 then -26 else 32)
			layer.ImageTransparency=if style.rainbow then 0.12+i*0.055 else 0.28+i*0.075
		end
	end
	update(0)
	return {folder=folder,update=update}
end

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
	screen.ClipToDeviceSafeArea = false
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

	local blur=Instance.new("BlurEffect")
	blur.Name="DeckSummonVelocity"
	blur.Size=0
	blur.Parent=camera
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

		blur:Destroy()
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
		flashOverlay.Size = UDim2.fromScale(1.3, 1)
		flashOverlay.Position = UDim2.fromScale(-0.15,0)
		flashOverlay.BackgroundColor3 = Color3.new(1, 1, 1)
		flashOverlay.BackgroundTransparency = 1
		flashOverlay.BorderSizePixel = 0
		flashOverlay.ZIndex = 30
		flashOverlay.Parent = root
		local bars = {}
		for i=1,2 do
			local bar=Instance.new("Frame")
			bar.BackgroundColor3=Color3.new()
			bar.BorderSizePixel=0
			bar.Position=UDim2.fromScale(-0.15,i-1)
			bar.AnchorPoint=Vector2.new(0,i-1)
			bar.ZIndex=4
			bar.Size=UDim2.fromScale(1,0)
			bar.Parent=root
			bars[i]=bar
		end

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
		slotsRow.Size = UDim2.fromScale(0.96, 0.54)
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
			miniName.Text = "?"
			miniName.Size = UDim2.fromScale(0.9,0.68)
			miniName.Position = UDim2.fromScale(0.5,0.85)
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
		infoPanel.Size = UDim2.fromScale(0.278, 0.52)
		infoPanel.BackgroundTransparency = 1
		infoPanel.Visible = false
		infoPanel.ZIndex = 10
		infoPanel.Parent = root
		local shade=Instance.new("Frame")
		shade.Name="Readability"
		shade.BackgroundColor3=Color3.fromRGB(6,8,24)
		shade.BorderSizePixel=0
		shade.Size=UDim2.fromScale(2.06,2.1)
		shade.Position=UDim2.fromScale(-0.8,-0.5)
		shade.ZIndex=9
		shade.Parent=infoPanel
		local falloff=Instance.new("UIGradient")
		falloff.Transparency=NumberSequence.new({
			NumberSequenceKeypoint.new(0,0.2),NumberSequenceKeypoint.new(0.64,0.43),NumberSequenceKeypoint.new(1,1)
		})
		falloff.Parent=shade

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
		statusBadge.Position = UDim2.fromScale(0.54, 0.12)
		statusBadge.Size = UDim2.fromScale(0.46, 0.78)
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
    rarityRow.Visible, statsHolder.Visible, tagsLabel.Visible = false, false, false
    shade.Visible, divider.Visible = false, false
		addTextStroke(tagsLabel, Color3.fromRGB(8, 8, 14), 2.0)

		-- 3) BOTTOM CONTROLS: (Click anywhere to continue) + Rotate Left/Right + Skip All
		local promptLabel = Instance.new("TextLabel")
		promptLabel.Name = "ContinuePrompt"
		promptLabel.AnchorPoint = Vector2.new(0.5, 1)
		promptLabel.Position = UDim2.fromScale(0.5, 0.911)
		promptLabel.Size = UDim2.fromScale(0.38, 0.04)
		promptLabel.BackgroundTransparency = 1
		promptLabel.Font = Enum.Font.FredokaOne
		promptLabel.Text = if UserInputService.TouchEnabled then "Tap to continue" else "Click to continue"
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
		local openingDuration = 11.5
		local silhouette, revealStart, infoMotion
		local batchHeight,batchWidth=3.6,2
		local templates=ReplicatedStorage:FindFirstChild("Towers")
		for _,entry in entries do
			local model=templates and templates:FindFirstChild(entry.id)
			if model and model:IsA("Model") then
				local _,size=model:GetBoundingBox()
				batchHeight=math.max(batchHeight,size.Y)
				batchWidth=math.max(batchWidth,size.X,size.Z)
			end
		end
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

		local function presentUnit(index)
			clearCurrentUnit()
			currentIndex = index
			revealElapsed = 0
			userYaw = 0
			advanceCooldown = 0.65
			silhouette=nil
			if not revealStart then revealStart=camera.CFrame end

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
				silhouette=Instance.new("Highlight")
				silhouette.Adornee=rig
				silhouette.FillColor=Color3.fromRGB(10,6,29)
				silhouette.FillTransparency=0
				silhouette.OutlineColor=style.secondary
				silhouette.DepthMode=Enum.HighlightDepthMode.Occluded
				silhouette.Parent=rig
				-- Auto-frame camera distance from BoundingBox (head-to-toe clearly visible!)
				local fovRad = math.rad(34)
				local safeH = batchHeight
				local aspect=camera.ViewportSize.X/math.max(1,camera.ViewportSize.Y)
				currentCamDist = math.max(safeH/(if #entries>1 then 0.605 else 0.68),batchWidth/(aspect*0.48))*0.5/math.tan(fovRad*0.5)
				currentFocusY = safeH * 0.52

				-- Update DepthOfField so character is razor-sharp and Lobby background is softly blurred!
				dof.Enabled = true
				dof.FocusDistance = currentCamDist
				dof.InFocusRadius = math.max(boxSize.Z * 2.5, 5.5)
				dof.FarIntensity = 0.78

				-- Spawn Rarity Aura strictly BEHIND the character (+Z side)
				local auraPos = center + Vector3.new(0, safeH * 0.52, 0.85)
				currentAura = buildRarityAura(stage, auraPos, style, safeH)
			end

			-- Update Left-Side Unit Info with 100% REAL UnitLoadout data
			nameLabel.Text = info.name
			rarityLabel.Text = string.upper(info.rarity)
			rarityLabel.TextColor3 = style.color
			divider.BackgroundColor3 = style.color
			CrystalTheme.applyRarityGradient(rarityLabel, info.rarity)
			CrystalTheme.applyRarityGradient(divider, info.rarity)

			local detailStr = entry.detail or ""
			local isNew = (detailStr == "NEW")
			statusBadge.Text = detailStr
			if isNew then
				statusBadge.Position=UDim2.fromScale(0.54,0.12)
				statusBadge.Size=UDim2.fromScale(0.46,0.78)
			else
				statusBadge.Position=UDim2.fromScale(0,0.99)
				statusBadge.Size=UDim2.fromScale(1,0.65)
			end
			statsHolder.Position=UDim2.fromScale(0,if isNew then 0.34 else 0.405)
			statsHolder.Size=UDim2.fromScale(1,if isNew then 0.48 else 0.42)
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

			infoPanel.Visible=false
			if infoMotion then infoMotion:Cancel() end
			infoPanel.Position=UDim2.fromScale(0.018,0.24)
			infoMotion=TweenService:Create(infoPanel,TweenInfo.new(0.34,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Position=UDim2.fromScale(0.045,0.24)})
			table.insert(tweens,infoMotion)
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
						sf.nameLbl.Size=UDim2.fromScale(0.94,0.24)
						sf.nameLbl.Position=UDim2.fromScale(0.5,0.98)
						sf.nameLbl.Text=u.name
							sf.nameLbl.TextColor3 = st.secondary
							sf.newTag.Visible = false
							populateSlotViewport(sf.vp, e.id)
						end
					end
				end
			end

			-- Visual reveal flash only (no reveal/burst/thunder/climax audio for any rarity)
			triggerFlash(style.secondary, 0.16 + style.burstPower * 0.15, if info.rarity == "Secret" then 0.55 else 0.38)
		end

		local function showUnitAt(index)
			local success, reason = pcall(presentUnit, index)
			if not success then
				warn("[SummonCinematic] Reveal failed:", reason)
				cleanup(true)
			end
		end

		local function enterRevealPhase()
			if phase == "Reveal" then return end
			phase = "Reveal"
			stopSummonSounds()
			for _,bar in bars do bar.Size=UDim2.fromScale(1,0) end
			if portalObj and portalObj.folder and portalObj.folder.Parent then
				portalObj.folder:Destroy()
				portalObj = nil
			end
			blur.Size=0
			colorMood.Saturation=0
			colorMood.Brightness = -0.065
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
					for _,bar in bars do bar.Size=UDim2.fromScale(1,0) end
					blur.Size=0
					colorMood.Saturation=0
					colorMood.Brightness = -0.065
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
			portalObj = buildCosmos(stage,center,topStyle,camera,flashOverlay,colorMood,blur)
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
				for _,bar in bars do bar.Size=UDim2.fromScale(1.3,0.072*smooth(openingElapsed/0.75)*(1-smooth((openingElapsed-10.6)/0.9))) end
				portalObj.update(openingElapsed)
				if openingElapsed>=openingDuration then enterRevealPhase() end
				return
			end

			-- CHARACTER REVEAL PHASE
			revealElapsed += dt
			if advanceCooldown > 0 then advanceCooldown = math.max(0, advanceCooldown - dt) end
			if silhouette then
				silhouette.FillTransparency=smooth((revealElapsed-0.24)/0.48)
				silhouette.OutlineTransparency=0.08+0.39*smooth((revealElapsed-0.54)/0.53)
			end
			if revealElapsed>=0.32 and not infoPanel.Visible then
				infoPanel.Visible=true
				infoMotion:Play()
			end
			if #entries>1 and revealElapsed>=1.42 then
				advance()
				return
			end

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

			if currentAura then currentAura.update(revealElapsed) end

			-- Gentle pulse on "(Click anywhere to continue)"
			promptLabel.TextTransparency = 0.12 + 0.28 * math.abs(math.sin(revealElapsed * 2.6))

			-- Front-facing portrait camera auto-framed to unit BoundingBox (NEVER clips behind pink backdrop!)
			local focus = center + Vector3.yAxis * currentFocusY
			local push=1.095-0.078*smooth(revealElapsed/1.65)
			local camPos=focus+Vector3.new(0,0.25,-currentCamDist*push)
			local blend=if skipOpening or currentIndex>1 then 1 else smooth(revealElapsed/0.56)
			camera.CFrame=revealStart:Lerp(CFrame.lookAt(camPos,focus),blend)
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
