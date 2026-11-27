local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer

-- ==========================================
-- 1. CONFIGURATION & PERSISTENCE
-- ==========================================
local Config = {
	FileName = "AveryHubConfig.json",
	SwitcherUrl = "https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/switcher.json",
	BanlistUrl = "https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Banlist.json",
	Data = {}
}

function Config:Load()
	if isfile and readfile and isfile(self.FileName) then
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(readfile(self.FileName))
		end)
		if ok and type(decoded) == "table" then
			self.Data = decoded
		end
	end
end

function Config:Save()
	if writefile then
		pcall(function()
			local encoded = HttpService:JSONEncode(self.Data)
			writefile(self.FileName, encoded)
		end)
	end
end

function Config:Get(key, default)
	if self.Data[key] ~= nil then
		return self.Data[key]
	end
	return default
end

function Config:Set(key, value)
	self.Data[key] = value
	self:Save()
end

Config:Load()

-- ==========================================
-- 2. THEME PALETTE
-- ==========================================
local Theme = {
	Background = Color3.fromRGB(14, 16, 26),
	Elevated = Color3.fromRGB(22, 25, 38),
	Card = Color3.fromRGB(27, 31, 46),
	SideBar = Color3.fromRGB(10, 12, 20),
	Accent = Color3.fromRGB(0, 200, 255),
	TextColor = Color3.fromRGB(245, 248, 255),
	MutedText = Color3.fromRGB(165, 172, 190),
	Alert = Color3.fromRGB(255, 80, 95),
	Success = Color3.fromRGB(0, 225, 135),
	Highlight = Color3.fromRGB(255, 215, 0)
}

local ACCENT_PRESETS = {
	["Ethereal Blue"] = Color3.fromRGB(0, 200, 255),
	["Light Blue"] = Color3.fromRGB(130, 215, 255),
	["Lime"] = Color3.fromRGB(110, 240, 95),
	["Pink"] = Color3.fromRGB(255, 110, 200),
	["Red"] = Color3.fromRGB(255, 75, 75),
	["Orange"] = Color3.fromRGB(255, 140, 50)
}

-- ==========================================
-- 3. WHITELIST & BANLIST VERIFICATION
-- ==========================================
local function containsId(list, targetId)
	if type(list) ~= "table" then return false end
	for _, id in ipairs(list) do
		if id == targetId then
			return true
		end
	end
	return false
end

local function fetchRemoteAuth()
	local banData, whitelist, enabled = {}, {}, true

	pcall(function()
		local raw = game:HttpGet(Config.BanlistUrl)
		local decoded = HttpService:JSONDecode(raw)
		if type(decoded) == "table" then
			banData = decoded.banned or decoded
		end
	end)

	pcall(function()
		local raw = game:HttpGet(Config.SwitcherUrl)
		local data = HttpService:JSONDecode(raw)
		if type(data) == "table" then
			enabled = (data.enabled ~= false)
			whitelist = data.whitelist or {}
		end
	end)

	return containsId(whitelist, player.UserId), containsId(banData, player.UserId), enabled
end

-- Modernized Intro Screen
local introGui = Instance.new("ScreenGui")
introGui.Name = "AveryHubIntro"
introGui.ResetOnSpawn = false
introGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
introGui.Parent = player:WaitForChild("PlayerGui")

local introFrame = Instance.new("Frame")
introFrame.Size = UDim2.new(0, 440, 0, 260)
introFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
introFrame.AnchorPoint = Vector2.new(0.5, 0.5)
introFrame.BackgroundColor3 = Theme.Background
introFrame.BackgroundTransparency = 0.08
introFrame.BorderSizePixel = 0
introFrame.Parent = introGui

Instance.new("UICorner", introFrame).CornerRadius = UDim.new(0, 16)

local introScale = Instance.new("UIScale")
introScale.Scale = UserInputService.TouchEnabled and 1.05 or 1
introScale.Parent = introFrame

local introStroke = Instance.new("UIStroke")
introStroke.Color = Theme.Accent
introStroke.Thickness = 1.8
introStroke.Transparency = 0.25
introStroke.Parent = introFrame

local dateLabel = Instance.new("TextLabel")
dateLabel.AnchorPoint = Vector2.new(0.5, 1)
dateLabel.Position = UDim2.new(0.5, 0, 0, -10)
dateLabel.Size = UDim2.new(1, 0, 0, 24)
dateLabel.BackgroundTransparency = 1
dateLabel.Font = Enum.Font.GothamSemibold
dateLabel.TextSize = 13
dateLabel.TextColor3 = Theme.Highlight
dateLabel.TextTransparency = 1
dateLabel.Text = os.date("%A, %B %d %Y  |  %I:%M:%S %p")
dateLabel.Parent = introFrame

TweenService:Create(dateLabel, TweenInfo.new(1.0), {TextTransparency = 0}):Play()

task.spawn(function()
	while introGui.Parent do
		dateLabel.Text = os.date("%A, %B %d %Y  |  %I:%M:%S %p")
		task.wait(1)
	end
end)

task.spawn(function()
	while introGui.Parent do
		TweenService:Create(introStroke, TweenInfo.new(1.8, Enum.EasingStyle.Sine), {Transparency = 0.65}):Play()
		task.wait(1.8)
		TweenService:Create(introStroke, TweenInfo.new(1.8, Enum.EasingStyle.Sine), {Transparency = 0.2}):Play()
		task.wait(1.8)
	end
end)

local introTitle = Instance.new("TextLabel")
introTitle.Size = UDim2.new(1, -36, 0, 34)
introTitle.Position = UDim2.new(0, 18, 0, 16)
introTitle.BackgroundTransparency = 1
introTitle.Font = Enum.Font.GothamBold
introTitle.TextSize = 20
introTitle.TextColor3 = Theme.TextColor
introTitle.TextXAlignment = Enum.TextXAlignment.Left
introTitle.Text = "Avery Hub | Whitelist Verification"
introTitle.Parent = introFrame

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -36, 0, 28)
statusLabel.Position = UDim2.new(0, 18, 0, 54)
statusLabel.BackgroundTransparency = 1
statusLabel.Font = Enum.Font.GothamMedium
statusLabel.TextSize = 15
statusLabel.TextColor3 = Theme.Accent
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Text = "✨ Initializing..."
statusLabel.Parent = introFrame

local logScroll = Instance.new("ScrollingFrame")
logScroll.Size = UDim2.new(1, -36, 0, 105)
logScroll.Position = UDim2.new(0, 18, 0, 92)
logScroll.BackgroundColor3 = Theme.SideBar
logScroll.BackgroundTransparency = 0.45
logScroll.BorderSizePixel = 0
logScroll.ScrollBarThickness = 3
logScroll.ScrollBarImageColor3 = Theme.Accent
logScroll.Parent = introFrame
Instance.new("UICorner", logScroll).CornerRadius = UDim.new(0, 10)

local logList = Instance.new("UIListLayout")
logList.Padding = UDim.new(0, 4)
logList.Parent = logScroll
logList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	logScroll.CanvasSize = UDim2.new(0, 0, 0, logList.AbsoluteContentSize.Y + 8)
end)

local function appendLog(msg, color)
	local entry = Instance.new("TextLabel")
	entry.Size = UDim2.new(1, -12, 0, 20)
	entry.Position = UDim2.new(0, 6, 0, 0)
	entry.BackgroundTransparency = 1
	entry.Font = Enum.Font.Code
	entry.TextSize = 12
	entry.TextColor3 = color or Theme.MutedText
	entry.TextXAlignment = Enum.TextXAlignment.Left
	entry.Text = "> " .. msg
	entry.Parent = logScroll
end

local outroLabel = Instance.new("TextLabel")
outroLabel.Size = UDim2.new(1, -36, 0, 24)
outroLabel.Position = UDim2.new(0, 18, 1, -34)
outroLabel.BackgroundTransparency = 1
outroLabel.Font = Enum.Font.GothamBold
outroLabel.TextSize = 13
outroLabel.TextColor3 = Color3.fromRGB(255, 110, 165)
outroLabel.TextTransparency = 1
outroLabel.Text = "💖 Show your support by following Avery on Discord!"
outroLabel.Parent = introFrame
TweenService:Create(outroLabel, TweenInfo.new(0.8), {TextTransparency = 0}):Play()

local function setStatus(newText, delayTime, color)
	if color then statusLabel.TextColor3 = color end
	local fadeOut = TweenService:Create(statusLabel, TweenInfo.new(0.22), {TextTransparency = 1})
	fadeOut:Play()
	fadeOut.Completed:Wait()
	statusLabel.Text = newText
	appendLog(newText, color or Theme.TextColor)
	TweenService:Create(statusLabel, TweenInfo.new(0.22), {TextTransparency = 0}):Play()
	task.wait(delayTime or 0.8)
end

task.wait(0.4)
setStatus("✨ Welcome to Avery Hub", 0.8, Theme.Accent)
appendLog("Checking user ID: " .. tostring(player.UserId))

local whitelisted, banned = fetchRemoteAuth()
local enabled = true
pcall(function()
	local data = HttpService:JSONDecode(game:HttpGet(Config.SwitcherUrl))
	if type(data) == "table" then enabled = (data.enabled ~= false) end
end)

if banned then
	setStatus("🚫 You are BANNED!", 1.8, Theme.Alert)
	player:Kick("🚫 You are banned from Avery Hub.")
	return
elseif not whitelisted and not enabled then
	setStatus("❌ Verification Disabled via Killswitch.", 1.8, Theme.Alert)
	player:Kick("❌ System Kill Switch Active.")
	return
elseif not whitelisted then
	setStatus("❌ Access Denied: Not Whitelisted.", 1.8, Theme.Alert)
	player:Kick("❌ You are not whitelisted!")
	return
end

setStatus("✅ Verification Successful!", 0.9, Theme.Success)
TweenService:Create(introFrame, TweenInfo.new(0.4), {BackgroundTransparency = 1}):Play()
TweenService:Create(introScale, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0.85}):Play()
task.wait(0.42)
introGui:Destroy()

-- ==========================================
-- 4. MODERN UI LIBRARY
-- ==========================================
local ModernLib = {}

local function makeDraggable(target, handle, screenGui)
	local dragging, dragInput, dragStart, startPos

	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = target.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	handle.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if input == dragInput and dragging and screenGui.Parent then
			local delta = input.Position - dragStart
			TweenService:Create(target, TweenInfo.new(0.07, Enum.EasingStyle.Sine), {
				Position = UDim2.new(
					startPos.X.Scale,
					startPos.X.Offset + delta.X,
					startPos.Y.Scale,
					startPos.Y.Offset + delta.Y
				)
			}):Play()
		end
	end)
end

function ModernLib:CreateMain(hubTitle)
	local ScreenGui = Instance.new("ScreenGui")
	ScreenGui.Name = "AveryHubUI"
	ScreenGui.ResetOnSpawn = false
	ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	local okParent = pcall(function() ScreenGui.Parent = game:GetService("CoreGui") end)
	if not okParent or not ScreenGui.Parent then
		ScreenGui.Parent = player:WaitForChild("PlayerGui")
	end

	local MainFrame = Instance.new("Frame")
	MainFrame.Name = "Main"
	MainFrame.Size = UDim2.new(0, 560, 0, 370)
	MainFrame.Position = UDim2.new(0.5, -280, 0.5, -185)
	MainFrame.BackgroundColor3 = Theme.Background
	MainFrame.BorderSizePixel = 0
	MainFrame.Parent = ScreenGui
	Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 14)

	local MainStroke = Instance.new("UIStroke")
	MainStroke.Color = Theme.Accent
	MainStroke.Thickness = 1.6
	MainStroke.Parent = MainFrame

	local MinimizeBtn = Instance.new("TextButton")
	MinimizeBtn.Name = "MinimizeButton"
	MinimizeBtn.Size = UDim2.new(0, 54, 0, 54)
	MinimizeBtn.Position = UDim2.new(0, 20, 0.5, -27)
	MinimizeBtn.BackgroundColor3 = Theme.Elevated
	MinimizeBtn.BorderSizePixel = 0
	MinimizeBtn.Text = "⚡"
	MinimizeBtn.TextColor3 = Theme.Accent
	MinimizeBtn.TextSize = 24
	MinimizeBtn.Font = Enum.Font.GothamBold
	MinimizeBtn.Visible = false
	MinimizeBtn.Active = true
	MinimizeBtn.Parent = ScreenGui
	Instance.new("UICorner", MinimizeBtn).CornerRadius = UDim.new(1, 0)

	local MinStroke = Instance.new("UIStroke")
	MinStroke.Color = Theme.Accent
	MinStroke.Thickness = 2
	MinStroke.Parent = MinimizeBtn

	makeDraggable(MinimizeBtn, MinimizeBtn, ScreenGui)
	makeDraggable(MainFrame, MainFrame, ScreenGui)

	MinimizeBtn.MouseButton1Click:Connect(function()
		MinimizeBtn.Visible = false
		MainFrame.Visible = true
	end)

	UserInputService.InputBegan:Connect(function(key, gp)
		if not gp and key.KeyCode == Enum.KeyCode.LeftAlt and ScreenGui.Parent then
			ScreenGui.Enabled = not ScreenGui.Enabled
		end
	end)

	local TopBar = Instance.new("Frame")
	TopBar.Name = "TopBar"
	TopBar.Size = UDim2.new(1, 0, 0, 44)
	TopBar.BackgroundColor3 = Theme.SideBar
	TopBar.BackgroundTransparency = 0.35
	TopBar.BorderSizePixel = 0
	TopBar.Parent = MainFrame
	Instance.new("UICorner", TopBar).CornerRadius = UDim.new(0, 14)

	local TitleLabel = Instance.new("TextLabel")
	TitleLabel.Size = UDim2.new(1, -90, 1, 0)
	TitleLabel.Position = UDim2.new(0, 16, 0, 0)
	TitleLabel.BackgroundTransparency = 1
	TitleLabel.Font = Enum.Font.GothamBold
	TitleLabel.Text = hubTitle
	TitleLabel.TextColor3 = Theme.Accent
	TitleLabel.TextSize = 17
	TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
	TitleLabel.Parent = TopBar

	local CloseBtn = Instance.new("ImageButton")
	CloseBtn.Size = UDim2.new(0, 24, 0, 24)
	CloseBtn.Position = UDim2.new(1, -36, 0.5, -12)
	CloseBtn.BackgroundTransparency = 1
	CloseBtn.Image = "rbxassetid://3926305904"
	CloseBtn.ImageRectOffset = Vector2.new(284, 4)
	CloseBtn.ImageRectSize = Vector2.new(24, 24)
	CloseBtn.ImageColor3 = Theme.Alert
	CloseBtn.Parent = TopBar

	CloseBtn.MouseButton1Click:Connect(function()
		MainFrame.Visible = false
		MinimizeBtn.Visible = true
	end)

	player.Chatted:Connect(function(msg)
		local lowered = msg:lower()
		if lowered == "!terminate" or lowered == "!kill" then
			ScreenGui:Destroy()
		end
	end)

	local SideBar = Instance.new("ScrollingFrame")
	SideBar.Size = UDim2.new(0, 145, 1, -60)
	SideBar.Position = UDim2.new(0, 12, 0, 50)
	SideBar.BackgroundColor3 = Theme.SideBar
	SideBar.BorderSizePixel = 0
	SideBar.ScrollBarThickness = 2
	SideBar.Parent = MainFrame
	Instance.new("UICorner", SideBar).CornerRadius = UDim.new(0, 10)

	local SidePadding = Instance.new("UIPadding")
	SidePadding.PaddingTop = UDim.new(0, 6)
	SidePadding.PaddingBottom = UDim.new(0, 6)
	SidePadding.PaddingLeft = UDim.new(0, 6)
	SidePadding.PaddingRight = UDim.new(0, 6)
	SidePadding.Parent = SideBar

	local SideList = Instance.new("UIListLayout")
	SideList.Padding = UDim.new(0, 6)
	SideList.Parent = SideBar
	SideList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		SideBar.CanvasSize = UDim2.new(0, 0, 0, SideList.AbsoluteContentSize.Y + 14)
	end)

	local Container = Instance.new("Frame")
	Container.Size = UDim2.new(1, -177, 1, -60)
	Container.Position = UDim2.new(0, 165, 0, 50)
	Container.BackgroundTransparency = 1
	Container.Parent = MainFrame

	-- Accent registration & live theme engine
	local accentObjects = {}
	local tabButtons = {}
	local activePage = nil
	local activeCycleConn = nil

	local function RegisterAccent(instance, property)
		table.insert(accentObjects, {Obj = instance, Prop = property})
		instance[property] = Theme.Accent
	end

	RegisterAccent(MainStroke, "Color")
	RegisterAccent(MinStroke, "Color")
	RegisterAccent(MinimizeBtn, "TextColor3")
	RegisterAccent(TitleLabel, "TextColor3")
	RegisterAccent(SideBar, "ScrollBarImageColor3")
	RegisterAccent(logScroll, "ScrollBarImageColor3")

	local function pushAccent(color)
		Theme.Accent = color
		for _, item in ipairs(accentObjects) do
			if item.Obj and item.Obj.Parent then
				item.Obj[item.Prop] = color
			end
		end
		for _, btnInfo in ipairs(tabButtons) do
			if btnInfo.Page == activePage then
				btnInfo.Button.TextColor3 = color
			end
		end
	end

	local function stopCycle()
		if activeCycleConn then
			activeCycleConn:Disconnect()
			activeCycleConn = nil
		end
	end

	local function applyTheme(themeName)
		stopCycle()
		if themeName == "Rainbow" then
			activeCycleConn = RunService.RenderStepped:Connect(function()
				local hue = (os.clock() % 4) / 4
				pushAccent(Color3.fromHSV(hue, 1, 1))
			end)
		elseif themeName == "Ethereal Cycle" then
			activeCycleConn = RunService.RenderStepped:Connect(function()
				local wave = (math.sin(os.clock() * 1.4) + 1) / 2
				local blended = Color3.fromRGB(0, 170, 255):Lerp(Color3.fromRGB(255, 100, 200), wave)
				pushAccent(blended)
			end)
		else
			pushAccent(ACCENT_PRESETS[themeName] or ACCENT_PRESETS["Ethereal Blue"])
		end
	end

	local Tabs = {}

	function Tabs:SetTheme(themeName)
		Config:Set("ActiveTheme", themeName)
		applyTheme(themeName)
	end

	function Tabs:SetStyle(styleName)
		Config:Set("ActiveStyle", styleName)
		if styleName == "Transparent" then
			MainFrame.BackgroundTransparency = 0.48
			MainFrame.BackgroundColor3 = Theme.Background
			SideBar.BackgroundTransparency = 0.58
			SideBar.BackgroundColor3 = Theme.SideBar
			MainStroke.Thickness = 1.5
		elseif styleName == "Glossy" then
			MainFrame.BackgroundTransparency = 0.22
			MainFrame.BackgroundColor3 = Color3.fromRGB(30, 34, 52)
			SideBar.BackgroundTransparency = 0.38
			SideBar.BackgroundColor3 = Color3.fromRGB(18, 22, 36)
			MainStroke.Thickness = 2.4
		else
			MainFrame.BackgroundTransparency = 0
			MainFrame.BackgroundColor3 = Theme.Background
			SideBar.BackgroundTransparency = 0
			SideBar.BackgroundColor3 = Theme.SideBar
			MainStroke.Thickness = 1.6
		end
	end

	function Tabs:Tab(tabName)
		local TabBtn = Instance.new("TextButton")
		TabBtn.Size = UDim2.new(1, 0, 0, 34)
		TabBtn.BackgroundColor3 = Theme.Card
		TabBtn.BorderSizePixel = 0
		TabBtn.Font = Enum.Font.GothamSemibold
		TabBtn.TextColor3 = Theme.MutedText
		TabBtn.TextSize = 13
		TabBtn.Text = tabName
		TabBtn.Parent = SideBar
		Instance.new("UICorner", TabBtn).CornerRadius = UDim.new(0, 8)

		local Page = Instance.new("ScrollingFrame")
		Page.Size = UDim2.new(1, 0, 1, 0)
		Page.BackgroundTransparency = 1
		Page.BorderSizePixel = 0
		Page.ScrollBarThickness = 3
		Page.Visible = false
		Page.Parent = Container
		RegisterAccent(Page, "ScrollBarImageColor3")

		local PagePadding = Instance.new("UIPadding")
		PagePadding.PaddingTop = UDim.new(0, 2)
		PagePadding.PaddingBottom = UDim.new(0, 8)
		PagePadding.PaddingRight = UDim.new(0, 6)
		PagePadding.Parent = Page

		local PageList = Instance.new("UIListLayout")
		PageList.Padding = UDim.new(0, 8)
		PageList.Parent = Page
		PageList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			Page.CanvasSize = UDim2.new(0, 0, 0, PageList.AbsoluteContentSize.Y + 14)
		end)

		table.insert(tabButtons, {Button = TabBtn, Page = Page})

		local function activate()
			activePage = Page
			for _, child in ipairs(Container:GetChildren()) do
				if child:IsA("ScrollingFrame") then
					child.Visible = (child == Page)
				end
			end
			for _, info in ipairs(tabButtons) do
				info.Button.TextColor3 = (info.Page == Page) and Theme.Accent or Theme.MutedText
				info.Button.BackgroundColor3 = (info.Page == Page) and Theme.Elevated or Theme.Card
			end
		end

		TabBtn.MouseButton1Click:Connect(activate)
		if not activePage then
			activate()
		end

		local Elements = {}

		function Elements:Toggle(toggleName, callback)
			local ToggleFrame = Instance.new("Frame")
			ToggleFrame.Size = UDim2.new(1, 0, 0, 38)
			ToggleFrame.BackgroundColor3 = Theme.Elevated
			ToggleFrame.BorderSizePixel = 0
			ToggleFrame.Parent = Page
			Instance.new("UICorner", ToggleFrame).CornerRadius = UDim.new(0, 8)

			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(0.72, 0, 1, 0)
			lbl.Position = UDim2.new(0, 12, 0, 0)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamMedium
			lbl.Text = toggleName
			lbl.TextColor3 = Theme.TextColor
			lbl.TextSize = 14
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Parent = ToggleFrame

			local StatusBtn = Instance.new("TextButton")
			StatusBtn.Size = UDim2.new(0, 50, 0, 24)
			StatusBtn.Position = UDim2.new(1, -60, 0.5, -12)
			StatusBtn.BackgroundColor3 = Theme.SideBar
			StatusBtn.BorderSizePixel = 0
			StatusBtn.Font = Enum.Font.GothamBold
			StatusBtn.TextSize = 11
			StatusBtn.Parent = ToggleFrame
			Instance.new("UICorner", StatusBtn).CornerRadius = UDim.new(0, 6)

			local state = Config:Get(toggleName, false)

			local function renderState(isOn)
				StatusBtn.Text = isOn and "ON" or "OFF"
				StatusBtn.TextColor3 = isOn and Theme.Success or Theme.Alert
			end

			renderState(state)
			if state then
				task.spawn(callback, true)
			end

			StatusBtn.MouseButton1Click:Connect(function()
				state = not state
				renderState(state)
				Config:Set(toggleName, state)
				task.spawn(callback, state)
			end)
		end

		function Elements:Button(btnName, callback)
			local Btn = Instance.new("TextButton")
			Btn.Size = UDim2.new(1, 0, 0, 38)
			Btn.BackgroundColor3 = Theme.Card
			Btn.BorderSizePixel = 0
			Btn.Font = Enum.Font.GothamSemibold
			Btn.Text = btnName
			Btn.TextColor3 = Theme.Accent
			Btn.TextSize = 14
			Btn.Parent = Page
			Instance.new("UICorner", Btn).CornerRadius = UDim.new(0, 8)
			RegisterAccent(Btn, "TextColor3")

			Btn.MouseButton1Click:Connect(function()
				task.spawn(callback)
			end)
		end

		function Elements:Label(textString)
			local Lbl = Instance.new("TextLabel")
			Lbl.Size = UDim2.new(1, 0, 0, 26)
			Lbl.BackgroundTransparency = 1
			Lbl.Font = Enum.Font.GothamBold
			Lbl.Text = textString
			Lbl.TextColor3 = Theme.MutedText
			Lbl.TextSize = 12
			Lbl.TextXAlignment = Enum.TextXAlignment.Left
			Lbl.Parent = Page
			return Lbl
		end

		return Elements
	end

	-- Apply persisted theme & style on startup
	applyTheme(Config:Get("ActiveTheme", "Ethereal Blue"))
	Tabs:SetStyle(Config:Get("ActiveStyle", "Default"))

	return Tabs
end

-- ==========================================
-- 5. HUB INITIALIZATION & TABS
-- ==========================================
local Library = ModernLib:CreateMain("⚡ Avery Hub V3 |  DrinkHax ⚡")

local AutoFarm = Library:Tab("AutoDrink")
local LocalPlayerTab = Library:Tab("LocalPlayer")
local TeleportTab = Library:Tab("Teleports")
local ThemesTab = Library:Tab("Themes")
local MiscTab = Library:Tab("Misc")
local ScriptsTab = Library:Tab("Scripts")
local CreditsTab = Library:Tab("Credits")

-- Helper to run cleanly cancellable loops per toggle key
local activeLoops = {}
local function setLoop(key, enabled, delaySec, stepFn)
	activeLoops[key] = enabled
	if not enabled then return end

	task.spawn(function()
		while activeLoops[key] do
			stepFn()
			task.wait(delaySec)
		end
	end)
end

-- ==========================================
-- 6. THEMES & STYLE
-- ==========================================
ThemesTab:Label("--- UI Accents ---")
ThemesTab:Button("Ethereal Blue Accent", function() Library:SetTheme("Ethereal Blue") end)
ThemesTab:Button("Light Blue Accent", function() Library:SetTheme("Light Blue") end)
ThemesTab:Button("Lime Accent", function() Library:SetTheme("Lime") end)
ThemesTab:Button("Pink Accent", function() Library:SetTheme("Pink") end)
ThemesTab:Button("Red Accent", function() Library:SetTheme("Red") end)
ThemesTab:Button("Orange Accent", function() Library:SetTheme("Orange") end)
ThemesTab:Button("✨ Ethereal Breathing Cycle", function() Library:SetTheme("Ethereal Cycle") end)
ThemesTab:Button("🌈 Active Rainbow Cycle", function() Library:SetTheme("Rainbow") end)

ThemesTab:Label("--- UI Style & Transparency ---")
ThemesTab:Button("Default Opaque Style", function() Library:SetStyle("Default") end)
ThemesTab:Button("Transparent Style", function() Library:SetStyle("Transparent") end)
ThemesTab:Button("Glossy Glass Style", function() Library:SetStyle("Glossy") end)

-- ==========================================
-- 7. AUTODRINK & FARMING
-- ==========================================
local drinkTier = {
	{req = 2000000, name = "Garlic Juice"},
	{req = 1000000, name = "Thunder Fizz"},
	{req = 500000, name = "Omega Burp Juice"},
	{req = 230000, name = "Atomic Drink"},
	{req = 150000, name = "Ninth Drink"},
	{req = 60000, name = "Eighth Drink"},
	{req = 25000, name = "Seventh Drink"},
	{req = 10000, name = "Sixth Drink"},
	{req = 3500, name = "Fifth Drink"},
	{req = 1600, name = "Fourth Drink"},
	{req = 600, name = "Third Drink"},
	{req = 150, name = "Second Drink"},
	{req = 0, name = "Starter Drink"}
}

local function RunAutoEquipEngine()
	local stats = player:FindFirstChild("leaderstats")
	local burpStat = stats and stats:FindFirstChild("Burp points")
	local burpPoints = burpStat and burpStat.Value or 0
	local bp = player:FindFirstChild("Backpack")
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")

	if not bp or not hum then return end

	for _, drink in ipairs(drinkTier) do
		if burpPoints >= drink.req or bp:FindFirstChild(drink.name) then
			local target = bp:FindFirstChild(drink.name)
			if target then
				hum:EquipTool(target)
			end
			break
		end
	end
end

pcall(function()
	loadstring(game:HttpGet("https://gist.githubusercontent.com/RikoTheDemonHunter/78b69f79b7fa24fd0d20faa46c5cf85f/raw/2bc6ab144c95e2463d72060f2936befae2c5ccf1/Modern%2520Equip.lua"))()
end)

AutoFarm:Toggle("Auto Prestige", function(state)
	getgenv().prestige = state
	setLoop("prestige", state, 0.8, function()
		local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
		if remotes and remotes:FindFirstChild("PrestigeEvent") then
			remotes.PrestigeEvent:FireServer()
		end
	end)
end)

AutoFarm:Toggle("Auto Equip", function(state)
	getgenv().equip = state
	setLoop("equip", state, 0.8, RunAutoEquipEngine)
end)

AutoFarm:Toggle("Auto Collect Gem", function(state)
	getgenv().collectGems = state
	setLoop("collectGems", state, 0.6, function()
		local gemsFolder = workspace:FindFirstChild("Diamonds")
		local gem = gemsFolder and gemsFolder:FindFirstChild("Diamond")
		local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if gem and hrp then
			gem.CFrame = hrp.CFrame
		end
	end)
end)

AutoFarm:Toggle("Auto Drink", function(state)
	getgenv().autodrink = state
	setLoop("autodrink", state, 2.4, function()
		local remotes = ReplicatedStorage:FindFirstChild("RemoteEvents")
		local drinkEvent = remotes and remotes:FindFirstChild("DrinkEvent")
		if drinkEvent then
			for _, drink in ipairs(drinkTier) do
				drinkEvent:FireServer(drink.name)
			end
		end
	end)
end)

AutoFarm:Toggle("Fast Drink", function(state)
	if state then
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/v2.lua"))()
	end
end)

AutoFarm:Toggle("Auto Equip Pickaxe", function(state)
	getgenv().equippickaxe = state
	setLoop("equippickaxe", state, 0.5, function()
		local bp = player:FindFirstChild("Backpack")
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if bp and hum and bp:FindFirstChild("Pickaxe") then
			hum:EquipTool(bp.Pickaxe)
		end
	end)
end)

AutoFarm:Toggle("Auto Mine Gems", function(state)
	getgenv().minegems = state
	setLoop("minegems", state, 0.1, function()
		local pickaxe = player.Character and player.Character:FindFirstChild("Pickaxe")
		if pickaxe and pickaxe:FindFirstChild("Server") and pickaxe.Server:FindFirstChild("Mine") then
			pickaxe.Server.Mine:FireServer()
		end
	end)
end)

-- ==========================================
-- 8. LOCAL PLAYER
-- ==========================================
LocalPlayerTab:Button("Fps-Unlocker", function()
	if setfpscap then
		setfpscap(100000)
	end
end)

LocalPlayerTab:Toggle("WalkSpeed", function(state)
	getgenv().speedHack = state
	setLoop("speedHack", state, 0.05, function()
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = 459
		end
	end)
end)

LocalPlayerTab:Toggle("Inf Jump", function(state)
	getgenv().infJump = state
	if getgenv().jumpConnection then
		getgenv().jumpConnection:Disconnect()
		getgenv().jumpConnection = nil
	end
	if state then
		getgenv().jumpConnection = UserInputService.JumpRequest:Connect(function()
			if getgenv().infJump then
				local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				if hum then
					hum:ChangeState(Enum.HumanoidStateType.Jumping)
				end
			end
		end)
	end
end)

LocalPlayerTab:Button("Reset", function()
	if player.Character then
		player.Character:BreakJoints()
	end
end)

local rejoinConn
LocalPlayerTab:Toggle("Rejoin", function(state)
	if rejoinConn then
		rejoinConn:Disconnect()
		rejoinConn = nil
	end
	if state then
		rejoinConn = GuiService.ErrorMessageChanged:Connect(function()
			if GuiService:GetErrorMessage() ~= "" then
				task.wait(0.5)
				TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, Players.LocalPlayer)
			end
		end)
	end
end)

LocalPlayerTab:Toggle("Night", function(state)
	Lighting.ClockTime = state and 0 or 14
end)

LocalPlayerTab:Toggle("Sit", function(state)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.Sit = state
	end
end)

LocalPlayerTab:Button("Auto Spawn", function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Auto%20Spawn.lua"))()
end)

LocalPlayerTab:Button("List", function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/User's.lua"))()
end)

LocalPlayerTab:Button("TP Gui", function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Teleport.lua"))()
end)

LocalPlayerTab:Button("Cloud Stand", function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Cloud.lua"))()
end)

LocalPlayerTab:Button("VoidStand", function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/VoidStand.lua"))()
end)

LocalPlayerTab:Toggle("Burp Counter", function(state)
	if state then
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Burp%20anti%20counter.lua"))()
	end
end)

-- ==========================================
-- 9. TELEPORTS
-- ==========================================
local function tweenHRP(targetCFrame)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if hrp then
		TweenService:Create(hrp, TweenInfo.new(0.2, Enum.EasingStyle.Linear), {CFrame = targetCFrame}):Play()
	end
end

local TELEPORT_LOCATIONS = {
	{name = "Safe Zone", cf = CFrame.new(-46, 48, -15)},
	{name = "Pet Shop", cf = CFrame.new(311, 52, 103)},
	{name = "Disco Island", cf = CFrame.new(63, 48, 636)},
	{name = "Cloud One", cf = CFrame.new(296, 566, 689)},
	{name = "Cloud Second", cf = CFrame.new(-1224, 557, -318)},
	{name = "Sky Island", cf = CFrame.new(2132, 1456, -1034)},
	{name = "SafePlace", cf = CFrame.new(167, 48.28, -5357)},
	{name = "SafePlace v2", cf = CFrame.new(0, 3605, 0)},
	{name = "FavSpot", cf = CFrame.new(60.12, 18.25, -72)},
	{name = "Water Spot", cf = CFrame.new(-564, 40, 605)},
	{name = "Hotel", cf = CFrame.new(-1198.279052734375, 44.315752029418945, -5.583522319793701)}
}

for _, loc in ipairs(TELEPORT_LOCATIONS) do
	TeleportTab:Button(loc.name, function()
		tweenHRP(loc.cf)
	end)
end

-- ==========================================
-- 10. MISC, SCRIPTS & CREDITS
-- ==========================================
MiscTab:Button("Bp Counter", function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Bp%20Counter.lua"))()
end)

MiscTab:Button("Infinity Yield", function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"))()
end)

MiscTab:Toggle("Anti Kick", function(state)
	if not state then return end
	local mt = getrawmetatable and getrawmetatable(game)
	local protect = newcclosure or protect_function
	if not mt or not protect then return end

	local old = mt.__namecall
	if not old then return end

	setreadonly(mt, false)
	mt.__namecall = protect(function(self, ...)
		if getnamecallmethod() == "Kick" then
			task.wait(9e9)
			return
		end
		return old(self, ...)
	end)
	setreadonly(mt, true)

	if hookfunction and player.Kick then
		hookfunction(player.Kick, protect(function()
			task.wait(9e9)
		end))
	end
end)

MiscTab:Toggle("Anti Afk", function(state)
	if state then
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Anti%20Afk"))()
	end
end)

MiscTab:Button("Battery", function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Battery.lua"))()
end)

MiscTab:Button("SafePlace", function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/SafePlace%20v1"))()
end)

MiscTab:Button("Plate", function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Plate.lua"))()
end)

ScriptsTab:Label("--- Avery Hub V3 Modules ---")
ScriptsTab:Button("Open TP Gui", function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Teleport.lua"))()
end)
ScriptsTab:Button("Open User List", function()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/User's.lua"))()
end)

CreditsTab:Label("⚡ Avery Hub V3 | DrinkHax")
CreditsTab:Label("Created & Maintained by Avery")
