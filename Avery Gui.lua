--// Avery Hub V3 | DrinkHax — Revamped Modern GUI & Login System
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")

local LocalPlayer = Players.LocalPlayer
local CONFIG_FILE = "AveryHubConfig.json"
local SWITCHER_URL = "https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/switcher.json"
local BANLIST_URL = "https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Banlist.json"

local Config = {}

local function LoadConfig()
	if isfile and readfile and pcall(isfile, CONFIG_FILE) then
		local ok, raw = pcall(readfile, CONFIG_FILE)
		if ok and type(raw) == "string" then
			local decOk, decoded = pcall(function()
				return HttpService:JSONDecode(raw)
			end)
			if decOk and type(decoded) == "table" then
				Config = decoded
			end
		end
	end
end

local function SaveConfig()
	if writefile then
		pcall(function()
			writefile(CONFIG_FILE, HttpService:JSONEncode(Config))
		end)
	end
end

LoadConfig()

local Palette = {
	Bg = Color3.fromRGB(11, 13, 21),
	Panel = Color3.fromRGB(18, 21, 34),
	Card = Color3.fromRGB(24, 28, 45),
	CardHover = Color3.fromRGB(32, 37, 58),
	Accent = Color3.fromRGB(0, 200, 255),
	Text = Color3.fromRGB(244, 247, 255),
	Muted = Color3.fromRGB(150, 160, 185),
	Success = Color3.fromRGB(16, 217, 132),
	Danger = Color3.fromRGB(255, 77, 94),
	Warn = Color3.fromRGB(255, 206, 56),
	Stroke = Color3.fromRGB(44, 51, 78)
}

local function GetGuiRoot()
	local ok, coreGui = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok and coreGui then
		local canUseCore = pcall(function()
			local probe = Instance.new("Folder")
			probe.Name = "_AveryProbe"
			probe.Parent = coreGui
			probe:Destroy()
		end)
		if canUseCore then
			return coreGui
		end
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local function GetCharRig()
	local char = LocalPlayer.Character
	if not char then return nil, nil, nil end
	return char, char:FindFirstChildOfClass("Humanoid"), char:FindFirstChild("HumanoidRootPart")
end

local function FetchJson(url)
	local ok, body = pcall(function()
		return game:HttpGet(url)
	end)
	if not ok or type(body) ~= "string" or body == "" then
		return false, nil, "HTTP request failed"
	end
	local decOk, data = pcall(function()
		return HttpService:JSONDecode(body)
	end)
	if not decOk or type(data) ~= "table" then
		return false, nil, "Malformed JSON"
	end
	return true, data, nil
end

local function ExtractUserIds(tbl, key)
	local out = {}
	if type(tbl) ~= "table" then return out end
	local source = tbl[key]
	if type(source) ~= "table" and #tbl > 0 then
		source = tbl
	end
	if type(source) == "table" then
		for _, item in ipairs(source) do
			if type(item) == "number" then
				table.insert(out, item)
			elseif type(item) == "string" then
				local n = tonumber(item)
				if n then table.insert(out, n) end
			elseif type(item) == "table" and item.UserId then
				local n = tonumber(item.UserId)
				if n then table.insert(out, n) end
			end
		end
	end
	return out
end

local function HasId(targetId, idList)
	for _, id in ipairs(idList) do
		if id == targetId then
			return true
		end
	end
	return false
end

local function EnableDrag(handle, target)
	local active = false
	local moveInput = nil
	local originMouse = Vector2.zero
	local originPos = target.Position

	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			active = true
			originMouse = input.Position
			originPos = target.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					active = false
				end
			end)
		end
	end)

	handle.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			moveInput = input
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if input == moveInput and active then
			local delta = input.Position - originMouse
			TweenService:Create(target, TweenInfo.new(0.06, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.new(originPos.X.Scale, originPos.X.Offset + delta.X, originPos.Y.Scale, originPos.Y.Offset + delta.Y)
			}):Play()
		end
	end)
end

--// =========================================================================
--// PART 1: REVAMPED LOGIN & WHITELIST GATE
--// =========================================================================
local function AuthenticateUser()
	local root = GetGuiRoot()
	local old = root:FindFirstChild("AveryHubAuth")
	if old then old:Destroy() end

	local authGui = Instance.new("ScreenGui")
	authGui.Name = "AveryHubAuth"
	authGui.ResetOnSpawn = false
	authGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	authGui.Parent = root

	local scrim = Instance.new("Frame")
	scrim.Size = UDim2.fromScale(1, 1)
	scrim.BackgroundColor3 = Color3.fromRGB(3, 5, 10)
	scrim.BackgroundTransparency = 0.4
	scrim.BorderSizePixel = 0
	scrim.Parent = authGui

	local modal = Instance.new("Frame")
	modal.Name = "AuthModal"
	modal.Size = UDim2.fromOffset(440, 300)
	modal.Position = UDim2.fromScale(0.5, 0.5)
	modal.AnchorPoint = Vector2.new(0.5, 0.5)
	modal.BackgroundColor3 = Palette.Bg
	modal.BorderSizePixel = 0
	modal.Parent = authGui

	local modalCorner = Instance.new("UICorner")
	modalCorner.CornerRadius = UDim.new(0, 16)
	modalCorner.Parent = modal

	local modalStroke = Instance.new("UIStroke")
	modalStroke.Color = Palette.Accent
	modalStroke.Thickness = 1.6
	modalStroke.Parent = modal

	local scale = Instance.new("UIScale")
	scale.Scale = UserInputService.TouchEnabled and 1.1 or 1
	scale.Parent = modal

	EnableDrag(modal, modal)

	-- Top bar
	local top = Instance.new("Frame")
	top.Size = UDim2.new(1, 0, 0, 56)
	top.BackgroundColor3 = Palette.Panel
	top.BorderSizePixel = 0
	top.Parent = modal

	local topCorner = Instance.new("UICorner")
	topCorner.CornerRadius = UDim.new(0, 16)
	topCorner.Parent = top

	local headerTitle = Instance.new("TextLabel")
	headerTitle.Size = UDim2.new(1, -135, 1, 0)
	headerTitle.Position = UDim2.fromOffset(18, 0)
	headerTitle.BackgroundTransparency = 1
	headerTitle.Font = Enum.Font.GothamBold
	headerTitle.TextSize = 16
	headerTitle.TextColor3 = Palette.Text
	headerTitle.TextXAlignment = Enum.TextXAlignment.Left
	headerTitle.Text = "⚡ AVERY HUB V3  •  LOGIN"
	headerTitle.Parent = top

	local statusPill = Instance.new("TextLabel")
	statusPill.Size = UDim2.fromOffset(102, 26)
	statusPill.Position = UDim2.new(1, -118, 0.5, -13)
	statusPill.BackgroundColor3 = Palette.Card
	statusPill.Font = Enum.Font.GothamBold
	statusPill.TextSize = 11
	statusPill.TextColor3 = Palette.Warn
	statusPill.Text = "SYNCING"
	statusPill.Parent = top

	local pillCorner = Instance.new("UICorner")
	pillCorner.CornerRadius = UDim.new(1, 0)
	pillCorner.Parent = statusPill

	-- Account card
	local acctCard = Instance.new("Frame")
	acctCard.Size = UDim2.new(1, -36, 0, 74)
	acctCard.Position = UDim2.fromOffset(18, 72)
	acctCard.BackgroundColor3 = Palette.Card
	acctCard.BorderSizePixel = 0
	acctCard.Parent = modal

	local acctCorner = Instance.new("UICorner")
	acctCorner.CornerRadius = UDim.new(0, 11)
	acctCorner.Parent = acctCard

	local acctName = Instance.new("TextLabel")
	acctName.Size = UDim2.new(1, -24, 0, 24)
	acctName.Position = UDim2.fromOffset(12, 10)
	acctName.BackgroundTransparency = 1
	acctName.Font = Enum.Font.GothamSemibold
	acctName.TextSize = 14
	acctName.TextColor3 = Palette.Text
	acctName.TextXAlignment = Enum.TextXAlignment.Left
	acctName.Text = string.format("%s (@%s)", LocalPlayer.DisplayName, LocalPlayer.Name)
	acctName.Parent = acctCard

	local acctId = Instance.new("TextLabel")
	acctId.Size = UDim2.new(1, -24, 0, 20)
	acctId.Position = UDim2.fromOffset(12, 36)
	acctId.BackgroundTransparency = 1
	acctId.Font = Enum.Font.Code
	acctId.TextSize = 13
	acctId.TextColor3 = Palette.Muted
	acctId.TextXAlignment = Enum.TextXAlignment.Left
	acctId.Text = "ID: " .. tostring(LocalPlayer.UserId)
	acctId.Parent = acctCard

	-- Verification message + clock
	local msgLabel = Instance.new("TextLabel")
	msgLabel.Size = UDim2.new(1, -36, 0, 42)
	msgLabel.Position = UDim2.fromOffset(18, 158)
	msgLabel.BackgroundTransparency = 1
	msgLabel.Font = Enum.Font.GothamMedium
	msgLabel.TextSize = 13
	msgLabel.TextColor3 = Palette.Accent
	msgLabel.TextWrapped = true
	msgLabel.TextXAlignment = Enum.TextXAlignment.Left
	msgLabel.Text = "Checking whitelist & banlist endpoints..."
	msgLabel.Parent = modal

	local timeLabel = Instance.new("TextLabel")
	timeLabel.Size = UDim2.new(1, -36, 0, 18)
	timeLabel.Position = UDim2.fromOffset(18, 204)
	timeLabel.BackgroundTransparency = 1
	timeLabel.Font = Enum.Font.Gotham
	timeLabel.TextSize = 11
	timeLabel.TextColor3 = Palette.Muted
	timeLabel.TextXAlignment = Enum.TextXAlignment.Left
	timeLabel.Text = os.date("%A, %B %d %Y • %I:%M:%S %p")
	timeLabel.Parent = modal

	local clockAlive = true
	task.spawn(function()
		while clockAlive and authGui.Parent do
			timeLabel.Text = os.date("%A, %B %d %Y • %I:%M:%S %p")
			task.wait(1)
		end
	end)

	-- Buttons
	local copyIdBtn = Instance.new("TextButton")
	copyIdBtn.Size = UDim2.new(0.48, -22, 0, 38)
	copyIdBtn.Position = UDim2.fromOffset(18, 240)
	copyIdBtn.BackgroundColor3 = Palette.Card
	copyIdBtn.Font = Enum.Font.GothamSemibold
	copyIdBtn.TextSize = 13
	copyIdBtn.TextColor3 = Palette.Text
	copyIdBtn.Text = "Copy UserId"
	copyIdBtn.Parent = modal

	local copyIdCorner = Instance.new("UICorner")
	copyIdCorner.CornerRadius = UDim.new(0, 9)
	copyIdCorner.Parent = copyIdBtn

	local retryAuthBtn = Instance.new("TextButton")
	retryAuthBtn.Size = UDim2.new(0.48, -22, 0, 38)
	retryAuthBtn.Position = UDim2.new(0.52, 4, 0, 240)
	retryAuthBtn.BackgroundColor3 = Palette.Card
	retryAuthBtn.Font = Enum.Font.GothamSemibold
	retryAuthBtn.TextSize = 13
	retryAuthBtn.TextColor3 = Palette.Accent
	retryAuthBtn.Text = "Retry Login"
	retryAuthBtn.Parent = modal

	local retryCorner = Instance.new("UICorner")
	retryCorner.CornerRadius = UDim.new(0, 9)
	retryCorner.Parent = retryAuthBtn

	copyIdBtn.MouseButton1Click:Connect(function()
		if setclipboard then
			pcall(setclipboard, tostring(LocalPlayer.UserId))
			copyIdBtn.Text = "Copied!"
			task.delay(1.2, function()
				if copyIdBtn and copyIdBtn.Parent then
					copyIdBtn.Text = "Copy UserId"
				end
			end)
		else
			copyIdBtn.Text = "Clipboard N/A"
		end
	end)

	local finished = false
	local granted = false

	local function setStatus(pillText, pillColor, text, textColor)
		statusPill.Text = pillText
		statusPill.TextColor3 = pillColor
		msgLabel.Text = text
		msgLabel.TextColor3 = textColor
	end

	local function verify()
		if finished then return end
		retryAuthBtn.Active = false
		setStatus("CHECKING", Palette.Warn, "Validating account against Banlist.json & switcher.json...", Palette.Accent)

		local banOk, banRaw, banErr = FetchJson(BANLIST_URL)
		local swOk, swRaw, swErr = FetchJson(SWITCHER_URL)

		if not banOk or not swOk then
			retryAuthBtn.Active = true
			setStatus("ERROR", Palette.Danger, "Fetch failed (" .. tostring(banErr or swErr) .. "). Press Retry Login.", Palette.Danger)
			return
		end

		local banIds = ExtractUserIds(banRaw, "banned")
		local whiteIds = ExtractUserIds(swRaw, "whitelist")
		local gateEnabled = true
		if type(swRaw) == "table" and swRaw.enabled == false then
			gateEnabled = false
		end

		local uid = LocalPlayer.UserId
		local isBanned = HasId(uid, banIds)
		local isWhitelisted = HasId(uid, whiteIds)

		if isBanned then
			finished = true
			setStatus("BANNED", Palette.Danger, "Your UserId is on the banlist. Disconnecting...", Palette.Danger)
			task.wait(1.4)
			pcall(function()
				LocalPlayer:Kick("🚫 You are banned from Avery Hub.")
			end)
			return
		end

		if (not isWhitelisted) and (not gateEnabled) then
			finished = true
			setStatus("KILLSWITCH", Palette.Danger, "Verification disabled via remote kill switch.", Palette.Danger)
			task.wait(1.4)
			pcall(function()
				LocalPlayer:Kick("❌ System Kill Switch Active.")
			end)
			return
		end

		if not isWhitelisted then
			retryAuthBtn.Active = true
			setStatus("DENIED", Palette.Danger, "Access denied: UserId not whitelisted.", Palette.Danger)
			return
		end

		finished = true
		granted = true
		setStatus("VERIFIED", Palette.Success, "Welcome back! Loading Avery Hub V3...", Palette.Success)
		task.wait(0.7)

		clockAlive = false
		local outTween = TweenService:Create(scale, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0.85})
		local fadeTween = TweenService:Create(modal, TweenInfo.new(0.32), {BackgroundTransparency = 1})
		local scrimTween = TweenService:Create(scrim, TweenInfo.new(0.32), {BackgroundTransparency = 1})
		outTween:Play()
		fadeTween:Play()
		scrimTween:Play()
		outTween.Completed:Wait()
		authGui:Destroy()
	end

	retryAuthBtn.MouseButton1Click:Connect(verify)
	task.spawn(verify)

	while not finished do
		task.wait(0.1)
	end

	return granted
end

if not AuthenticateUser() then
	return
end

--// =========================================================================
--// PART 2: REVAMPED MODERN HUB GUI LIBRARY
--// =========================================================================
local HubUI = {}

function HubUI:Build(windowTitle)
	local root = GetGuiRoot()
	local old = root:FindFirstChild("AveryHubUI")
	if old then old:Destroy() end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "AveryHubUI"
	screenGui.ResetOnSpawn = false
	screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screenGui.Parent = root

	local mainWindow = Instance.new("Frame")
	mainWindow.Name = "MainWindow"
	mainWindow.Size = UDim2.fromOffset(590, 395)
	mainWindow.Position = UDim2.new(0.5, -295, 0.5, -197.5)
	mainWindow.BackgroundColor3 = Palette.Bg
	mainWindow.BorderSizePixel = 0
	mainWindow.Parent = screenGui

	local winCorner = Instance.new("UICorner")
	winCorner.CornerRadius = UDim.new(0, 15)
	winCorner.Parent = mainWindow

	local winStroke = Instance.new("UIStroke")
	winStroke.Color = Palette.Accent
	winStroke.Thickness = 1.6
	winStroke.Parent = mainWindow

	-- Floating minimize pill
	local miniPill = Instance.new("TextButton")
	miniPill.Name = "MinimizePill"
	miniPill.Size = UDim2.fromOffset(56, 56)
	miniPill.Position = UDim2.new(0, 20, 0.5, -28)
	miniPill.BackgroundColor3 = Palette.Bg
	miniPill.BorderSizePixel = 0
	miniPill.Text = "⚡"
	miniPill.TextColor3 = Palette.Accent
	miniPill.TextSize = 24
	miniPill.Font = Enum.Font.GothamBold
	miniPill.Visible = false
	miniPill.Active = true
	miniPill.Parent = screenGui

	local pillCorner = Instance.new("UICorner")
	pillCorner.CornerRadius = UDim.new(1, 0)
	pillCorner.Parent = miniPill

	local pillStroke = Instance.new("UIStroke")
	pillStroke.Color = Palette.Accent
	pillStroke.Thickness = 2
	pillStroke.Parent = miniPill

	-- Top header
	local headerBar = Instance.new("Frame")
	headerBar.Size = UDim2.new(1, 0, 0, 46)
	headerBar.BackgroundColor3 = Palette.Panel
	headerBar.BorderSizePixel = 0
	headerBar.Parent = mainWindow

	local headerCorner = Instance.new("UICorner")
	headerCorner.CornerRadius = UDim.new(0, 15)
	headerCorner.Parent = headerBar

	local titleText = Instance.new("TextLabel")
	titleText.Size = UDim2.new(1, -100, 1, 0)
	titleText.Position = UDim2.fromOffset(18, 0)
	titleText.BackgroundTransparency = 1
	titleText.Font = Enum.Font.GothamBold
	titleText.TextSize = 16
	titleText.TextColor3 = Palette.Accent
	titleText.TextXAlignment = Enum.TextXAlignment.Left
	titleText.Text = windowTitle
	titleText.Parent = headerBar

	local minBtn = Instance.new("TextButton")
	minBtn.Size = UDim2.fromOffset(30, 30)
	minBtn.Position = UDim2.new(1, -42, 0.5, -15)
	minBtn.BackgroundColor3 = Palette.Card
	minBtn.Font = Enum.Font.GothamBold
	minBtn.TextSize = 15
	minBtn.TextColor3 = Palette.Danger
	minBtn.Text = "—"
	minBtn.Parent = headerBar

	local minBtnCorner = Instance.new("UICorner")
	minBtnCorner.CornerRadius = UDim.new(0, 8)
	minBtnCorner.Parent = minBtn

	EnableDrag(headerBar, mainWindow)
	EnableDrag(miniPill, miniPill)

	minBtn.MouseButton1Click:Connect(function()
		mainWindow.Visible = false
		miniPill.Visible = true
	end)

	miniPill.MouseButton1Click:Connect(function()
		miniPill.Visible = false
		mainWindow.Visible = true
	end)

	UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == Enum.KeyCode.LeftAlt then
			local showWindow = not mainWindow.Visible
			mainWindow.Visible = showWindow
			miniPill.Visible = not showWindow
		end
	end)

	local chatSub = LocalPlayer.Chatted:Connect(function(msg)
		local cmd = string.lower(msg)
		if cmd == "!terminate" or cmd == "!kill" then
			screenGui:Destroy()
		end
	end)

	screenGui.Destroying:Connect(function()
		if chatSub then chatSub:Disconnect() end
	end)

	-- Sidebar & content area
	local navScroll = Instance.new("ScrollingFrame")
	navScroll.Size = UDim2.new(0, 156, 1, -60)
	navScroll.Position = UDim2.fromOffset(10, 52)
	navScroll.BackgroundColor3 = Palette.Panel
	navScroll.BorderSizePixel = 0
	navScroll.ScrollBarThickness = 3
	navScroll.CanvasSize = UDim2.fromOffset(0, 0)
	navScroll.Parent = mainWindow

	local navCorner = Instance.new("UICorner")
	navCorner.CornerRadius = UDim.new(0, 11)
	navCorner.Parent = navScroll

	local navPad = Instance.new("UIPadding")
	navPad.PaddingTop = UDim.new(0, 6)
	navPad.PaddingBottom = UDim.new(0, 6)
	navPad.PaddingLeft = UDim.new(0, 6)
	navPad.PaddingRight = UDim.new(0, 6)
	navPad.Parent = navScroll

	local navLayout = Instance.new("UIListLayout")
	navLayout.Padding = UDim.new(0, 6)
	navLayout.Parent = navScroll

	navLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		navScroll.CanvasSize = UDim2.fromOffset(0, navLayout.AbsoluteContentSize.Y + 14)
	end)

	local pageHost = Instance.new("Frame")
	pageHost.Size = UDim2.new(1, -182, 1, -60)
	pageHost.Position = UDim2.fromOffset(174, 52)
	pageHost.BackgroundTransparency = 1
	pageHost.Parent = mainWindow

	local accentBindings = {}
	local navButtons = {}
	local currentNavBtn = nil
	local cycleConn = nil

	local function BindAccent(inst, prop)
		table.insert(accentBindings, {Instance = inst, Property = prop})
		inst[prop] = Palette.Accent
	end

	BindAccent(winStroke, "Color")
	BindAccent(pillStroke, "Color")
	BindAccent(miniPill, "TextColor3")
	BindAccent(titleText, "TextColor3")
	BindAccent(navScroll, "ScrollBarImageColor3")

	local function PushAccent(col)
		Palette.Accent = col
		for _, item in ipairs(accentBindings) do
			if item.Instance and item.Instance.Parent then
				item.Instance[item.Property] = col
			end
		end
		if currentNavBtn and currentNavBtn.Parent then
			currentNavBtn.TextColor3 = col
		end
	end

	local function SetSolidAccent(col)
		if cycleConn then
			cycleConn:Disconnect()
			cycleConn = nil
		end
		PushAccent(col)
	end

	local function SetCycleAccent(mode)
		if cycleConn then
			cycleConn:Disconnect()
			cycleConn = nil
		end
		cycleConn = RunService.RenderStepped:Connect(function()
			local col
			if mode == "Rainbow" then
				col = Color3.fromHSV((tick() % 4) / 4, 1, 1)
			elseif mode == "Ethereal" then
				local alpha = (math.sin(tick() * 1.2) + 1) / 2
				col = Color3.fromRGB(0, 170, 255):Lerp(Color3.fromRGB(255, 100, 200), alpha)
			end
			if col then
				PushAccent(col)
			end
		end)
	end

	local Controller = { ActivePage = nil }

	function Controller:Tab(label)
		local tabBtn = Instance.new("TextButton")
		tabBtn.Size = UDim2.new(1, 0, 0, 34)
		tabBtn.BackgroundColor3 = Palette.Card
		tabBtn.BorderSizePixel = 0
		tabBtn.Font = Enum.Font.GothamSemibold
		tabBtn.TextSize = 13
		tabBtn.TextColor3 = Palette.Muted
		tabBtn.Text = label
		tabBtn.Parent = navScroll

		local tabCorner = Instance.new("UICorner")
		tabCorner.CornerRadius = UDim.new(0, 8)
		tabCorner.Parent = tabBtn

		table.insert(navButtons, tabBtn)

		local page = Instance.new("ScrollingFrame")
		page.Size = UDim2.fromScale(1, 1)
		page.BackgroundTransparency = 1
		page.BorderSizePixel = 0
		page.ScrollBarThickness = 3
		page.CanvasSize = UDim2.fromOffset(0, 0)
		page.Visible = false
		page.Parent = pageHost

		local pagePad = Instance.new("UIPadding")
		pagePad.PaddingRight = UDim.new(0, 6)
		pagePad.PaddingBottom = UDim.new(0, 8)
		pagePad.Parent = page

		local pageList = Instance.new("UIListLayout")
		pageList.Padding = UDim.new(0, 7)
		pageList.Parent = page

		pageList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			page.CanvasSize = UDim2.fromOffset(0, pageList.AbsoluteContentSize.Y + 14)
		end)

		BindAccent(page, "ScrollBarImageColor3")

		local function selectTab()
			for _, child in ipairs(pageHost:GetChildren()) do
				if child:IsA("ScrollingFrame") then
					child.Visible = false
				end
			end
			for _, btn in ipairs(navButtons) do
				btn.TextColor3 = Palette.Muted
				btn.BackgroundColor3 = Palette.Card
			end
			currentNavBtn = tabBtn
			tabBtn.TextColor3 = Palette.Accent
			tabBtn.BackgroundColor3 = Palette.CardHover
			page.Visible = true
			Controller.ActivePage = page
		end

		tabBtn.MouseButton1Click:Connect(selectTab)
		if not Controller.ActivePage then
			selectTab()
		end

		local Section = {}

		function Section:Toggle(title, callback)
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, 0, 0, 38)
			row.BackgroundColor3 = Palette.Card
			row.BorderSizePixel = 0
			row.Parent = page

			local rowCorner = Instance.new("UICorner")
			rowCorner.CornerRadius = UDim.new(0, 9)
			rowCorner.Parent = row

			local rowStroke = Instance.new("UIStroke")
			rowStroke.Color = Palette.Stroke
			rowStroke.Thickness = 1
			rowStroke.Transparency = 0.45
			rowStroke.Parent = row

			local titleLbl = Instance.new("TextLabel")
			titleLbl.Size = UDim2.new(1, -76, 1, 0)
			titleLbl.Position = UDim2.fromOffset(12, 0)
			titleLbl.BackgroundTransparency = 1
			titleLbl.Font = Enum.Font.GothamMedium
			titleLbl.TextSize = 13
			titleLbl.TextColor3 = Palette.Text
			titleLbl.TextXAlignment = Enum.TextXAlignment.Left
			titleLbl.Text = title
			titleLbl.Parent = row

			local pill = Instance.new("TextButton")
			pill.Size = UDim2.fromOffset(46, 24)
			pill.Position = UDim2.new(1, -56, 0.5, -12)
			pill.BackgroundColor3 = Palette.Panel
			pill.Text = ""
			pill.AutoButtonColor = false
			pill.Parent = row

			local pillCorner = Instance.new("UICorner")
			pillCorner.CornerRadius = UDim.new(1, 0)
			pillCorner.Parent = pill

			local thumb = Instance.new("Frame")
			thumb.Size = UDim2.fromOffset(18, 18)
			thumb.Position = UDim2.fromOffset(3, 3)
			thumb.BackgroundColor3 = Palette.Danger
			thumb.BorderSizePixel = 0
			thumb.Parent = pill

			local thumbCorner = Instance.new("UICorner")
			thumbCorner.CornerRadius = UDim.new(1, 0)
			thumbCorner.Parent = thumb

			local enabledState = false
			if Config[title] ~= nil then
				enabledState = Config[title] == true
			end

			local function syncSwitch(on, snap)
				local pos = on and UDim2.fromOffset(25, 3) or UDim2.fromOffset(3, 3)
				local thumbCol = on and Palette.Success or Palette.Danger
				local pillCol = on and Color3.fromRGB(14, 46, 36) or Palette.Panel

				if snap then
					thumb.Position = pos
					thumb.BackgroundColor3 = thumbCol
					pill.BackgroundColor3 = pillCol
				else
					local tw = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
					TweenService:Create(thumb, tw, {Position = pos, BackgroundColor3 = thumbCol}):Play()
					TweenService:Create(pill, tw, {BackgroundColor3 = pillCol}):Play()
				end
			end

			syncSwitch(enabledState, true)
			if enabledState then
				task.spawn(callback, true)
			end

			local function toggleValue()
				enabledState = not enabledState
				syncSwitch(enabledState, false)
				Config[title] = enabledState
				SaveConfig()
				task.spawn(callback, enabledState)
			end

			pill.MouseButton1Click:Connect(toggleValue)
			row.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					toggleValue()
				end
			end)
		end

		function Section:Button(title, callback)
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, 0, 0, 36)
			btn.BackgroundColor3 = Palette.Card
			btn.BorderSizePixel = 0
			btn.Font = Enum.Font.GothamSemibold
			btn.TextSize = 13
			btn.TextColor3 = Palette.Accent
			btn.Text = title
			btn.Parent = page

			local btnCorner = Instance.new("UICorner")
			btnCorner.CornerRadius = UDim.new(0, 9)
			btnCorner.Parent = btn

			local btnStroke = Instance.new("UIStroke")
			btnStroke.Color = Palette.Stroke
			btnStroke.Thickness = 1
			btnStroke.Transparency = 0.45
			btnStroke.Parent = btn

			btn.MouseEnter:Connect(function()
				TweenService:Create(btn, TweenInfo.new(0.12), {BackgroundColor3 = Palette.CardHover}):Play()
			end)
			btn.MouseLeave:Connect(function()
				TweenService:Create(btn, TweenInfo.new(0.12), {BackgroundColor3 = Palette.Card}):Play()
			end)
			btn.MouseButton1Click:Connect(callback)

			BindAccent(btn, "TextColor3")
		end

		function Section:Label(text)
			local lbl = Instance.new("TextLabel")
			lbl.Size = UDim2.new(1, 0, 0, 24)
			lbl.BackgroundTransparency = 1
			lbl.Font = Enum.Font.GothamBold
			lbl.TextSize = 12
			lbl.TextColor3 = Palette.Muted
			lbl.TextXAlignment = Enum.TextXAlignment.Left
			lbl.Text = text
			lbl.Parent = page
			return lbl
		end

		return Section
	end

	local function applyThemeName(name)
		if name == "Rainbow" then
			SetCycleAccent("Rainbow")
		elseif name == "Ethereal Cycle" then
			SetCycleAccent("Ethereal")
		else
			local colors = {
				["Ethereal Blue"] = Color3.fromRGB(0, 200, 255),
				["Light Blue"] = Color3.fromRGB(130, 215, 255),
				["Lime"] = Color3.fromRGB(110, 240, 95),
				["Pink"] = Color3.fromRGB(255, 110, 200),
				["Red"] = Color3.fromRGB(255, 75, 75),
				["Orange"] = Color3.fromRGB(255, 140, 50)
			}
			SetSolidAccent(colors[name] or Color3.fromRGB(0, 200, 255))
		end
	end

	function Controller:SetTheme(name)
		Config["ActiveTheme"] = name
		SaveConfig()
		applyThemeName(name)
	end

	function Controller:SetStyle(styleName)
		Config["ActiveStyle"] = styleName
		SaveConfig()

		if styleName == "Transparent" then
			mainWindow.BackgroundTransparency = 0.45
			mainWindow.BackgroundColor3 = Palette.Bg
			navScroll.BackgroundTransparency = 0.55
			navScroll.BackgroundColor3 = Palette.Panel
			winStroke.Thickness = 1.6
		elseif styleName == "Glossy" then
			mainWindow.BackgroundTransparency = 0.22
			mainWindow.BackgroundColor3 = Color3.fromRGB(26, 30, 46)
			navScroll.BackgroundTransparency = 0.35
			navScroll.BackgroundColor3 = Color3.fromRGB(16, 20, 32)
			winStroke.Thickness = 2.4
		else
			mainWindow.BackgroundTransparency = 0
			mainWindow.BackgroundColor3 = Palette.Bg
			navScroll.BackgroundTransparency = 0
			navScroll.BackgroundColor3 = Palette.Panel
			winStroke.Thickness = 1.6
		end
	end

	task.spawn(function()
		applyThemeName(Config["ActiveTheme"] or "Ethereal Blue")
		Controller:SetStyle(Config["ActiveStyle"] or "Default")
	end)

	return Controller
end

--// =========================================================================
--// PART 3: TABS & FEATURES
--// =========================================================================
local Hub = HubUI:Build("⚡ Avery Hub V3 | DrinkHax ⚡")

local AutoDrinkTab = Hub:Tab("AutoDrink")
local PlayerTab = Hub:Tab("LocalPlayer")
local TeleportTab = Hub:Tab("Teleports")
local ThemesTab = Hub:Tab("Themes")
local MiscTab = Hub:Tab("Misc")
local ScriptsTab = Hub:Tab("Scripts")
local CreditsTab = Hub:Tab("Credits")

local loopIds = {}
local function runLoop(idKey, active, delaySec, stepFn)
	local nextId = (loopIds[idKey] or 0) + 1
	loopIds[idKey] = nextId
	if not active then return end

	task.spawn(function()
		while loopIds[idKey] == nextId do
			pcall(stepFn)
			if delaySec and delaySec > 0 then
				task.wait(delaySec)
			else
				task.wait()
			end
		end
	end)
end

local function resolveRemote(getter)
	local ok, obj = pcall(getter)
	return (ok and obj) or nil
end

-- Themes
ThemesTab:Label("--- UI Accents ---")
ThemesTab:Button("Ethereal Blue Accent", function() Hub:SetTheme("Ethereal Blue") end)
ThemesTab:Button("Light Blue Accent", function() Hub:SetTheme("Light Blue") end)
ThemesTab:Button("Lime Accent", function() Hub:SetTheme("Lime") end)
ThemesTab:Button("Pink Accent", function() Hub:SetTheme("Pink") end)
ThemesTab:Button("Red Accent", function() Hub:SetTheme("Red") end)
ThemesTab:Button("Orange Accent", function() Hub:SetTheme("Orange") end)
ThemesTab:Button("✨ Ethereal Breathing Cycle", function() Hub:SetTheme("Ethereal Cycle") end)
ThemesTab:Button("🌈 Active Rainbow Cycle", function() Hub:SetTheme("Rainbow") end)

ThemesTab:Label("--- UI Style & Transparency ---")
ThemesTab:Button("Default Opaque Style", function() Hub:SetStyle("Default") end)
ThemesTab:Button("Transparent Style", function() Hub:SetStyle("Transparent") end)
ThemesTab:Button("Glossy Glass Style", function() Hub:SetStyle("Glossy") end)

-- AutoDrink
local drinkTiers = {
	{req = 2000000, name = "Garlic Juice"},
	{req = 800000, name = "Thunder Fizz"},
	{req = 250000, name = "Omega Burp Juice"},
	{req = 90000, name = "Atomic Drink"},
	{req = 32500, name = "Lava Lemonade"},
	{req = 12000, name = "Swamp Soda"},
	{req = 4500, name = "Bubblegum Pop"},
	{req = 1800, name = "Frosty Fizz"},
	{req = 750, name = "Bubbly Grapejuice"},
	{req = 300, name = "Pineapple Pop"},
	{req = 100, name = "Berry Burst"},
	{req = 25, name = "Lime Soda"},
	{req = 0, name = "Starter Drink"}
}

local function EquipBestDrink()
	local stats = LocalPlayer:FindFirstChild("leaderstats")
	local burpObj = stats and stats:FindFirstChild("Burp points")
	local points = (burpObj and burpObj.Value) or 0
	local backpack = LocalPlayer:FindFirstChild("Backpack")
	local _, hum = GetCharRig()
	if not backpack or not hum then return end

	for _, tier in ipairs(drinkTiers) do
		if points >= tier.req then
			local drinkTool = backpack:FindFirstChild(tier.name)
			if drinkTool then
				hum:EquipTool(drinkTool)
			end
			break
		end
	end
end

pcall(function()
	loadstring(game:HttpGet("https://gist.githubusercontent.com/RikoTheDemonHunter/78b69f79b7fa24fd0d20faa46c5cf85f/raw/2bc6ab144c95e2463d72060f2936befae2c5ccf1/Modern%2520Equip.lua"))()
end)

AutoDrinkTab:Toggle("Auto Prestige", function(state)
	getgenv().prestige = state
	runLoop("AutoPrestige", state, 0.8, function()
		local ev = resolveRemote(function() return ReplicatedStorage.RemoteEvents.PrestigeEvent end)
		if ev then ev:FireServer() end
	end)
end)

AutoDrinkTab:Toggle("Auto Equip", function(state)
	getgenv().equip = state
	runLoop("AutoEquip", state, 0.8, EquipBestDrink)
end)

AutoDrinkTab:Toggle("Auto Collect Gem", function(state)
	getgenv().collectGems = state
	runLoop("AutoCollectGem", state, 0.6, function()
		local diamonds = workspace:FindFirstChild("Diamonds")
		local gem = diamonds and diamonds:FindFirstChild("Diamond")
		local _, _, hrp = GetCharRig()
		if gem and hrp then
			gem.CFrame = hrp.CFrame
		end
	end)
end)

AutoDrinkTab:Toggle("Auto Drink", function(state)
	getgenv().autodrink = state
	runLoop("AutoDrink", state, 2.34, function()
		local ev = resolveRemote(function() return ReplicatedStorage.RemoteEvents.DrinkEvent end)
		if ev then
			for _, tier in ipairs(drinkTiers) do
				ev:FireServer(tier.name)
			end
		end
	end)
end)

AutoDrinkTab:Toggle("Fast Drink", function(state)
	if state then
		pcall(function()
			loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/v2.lua"))()
		end)
	end
end)

AutoDrinkTab:Toggle("Auto Equip Pickaxe", function(state)
	getgenv().equippickaxe = state
	runLoop("AutoEquipPickaxe", state, 0.5, function()
		local backpack = LocalPlayer:FindFirstChild("Backpack")
		local _, hum = GetCharRig()
		if backpack and hum and backpack:FindFirstChild("Pickaxe") then
			hum:EquipTool(backpack.Pickaxe)
		end
	end)
end)

AutoDrinkTab:Toggle("Auto Mine Gems", function(state)
	getgenv().minegems = state
	runLoop("AutoMineGems", state, 0.1, function()
		local char = LocalPlayer.Character
		local pick = char and char:FindFirstChild("Pickaxe")
		local mineEv = pick and resolveRemote(function() return pick.Server.Mine end)
		if mineEv then
			mineEv:FireServer()
		end
	end)
end)

-- LocalPlayer
PlayerTab:Button("Fps-Unlocker", function()
	if setfpscap then
		pcall(setfpscap, 100000)
	end
end)

PlayerTab:Toggle("WalkSpeed", function(state)
	getgenv().speedHack = state
	if not state then
		runLoop("WalkSpeed", false, 0, nil)
		local _, hum = GetCharRig()
		if hum then hum.WalkSpeed = 16 end
		return
	end
	runLoop("WalkSpeed", true, 0, function()
		local _, hum = GetCharRig()
		if hum then hum.WalkSpeed = 459 end
	end)
end)

PlayerTab:Toggle("Inf Jump", function(state)
	getgenv().infJump = state
	if state then
		if getgenv().jumpConnection then
			getgenv().jumpConnection:Disconnect()
		end
		getgenv().jumpConnection = UserInputService.JumpRequest:Connect(function()
			if getgenv().infJump then
				local _, hum = GetCharRig()
				if hum then
					hum:ChangeState(Enum.HumanoidStateType.Jumping)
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

PlayerTab:Button("Reset", function()
	local char = LocalPlayer.Character
	if char then char:BreakJoints() end
end)

local rejoinSub
PlayerTab:Toggle("Auto Rejoin", function(state)
	if state then
		if rejoinSub then rejoinSub:Disconnect() end
		rejoinSub = GuiService.ErrorMessageChanged:Connect(function()
			if GuiService:GetErrorMessage() ~= "" then
				task.wait(0.5)
				pcall(function()
					TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
				end)
			end
		end)
	elseif rejoinSub then
		rejoinSub:Disconnect()
		rejoinSub = nil
	end
end)

PlayerTab:Toggle("Night", function(state)
	Lighting.ClockTime = state and 0 or 14
end)

PlayerTab:Toggle("Sit", function(state)
	local _, hum = GetCharRig()
	if hum then hum.Sit = state end
end)

PlayerTab:Button("Auto Spawn", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Auto%20Spawn.lua"))()
	end)
end)

PlayerTab:Button("List", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/User's.lua"))()
	end)
end)

PlayerTab:Button("TP Gui", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Teleport.lua"))()
	end)
end)

PlayerTab:Button("Cloud Stand", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Cloud.lua"))()
	end)
end)

PlayerTab:Button("VoidStand", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/VoidStand.lua"))()
	end)
end)

PlayerTab:Toggle("Burp Counter", function(state)
	if state then
		pcall(function()
			loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Burp%20anti%20counter.lua"))()
		end)
	end
end)

-- Teleports
local function GlideTo(cf)
	local _, _, hrp = GetCharRig()
	if hrp then
		TweenService:Create(hrp, TweenInfo.new(0.2, Enum.EasingStyle.Linear), {CFrame = cf}):Play()
	end
end

local warps = {
	{"Safe Zone", CFrame.new(-46, 48, -15)},
	{"Pet Shop", CFrame.new(311, 52, 103)},
	{"Disco Island", CFrame.new(63, 48, 636)},
	{"Cloud One", CFrame.new(296, 566, 689)},
	{"Cloud Second", CFrame.new(-1224, 557, -318)},
	{"Sky Island", CFrame.new(2132, 1456, -1034)},
	{"SafePlace", CFrame.new(167, 48.28, -5357)},
	{"SafePlace v2", CFrame.new(0, 3605, 0)},
	{"FavSpot", CFrame.new(60.12, 18.25, -72)},
	{"Water Spot", CFrame.new(-564, 40, 605)},
	{"Hotel", CFrame.new(-1198.279052734375, 44.315752029418945, -5.583522319793701)}
}

for _, warp in ipairs(warps) do
	TeleportTab:Button(warp[1], function()
		GlideTo(warp[2])
	end)
end

-- Misc
MiscTab:Button("Bp Counter", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Bp%20Counter.lua"))()
	end)
end)

MiscTab:Button("Infinity Yield", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"))()
	end)
end)

local antiKickEnabled = false
local savedNamecall = nil
local savedKick = nil

MiscTab:Toggle("Anti Kick", function(state)
	antiKickEnabled = state
	local mt = getrawmetatable and getrawmetatable(game)
	local wrap = newcclosure or protect_function

	if state then
		if mt and wrap then
			if not savedNamecall then savedNamecall = mt.__namecall end
			pcall(function()
				setreadonly(mt, false)
				mt.__namecall = wrap(function(self, ...)
					if antiKickEnabled and self == LocalPlayer and getnamecallmethod() == "Kick" then
						return nil
					end
					return savedNamecall(self, ...)
				end)
				setreadonly(mt, true)
			end)
		end
		if hookfunction and wrap and LocalPlayer.Kick then
			if not savedKick then savedKick = LocalPlayer.Kick end
			pcall(function()
				hookfunction(LocalPlayer.Kick, wrap(function(self, ...)
					if antiKickEnabled and self == LocalPlayer then
						return nil
					end
					return savedKick(self, ...)
				end))
			end)
		end
	else
		if mt and savedNamecall then
			pcall(function()
				setreadonly(mt, false)
				mt.__namecall = savedNamecall
				setreadonly(mt, true)
			end)
		end
		if hookfunction and savedKick and LocalPlayer.Kick then
			pcall(function()
				hookfunction(LocalPlayer.Kick, savedKick)
			end)
		end
	end
end)

MiscTab:Toggle("Anti Afk", function(state)
	if state then
		pcall(function()
			loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Anti%20Afk"))()
		end)
	end
end)

MiscTab:Button("Battery", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Battery.lua"))()
	end)
end)

MiscTab:Button("SafePlace", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/SafePlace%20v1"))()
	end)
end)

MiscTab:Button("Plate", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Plate.lua"))()
	end)
end)

-- Scripts
ScriptsTab:Label("--- Quick Modules ---")
ScriptsTab:Button("Reload Modern Equip", function()
	pcall(function()
		loadstring(game:HttpGet("https://gist.githubusercontent.com/RikoTheDemonHunter/78b69f79b7fa24fd0d20faa46c5cf85f/raw/2bc6ab144c95e2463d72060f2936befae2c5ccf1/Modern%2520Equip.lua"))()
	end)
end)

ScriptsTab:Button("Open TP Gui", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Teleport.lua"))()
	end)
end)

ScriptsTab:Button("Open Burp Counter", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Burp%20anti%20counter.lua"))()
	end)
end)

-- Credits
CreditsTab:Label("Avery Hub V3 | DrinkHax")
CreditsTab:Label("Developed by Avery (RikoTheDemonHunter)")
CreditsTab:Button("Copy GitHub URL", function()
	if setclipboard then
		pcall(setclipboard, "https://github.com/RikoTheDemonHunter/V3")
	end
end)
