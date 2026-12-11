local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterPack = game:GetService("StarterPack")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")
local StatsService = game:GetService("Stats")
local VirtualInputManager = pcall(function() return game:GetService("VirtualInputManager") end) and game:GetService("VirtualInputManager") or nil

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local SETTINGS_FILE = "AveryHubConfig.json"
local SavedSettings = {}

local function LoadSettings()
	if isfile and readfile and isfile(SETTINGS_FILE) then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(readfile(SETTINGS_FILE))
		end)
		if ok and type(decoded) == "table" then
			SavedSettings = decoded
		end
	end
end

local function SaveSettings()
	if writefile then
		pcall(function()
			writefile(SETTINGS_FILE, HttpService:JSONEncode(SavedSettings))
		end)
	end
end

LoadSettings()

-- Auto-save for toggles is OFF by default until explicitly enabled in GUI -> Auto-Save Settings
local autoSaveToggles = (SavedSettings["AutoSaveToggles"] == true)

local function FormatNumber(n)
	local num = tonumber(n)
	if not num then return tostring(n or 0) end
	local formatted = tostring(math.floor(num))
	while true do
		local nextStr, k = string.gsub(formatted, "^(-?%d+)(%d%d%d)", "%1,%2")
		formatted = nextStr
		if k == 0 then break end
	end
	return formatted
end

local Theme = {
	Background = Color3.fromRGB(11, 13, 22),
	Card = Color3.fromRGB(20, 24, 38),
	CardHover = Color3.fromRGB(28, 34, 54),
	SideBar = Color3.fromRGB(8, 10, 17),
	Accent = Color3.fromRGB(0, 210, 255),
	TextColor = Color3.fromRGB(248, 250, 255),
	MutedText = Color3.fromRGB(162, 172, 200),
	Alert = Color3.fromRGB(255, 78, 96),
	Success = Color3.fromRGB(16, 225, 135),
	Highlight = Color3.fromRGB(255, 215, 70)
}

local ACCENT_PALETTE = {
	["Ethereal Blue"] = Color3.fromRGB(0, 210, 255),
	["Light Blue"] = Color3.fromRGB(130, 215, 255),
	["Lime"] = Color3.fromRGB(110, 240, 95),
	["Pink"] = Color3.fromRGB(255, 110, 200),
	["Red"] = Color3.fromRGB(255, 75, 75),
	["Orange"] = Color3.fromRGB(255, 140, 50),
	["Sunset Amber"] = Color3.fromRGB(255, 185, 45),
	["Arctic Frost"] = Color3.fromRGB(175, 240, 255),
	["Solar Flare"] = Color3.fromRGB(255, 115, 35),
	["Sakura Blossom"] = Color3.fromRGB(255, 145, 195),
	["Crimson Eclipse"] = Color3.fromRGB(220, 38, 70)
}

local url = "https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/switcher.json"
local banlistUrl = "https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Banlist.json"

local function GetDeviceProfile()
	local vp = (camera and camera.ViewportSize) or Vector2.new(1280, 720)
	local isTouch = UserInputService.TouchEnabled
	local isPhone = isTouch and (math.min(vp.X, vp.Y) < 650 or vp.X < 760)
	local isCompact = vp.X < 700 or vp.Y < 480

	local label = "Desktop"
	if isPhone then
		label = "Phone"
	elseif isTouch then
		label = "Tablet"
	elseif isCompact then
		label = "Compact"
	end

	return {
		Viewport = vp,
		IsTouch = isTouch,
		IsPhone = isPhone,
		IsCompact = isCompact,
		Label = label
	}
end

local function ComputeResponsiveScale(baseWidth, baseHeight, isIntro)
	local profile = GetDeviceProfile()
	local vp = profile.Viewport
	local minDim = math.min(vp.X, vp.Y)

	local baseRef = isIntro and 620 or (profile.IsPhone and 520 or 700)
	local ratioScale = math.clamp(minDim / baseRef, 0.78, 1.2)
	local deviceBoost = profile.IsPhone and 1.24 or (profile.IsTouch and 1.12 or 1.0)
	local userMult = (not isIntro and SavedSettings["CustomUIScale"]) and (tonumber(SavedSettings["CustomUIScale"]) / 100) or 1.0

	local targetW = baseWidth * ratioScale * deviceBoost * userMult
	local targetH = baseHeight * ratioScale * deviceBoost * userMult

	local maxW = vp.X * (profile.IsPhone and 0.96 or (isIntro and 0.9 or 0.94))
	local maxH = vp.Y * (profile.IsPhone and 0.92 or (isIntro and 0.84 or 0.9))

	if targetW > maxW then
		local shrink = maxW / targetW
		targetW *= shrink
		targetH *= shrink
	end
	if targetH > maxH then
		local shrink = maxH / targetH
		targetW *= shrink
		targetH *= shrink
	end

	return UDim2.fromOffset(math.floor(targetW), math.floor(targetH)), math.clamp(ratioScale * deviceBoost * userMult, 0.7, 1.45), profile
end

local function isBanned(userId, banlist)
	if type(banlist) ~= "table" then return false end
	for _, id in ipairs(banlist) do
		if tonumber(id) == userId then
			return true
		end
	end
	return false
end

local function isWhitelisted(userId, whitelist)
	if type(whitelist) ~= "table" then return false end
	for _, id in ipairs(whitelist) do
		if tonumber(id) == userId then
			return true
		end
	end
	return false
end

local function EvaluateAccess(p, wl, bl, enabled, allowWhitelistBypass)
	local userId = p.UserId
	if isBanned(userId, bl) then
		return false, "BANNED"
	end

	local whitelisted = isWhitelisted(userId, wl)
	if enabled == false then
		if whitelisted and allowWhitelistBypass then
			return true, "WHITELIST_BYPASS"
		end
		return false, "KILLSWITCH"
	end

	if not whitelisted then
		return false, "NOT_WHITELISTED"
	end

	return true, "OK"
end

-- Intro & Verification Screen
local playerGui = player:WaitForChild("PlayerGui")
local introGui = Instance.new("ScreenGui")
introGui.Name = "AveryHubIntro"
introGui.ResetOnSpawn = false
introGui.Parent = playerGui

local introSize, introScaleVal, introProfile = ComputeResponsiveScale(580, 350, true)

local frame = Instance.new("Frame")
frame.Size = introSize
frame.Position = UDim2.fromScale(0.5, 0.5)
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.BackgroundColor3 = Theme.Background
frame.BackgroundTransparency = 0.1
frame.BorderSizePixel = 0
frame.Parent = introGui

local uiScale = Instance.new("UIScale")
uiScale.Scale = introScaleVal
uiScale.Parent = frame

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 16)
corner.Parent = frame

local dateLabel = Instance.new("TextLabel")
dateLabel.AnchorPoint = Vector2.new(0.5, 0)
dateLabel.Position = UDim2.new(0.5, 0, 0, -38)
dateLabel.Size = UDim2.new(0.92, 0, 0, 26)
dateLabel.BackgroundTransparency = 1
dateLabel.Font = Enum.Font.GothamSemibold
dateLabel.TextSize = 14
dateLabel.TextColor3 = Theme.Highlight
dateLabel.TextTransparency = 1
dateLabel.Text = os.date("%A, %B %d %Y  |  %I:%M:%S %p")
dateLabel.Parent = frame

task.spawn(function()
	while introGui.Parent do
		dateLabel.Text = os.date("%A, %B %d %Y  |  %I:%M:%S %p")
		task.wait(1)
	end
end)

TweenService:Create(dateLabel, TweenInfo.new(1.2), {TextTransparency = 0}):Play()

local glow = Instance.new("UIStroke")
glow.Color = Theme.Accent
glow.Thickness = 2
glow.Transparency = 0.25
glow.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
glow.Parent = frame

task.spawn(function()
	while introGui.Parent do
		TweenService:Create(glow, TweenInfo.new(1.8, Enum.EasingStyle.Sine), {Transparency = 0.65}):Play()
		task.wait(1.8)
		TweenService:Create(glow, TweenInfo.new(1.8, Enum.EasingStyle.Sine), {Transparency = 0.2}):Play()
		task.wait(1.8)
	end
end)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -28, 0, 36)
title.Position = UDim2.new(0, 16, 0, 12)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 21
title.TextColor3 = Theme.TextColor
title.Text = "Avery Hub V3 | Whitelist & Killswitch"
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = frame

local deviceBadge = Instance.new("TextLabel")
deviceBadge.Size = UDim2.new(1, -28, 0, 20)
deviceBadge.Position = UDim2.new(0, 16, 0, 46)
deviceBadge.BackgroundTransparency = 1
deviceBadge.Font = Enum.Font.GothamMedium
deviceBadge.TextSize = 12
deviceBadge.TextColor3 = Theme.MutedText
deviceBadge.TextXAlignment = Enum.TextXAlignment.Left
deviceBadge.Text = string.format("Device: %s (%dx%d)", introProfile.Label, math.floor(introProfile.Viewport.X), math.floor(introProfile.Viewport.Y))
deviceBadge.Parent = frame

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -28, 0, 32)
status.Position = UDim2.new(0, 16, 0, 70)
status.BackgroundTransparency = 1
status.Font = Enum.Font.GothamBold
status.TextSize = 15
status.TextColor3 = Theme.Accent
status.TextXAlignment = Enum.TextXAlignment.Left
status.Text = "✨ Initializing..."
status.Parent = frame

local function RefreshIntroLayout()
	if not frame.Parent then return end
	local newSize, newScale, prof = ComputeResponsiveScale(580, 350, true)
	frame.Size = newSize
	uiScale.Scale = newScale
	deviceBadge.Text = string.format("Device: %s (%dx%d)", prof.Label, math.floor(prof.Viewport.X), math.floor(prof.Viewport.Y))
end

if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(RefreshIntroLayout)
end

local scrollFrame = Instance.new("ScrollingFrame")
scrollFrame.Size = UDim2.new(1, -32, 0.44, -18)
scrollFrame.Position = UDim2.new(0, 16, 0.31, 0)
scrollFrame.BackgroundTransparency = 1
scrollFrame.ScrollBarThickness = 4
scrollFrame.ScrollBarImageColor3 = Theme.Accent
scrollFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
scrollFrame.Parent = frame

local uiList = Instance.new("UIListLayout")
uiList.SortOrder = Enum.SortOrder.LayoutOrder
uiList.Padding = UDim.new(0, 6)
uiList.Parent = scrollFrame

local outro = Instance.new("TextLabel")
outro.Size = UDim2.new(1, -28, 0, 28)
outro.Position = UDim2.new(0, 14, 0.88, 0)
outro.BackgroundTransparency = 1
outro.Font = Enum.Font.GothamBold
outro.TextSize = 13
outro.TextColor3 = Color3.fromRGB(255, 100, 150)
outro.TextTransparency = 1
outro.Text = "💖 Show your support by following Avery on Discord!"
outro.Parent = frame

TweenService:Create(outro, TweenInfo.new(0.8), {TextTransparency = 0}):Play()

local function fadeText(newText, delayTime)
	local out = TweenService:Create(status, TweenInfo.new(0.25), {TextTransparency = 1})
	out:Play()
	out.Completed:Wait()
	status.Text = newText
	TweenService:Create(status, TweenInfo.new(0.25), {TextTransparency = 0}):Play()
	task.wait(delayTime or 1)
end

task.wait(0.35)
fadeText("✨ Welcome to Avery Hub", 0.85)

local banData = {}
local whitelist = {}
local enabled = true
local allowWhitelistBypass = false

pcall(function()
	local raw = game:HttpGet(banlistUrl)
	local decoded = HttpService:JSONDecode(raw)
	if type(decoded) == "table" then
		banData = decoded.banned or decoded
	end
end)

pcall(function()
	local raw = game:HttpGet(url)
	local data = HttpService:JSONDecode(raw)
	if type(data) == "table" then
		if data.enabled ~= nil then
			enabled = (data.enabled == true)
		end
		if data.allowWhitelistBypass ~= nil then
			allowWhitelistBypass = (data.allowWhitelistBypass == true)
		end
		whitelist = data.whitelist or {}
	end
end)

local allowed, reason = EvaluateAccess(player, whitelist, banData, enabled, allowWhitelistBypass)

if not allowed then
	if reason == "BANNED" then
		fadeText("🚫 You are BANNED!", 2)
		player:Kick("🚫 You are banned from Avery Hub.")
	elseif reason == "KILLSWITCH" then
		fadeText("❌ Verification Disabled via Killswitch.", 2)
		player:Kick("❌ System Kill Switch Active.")
	else
		fadeText("❌ Access Denied: Not Whitelisted.", 2)
		player:Kick("❌ You are not whitelisted!")
	end
	return
end

fadeText("✅ Verification Successful!", 0.85)
TweenService:Create(frame, TweenInfo.new(0.45), {BackgroundTransparency = 1}):Play()
TweenService:Create(uiScale, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0}):Play()
task.wait(0.45)
introGui:Destroy()

-- Helper to make any GuiObject draggable without blocking normal clicks
local lockDragging = false

local function EnableDrag(handleObj, moveTarget, onDragStateChange, ignoreLock)
	moveTarget = moveTarget or handleObj
	local activeInput = nil
	local dragStart = nil
	local startPos = nil
	local moved = false

	handleObj.InputBegan:Connect(function(input)
		if lockDragging and not ignoreLock then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			activeInput = input
			dragStart = input.Position
			startPos = moveTarget.Position
			moved = false
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if activeInput and input == activeInput and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			if lockDragging and not ignoreLock then return end
			local delta = input.Position - dragStart
			if delta.Magnitude > 5 then
				if not moved then
					moved = true
					if onDragStateChange then onDragStateChange(true) end
				end
				moveTarget.Position = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
			end
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if activeInput and input == activeInput then
			activeInput = nil
			if moved then
				task.defer(function()
					if onDragStateChange then onDragStateChange(false) end
				end)
			end
		end
	end)

	return function()
		return moved
	end
end

-- Super Modern UI Library
local ModernLib = {}

function ModernLib:CreateMain(hubTitle)
	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "AveryHubUI"
	ScreenGui.ResetOnSpawn = false
	ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local parentOk = pcall(function()
		ScreenGui.Parent = game:GetService("CoreGui")
	end)
	if not parentOk or not ScreenGui.Parent then
		ScreenGui.Parent = playerGui
	end

	local initialSize, initialScale, currentProfile = ComputeResponsiveScale(650, 430, false)

	local MainFrame = Instance.new("Frame")
	MainFrame.Name = "Main"
	MainFrame.Size = initialSize
	MainFrame.Position = UDim2.fromScale(0.5, 0.5)
	MainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	MainFrame.BackgroundColor3 = Theme.Background
	MainFrame.BorderSizePixel = 0
	MainFrame.Active = true
	MainFrame.Parent = ScreenGui

	local MainScale = Instance.new("UIScale")
	MainScale.Scale = initialScale
	MainScale.Parent = MainFrame

	local MainCorner = Instance.new("UICorner")
	MainCorner.CornerRadius = UDim.new(0, tonumber(SavedSettings["CornerRadius"]) or 16)
	MainCorner.Parent = MainFrame

	local MainStroke = Instance.new("UIStroke")
	MainStroke.Color = Theme.Accent
	MainStroke.Thickness = tonumber(SavedSettings["BorderThickness"]) or 1.8
	MainStroke.Enabled = true
	MainStroke.Parent = MainFrame

	-- Top Header Bar
	local TopBar = Instance.new("Frame")
	TopBar.Name = "TopBar"
	TopBar.Size = UDim2.new(1, 0, 0, 46)
	TopBar.BackgroundColor3 = Theme.SideBar
	TopBar.BorderSizePixel = 0
	TopBar.Active = true
	TopBar.Parent = MainFrame

	local TopCorner = Instance.new("UICorner")
	TopCorner.CornerRadius = UDim.new(0, tonumber(SavedSettings["CornerRadius"]) or 16)
	TopCorner.Parent = TopBar

	local AccentStrip = Instance.new("Frame")
	AccentStrip.Size = UDim2.new(1, -24, 0, 2)
	AccentStrip.Position = UDim2.new(0, 12, 1, -2)
	AccentStrip.BackgroundColor3 = Theme.Accent
	AccentStrip.BorderSizePixel = 0
	AccentStrip.Parent = TopBar

	local TitleLabel = Instance.new("TextLabel")
	TitleLabel.Size = UDim2.new(0.52, -12, 1, 0)
	TitleLabel.Position = UDim2.new(0, 14, 0, 0)
	TitleLabel.BackgroundTransparency = 1
	TitleLabel.Font = Enum.Font.GothamBold
	TitleLabel.Text = hubTitle
	TitleLabel.TextColor3 = Theme.Accent
	TitleLabel.TextSize = 15
	TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
	TitleLabel.TextTruncate = Enum.TextTruncate.AtEnd
	TitleLabel.Parent = TopBar

	local MetaBadge = Instance.new("TextLabel")
	MetaBadge.Size = UDim2.new(0.30, 0, 1, 0)
	MetaBadge.Position = UDim2.new(0.52, 0, 0, 0)
	MetaBadge.BackgroundTransparency = 1
	MetaBadge.Font = Enum.Font.GothamMedium
	MetaBadge.TextSize = 11
	MetaBadge.TextColor3 = Theme.MutedText
	MetaBadge.TextXAlignment = Enum.TextXAlignment.Right
	MetaBadge.TextTruncate = Enum.TextTruncate.AtEnd
	MetaBadge.Text = currentProfile.Label .. " • " .. tostring(SavedSettings["ActiveTheme"] or "Ethereal Blue")
	MetaBadge.Parent = TopBar

	local ResetPosBtn = Instance.new("TextButton")
	ResetPosBtn.Size = UDim2.fromOffset(28, 28)
	ResetPosBtn.Position = UDim2.new(1, -68, 0.5, -14)
	ResetPosBtn.BackgroundColor3 = Theme.Card
	ResetPosBtn.Font = Enum.Font.GothamBold
	ResetPosBtn.Text = "⌖"
	ResetPosBtn.TextColor3 = Theme.TextColor
	ResetPosBtn.TextSize = 14
	ResetPosBtn.Parent = TopBar

	local ResetPosCorner = Instance.new("UICorner")
	ResetPosCorner.CornerRadius = UDim.new(0, 8)
	ResetPosCorner.Parent = ResetPosBtn

	ResetPosBtn.MouseButton1Click:Connect(function()
		TweenService:Create(MainFrame, TweenInfo.new(0.22, Enum.EasingStyle.Quad), {
			Position = UDim2.fromScale(0.5, 0.5)
		}):Play()
	end)

	local CloseBtn = Instance.new("ImageButton")
	CloseBtn.Size = UDim2.fromOffset(26, 26)
	CloseBtn.Position = UDim2.new(1, -35, 0.5, -13)
	CloseBtn.BackgroundTransparency = 1
	CloseBtn.Image = "rbxassetid://3926305904"
	CloseBtn.ImageRectOffset = Vector2.new(284, 4)
	CloseBtn.ImageRectSize = Vector2.new(24, 24)
	CloseBtn.ImageColor3 = Theme.Alert
	CloseBtn.Parent = TopBar

	-- Floating Minimize Button
	local MinimizeBtn = Instance.new("TextButton")
	MinimizeBtn.Name = "MinimizeButton"
	MinimizeBtn.Size = UDim2.fromOffset(62, 62)
	MinimizeBtn.Position = UDim2.new(0, 18, 0.5, -31)
	MinimizeBtn.BackgroundColor3 = Theme.Background
	MinimizeBtn.BorderSizePixel = 0
	MinimizeBtn.Text = "⚡"
	MinimizeBtn.TextColor3 = Theme.Accent
	MinimizeBtn.TextSize = 26
	MinimizeBtn.Font = Enum.Font.GothamBold
	MinimizeBtn.Visible = false
	MinimizeBtn.Active = true
	MinimizeBtn.Parent = ScreenGui

	local MinCorner = Instance.new("UICorner")
	MinCorner.CornerRadius = UDim.new(1, 0)
	MinCorner.Parent = MinimizeBtn

	local MinStroke = Instance.new("UIStroke")
	MinStroke.Color = Theme.Accent
	MinStroke.Thickness = 2.2
	MinStroke.Parent = MinimizeBtn

	local minJustDragged = false
	EnableDrag(MinimizeBtn, MinimizeBtn, function(isDragging)
		if not isDragging then
			minJustDragged = true
			task.delay(0.05, function() minJustDragged = false end)
		end
	end, true)

	EnableDrag(MainFrame, MainFrame)
	EnableDrag(TopBar, MainFrame, nil, true)

	CloseBtn.MouseButton1Click:Connect(function()
		MainFrame.Visible = false
		MinimizeBtn.Visible = true
	end)

	MinimizeBtn.MouseButton1Click:Connect(function()
		if minJustDragged then return end
		MinimizeBtn.Visible = false
		MainFrame.Visible = true
	end)

	UserInputService.InputBegan:Connect(function(key, gp)
		if not gp and key.KeyCode == Enum.KeyCode.LeftAlt then
			ScreenGui.Enabled = not ScreenGui.Enabled
		end
	end)

	local SideBar = Instance.new("ScrollingFrame")
	SideBar.Size = UDim2.new(0, 146, 1, -62)
	SideBar.Position = UDim2.new(0, 10, 0, 54)
	SideBar.BackgroundColor3 = Theme.SideBar
	SideBar.BorderSizePixel = 0
	SideBar.ScrollBarThickness = 3
	SideBar.AutomaticCanvasSize = Enum.AutomaticSize.Y
	SideBar.CanvasSize = UDim2.new(0, 0, 0, 0)
	SideBar.Parent = MainFrame

	local SideCorner = Instance.new("UICorner")
	SideCorner.CornerRadius = UDim.new(0, math.max(6, (tonumber(SavedSettings["CornerRadius"]) or 16) - 4))
	SideCorner.Parent = SideBar

	local SidePadding = Instance.new("UIPadding")
	SidePadding.PaddingTop = UDim.new(0, 6)
	SidePadding.PaddingBottom = UDim.new(0, 6)
	SidePadding.PaddingLeft = UDim.new(0, 6)
	SidePadding.PaddingRight = UDim.new(0, 6)
	SidePadding.Parent = SideBar

	local SideList = Instance.new("UIListLayout")
	SideList.Padding = UDim.new(0, 6)
	SideList.Parent = SideBar

	local Container = Instance.new("Frame")
	Container.Size = UDim2.new(1, -172, 1, -62)
	Container.Position = UDim2.new(0, 164, 0, 54)
	Container.BackgroundTransparency = 1
	Container.Parent = MainFrame

	local compactSidebarState = false
	local showPerfStats = false

	local function RefreshMainLayout()
		if not MainFrame.Parent then return end
		local newSize, newScale, prof = ComputeResponsiveScale(650, 430, false)
		currentProfile = prof
		MainFrame.Size = newSize
		MainScale.Scale = newScale

		local sideW = compactSidebarState and 94 or (prof.IsPhone and 108 or (prof.IsCompact and 122 or 146))
		SideBar.Size = UDim2.new(0, sideW, 1, -62)
		Container.Size = UDim2.new(1, -(sideW + 26), 1, -62)
		Container.Position = UDim2.new(0, sideW + 16, 0, 54)
		MetaBadge.Visible = not prof.IsPhone
		if not showPerfStats then
			MetaBadge.Text = prof.Label .. " • " .. tostring(SavedSettings["ActiveTheme"] or "Ethereal Blue")
		end
	end

	if camera then
		camera:GetPropertyChangedSignal("ViewportSize"):Connect(RefreshMainLayout)
	end

	local accentObjects = {}
	local activeConnection = nil

	local function RegisterAccentObject(instance, property)
		table.insert(accentObjects, {Obj = instance, Prop = property})
		instance[property] = Theme.Accent
	end

	RegisterAccentObject(MainStroke, "Color")
	RegisterAccentObject(AccentStrip, "BackgroundColor3")
	RegisterAccentObject(MinStroke, "Color")
	RegisterAccentObject(MinimizeBtn, "TextColor3")
	RegisterAccentObject(TitleLabel, "TextColor3")
	RegisterAccentObject(SideBar, "ScrollBarImageColor3")

	local function ApplySolidAccent(color)
		if activeConnection then
			activeConnection:Disconnect()
			activeConnection = nil
		end
		Theme.Accent = color
		for _, data in ipairs(accentObjects) do
			if data.Obj and data.Obj.Parent then
				data.Obj[data.Prop] = color
			end
		end
	end

	local function StartCycleAccent(mode)
		if activeConnection then
			activeConnection:Disconnect()
			activeConnection = nil
		end

		activeConnection = RunService.RenderStepped:Connect(function()
			local color
			local t = tick()
			if mode == "Rainbow" then
				color = Color3.fromHSV((t % 4) / 4, 1, 1)
			elseif mode == "Ethereal" then
				local sine = (math.sin(t * 1.2) + 1) / 2
				color = Color3.fromRGB(0, 170, 255):Lerp(Color3.fromRGB(255, 100, 200), sine)
			elseif mode == "Cyber Neon" then
				local sine = (math.sin(t * 2.0) + 1) / 2
				color = Color3.fromRGB(0, 245, 212):Lerp(Color3.fromRGB(255, 42, 133), sine)
			elseif mode == "Midnight Violet" then
				local sine = (math.sin(t * 1.4) + 1) / 2
				color = Color3.fromRGB(130, 80, 255):Lerp(Color3.fromRGB(210, 120, 255), sine)
			elseif mode == "Emerald Pulse" then
				local sine = (math.sin(t * 1.5) + 1) / 2
				color = Color3.fromRGB(16, 185, 129):Lerp(Color3.fromRGB(110, 255, 185), sine)
			elseif mode == "Void Matrix" then
				local sine = (math.sin(t * 1.8) + 1) / 2
				color = Color3.fromRGB(0, 255, 120):Lerp(Color3.fromRGB(0, 140, 255), sine)
			elseif mode == "Aurora Borealis" then
				local sine = (math.sin(t * 1.1) + 1) / 2
				color = Color3.fromRGB(56, 255, 205):Lerp(Color3.fromRGB(145, 95, 255), sine)
			end

			if not color then return end
			Theme.Accent = color
			for _, data in ipairs(accentObjects) do
				if data.Obj and data.Obj.Parent then
					data.Obj[data.Prop] = color
				end
			end
		end)
	end

	local Tabs = {
		ActivePage = nil,
		TabButtons = {},
		AllToggles = {},
		RefreshLayout = RefreshMainLayout,
		MainFrame = MainFrame,
		TopBar = TopBar,
		SideBar = SideBar,
		MainCorner = MainCorner,
		TopCorner = TopCorner,
		SideCorner = SideCorner,
		MainStroke = MainStroke,
		MetaBadge = MetaBadge
	}

	function Tabs:ResetAllToggles()
		for _, entry in ipairs(Tabs.AllToggles) do
			if entry.GetState() then
				entry.SetState(false, true)
			end
		end
	end

	function Tabs:Tab(tabName)
		local TabBtn = Instance.new("TextButton")
		TabBtn.Size = UDim2.new(1, 0, 0, currentProfile.IsPhone and 38 or 34)
		TabBtn.BackgroundColor3 = Theme.Card
		TabBtn.Font = Enum.Font.GothamSemibold
		TabBtn.TextColor3 = Theme.MutedText
		TabBtn.TextSize = 13
		TabBtn.Text = tabName
		TabBtn.Parent = SideBar

		local tabCorner = Instance.new("UICorner")
		tabCorner.CornerRadius = UDim.new(0, 8)
		tabCorner.Parent = TabBtn

		local Page = Instance.new("ScrollingFrame")
		Page.Size = UDim2.new(1, 0, 1, 0)
		Page.BackgroundTransparency = 1
		Page.ScrollBarThickness = 3
		Page.AutomaticCanvasSize = Enum.AutomaticSize.Y
		Page.CanvasSize = UDim2.new(0, 0, 0, 0)
		Page.Visible = false
		Page.Parent = Container

		local PageList = Instance.new("UIListLayout")
		PageList.Padding = UDim.new(0, 8)
		PageList.Parent = Page

		RegisterAccentObject(Page, "ScrollBarImageColor3")
		table.insert(Tabs.TabButtons, TabBtn)

		local function setActive()
			for _, child in ipairs(Container:GetChildren()) do
				if child:IsA("ScrollingFrame") then
					child.Visible = false
				end
			end
			for _, btn in ipairs(Tabs.TabButtons) do
				btn.TextColor3 = Theme.MutedText
				btn.BackgroundColor3 = Theme.Card
			end
			TabBtn.TextColor3 = Theme.Accent
			TabBtn.BackgroundColor3 = Theme.CardHover
			Page.Visible = true
			Tabs.ActivePage = Page
		end

		TabBtn.MouseButton1Click:Connect(setActive)

		if not Tabs.ActivePage then
			setActive()
		end

		local Elements = {}

		-- All toggles start OFF (false) unless AutoSaveToggles was explicitly turned ON by the user
		function Elements:Toggle(toggleName, callback, options)
			options = options or {}
			local ToggleFrame = Instance.new("Frame")
			ToggleFrame.Size = UDim2.new(1, -6, 0, currentProfile.IsPhone and 44 or 38)
			ToggleFrame.BackgroundColor3 = Theme.Card
			ToggleFrame.Active = true
			ToggleFrame.Parent = Page

			local toggleCorner = Instance.new("UICorner")
			toggleCorner.CornerRadius = UDim.new(0, 10)
			toggleCorner.Parent = ToggleFrame

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(0.68, 0, 1, 0)
			lbl.Position = UDim2.new(0, 12, 0, 0)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.Gotham
			lbl.Text = toggleName
			lbl.TextColor3 = Theme.TextColor
			lbl.TextSize = 14
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.TextTruncate = Enum.TextTruncate.AtEnd
			lbl.Parent = ToggleFrame

			local StatusIndicator = Instance.new("TextButton")
			StatusIndicator.Size = UDim2.fromOffset(56, 26)
			StatusIndicator.Position = UDim2.new(1, -66, 0.5, -13)
			StatusIndicator.BackgroundColor3 = Theme.SideBar
			StatusIndicator.Font = Enum.Font.GothamBold
			StatusIndicator.TextSize = 11
			StatusIndicator.Parent = ToggleFrame

			local statusCorner = Instance.new("UICorner")
			statusCorner.CornerRadius = UDim.new(0, 7)
			statusCorner.Parent = StatusIndicator

			local state = false
			if options.isAutoSaveMaster then
				state = autoSaveToggles
			elseif autoSaveToggles and SavedSettings[toggleName] == true then
				state = true
			end

			local function setState(newState, runCallback)
				state = (newState == true)
				StatusIndicator.Text = state and "ON" or "OFF"
				StatusIndicator.TextColor3 = state and Theme.Success or Theme.Alert

				if options.isAutoSaveMaster then
					SavedSettings["AutoSaveToggles"] = state
					SaveSettings()
				elseif autoSaveToggles then
					SavedSettings[toggleName] = state
					SaveSettings()
				end

				if runCallback then
					task.spawn(callback, state)
				end
			end

			StatusIndicator.Text = state and "ON" or "OFF"
			StatusIndicator.TextColor3 = state and Theme.Success or Theme.Alert

			if state then
				task.spawn(callback, true)
			end

			if not options.excludeFromReset then
				table.insert(Tabs.AllToggles, {
					Name = toggleName,
					GetState = function() return state end,
					SetState = setState
				})
			end

			local justDragged = false
			EnableDrag(ToggleFrame, ToggleFrame, function(dragging)
				if not dragging then
					justDragged = true
					task.delay(0.05, function() justDragged = false end)
				end
			end)

			StatusIndicator.MouseButton1Click:Connect(function()
				if justDragged then return end
				setState(not state, true)
			end)

			return {
				GetState = function() return state end,
				SetState = setState
			}
		end

		function Elements:Slider(sliderName, minVal, maxVal, defaultVal, callback, decimals)
			local SliderFrame = Instance.new("Frame")
			SliderFrame.Size = UDim2.new(1, -6, 0, 54)
			SliderFrame.BackgroundColor3 = Theme.Card
			SliderFrame.Active = true
			SliderFrame.Parent = Page

			local cornerS = Instance.new("UICorner")
			cornerS.CornerRadius = UDim.new(0, 10)
			cornerS.Parent = SliderFrame

			local mult = decimals and (10 ^ decimals) or 1
			local currentVal = (autoSaveToggles and tonumber(SavedSettings[sliderName])) or defaultVal
			currentVal = math.clamp(currentVal, minVal, maxVal)

			local function formatVal(v)
				if decimals and decimals > 0 then
					return string.format("%." .. decimals .. "f", v)
				end
				return tostring(math.floor(v))
			end

			local titleLbl = Instance.new("TextLabel")
			titleLbl.Size = UDim2.new(0.65, 0, 0, 20)
			titleLbl.Position = UDim2.new(0, 12, 0, 6)
			titleLbl.BackgroundTransparency = 1
			titleLbl.Font = Enum.Font.Gotham
			titleLbl.Text = sliderName
			titleLbl.TextColor3 = Theme.TextColor
			titleLbl.TextSize = 13
			titleLbl.TextXAlignment = Enum.TextXAlignment.Left
			titleLbl.Parent = SliderFrame

			local valLbl = Instance.new("TextLabel")
			valLbl.Size = UDim2.new(0.3, 0, 0, 20)
			valLbl.Position = UDim2.new(0.68, 0, 0, 6)
			valLbl.BackgroundTransparency = 1
			valLbl.Font = Enum.Font.GothamBold
			valLbl.Text = formatVal(currentVal)
			valLbl.TextColor3 = Theme.Accent
			valLbl.TextSize = 13
			valLbl.TextXAlignment = Enum.TextXAlignment.Right
			valLbl.Parent = SliderFrame

			local barBg = Instance.new("TextButton")
			barBg.Size = UDim2.new(1, -24, 0, 10)
			barBg.Position = UDim2.new(0, 12, 0, 34)
			barBg.BackgroundColor3 = Theme.SideBar
			barBg.Text = ""
			barBg.Parent = SliderFrame

			local barCorner = Instance.new("UICorner")
			barCorner.CornerRadius = UDim.new(1, 0)
			barCorner.Parent = barBg

			local fill = Instance.new("Frame")
			local pct = (currentVal - minVal) / math.max(0.0001, (maxVal - minVal))
			fill.Size = UDim2.new(pct, 0, 1, 0)
			fill.BackgroundColor3 = Theme.Accent
			fill.BorderSizePixel = 0
			fill.Parent = barBg

			local fillCorner = Instance.new("UICorner")
			fillCorner.CornerRadius = UDim.new(1, 0)
			fillCorner.Parent = fill

			RegisterAccentObject(valLbl, "TextColor3")
			RegisterAccentObject(fill, "BackgroundColor3")

			local sliding = false
			local function updateFromInput(input)
				local relX = math.clamp((input.Position.X - barBg.AbsolutePosition.X) / math.max(1, barBg.AbsoluteSize.X), 0, 1)
				local rawVal = minVal + (maxVal - minVal) * relX
				local newVal = math.floor(rawVal * mult + 0.5) / mult
				currentVal = newVal
				fill.Size = UDim2.new(relX, 0, 1, 0)
				valLbl.Text = formatVal(newVal)
				if autoSaveToggles then
					SavedSettings[sliderName] = newVal
					SaveSettings()
				end
				if callback then
					task.spawn(callback, newVal)
				end
			end

			barBg.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					sliding = true
					updateFromInput(input)
				end
			end)

			UserInputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					sliding = false
				end
			end)

			UserInputService.InputChanged:Connect(function(input)
				if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
					updateFromInput(input)
				end
			end)

			if callback then
				task.spawn(callback, currentVal)
			end
		end

		function Elements:Button(btnName, callback)
			local Btn = Instance.new("TextButton")
			Btn.Size = UDim2.new(1, -6, 0, currentProfile.IsPhone and 42 or 36)
			Btn.BackgroundColor3 = Theme.Card
			Btn.Font = Enum.Font.GothamSemibold
			Btn.Text = btnName
			Btn.TextColor3 = Theme.Accent
			Btn.TextSize = 14
			Btn.Parent = Page

			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 10)
			c.Parent = Btn

			local justDragged = false
			EnableDrag(Btn, Btn, function(dragging)
				if not dragging then
					justDragged = true
					task.delay(0.05, function() justDragged = false end)
				end
			end)

			Btn.MouseButton1Click:Connect(function()
				if justDragged then return end
				callback(Btn)
			end)
			RegisterAccentObject(Btn, "TextColor3")
			return Btn
		end

		function Elements:Label(textString, isHighlight)
			local Lbl = Instance.new("TextLabel")
			Lbl.Size = UDim2.new(1, -6, 0, isHighlight and 32 or 26)
			Lbl.BackgroundTransparency = isHighlight and 0.15 or 1
			Lbl.BackgroundColor3 = Theme.Card
			Lbl.Font = Enum.Font.GothamBold
			Lbl.Text = isHighlight and ("  " .. textString) or textString
			Lbl.TextColor3 = isHighlight and Theme.TextColor or Theme.MutedText
			Lbl.TextSize = isHighlight and 13 or 12
			Lbl.TextXAlignment = Enum.TextXAlignment.Left
			Lbl.Active = true
			Lbl.Parent = Page

			if isHighlight then
				local lc = Instance.new("UICorner")
				lc.CornerRadius = UDim.new(0, 8)
				lc.Parent = Lbl
			end

			EnableDrag(Lbl, Lbl)
			return Lbl
		end

		return Elements
	end

	function Tabs:SetTheme(themeName)
		if autoSaveToggles then
			SavedSettings["ActiveTheme"] = themeName
			SaveSettings()
		end
		if not showPerfStats then
			MetaBadge.Text = currentProfile.Label .. " • " .. tostring(themeName)
		end

		if themeName == "Rainbow" then
			StartCycleAccent("Rainbow")
		elseif themeName == "Ethereal Cycle" then
			StartCycleAccent("Ethereal")
		elseif themeName == "Cyber Neon" then
			StartCycleAccent("Cyber Neon")
		elseif themeName == "Midnight Violet" then
			StartCycleAccent("Midnight Violet")
		elseif themeName == "Emerald Pulse" then
			StartCycleAccent("Emerald Pulse")
		elseif themeName == "Void Matrix" then
			StartCycleAccent("Void Matrix")
		elseif themeName == "Aurora Borealis" then
			StartCycleAccent("Aurora Borealis")
		else
			ApplySolidAccent(ACCENT_PALETTE[themeName] or Color3.fromRGB(0, 210, 255))
		end
	end

	function Tabs:SetStyle(styleName)
		if autoSaveToggles then
			SavedSettings["ActiveStyle"] = styleName
			SaveSettings()
		end

		if styleName == "Transparent" then
			MainFrame.BackgroundTransparency = 0.42
			SideBar.BackgroundTransparency = 0.52
			TopBar.BackgroundTransparency = 0.48
			MainStroke.Thickness = tonumber(SavedSettings["BorderThickness"]) or 1.8
		elseif styleName == "Glossy" then
			MainFrame.BackgroundTransparency = 0.18
			MainFrame.BackgroundColor3 = Color3.fromRGB(26, 31, 48)
			SideBar.BackgroundTransparency = 0.32
			TopBar.BackgroundTransparency = 0.28
			MainStroke.Thickness = 2.5
		elseif styleName == "OLED Dark" then
			MainFrame.BackgroundTransparency = 0
			MainFrame.BackgroundColor3 = Color3.fromRGB(5, 6, 11)
			SideBar.BackgroundTransparency = 0
			SideBar.BackgroundColor3 = Color3.fromRGB(2, 3, 7)
			TopBar.BackgroundTransparency = 0
			TopBar.BackgroundColor3 = Color3.fromRGB(2, 3, 7)
			MainStroke.Thickness = tonumber(SavedSettings["BorderThickness"]) or 1.8
		else
			MainFrame.BackgroundTransparency = 0
			MainFrame.BackgroundColor3 = Theme.Background
			SideBar.BackgroundTransparency = 0
			SideBar.BackgroundColor3 = Theme.SideBar
			TopBar.BackgroundTransparency = 0
			TopBar.BackgroundColor3 = Theme.SideBar
			MainStroke.Thickness = tonumber(SavedSettings["BorderThickness"]) or 1.8
		end
	end

	-- Expose internal state setters for GUI options
	Tabs.SetCompactSidebar = function(val)
		compactSidebarState = val
		RefreshMainLayout()
	end
	Tabs.SetPerfStats = function(val)
		showPerfStats = val
		RefreshMainLayout()
	end

	task.spawn(function()
		local frames = 0
		local lastTime = tick()
		RunService.RenderStepped:Connect(function()
			frames += 1
			local now = tick()
			if now - lastTime >= 0.75 then
				if showPerfStats and MetaBadge.Parent then
					local fps = math.floor(frames / (now - lastTime))
					local ping = 0
					pcall(function()
						ping = math.floor(StatsService.Network.ServerStatsItem["Data Ping"]:GetValue())
					end)
					MetaBadge.Text = string.format("%d FPS • %dms", fps, ping)
				end
				frames = 0
				lastTime = now
			end
		end)
	end)

	player.Chatted:Connect(function(msg)
		local lowered = msg:lower()
		if lowered == "!terminate" or lowered == "!kill" then
			Tabs:ResetAllToggles()
			ScreenGui:Destroy()
		end
	end)

	task.defer(function()
		Tabs:SetTheme((autoSaveToggles and SavedSettings["ActiveTheme"]) or "Ethereal Blue")
		Tabs:SetStyle((autoSaveToggles and SavedSettings["ActiveStyle"]) or "Default")
	end)

	return Tabs
end

-- Hub & Tabs
local Library = ModernLib:CreateMain("⚡ Avery Hub V3 | DrinkHax ⚡")

local AutoFarm = Library:Tab("AutoDrink")
local LocalPlayer = Library:Tab("LocalPlayer")
local Teleport = Library:Tab("Teleports")
local Themes = Library:Tab("Themes")
local GUIOptions = Library:Tab("GUI")
local Misc = Library:Tab("Misc")
local Scripts = Library:Tab("Scripts")
local Credits = Library:Tab("Credits")

-- Themes Tab
Themes:Label("--- Classic & Signature Accents ---")
Themes:Button("Ethereal Blue Accent", function() Library:SetTheme("Ethereal Blue") end)
Themes:Button("Light Blue Accent", function() Library:SetTheme("Light Blue") end)
Themes:Button("Lime Accent", function() Library:SetTheme("Lime") end)
Themes:Button("Pink Accent", function() Library:SetTheme("Pink") end)
Themes:Button("Red Accent", function() Library:SetTheme("Red") end)
Themes:Button("Orange Accent", function() Library:SetTheme("Orange") end)
Themes:Button("Sunset Amber Accent", function() Library:SetTheme("Sunset Amber") end)
Themes:Button("Arctic Frost Accent", function() Library:SetTheme("Arctic Frost") end)
Themes:Button("Solar Flare Accent", function() Library:SetTheme("Solar Flare") end)
Themes:Button("Sakura Blossom Accent", function() Library:SetTheme("Sakura Blossom") end)
Themes:Button("Crimson Eclipse Accent", function() Library:SetTheme("Crimson Eclipse") end)

Themes:Label("--- Animated Cycles ---")
Themes:Button("✨ Ethereal Breathing Cycle", function() Library:SetTheme("Ethereal Cycle") end)
Themes:Button("🌈 Active Rainbow Cycle", function() Library:SetTheme("Rainbow") end)
Themes:Button("⚡ Cyber Neon Cycle", function() Library:SetTheme("Cyber Neon") end)
Themes:Button("🔮 Midnight Violet Cycle", function() Library:SetTheme("Midnight Violet") end)
Themes:Button("🌿 Emerald Pulse Cycle", function() Library:SetTheme("Emerald Pulse") end)
Themes:Button("🟢 Void Matrix Cycle", function() Library:SetTheme("Void Matrix") end)
Themes:Button("🌌 Aurora Borealis Cycle", function() Library:SetTheme("Aurora Borealis") end)

Themes:Label("--- Surface & Transparency Styles ---")
Themes:Button("Default Opaque Style", function() Library:SetStyle("Default") end)
Themes:Button("OLED Dark Style", function() Library:SetStyle("OLED Dark") end)
Themes:Button("Transparent Style", function() Library:SetStyle("Transparent") end)
Themes:Button("Glossy Glass Style", function() Library:SetStyle("Glossy") end)

-- GUI Options Tab (Auto-Save starts OFF!)
GUIOptions:Label("--- Auto-Save Settings ---")
GUIOptions:Toggle("AutoSaveToggles", function(state)
	autoSaveToggles = state
end, { isAutoSaveMaster = true, excludeFromReset = true })

GUIOptions:Button("Save All Toggle States Now", function()
	for _, entry in ipairs(Library.AllToggles) do
		SavedSettings[entry.Name] = entry.GetState()
	end
	SaveSettings()
end)

GUIOptions:Button("Reset All Toggles to OFF", function()
	Library:ResetAllToggles()
end)

GUIOptions:Button("Clear Saved Config File", function()
	table.clear(SavedSettings)
	autoSaveToggles = false
	SaveSettings()
	Library:ResetAllToggles()
	Library:SetTheme("Ethereal Blue")
	Library:SetStyle("Default")
	Library.RefreshLayout()
end)

GUIOptions:Label("--- Layout, Glow & Transparency ---")
GUIOptions:Slider("CustomUIScale", 70, 145, 100, function(val)
	SavedSettings["CustomUIScale"] = val
	Library.RefreshLayout()
end)

GUIOptions:Slider("BackgroundOpacity", 0, 80, 0, function(val)
	local alpha = val / 100
	Library.MainFrame.BackgroundTransparency = alpha
	Library.SideBar.BackgroundTransparency = math.clamp(alpha + 0.08, 0, 0.9)
	Library.TopBar.BackgroundTransparency = math.clamp(alpha + 0.05, 0, 0.9)
end)

GUIOptions:Slider("CornerRadius", 0, 24, 16, function(val)
	Library.MainCorner.CornerRadius = UDim.new(0, val)
	Library.TopCorner.CornerRadius = UDim.new(0, val)
	Library.SideCorner.CornerRadius = UDim.new(0, math.max(4, val - 4))
end)

GUIOptions:Slider("BorderThickness", 0, 4, 2, function(val)
	Library.MainStroke.Thickness = val
end)

GUIOptions:Toggle("BorderGlowEnabled", function(state)
	Library.MainStroke.Enabled = state
end)

GUIOptions:Toggle("PulseBorderGlow", function(state)
	getgenv().pulseGlow = state
	while getgenv().pulseGlow and Library.MainStroke.Parent do
		TweenService:Create(Library.MainStroke, TweenInfo.new(1.1, Enum.EasingStyle.Sine), {Transparency = 0.65}):Play()
		task.wait(1.1)
		if not getgenv().pulseGlow then break end
		TweenService:Create(Library.MainStroke, TweenInfo.new(1.1, Enum.EasingStyle.Sine), {Transparency = 0}):Play()
		task.wait(1.1)
	end
	if Library.MainStroke.Parent then
		Library.MainStroke.Transparency = 0
	end
end)

GUIOptions:Toggle("ShowFPSAndPing", function(state)
	Library.SetPerfStats(state)
end)

GUIOptions:Toggle("CompactSidebar", function(state)
	Library.SetCompactSidebar(state)
end)

GUIOptions:Label("--- Drag & Window Controls ---")
GUIOptions:Toggle("LockDragging", function(state)
	lockDragging = state
end)

GUIOptions:Button("Center Hub Window", function()
	TweenService:Create(Library.MainFrame, TweenInfo.new(0.22, Enum.EasingStyle.Quad), {
		Position = UDim2.fromScale(0.5, 0.5)
	}):Play()
end)

GUIOptions:Button("Hide UI (Shortcut: LeftAlt)", function()
	local sg = playerGui:FindFirstChild("AveryHubUI") or (game:GetService("CoreGui")):FindFirstChild("AveryHubUI")
	if sg then sg.Enabled = false end
end)

-- AutoDrink Tab & GiveTool System
local drinkTier = {
	{req = 2000000, name = "Garlic Juice"}, {req = 800000, name = "Thunder Fizz"},
	{req = 250000, name = "Omega Burp Juice"}, {req = 90000, name = "Atomic Drink"},
	{req = 32500, name = "Lava Lemonade"}, {req = 12000, name = "Swamp Soda"},
	{req = 4500, name = "Bubblegum Pop"}, {req = 1800, name = "Frosty Fizz"},
	{req = 750, name = "Bubbly Grapejuice"}, {req = 300, name = "Pineapple Pop"},
	{req = 100, name = "Berry Burst"}, {req = 25, name = "Lime Soda"},
	{req = 0, name = "Starter Drink"}
}

local selectedDrinkIndex = 1 -- index in drinkTier

local function FindBestDrinkName()
	local stats = player:FindFirstChild("leaderstats")
	local burpPoints = stats and stats:FindFirstChild("Burp points") and stats["Burp points"].Value or 0
	local bp = player:FindFirstChild("Backpack")

	for _, drink in ipairs(drinkTier) do
		if burpPoints >= drink.req or (bp and bp:FindFirstChild(drink.name)) then
			return drink.name
		end
	end
	return "Starter Drink"
end

local function RunAutoEquipEngine()
	local bp = player:FindFirstChild("Backpack")
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not bp or not hum then return end

	local bestName = FindBestDrinkName()
	for _, drink in ipairs(drinkTier) do
		local target = bp:FindFirstChild(drink.name) or (char and char:FindFirstChild(drink.name))
		if target and (drink.name == bestName or bp:FindFirstChild(bestName) == nil) then
			if target.Parent == bp then
				hum:EquipTool(target)
			end
			break
		end
	end
end

local selectedRecipient = nil -- nil = Nearest Player

local function GetNearestPlayer()
	local myHrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not myHrp then return nil end

	local nearest, bestDist = nil, math.huge
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
			local d = (plr.Character.HumanoidRootPart.Position - myHrp.Position).Magnitude
			if d < bestDist then
				bestDist = d
				nearest = plr
			end
		end
	end
	return nearest
end

local function GetCurrentDrinkTool()
	local char = player.Character
	local bp = player:FindFirstChild("Backpack")
	if char then
		for _, child in ipairs(char:GetChildren()) do
			if child:IsA("Tool") and child.Name ~= "Pickaxe" then
				return child
			end
		end
	end
	local bestName = FindBestDrinkName()
	if bp then
		local bestTool = bp:FindFirstChild(bestName)
		if bestTool and bestTool:IsA("Tool") then
			return bestTool
		end
		for _, child in ipairs(bp:GetChildren()) do
			if child:IsA("Tool") and child.Name ~= "Pickaxe" then
				return child
			end
		end
	end
	return nil
end

local function TriggerNativeDrop()
	if VirtualInputManager then
		pcall(function()
			VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.Backspace, false, game)
			task.wait(0.05)
			VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.Backspace, false, game)
		end)
	end
end

local function GiveDrinkToOtherPlayer(targetPlr)
	targetPlr = targetPlr or selectedRecipient or GetNearestPlayer()
	local char = player.Character
	local myHrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local targetHrp = targetPlr and targetPlr.Character and targetPlr.Character:FindFirstChild("HumanoidRootPart")

	if not myHrp or not hum then return end

	local returnCFrame = myHrp.CFrame
	local tool = GetCurrentDrinkTool()

	if not tool then
		RunAutoEquipEngine()
		task.wait(0.15)
		tool = GetCurrentDrinkTool()
	end

	if targetHrp then
		myHrp.CFrame = targetHrp.CFrame * CFrame.new(0, 0.5, -2.2)
		task.wait(0.12)
	end

	if tool and tool:IsA("Tool") then
		pcall(function()
			tool.CanBeDropped = true
		end)
		if tool.Parent ~= char then
			hum:EquipTool(tool)
			task.wait(0.12)
		end

		TriggerNativeDrop()
		task.wait(0.12)

		if tool.Parent == char then
			pcall(function()
				tool.Parent = workspace
				if tool:FindFirstChild("Handle") and targetHrp then
					tool.Handle.CFrame = targetHrp.CFrame
				end
			end)
		end
	end

	pcall(function()
		local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
		if remotes then
			for _, rem in ipairs(remotes:GetChildren()) do
				if rem:IsA("RemoteEvent") then
					local n = rem.Name:lower()
					if n:find("give") or n:find("gift") or n:find("drop") or n:find("trade") then
						rem:FireServer(targetPlr, tool and tool.Name or FindBestDrinkName())
					end
				end
			end
		end
	end)

	if targetHrp then
		task.wait(0.25)
		myHrp.CFrame = returnCFrame
	end
end

pcall(function()
	loadstring(game:HttpGet("https://gist.githubusercontent.com/RikoTheDemonHunter/78b69f79b7fa24fd0d20faa46c5cf85f/raw/2bc6ab144c95e2463d72060f2936befae2c5ccf1/Modern%2520Equip.lua"))()
end)

AutoFarm:Label("--- Give Drink to Others ---")
local targetBtn
targetBtn = AutoFarm:Button("Target: Nearest Player", function()
	local others = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player then
			table.insert(others, plr)
		end
	end
	if #others == 0 then
		selectedRecipient = nil
		targetBtn.Text = "Target: Nearest Player (Solo)"
		return
	end
	if not selectedRecipient then
		selectedRecipient = others[1]
	else
		local idx = table.find(others, selectedRecipient)
		if not idx or idx >= #others then
			selectedRecipient = nil
		else
			selectedRecipient = others[idx + 1]
		end
	end
	targetBtn.Text = selectedRecipient and ("Target: " .. selectedRecipient.DisplayName .. " (@" .. selectedRecipient.Name .. ")") or "Target: Nearest Player"
end)

AutoFarm:Button("GiveTool (Give Drink to Target)", function()
	GiveDrinkToOtherPlayer(selectedRecipient)
end)

AutoFarm:Button("Give Drink to Everyone (Server)", function()
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player then
			GiveDrinkToOtherPlayer(plr)
			task.wait(0.35)
		end
	end
end)

AutoFarm:Label("--- AutoDrink & Advanced Drink Modes ---")
local drinkDelay = 2.34
local burstCount = 3

AutoFarm:Slider("Auto Drink Delay (s)", 0.1, 5.0, 2.34, function(val)
	drinkDelay = val
end, 2)

AutoFarm:Slider("Burst Fire Count", 1, 10, 3, function(val)
	burstCount = val
end)

local specificDrinkBtn
specificDrinkBtn = AutoFarm:Button("Selected Drink: " .. drinkTier[selectedDrinkIndex].name, function()
	selectedDrinkIndex = (selectedDrinkIndex % #drinkTier) + 1
	specificDrinkBtn.Text = "Selected Drink: " .. drinkTier[selectedDrinkIndex].name
end)

AutoFarm:Toggle("Auto Drink (All Tiers)", function(state)
	getgenv().autodrink = state
	while getgenv().autodrink do
		for _, drink in ipairs(drinkTier) do
			if not getgenv().autodrink then break end
			pcall(function()
				ReplicatedStorage.RemoteEvents.DrinkEvent:FireServer(drink.name)
			end)
		end
		task.wait(drinkDelay)
	end
end)

AutoFarm:Toggle("Auto Drink (Best Tier Only)", function(state)
	getgenv().autodrinkBest = state
	while getgenv().autodrinkBest do
		local best = FindBestDrinkName()
		pcall(function()
			ReplicatedStorage.RemoteEvents.DrinkEvent:FireServer(best)
		end)
		task.wait(drinkDelay)
	end
end)

AutoFarm:Toggle("Auto Drink (Selected Only)", function(state)
	getgenv().autodrinkSelected = state
	while getgenv().autodrinkSelected do
		local chosen = drinkTier[selectedDrinkIndex] and drinkTier[selectedDrinkIndex].name or "Starter Drink"
		pcall(function()
			ReplicatedStorage.RemoteEvents.DrinkEvent:FireServer(chosen)
		end)
		task.wait(drinkDelay)
	end
end)

AutoFarm:Toggle("Auto Burst Drink (Multi-Fire)", function(state)
	getgenv().autodrinkBurst = state
	while getgenv().autodrinkBurst do
		local best = FindBestDrinkName()
		for _ = 1, burstCount do
			if not getgenv().autodrinkBurst then break end
			pcall(function()
				ReplicatedStorage.RemoteEvents.DrinkEvent:FireServer(best)
			end)
			task.wait(0.04)
		end
		task.wait(drinkDelay)
	end
end)

AutoFarm:Toggle("Auto Drink + Equip Combo", function(state)
	getgenv().autodrinkCombo = state
	while getgenv().autodrinkCombo do
		RunAutoEquipEngine()
		local best = FindBestDrinkName()
		pcall(function()
			ReplicatedStorage.RemoteEvents.DrinkEvent:FireServer(best)
		end)
		task.wait(drinkDelay)
	end
end)

AutoFarm:Toggle("Auto Drink + Prestige Sync", function(state)
	getgenv().autodrinkPrestigeSync = state
	while getgenv().autodrinkPrestigeSync do
		local best = FindBestDrinkName()
		pcall(function()
			ReplicatedStorage.RemoteEvents.DrinkEvent:FireServer(best)
			ReplicatedStorage.RemoteEvents.PrestigeEvent:FireServer()
		end)
		task.wait(math.max(0.5, drinkDelay))
	end
end)

AutoFarm:Toggle("Fast Drink", function(state)
	if state then
		pcall(function()
			loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/v2.lua"))()
		end)
	end
end)

AutoFarm:Toggle("Auto Equip", function(state)
	getgenv().equip = state
	while getgenv().equip do
		RunAutoEquipEngine()
		task.wait(0.8)
	end
end)

AutoFarm:Toggle("Auto Unlock / Buy Drinks", function(state)
	getgenv().autoBuyDrinks = state
	while getgenv().autoBuyDrinks do
		pcall(function()
			local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
			if remotes then
				for _, rem in ipairs(remotes:GetChildren()) do
					if rem:IsA("RemoteEvent") then
						local n = rem.Name:lower()
						if n:find("buy") or n:find("unlock") or n:find("drink") or n:find("shop") then
							for _, d in ipairs(drinkTier) do
								rem:FireServer(d.name)
							end
						end
					end
				end
			end
		end)
		task.wait(1.5)
	end
end)

AutoFarm:Toggle("Auto Drop Drink Loop", function(state)
	getgenv().autoDropDrink = state
	while getgenv().autoDropDrink do
		RunAutoEquipEngine()
		task.wait(0.2)
		TriggerNativeDrop()
		task.wait(1.0)
	end
end)

AutoFarm:Label("--- Prestige & Gem Farming ---")
AutoFarm:Toggle("Auto Prestige", function(state)
	getgenv().prestige = state
	while getgenv().prestige do
		pcall(function()
			ReplicatedStorage.RemoteEvents.PrestigeEvent:FireServer()
		end)
		task.wait(0.8)
	end
end)

AutoFarm:Toggle("Auto Collect Gem", function(state)
	getgenv().collectGems = state
	while getgenv().collectGems do
		local gemsFolder = workspace:FindFirstChild("Diamonds")
		local gem = gemsFolder and gemsFolder:FindFirstChild("Diamond")
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if gem and hrp then
			gem.CFrame = hrp.CFrame
		end
		task.wait(0.6)
	end
end)

AutoFarm:Toggle("Auto Collect All Drops", function(state)
	getgenv().collectAllDrops = state
	while getgenv().collectAllDrops do
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if hrp then
			for _, obj in ipairs(workspace:GetDescendants()) do
				if not getgenv().collectAllDrops then break end
				if obj:IsA("TouchTransmitter") and obj.Parent and obj.Parent:IsA("BasePart") then
					local pName = obj.Parent.Name:lower()
					if pName:find("gem") or pName:find("diamond") or pName:find("coin") or pName:find("orb") or pName:find("drop") then
						obj.Parent.CFrame = hrp.CFrame
					end
				end
			end
		end
		task.wait(0.75)
	end
end)

AutoFarm:Toggle("Auto Equip Pickaxe", function(state)
	getgenv().equippickaxe = state
	while getgenv().equippickaxe do
		local bp = player:FindFirstChild("Backpack")
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if bp and hum and bp:FindFirstChild("Pickaxe") then
			hum:EquipTool(bp.Pickaxe)
		end
		task.wait(0.5)
	end
end)

AutoFarm:Toggle("Auto Mine Gems", function(state)
	getgenv().minegems = state
	while getgenv().minegems do
		local char = player.Character
		local pickaxe = char and char:FindFirstChild("Pickaxe")
		if pickaxe and pickaxe:FindFirstChild("Server") and pickaxe.Server:FindFirstChild("Mine") then
			pcall(function()
				pickaxe.Server.Mine:FireServer()
			end)
		end
		task.wait(0.1)
	end
end)

-- LocalPlayer Tab
local customWalkSpeed = 459
local customJumpPower = 120
local flySpeed = 60

LocalPlayer:Button("Fps-Unlocker", function()
	if setfpscap then
		setfpscap(100000)
	end
end)

LocalPlayer:Slider("Custom Speed", 16, 600, 459, function(val)
	customWalkSpeed = val
end)

LocalPlayer:Toggle("WalkSpeed", function(state)
	getgenv().speedHack = state
	while getgenv().speedHack do
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = customWalkSpeed
		end
		task.wait()
	end
end)

LocalPlayer:Slider("Custom JumpPower", 50, 400, 120, function(val)
	customJumpPower = val
end)

LocalPlayer:Toggle("JumpPower", function(state)
	getgenv().jumpHack = state
	while getgenv().jumpHack do
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.UseJumpPower = true
			hum.JumpPower = customJumpPower
		end
		task.wait()
	end
end)

LocalPlayer:Slider("Camera FOV", 70, 120, 70, function(val)
	if workspace.CurrentCamera then
		workspace.CurrentCamera.FieldOfView = val
	end
end)

LocalPlayer:Toggle("Walk on Water", function(bool)
getgenv().walkonwater = bool
	for i,v in pairs(workspace:GetChildren()) do
		if v:IsA("Part") then
			if v.Color == Color3.fromRGB(9, 137, 207) then
				v.CanCollide = getgenv().walkonwater
			end
		end
	end
end)


LocalPlayer:Slider("Fly Speed", 16, 200, 60, function(val)
	flySpeed = val
end)

LocalPlayer:Toggle("Fly", function(state)
	getgenv().flyEnabled = state
	if getgenv().flyConn then
		getgenv().flyConn:Disconnect()
		getgenv().flyConn = nil
	end
	if state then
		getgenv().flyConn = RunService.RenderStepped:Connect(function()
			if not getgenv().flyEnabled then return end
			local char = player.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local cam = workspace.CurrentCamera
			if hrp and hum and cam then
				hum.PlatformStand = true
				local moveDir = hum.MoveDirection
				local upDown = 0
				if UserInputService:IsKeyDown(Enum.KeyCode.Space) then upDown += 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then upDown -= 1 end
				local vel = (cam.CFrame.LookVector * moveDir.Z * -1 + cam.CFrame.RightVector * moveDir.X) * flySpeed
				if moveDir.Magnitude < 0.05 then vel = Vector3.zero end
				vel += Vector3.new(0, upDown * flySpeed, 0)
				hrp.AssemblyLinearVelocity = vel
			end
		end)
	else
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.PlatformStand = false end
	end
end)

LocalPlayer:Toggle("Inf Jump", function(state)
	getgenv().infJump = state
	if state then
		if getgenv().jumpConnection then
			getgenv().jumpConnection:Disconnect()
		end
		getgenv().jumpConnection = UserInputService.JumpRequest:Connect(function()
			if getgenv().infJump then
				local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				if hum then
					hum:ChangeState("Jumping")
				end
			end
		end)
	else
		if getgenv().jumpConnection then
			getgenv().jumpConnection:Disconnect()
			getgenv().jumpConnection = nil
		end
	end
end)

LocalPlayer:Toggle("Noclip", function(state)
	getgenv().noclip = state
	if state then
		if getgenv().noclipConn then getgenv().noclipConn:Disconnect() end
		getgenv().noclipConn = RunService.Stepped:Connect(function()
			if getgenv().noclip and player.Character then
				for _, part in ipairs(player.Character:GetDescendants()) do
					if part:IsA("BasePart") then
						part.CanCollide = false
					end
				end
			end
		end)
	else
		if getgenv().noclipConn then
			getgenv().noclipConn:Disconnect()
			getgenv().noclipConn = nil
		end
	end
end)

LocalPlayer:Toggle("Fullbright", function(state)
	if state then
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.FogEnd = 100000
		Lighting.GlobalShadows = false
	else
		Lighting.Brightness = 1
		Lighting.GlobalShadows = true
	end
end)

LocalPlayer:Toggle("Player ESP Highlights", function(state)
	getgenv().playerESP = state
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and plr.Character then
			local existing = plr.Character:FindFirstChild("AveryESP")
			if existing then existing:Destroy() end
			if state then
				local hl = Instance.new("Highlight")
				hl.Name = "AveryESP"
				hl.FillColor = Theme.Accent
				hl.OutlineColor = Color3.new(1, 1, 1)
				hl.FillTransparency = 0.65
				hl.Parent = plr.Character
			end
		end
	end
end)

LocalPlayer:Button("Reset", function()
	if player.Character then
		player.Character:BreakJoints()
	end
end)

local rejoinConn
LocalPlayer:Toggle("Auto Rejoin", function(state)
	if state then
		if rejoinConn then rejoinConn:Disconnect() end
		rejoinConn = GuiService.ErrorMessageChanged:Connect(function()
			if GuiService:GetErrorMessage() ~= "" then
				task.wait(0.5)
				TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
			end
		end)
	else
		if rejoinConn then
			rejoinConn:Disconnect()
			rejoinConn = nil
		end
	end
end)

LocalPlayer:Button("Rejoin Current Server", function()
	TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
end)

LocalPlayer:Button("Server Hop", function()
	pcall(function()
		local req = game:HttpGet(string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=25", game.PlaceId))
		local data = HttpService:JSONDecode(req)
		if data and type(data.data) == "table" then
			for _, srv in ipairs(data.data) do
				if srv.id ~= game.JobId and srv.playing < srv.maxPlayers then
					TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, player)
					break
				end
			end
		end
	end)
end)

LocalPlayer:Toggle("Night", function(state)
	Lighting.ClockTime = state and 0 or 14
end)

LocalPlayer:Toggle("Sit", function(state)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Sit = state
	end
end)

LocalPlayer:Button("Auto Spawn", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Auto%20Spawn.lua"))()
	end)
end)

LocalPlayer:Button("List", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/User's.lua"))()
	end)
end)

LocalPlayer:Button("TP Gui", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Teleport.lua"))()
	end)
end)

LocalPlayer:Button("Cloud Stand", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Cloud.lua"))()
	end)
end)

LocalPlayer:Button("VoidStand", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/VoidStand.lua"))()
	end)
end)

LocalPlayer:Toggle("Burp Counter", function(state)
	if state then
		pcall(function()
			loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Burp%20anti%20counter.lua"))()
		end)
	end
end)

-- Teleports Tab
local function tweenHRP(targetCFrame)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if hrp then
		TweenService:Create(hrp, TweenInfo.new(0.2, Enum.EasingStyle.Linear), {CFrame = targetCFrame}):Play()
	end
end

Teleport:Button("Copy Current CFrame", function()
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if hrp and setclipboard then
		local pos = hrp.Position
		setclipboard(string.format("CFrame.new(%.2f, %.2f, %.2f)", pos.X, pos.Y, pos.Z))
	end
end)

Teleport:Button("Safe Zone", function() tweenHRP(CFrame.new(-46, 48, -15)) end)
Teleport:Button("Pet Shop", function() tweenHRP(CFrame.new(311, 52, 103)) end)
Teleport:Button("Disco Island", function() tweenHRP(CFrame.new(63, 48, 636)) end)
Teleport:Button("Cloud One", function() tweenHRP(CFrame.new(296, 566, 689)) end)
Teleport:Button("Cloud Second", function() tweenHRP(CFrame.new(-1224, 557, -318)) end)
Teleport:Button("Sky Island", function() tweenHRP(CFrame.new(2132, 1456, -1034)) end)
Teleport:Button("SafePlace", function() tweenHRP(CFrame.new(167, 48.28, -5357)) end)
Teleport:Button("SafePlace v2", function() tweenHRP(CFrame.new(0, 3605, 0)) end)
Teleport:Button("FavSpot", function() tweenHRP(CFrame.new(60.12, 18.25, -72)) end)
Teleport:Button("Water Spot", function() tweenHRP(CFrame.new(-564, 40, 605)) end)
Teleport:Button("Hotel", function() tweenHRP(CFrame.new(-1198.279052734375, 44.315752029418945, -5.583522319793701)) end)

-- Misc Tab
Misc:Button("Bp Counter", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Bp%20Counter.lua"))()
	end)
end)

Misc:Button("Infinity Yield", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"))()
	end)
end)

Misc:Toggle("Anti Kick", function(state)
	if not state then return end
	local mt = getrawmetatable and getrawmetatable(game)
	local old = mt and mt.__namecall
	local protect = newcclosure or protect_function
	if not mt or not old or not protect then return end

	setreadonly(mt, false)
	mt.__namecall = protect(function(self, ...)
		local method = getnamecallmethod()
		if method == "Kick" then
			task.wait(9e9)
			return
		end
		return old(self, ...)
	end)
	if hookfunction then
		hookfunction(player.Kick, protect(function()
			task.wait(9e9)
		end))
	end
end)

Misc:Toggle("Anti Afk", function(state)
	if state then
		pcall(function()
			loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Anti%20Afk"))()
		end)
	end
end)

Misc:Button("Battery", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Battery.lua"))()
	end)
end)

Misc:Button("SafePlace", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/SafePlace%20v1"))()
	end)
end)

Misc:Button("Plate", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Plate.lua"))()
	end)
end)

Misc:Button("Castle", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Castle.lua"))()
	end)
end)

Misc:Button("Spectate Gui", function(state)
if state then
pcall(function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Spectate.lua"))()
end)

-- Scripts Tab
Scripts:Label("--- External Modules ---")
Scripts:Button("SimonHax", function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/main/SimonHax"))()
end)
Scripts:Button("Orion V1", function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Orion%20Lib.lua"))()
end)
Scripts:Button("V7", function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/V7"))()
end)
Scripts:Button("Emotes-Hub", function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Emotes.lua"))()
end)

Scripts:Button("Shift-Lock", function()
       loadstring(game:HttpGet("https://scriptblox.com/raw/Universal-Script-Permanent-Shiftlock-7513"))()
end)		

Scripts:Button("Slow-Drink", function()
       loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Slow.lua"))()
end)		

Scripts:Button("ZeroHub", function()
           loadstring(game:HttpGet("https://gist.githubusercontent.com/RikoTheDemonHunter/a1bf0423e73a5293c014042960cf4767/raw/faaa622081cbf015f0f54efb256e2ba182b57bca/*****.lua"))()
end)		
Scripts:Button("Avery", function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Zero.lua"))()
end)

Scripts:Button("FriendList", function()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/FriendList.lua"))()
end)

-- Credits Tab (with Live Burp Counter & Prestige Counter)
Credits:Label("--- Live Player Counters ---")
local burpCounterLbl = Credits:Label("💨 Burp Points: Loading...", true)
local prestigeCounterLbl = Credits:Label("👑 Prestige: Loading...", true)

Credits:Label("--- Hub Info ---")
Credits:Label("Developer: Avery")
Credits:Label("Build Architecture: Modern UI Premium")
Credits:Label("Discord: 90averyxx")
Credits:Label("WhiteList System")

local DateTimeLabel = Credits:Label("Date & Time: Loading...")
local LocationLabel = Credits:Label("Location: Loading...")

task.spawn(function()
	while task.wait(1) do
		if DateTimeLabel and DateTimeLabel.Parent then
			DateTimeLabel.Text = "Date & Time: " .. os.date("%A, %B %d %Y | %I:%M:%S %p")
		else
			break
		end
	end
end)

-- Live Stat Tracker for Burp Points & Prestige
task.spawn(function()
	local ls = player:WaitForChild("leaderstats", 15)
	if not ls then
		burpCounterLbl.Text = "  💨 Burp Points: N/A"
		prestigeCounterLbl.Text = "  👑 Prestige: N/A"
		return
	end

	local function findStat(keyword)
		for _, child in ipairs(ls:GetChildren()) do
			if child:IsA("ValueBase") and child.Name:lower():find(keyword) then
				return child
			end
		end
		return nil
	end

	local burpStat = ls:FindFirstChild("Burp points") or findStat("burp")
	local prestigeStat = ls:FindFirstChild("Prestige") or findStat("prestige")

	local startBurp = burpStat and tonumber(burpStat.Value) or 0
	local startPrestige = prestigeStat and tonumber(prestigeStat.Value) or 0

	local function refreshCounters()
		if burpStat and burpCounterLbl.Parent then
			local curB = tonumber(burpStat.Value) or 0
			local diffB = math.max(0, curB - startBurp)
			burpCounterLbl.Text = string.format("  💨 Burp Points: %s (+%s)", FormatNumber(curB), FormatNumber(diffB))
		end
		if prestigeStat and prestigeCounterLbl.Parent then
			local curP = tonumber(prestigeStat.Value) or 0
			local diffP = math.max(0, curP - startPrestige)
			prestigeCounterLbl.Text = string.format("  👑 Prestige: %s (+%s)", FormatNumber(curP), FormatNumber(diffP))
		end
	end

	refreshCounters()
	if burpStat then
		burpStat.Changed:Connect(refreshCounters)
	end
	if prestigeStat then
		prestigeStat.Changed:Connect(refreshCounters)
	end
end)
