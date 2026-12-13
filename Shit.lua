--// Avery Hub V3 | DrinkHax — Full Complete Script (Auth, UI, GiveTool, Fast Drink & Auto Drink)
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")
local Stats = game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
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
	Bg = Color3.fromRGB(10, 12, 20),
	Panel = Color3.fromRGB(16, 19, 31),
	Card = Color3.fromRGB(22, 26, 42),
	CardHover = Color3.fromRGB(30, 36, 56),
	Accent = Color3.fromRGB(0, 200, 255),
	Text = Color3.fromRGB(245, 248, 255),
	Muted = Color3.fromRGB(148, 158, 184),
	Success = Color3.fromRGB(16, 217, 132),
	Danger = Color3.fromRGB(255, 77, 94),
	Warn = Color3.fromRGB(255, 206, 56),
	Stroke = Color3.fromRGB(42, 50, 76)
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

local RigCache = {
	Char = nil,
	Hum = nil,
	HRP = nil,
	LastCheck = 0
}

local function GetCharRig()
	local now = os.clock()
	if RigCache.Char and RigCache.Char.Parent and RigCache.Hum and RigCache.Hum.Parent and RigCache.HRP and RigCache.HRP.Parent then
		if (now - RigCache.LastCheck) < 0.15 then
			return RigCache.Char, RigCache.Hum, RigCache.HRP
		end
	end
	local char = LocalPlayer.Character
	if not char or not char.Parent then
		RigCache.Char, RigCache.Hum, RigCache.HRP = nil, nil, nil
		return nil, nil, nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	RigCache.Char = char
	RigCache.Hum = hum
	RigCache.HRP = hrp
	RigCache.LastCheck = now
	return char, hum, hrp
end

LocalPlayer.CharacterAdded:Connect(function(newChar)
	RigCache.Char = newChar
	RigCache.Hum = newChar:WaitForChild("Humanoid", 5)
	RigCache.HRP = newChar:WaitForChild("HumanoidRootPart", 5)
	RigCache.LastCheck = os.clock()
end)

local RemoteCache = {}
local function GetCachedRemote(key, resolverFn)
	local cached = RemoteCache[key]
	if cached and cached.Parent then
		return cached
	end
	local ok, found = pcall(resolverFn)
	if ok and found then
		RemoteCache[key] = found
		return found
	end
	return nil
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
			target.Position = UDim2.new(
				originPos.X.Scale,
				originPos.X.Offset + delta.X,
				originPos.Y.Scale,
				originPos.Y.Offset + delta.Y
			)
		end
	end)
end

local function FormatCompactNumber(num)
	if type(num) ~= "number" or num ~= num then return "0" end
	local absN = math.abs(num)
	if absN >= 1e12 then return string.format("%.2fT", num / 1e12) end
	if absN >= 1e9 then return string.format("%.2fB", num / 1e9) end
	if absN >= 1e6 then return string.format("%.2fM", num / 1e6) end
	if absN >= 1e3 then return string.format("%.1fK", num / 1e3) end
	return tostring(math.floor(num))
end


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
	scrim.BackgroundTransparency = 0.42
	scrim.BorderSizePixel = 0
	scrim.Parent = authGui

	local modal = Instance.new("Frame")
	modal.Name = "AuthModal"
	modal.Size = UDim2.fromOffset(452, 308)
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
	scale.Scale = UserInputService.TouchEnabled and 1.08 or 1
	scale.Parent = modal

	EnableDrag(modal, modal)

	local top = Instance.new("Frame")
	top.Size = UDim2.new(1, 0, 0, 56)
	top.BackgroundColor3 = Palette.Panel
	top.BorderSizePixel = 0
	top.Parent = modal

	local topCorner = Instance.new("UICorner")
	topCorner.CornerRadius = UDim.new(0, 16)
	topCorner.Parent = top

	local headerTitle = Instance.new("TextLabel")
	headerTitle.Size = UDim2.new(1, -138, 1, 0)
	headerTitle.Position = UDim2.fromOffset(18, 0)
	headerTitle.BackgroundTransparency = 1
	headerTitle.Font = Enum.Font.GothamBold
	headerTitle.TextSize = 16
	headerTitle.TextColor3 = Palette.Text
	headerTitle.TextXAlignment = Enum.TextXAlignment.Left
	headerTitle.Text = "⚡ AVERY HUB V3  •  LOGIN GATE"
	headerTitle.Parent = top

	local statusPill = Instance.new("TextLabel")
	statusPill.Size = UDim2.fromOffset(104, 26)
	statusPill.Position = UDim2.new(1, -120, 0.5, -13)
	statusPill.BackgroundColor3 = Palette.Card
	statusPill.Font = Enum.Font.GothamBold
	statusPill.TextSize = 11
	statusPill.TextColor3 = Palette.Warn
	statusPill.Text = "SYNCING"
	statusPill.Parent = top

	local pillCorner = Instance.new("UICorner")
	pillCorner.CornerRadius = UDim.new(1, 0)
	pillCorner.Parent = statusPill

	local acctCard = Instance.new("Frame")
	acctCard.Size = UDim2.new(1, -36, 0, 76)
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
	acctId.Text = "UserId: " .. tostring(LocalPlayer.UserId) .. "  |  Place: " .. tostring(game.PlaceId)
	acctId.Parent = acctCard

	local msgLabel = Instance.new("TextLabel")
	msgLabel.Size = UDim2.new(1, -36, 0, 42)
	msgLabel.Position = UDim2.fromOffset(18, 160)
	msgLabel.BackgroundTransparency = 1
	msgLabel.Font = Enum.Font.GothamMedium
	msgLabel.TextSize = 13
	msgLabel.TextColor3 = Palette.Accent
	msgLabel.TextWrapped = true
	msgLabel.TextXAlignment = Enum.TextXAlignment.Left
	msgLabel.Text = "Verifying whitelist & banlist endpoints..."
	msgLabel.Parent = modal

	local timeLabel = Instance.new("TextLabel")
	timeLabel.Size = UDim2.new(1, -36, 0, 18)
	timeLabel.Position = UDim2.fromOffset(18, 206)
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

	local copyIdBtn = Instance.new("TextButton")
	copyIdBtn.Size = UDim2.new(0.48, -22, 0, 38)
	copyIdBtn.Position = UDim2.fromOffset(18, 244)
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
	retryAuthBtn.Position = UDim2.new(0.52, 4, 0, 244)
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
			setStatus("BANNED", Palette.Danger, "Account is on the banlist. Disconnecting...", Palette.Danger)
			task.wait(1.3)
			pcall(function()
				LocalPlayer:Kick("🚫 You are banned from Avery Hub.")
			end)
			return
		end

		if (not isWhitelisted) and (not gateEnabled) then
			finished = true
			setStatus("KILLSWITCH", Palette.Danger, "Verification disabled via remote kill switch.", Palette.Danger)
			task.wait(1.3)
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
		setStatus("VERIFIED", Palette.Success, "Access granted! Launching Avery Hub V3...", Palette.Success)
		task.wait(0.65)

		clockAlive = false
		local outTween = TweenService:Create(scale, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0.86})
		local fadeTween = TweenService:Create(modal, TweenInfo.new(0.28), {BackgroundTransparency = 1})
		local scrimTween = TweenService:Create(scrim, TweenInfo.new(0.28), {BackgroundTransparency = 1})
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


local HubUI = {}

local THEME_MAP = {
	["Ethereal Blue"] = Color3.fromRGB(0, 200, 255),
	["Light Blue"] = Color3.fromRGB(130, 215, 255),
	["Cyber Cyan"] = Color3.fromRGB(0, 255, 210),
	["Lime"] = Color3.fromRGB(110, 240, 95),
	["Toxic Venom"] = Color3.fromRGB(165, 255, 40),
	["Pink"] = Color3.fromRGB(255, 110, 200),
	["Sakura Rose"] = Color3.fromRGB(255, 130, 175),
	["Red"] = Color3.fromRGB(255, 75, 75),
	["Orange"] = Color3.fromRGB(255, 140, 50),
	["Solar Amber"] = Color3.fromRGB(255, 190, 45),
	["Violet Nebula"] = Color3.fromRGB(165, 95, 255)
}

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
	mainWindow.Size = UDim2.fromOffset(640, 430)
	mainWindow.Position = UDim2.new(0.5, -320, 0.5, -215)
	mainWindow.BackgroundColor3 = Palette.Bg
	mainWindow.BorderSizePixel = 0
	mainWindow.ClipsDescendants = true
	mainWindow.Parent = screenGui

	local winCorner = Instance.new("UICorner")
	winCorner.CornerRadius = UDim.new(0, 16)
	winCorner.Parent = mainWindow

	local winStroke = Instance.new("UIStroke")
	winStroke.Color = Palette.Accent
	winStroke.Thickness = 1.6
	winStroke.Parent = mainWindow

	local miniPill = Instance.new("TextButton")
	miniPill.Name = "MinimizePill"
	miniPill.Size = UDim2.fromOffset(58, 58)
	miniPill.Position = UDim2.new(0, 20, 0.5, -29)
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

	local headerBar = Instance.new("Frame")
	headerBar.Size = UDim2.new(1, 0, 0, 48)
	headerBar.BackgroundColor3 = Palette.Panel
	headerBar.BorderSizePixel = 0
	headerBar.Parent = mainWindow

	local headerCorner = Instance.new("UICorner")
	headerCorner.CornerRadius = UDim.new(0, 16)
	headerCorner.Parent = headerBar

	local titleText = Instance.new("TextLabel")
	titleText.Size = UDim2.new(0.58, 0, 1, 0)
	titleText.Position = UDim2.fromOffset(18, 0)
	titleText.BackgroundTransparency = 1
	titleText.Font = Enum.Font.GothamBold
	titleText.TextSize = 15
	titleText.TextColor3 = Palette.Accent
	titleText.TextXAlignment = Enum.TextXAlignment.Left
	titleText.Text = windowTitle
	titleText.Parent = headerBar

	local perfBadge = Instance.new("TextLabel")
	perfBadge.Size = UDim2.fromOffset(178, 26)
	perfBadge.Position = UDim2.new(1, -228, 0.5, -13)
	perfBadge.BackgroundColor3 = Palette.Card
	perfBadge.Font = Enum.Font.Code
	perfBadge.TextSize = 11
	perfBadge.TextColor3 = Palette.Muted
	perfBadge.Text = "FPS: --  |  PING: --ms"
	perfBadge.Parent = headerBar

	local perfCorner = Instance.new("UICorner")
	perfCorner.CornerRadius = UDim.new(1, 0)
	perfCorner.Parent = perfBadge

	local minBtn = Instance.new("TextButton")
	minBtn.Size = UDim2.fromOffset(30, 30)
	minBtn.Position = UDim2.new(1, -42, 0.5, -15)
	minBtn.BackgroundColor3 = Palette.Card
	minBtn.Font = Enum.Font.GothamBold
	minBtn.TextSize = 15
	minBtn.TextColor3 = Palette.Danger
	minBtn.Text = "—"
	minBtn.Active = true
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

	local frameCounter = 0
	local fpsAccum = 0
	local renderSub = RunService.RenderStepped:Connect(function(dt)
		frameCounter += 1
		fpsAccum += dt
		if fpsAccum >= 0.75 then
			local fps = math.floor(frameCounter / fpsAccum)
			frameCounter = 0
			fpsAccum = 0
			local pingMs = 0
			pcall(function()
				local netItem = Stats.Network.ServerStatsItem["Data Ping"]
				if netItem then
					pingMs = math.floor(netItem:GetValue())
				end
			end)
			if perfBadge and perfBadge.Parent then
				perfBadge.Text = string.format("FPS: %d  |  PING: %dms", fps, pingMs)
			end
		end
	end)

	screenGui.Destroying:Connect(function()
		if chatSub then chatSub:Disconnect() end
		if renderSub then renderSub:Disconnect() end
	end)

	local searchBar = Instance.new("TextBox")
	searchBar.Name = "FeatureSearch"
	searchBar.Size = UDim2.new(1, -186, 0, 32)
	searchBar.Position = UDim2.fromOffset(176, 54)
	searchBar.BackgroundColor3 = Palette.Panel
	searchBar.BorderSizePixel = 0
	searchBar.Font = Enum.Font.GothamMedium
	searchBar.TextSize = 12
	searchBar.TextColor3 = Palette.Text
	searchBar.PlaceholderColor3 = Palette.Muted
	searchBar.PlaceholderText = "🔍 Filter features in current tab..."
	searchBar.Text = ""
	searchBar.ClearTextOnFocus = false
	searchBar.Parent = mainWindow

	local searchCorner = Instance.new("UICorner")
	searchCorner.CornerRadius = UDim.new(0, 8)
	searchCorner.Parent = searchBar

	local searchStroke = Instance.new("UIStroke")
	searchStroke.Color = Palette.Stroke
	searchStroke.Thickness = 1
	searchStroke.Transparency = 0.4
	searchStroke.Parent = searchBar

	local navScroll = Instance.new("ScrollingFrame")
	navScroll.Size = UDim2.new(0, 158, 1, -64)
	navScroll.Position = UDim2.fromOffset(10, 54)
	navScroll.BackgroundColor3 = Palette.Panel
	navScroll.BorderSizePixel = 0
	navScroll.ScrollBarThickness = 3
	navScroll.CanvasSize = UDim2.fromOffset(0, 0)
	navScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	navScroll.ClipsDescendants = true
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
	navLayout.SortOrder = Enum.SortOrder.LayoutOrder
	navLayout.Padding = UDim.new(0, 6)
	navLayout.Parent = navScroll

	navLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		navScroll.CanvasSize = UDim2.fromOffset(0, navLayout.AbsoluteContentSize.Y + 14)
	end)

	local pageHost = Instance.new("Frame")
	pageHost.Size = UDim2.new(1, -186, 1, -98)
	pageHost.Position = UDim2.fromOffset(176, 92)
	pageHost.BackgroundTransparency = 1
	pageHost.ClipsDescendants = true
	pageHost.Parent = mainWindow

	local accentBindings = {}
	local navEntries = {}
	local currentEntry = nil
	local cycleConn = nil
	local tabOrderCounter = 0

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
		if currentEntry and currentEntry.Button and currentEntry.Button.Parent then
			currentEntry.Button.TextColor3 = col
		end
		if currentEntry and currentEntry.Bar and currentEntry.Bar.Parent then
			currentEntry.Bar.BackgroundColor3 = col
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
				col = Color3.fromHSV((os.clock() % 4) / 4, 1, 1)
			elseif mode == "Ethereal" then
				local alpha = (math.sin(os.clock() * 1.2) + 1) / 2
				col = Color3.fromRGB(0, 170, 255):Lerp(Color3.fromRGB(255, 100, 200), alpha)
			end
			if col then
				PushAccent(col)
			end
		end)
	end

	local Controller = { ActivePage = nil }

	local function applyPageFilter(page, query)
		local q = string.lower(string.gsub(query or "", "^%s*(.-)%s*$", "%1"))
		for _, child in ipairs(page:GetChildren()) do
			if child:IsA("GuiObject") and child:GetAttribute("SearchKey") then
				if q == "" then
					child.Visible = true
				else
					local key = string.lower(child:GetAttribute("SearchKey"))
					child.Visible = string.find(key, q, 1, true) ~= nil
				end
			end
		end
	end

	searchBar:GetPropertyChangedSignal("Text"):Connect(function()
		if Controller.ActivePage then
			applyPageFilter(Controller.ActivePage, searchBar.Text)
		end
	end)

	function Controller:Tab(label)
		tabOrderCounter += 1
		local tabBtn = Instance.new("TextButton")
		tabBtn.Size = UDim2.new(1, 0, 0, 34)
		tabBtn.BackgroundColor3 = Palette.Card
		tabBtn.BorderSizePixel = 0
		tabBtn.Font = Enum.Font.GothamSemibold
		tabBtn.TextSize = 13
		tabBtn.TextColor3 = Palette.Muted
		tabBtn.Text = label
		tabBtn.Active = true
		tabBtn.LayoutOrder = tabOrderCounter
		tabBtn.Parent = navScroll

		local tabCorner = Instance.new("UICorner")
		tabCorner.CornerRadius = UDim.new(0, 8)
		tabCorner.Parent = tabBtn

		local activeBar = Instance.new("Frame")
		activeBar.Size = UDim2.fromOffset(4, 18)
		activeBar.Position = UDim2.new(0, 4, 0.5, -9)
		activeBar.BackgroundColor3 = Palette.Accent
		activeBar.BorderSizePixel = 0
		activeBar.Visible = false
		activeBar.Parent = tabBtn

		local barCorner = Instance.new("UICorner")
		barCorner.CornerRadius = UDim.new(1, 0)
		barCorner.Parent = activeBar

		local entry = { Button = tabBtn, Bar = activeBar }
		table.insert(navEntries, entry)

		local page = Instance.new("ScrollingFrame")
		page.Name = label .. "_Page"
		page.Size = UDim2.fromScale(1, 1)
		page.BackgroundTransparency = 1
		page.BorderSizePixel = 0
		page.ScrollBarThickness = 4
		page.CanvasSize = UDim2.fromOffset(0, 0)
		page.AutomaticCanvasSize = Enum.AutomaticSize.Y
		page.ScrollingDirection = Enum.ScrollingDirection.Y
		page.ClipsDescendants = true
		page.Visible = false
		page.Parent = pageHost

		local pagePad = Instance.new("UIPadding")
		pagePad.PaddingTop = UDim.new(0, 2)
		pagePad.PaddingRight = UDim.new(0, 8)
		pagePad.PaddingBottom = UDim.new(0, 14)
		pagePad.Parent = page

		local pageList = Instance.new("UIListLayout")
		pageList.SortOrder = Enum.SortOrder.LayoutOrder
		pageList.Padding = UDim.new(0, 7)
		pageList.Parent = page

		local function refreshCanvas()
			page.CanvasSize = UDim2.fromOffset(0, pageList.AbsoluteContentSize.Y + 18)
		end
		pageList:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(refreshCanvas)

		BindAccent(page, "ScrollBarImageColor3")

		local function selectTab()
			for _, child in ipairs(pageHost:GetChildren()) do
				if child:IsA("ScrollingFrame") then
					child.Visible = false
				end
			end
			for _, item in ipairs(navEntries) do
				item.Button.TextColor3 = Palette.Muted
				item.Button.BackgroundColor3 = Palette.Card
				item.Bar.Visible = false
			end
			currentEntry = entry
			tabBtn.TextColor3 = Palette.Accent
			tabBtn.BackgroundColor3 = Palette.CardHover
			activeBar.BackgroundColor3 = Palette.Accent
			activeBar.Visible = true
			page.Visible = true
			Controller.ActivePage = page
			refreshCanvas()
			applyPageFilter(page, searchBar.Text)
		end

		tabBtn.MouseButton1Click:Connect(selectTab)
		if not Controller.ActivePage then
			selectTab()
		end

		local itemOrder = 0
		local function nextOrder()
			itemOrder += 1
			return itemOrder
		end

		local Section = {}

		function Section:Toggle(title, callback)
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, 0, 0, 38)
			row.BackgroundColor3 = Palette.Card
			row.BorderSizePixel = 0
			row.LayoutOrder = nextOrder()
			row:SetAttribute("SearchKey", title)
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
			pill.Size = UDim2.fromOffset(48, 24)
			pill.Position = UDim2.new(1, -58, 0.5, -12)
			pill.BackgroundColor3 = Palette.Panel
			pill.Text = ""
			pill.Active = true
			pill.AutoButtonColor = false
			pill.ZIndex = 2
			pill.Parent = row

			local pillCorner = Instance.new("UICorner")
			pillCorner.CornerRadius = UDim.new(1, 0)
			pillCorner.Parent = pill

			local thumb = Instance.new("Frame")
			thumb.Size = UDim2.fromOffset(18, 18)
			thumb.Position = UDim2.fromOffset(3, 3)
			thumb.BackgroundColor3 = Palette.Danger
			thumb.BorderSizePixel = 0
			thumb.ZIndex = 3
			thumb.Parent = pill

			local thumbCorner = Instance.new("UICorner")
			thumbCorner.CornerRadius = UDim.new(1, 0)
			thumbCorner.Parent = thumb

			local enabledState = false
			if Config[title] ~= nil then
				enabledState = Config[title] == true
			end

			local function syncSwitch(on, snap)
				local pos = on and UDim2.fromOffset(27, 3) or UDim2.fromOffset(3, 3)
				local thumbCol = on and Palette.Success or Palette.Danger
				local pillCol = on and Color3.fromRGB(14, 48, 38) or Palette.Panel

				if snap then
					thumb.Position = pos
					thumb.BackgroundColor3 = thumbCol
					pill.BackgroundColor3 = pillCol
				else
					local tw = TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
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
			refreshCanvas()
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
			btn.Active = true
			btn.LayoutOrder = nextOrder()
			btn:SetAttribute("SearchKey", title)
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
				TweenService:Create(btn, TweenInfo.new(0.1), {BackgroundColor3 = Palette.CardHover}):Play()
			end)
			btn.MouseLeave:Connect(function()
				TweenService:Create(btn, TweenInfo.new(0.1), {BackgroundColor3 = Palette.Card}):Play()
			end)
			btn.MouseButton1Click:Connect(callback)

			BindAccent(btn, "TextColor3")
			refreshCanvas()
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
			lbl.LayoutOrder = nextOrder()
			lbl:SetAttribute("SearchKey", text)
			lbl.Parent = page
			refreshCanvas()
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
			SetSolidAccent(THEME_MAP[name] or Color3.fromRGB(0, 200, 255))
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
			navScroll.BackgroundColor3 = Palette.Panel
			winStroke.Thickness = 2.4
		elseif styleName == "Cyber Midnight" then
			mainWindow.BackgroundTransparency = 0.08
			mainWindow.BackgroundColor3 = Color3.fromRGB(8, 10, 18)
			navScroll.BackgroundTransparency = 0.15
			navScroll.BackgroundColor3 = Color3.fromRGB(12, 16, 28)
			winStroke.Thickness = 2
		elseif styleName == "Neon Frosted" then
			mainWindow.BackgroundTransparency = 0.35
			mainWindow.BackgroundColor3 = Color3.fromRGB(18, 22, 38)
			navScroll.BackgroundTransparency = 0.45
			navScroll.BackgroundColor3 = Color3.fromRGB(14, 18, 30)
			winStroke.Thickness = 2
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


ThemesTab:Label("--- UI Accents ---")
ThemesTab:Button("Ethereal Blue Accent", function() Hub:SetTheme("Ethereal Blue") end)
ThemesTab:Button("Light Blue Accent", function() Hub:SetTheme("Light Blue") end)
ThemesTab:Button("Cyber Cyan Accent", function() Hub:SetTheme("Cyber Cyan") end)
ThemesTab:Button("Lime Accent", function() Hub:SetTheme("Lime") end)
ThemesTab:Button("Toxic Venom Accent", function() Hub:SetTheme("Toxic Venom") end)
ThemesTab:Button("Pink Accent", function() Hub:SetTheme("Pink") end)
ThemesTab:Button("Sakura Rose Accent", function() Hub:SetTheme("Sakura Rose") end)
ThemesTab:Button("Red Accent", function() Hub:SetTheme("Red") end)
ThemesTab:Button("Orange Accent", function() Hub:SetTheme("Orange") end)
ThemesTab:Button("Solar Amber Accent", function() Hub:SetTheme("Solar Amber") end)
ThemesTab:Button("Violet Nebula Accent", function() Hub:SetTheme("Violet Nebula") end)
ThemesTab:Button("✨ Ethereal Breathing Cycle", function() Hub:SetTheme("Ethereal Cycle") end)
ThemesTab:Button("🌈 Active Rainbow Cycle", function() Hub:SetTheme("Rainbow") end)

ThemesTab:Label("--- UI Style & Transparency ---")
ThemesTab:Button("Default Opaque Style", function() Hub:SetStyle("Default") end)
ThemesTab:Button("Transparent Style", function() Hub:SetStyle("Transparent") end)
ThemesTab:Button("Glossy Glass Style", function() Hub:SetStyle("Glossy") end)
ThemesTab:Button("Cyber Midnight Style", function() Hub:SetStyle("Cyber Midnight") end)
ThemesTab:Button("Neon Frosted Style", function() Hub:SetStyle("Neon Frosted") end)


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

local drinkNameLookup = {}
for _, tier in ipairs(drinkTiers) do
	drinkNameLookup[tier.name] = true
end

local function isDrinkTool(tool)
	if not tool or not tool:IsA("Tool") then return false end
	if drinkNameLookup[tool.Name] then return true end
	local lower = string.lower(tool.Name)
	return string.find(lower, "drink", 1, true) ~= nil
		or string.find(lower, "juice", 1, true) ~= nil
		or string.find(lower, "soda", 1, true) ~= nil
		or string.find(lower, "fizz", 1, true) ~= nil
		or string.find(lower, "pop", 1, true) ~= nil
		or string.find(lower, "burst", 1, true) ~= nil
		or string.find(lower, "lemonade", 1, true) ~= nil
		or string.find(lower, "grapejuice", 1, true) ~= nil
end

local function findDrinkToolToShare()
	local char = LocalPlayer.Character
	if char then
		for _, item in ipairs(char:GetChildren()) do
			if isDrinkTool(item) then
				return item
			end
		end
	end
	local bp = LocalPlayer:FindFirstChild("Backpack")
	if bp then
		for _, item in ipairs(bp:GetChildren()) do
			if isDrinkTool(item) then
				return item
			end
		end
	end
	return nil
end

local function getOtherPlayers()
	local list = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			table.insert(list, plr)
		end
	end
	return list
end

local selectedTargetIndex = 1
local targetLbl = AutoDrinkTab:Label("GiveTool Target: Auto / Nearest Player")
targetLbl.TextColor3 = Palette.Warn

local function getSelectedTargetPlayer()
	local others = getOtherPlayers()
	if #others == 0 then return nil end
	if selectedTargetIndex < 1 or selectedTargetIndex > #others then
		selectedTargetIndex = 1
	end
	return others[selectedTargetIndex]
end

AutoDrinkTab:Button("Cycle Target Player (GiveTool)", function()
	local others = getOtherPlayers()
	if #others == 0 then
		targetLbl.Text = "GiveTool Target: No other players in server"
		return
	end
	selectedTargetIndex += 1
	if selectedTargetIndex > #others then
		selectedTargetIndex = 1
	end
	local target = others[selectedTargetIndex]
	targetLbl.Text = string.format("GiveTool Target: %s (@%s)", target.DisplayName, target.Name)
end)

local function dropDrinkTowardTarget(targetPlayer)
	local tool = findDrinkToolToShare()
	if not tool then
		targetLbl.Text = "GiveTool: No drink tool found in Character/Backpack"
		return false
	end

	local _, hum, hrp = GetCharRig()
	if not hrp then return false end

	if hum and tool.Parent ~= LocalPlayer.Character then
		pcall(function()
			hum:EquipTool(tool)
		end)
		task.wait(0.05)
	end

	local dropCFrame = hrp.CFrame * CFrame.new(0, 0, -4)
	if targetPlayer and targetPlayer.Character then
		local tRoot = targetPlayer.Character:FindFirstChild("HumanoidRootPart")
		if tRoot then
			dropCFrame = tRoot.CFrame * CFrame.new(0, 1.5, -2)
		end
	end

	local ok = pcall(function()
		tool.Parent = workspace
		local handle = tool:FindFirstChild("Handle")
		if handle and handle:IsA("BasePart") then
			handle.CFrame = dropCFrame
		end
	end)
	return ok
end

AutoDrinkTab:Button("GiveTool: Drop Drink to Target", function()
	local target = getSelectedTargetPlayer()
	local ok = dropDrinkTowardTarget(target)
	if ok then
		local labelName = target and target.Name or "Front of You"
		targetLbl.Text = "GiveTool: Dropped drink toward " .. labelName
	end
end)

AutoDrinkTab:Toggle("Auto GiveTool Drink", function(state)
	runLoop("AutoGiveDrink", state, 1.2, function()
		local target = getSelectedTargetPlayer()
		dropDrinkTowardTarget(target)
	end)
end)

local function EquipBestDrink()
	local statsFolder = LocalPlayer:FindFirstChild("leaderstats")
	local burpObj = statsFolder and statsFolder:FindFirstChild("Burp points")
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

task.defer(function()
	pcall(function()
		loadstring(game:HttpGet("https://gist.githubusercontent.com/RikoTheDemonHunter/78b69f79b7fa24fd0d20faa46c5cf85f/raw/2bc6ab144c95e2463d72060f2936befae2c5ccf1/Modern%2520Equip.lua"))()
	end)
end)

AutoDrinkTab:Label("--- Burp Velocity Telemetry & Smart Guard ---")
local telemetryLabel = AutoDrinkTab:Label("Rate: --/s (--/min)  |  Next Tier: --")
telemetryLabel.TextColor3 = Palette.Accent

local lastBurpVal = nil
local lastBurpTime = os.clock()
local smoothedRatePerSec = 0
local safeZoneCFrame = CFrame.new(-46, 48, -15)

local function getNextDrinkTierInfo(currentPts)
	for i = #drinkTiers, 1, -1 do
		local tier = drinkTiers[i]
		if currentPts < tier.req then
			return tier.name, tier.req - currentPts
		end
	end
	return "MAX TIER", 0
end

AutoDrinkTab:Toggle("Burp Velocity Telemetry", function(state)
	lastBurpVal = nil
	lastBurpTime = os.clock()
	smoothedRatePerSec = 0

	runLoop("BurpTelemetry", state, 1.0, function()
		local statsFolder = LocalPlayer:FindFirstChild("leaderstats")
		local burpObj = statsFolder and statsFolder:FindFirstChild("Burp points")
		if not burpObj then
			telemetryLabel.Text = "Rate: Waiting for Burp points stat..."
			return
		end
		local now = os.clock()
		local curVal = burpObj.Value
		if type(curVal) == "number" then
			if lastBurpVal ~= nil then
				local dt = math.max(0.1, now - lastBurpTime)
				local delta = math.max(0, curVal - lastBurpVal)
				local instantRate = delta / dt
				smoothedRatePerSec = (smoothedRatePerSec * 0.65) + (instantRate * 0.35)
			end
			lastBurpVal = curVal
			lastBurpTime = now

			local nextName, remaining = getNextDrinkTierInfo(curVal)
			local etaStr = "MAX"
			if remaining > 0 and smoothedRatePerSec > 0.05 then
				local secs = math.floor(remaining / smoothedRatePerSec)
				if secs < 60 then
					etaStr = tostring(secs) .. "s"
				elseif secs < 3600 then
					etaStr = string.format("%dm %ds", math.floor(secs / 60), secs % 60)
				else
					etaStr = string.format("%.1fh", secs / 3600)
				end
			elseif remaining > 0 then
				etaStr = "CALC..."
			end

			telemetryLabel.Text = string.format(
				"Rate: +%s/s (+%s/m)  |  %s: %s",
				FormatCompactNumber(smoothedRatePerSec),
				FormatCompactNumber(smoothedRatePerSec * 60),
				nextName,
				etaStr
			)
		end
	end)

	if not state then
		telemetryLabel.Text = "Rate: Paused  |  Next Tier: --"
	end
end)

AutoDrinkTab:Toggle("Smart Safe-Zone Guard", function(state)
	runLoop("SmartSafeGuard", state, 0.4, function()
		local _, hum, hrp = GetCharRig()
		if hum and hrp then
			local lowHealth = hum.MaxHealth > 0 and (hum.Health / hum.MaxHealth) <= 0.35
			local outOfBounds = hrp.Position.Y < -120
			if lowHealth or outOfBounds then
				hrp.CFrame = safeZoneCFrame
			end
		end
	end)
end)

AutoDrinkTab:Label("--- Core Auto-Farm ---")
AutoDrinkTab:Toggle("Auto Prestige", function(state)
	getgenv().prestige = state
	runLoop("AutoPrestige", state, 0.8, function()
		local ev = GetCachedRemote("PrestigeEvent", function()
			return ReplicatedStorage.RemoteEvents.PrestigeEvent
		end)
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
		local gemsFolder = workspace:FindFirstChild("Diamonds")
		local gem = gemsFolder and gemsFolder:FindFirstChild("Diamond")
		local _, _, hrp = GetCharRig()
		if gem and hrp then
			gem.CFrame = hrp.CFrame
		end
	end)
end)

AutoDrinkTab:Toggle("Fast Drink", function(state)
	getgenv().fastdrink = state
	runLoop("FastDrink", state, 0, function()
		local ev = GetCachedRemote("DrinkEvent", function()
			return ReplicatedStorage.RemoteEvents.DrinkEvent
		end)
		if ev then
			for _, drink in ipairs(drinkTiers) do
				ev:FireServer(drink.name)
			end
		end
	end)
end)

AutoDrinkTab:Toggle("Auto Drink", function(state)
	getgenv().autodrink = state
	runLoop("AutoDrink", state, 2.34, function()
		local ev = GetCachedRemote("DrinkEvent", function()
			return ReplicatedStorage.RemoteEvents.DrinkEvent
		end)
		if ev then
			for _, drink in ipairs(drinkTiers) do
				ev:FireServer(drink.name)
			end
		end
	end)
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
		local mineEv = pick and GetCachedRemote("PickaxeMine", function()
			return pick.Server.Mine
		end)
		if mineEv then
			mineEv:FireServer()
		end
	end)
end)

-- LocalPlayer Tab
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

local noclipSub = nil
PlayerTab:Toggle("Noclip", function(state)
	if state then
		if noclipSub then noclipSub:Disconnect() end
		noclipSub = RunService.Stepped:Connect(function()
			local char = LocalPlayer.Character
			if char then
				for _, part in ipairs(char:GetDescendants()) do
					if part:IsA("BasePart") and part.CanCollide then
						part.CanCollide = false
					end
				end
			end
		end)
	elseif noclipSub then
		noclipSub:Disconnect()
		noclipSub = nil
	end
end)

PlayerTab:Toggle("Anti Sit / Ragdoll Guard", function(state)
	runLoop("AntiSitGuard", state, 0.25, function()
		local _, hum = GetCharRig()
		if hum then
			if hum.Sit then hum.Sit = false end
			hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false)
			hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
		end
	end)
	if not state then
		local _, hum = GetCharRig()
		if hum then
			hum:SetStateEnabled(Enum.HumanoidStateType.Seated, true)
			hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
		end
	end
end)

PlayerTab:Toggle("FOV Boost (105)", function(state)
	if Camera then
		Camera.FieldOfView = state and 105 or 70
	end
end)

local clickTpSub = nil
PlayerTab:Toggle("Click Teleport", function(state)
	if state then
		if clickTpSub then clickTpSub:Disconnect() end
		clickTpSub = UserInputService.InputBegan:Connect(function(input, gp)
			if gp then return end
			if input.UserInputType == Enum.UserInputType.MouseButton1 and UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
				local mouse = LocalPlayer:GetMouse()
				local _, _, hrp = GetCharRig()
				if mouse and mouse.Hit and hrp then
					hrp.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 3, 0))
				end
			end
		end)
	elseif clickTpSub then
		clickTpSub:Disconnect()
		clickTpSub = nil
	end
end)

local savedAnchorCFrame = nil
PlayerTab:Button("Save Custom Anchor", function()
	local _, _, hrp = GetCharRig()
	if hrp then
		savedAnchorCFrame = hrp.CFrame
	end
end)

PlayerTab:Button("TP to Custom Anchor", function()
	local _, _, hrp = GetCharRig()
	if hrp and savedAnchorCFrame then
		TweenService:Create(hrp, TweenInfo.new(0.2, Enum.EasingStyle.Linear), {CFrame = savedAnchorCFrame}):Play()
	end
end)

PlayerTab:Button("Copy Current CFrame", function()
	local _, _, hrp = GetCharRig()
	if hrp and setclipboard then
		local p = hrp.Position
		pcall(setclipboard, string.format("CFrame.new(%.2f, %.2f, %.2f)", p.X, p.Y, p.Z))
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

-- Teleports Tab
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

-- Misc Tab
MiscTab:Button("Castle", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Castle.lua"))()
	end)
end)

MiscTab:Button("Animation-Hub", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/Gazer-Ha/Animated/main/G"))()
	end)
end)

local waterColor = Color3.fromRGB(9, 137, 207)
local function applyWaterCollision(canCollide)
	for _, v in ipairs(workspace:GetChildren()) do
		if v:IsA("Part") and v.Color == waterColor then
			v.CanCollide = canCollide
		end
	end
end

MiscTab:Toggle("Walk On Water", function(bool)
	getgenv().walkonwater = bool
	applyWaterCollision(bool)
	runLoop("WalkOnWater", bool, 0.75, function()
		applyWaterCollision(true)
	end)
end)

MiscTab:Toggle("Spam Burp", function(state)
	getgenv().spamBurp = state
	runLoop("SpamBurp", state, 0.05, function()
		local ev = GetCachedRemote("BurpEvent", function()
			return ReplicatedStorage.RemoteEvents.BurpEvent
		end)
		if ev then
			ev:FireServer()
		end
	end)
end)

MiscTab:Button("FPS Gui", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/FPS.lua"))()
	end)
end)

MiscTab:Button("Spectate Gui", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Spectate.lua"))()
	end)
end)

MiscTab:Button("Boost FPS / Low GFX", function()
	pcall(function()
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 1e9
		for _, inst in ipairs(Lighting:GetChildren()) do
			if inst:IsA("PostEffect") or inst:IsA("Atmosphere") then
				inst.Enabled = false
			end
		end
		for _, obj in ipairs(workspace:GetDescendants()) do
			if obj:IsA("BasePart") then
				obj.Material = Enum.Material.SmoothPlastic
				obj.Reflectance = 0
			elseif obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Fire") or obj:IsA("Smoke") then
				obj.Enabled = false
			end
		end
	end)
end)

MiscTab:Button("Rejoin Same Server", function()
	pcall(function()
		TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
	end)
end)

MiscTab:Button("Server Hop", function()
	pcall(function()
		local reqUrl = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId)
		local raw = game:HttpGet(reqUrl)
		local data = HttpService:JSONDecode(raw)
		if data and type(data.data) == "table" then
			for _, srv in ipairs(data.data) do
				if srv.id ~= game.JobId and (srv.playing or 0) < (srv.maxPlayers or 1) then
					TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LocalPlayer)
					break
				end
			end
		end
	end)
end)

MiscTab:Button("Copy JobId", function()
	if setclipboard then
		pcall(setclipboard, tostring(game.JobId))
	end
end)

MiscTab:Button("Copy PlaceId", function()
	if setclipboard then
		pcall(setclipboard, tostring(game.PlaceId))
	end
end)

MiscTab:Toggle("Hide Overhead Tags", function(state)
	runLoop("HideOverheadTags", state, 0.5, function()
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr.Character then
				local head = plr.Character:FindFirstChild("Head")
				if head then
					for _, child in ipairs(head:GetChildren()) do
						if child:IsA("BillboardGui") then
							child.Enabled = false
						end
					end
				end
			end
		end
	end)
	if not state then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr.Character then
				local head = plr.Character:FindFirstChild("Head")
				if head then
					for _, child in ipairs(head:GetChildren()) do
						if child:IsA("BillboardGui") then
							child.Enabled = true
						end
					end
				end
			end
		end
	end
end)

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

MiscTab:Button("Destroy Hub UI", function()
	local root = GetGuiRoot()
	local ui = root:FindFirstChild("AveryHubUI")
	if ui then ui:Destroy() end
end)

-- Scripts Tab
ScriptsTab:Button("SimonHax", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/main/SimonHax"))()
	end)
end)

ScriptsTab:Button("Orion V1", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Orion%20Lib.lua"))()
	end)
end)

ScriptsTab:Button("V7", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/V7"))()
	end)
end)

ScriptsTab:Button("Emotes-Hub", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Emotes.lua"))()
	end)
end)

ScriptsTab:Button("Shift-Lock", function()
	pcall(function()
		loadstring(game:HttpGet("https://scriptblox.com/raw/Universal-Script-Permanent-Shiftlock-7513"))()
	end)
end)

ScriptsTab:Button("Slow-Drink", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Slow.lua"))()
	end)
end)

ScriptsTab:Button("ZeroHub", function()
	pcall(function()
		loadstring(game:HttpGet("https://gist.githubusercontent.com/RikoTheDemonHunter/a1bf0423e73a5293c014042960cf4767/raw/faaa622081cbf015f0f54efb256e2ba182b57bca/*****.lua"))()
	end)
end)

ScriptsTab:Button("Avery", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/Zero.lua"))()
	end)
end)

ScriptsTab:Button("FriendList", function()
	pcall(function()
		loadstring(game:HttpGet("https://raw.githubusercontent.com/RikoTheDemonHunter/V3/refs/heads/main/FriendList.lua"))()
	end)
end)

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

-- Credits Tab
CreditsTab:Label("Developer: Avery")
CreditsTab:Label("Build Architecture: Modern UI Premium")
CreditsTab:Label("Discord: 90averyxx")
CreditsTab:Label("WhiteList System")

local DateTimeLabel = CreditsTab:Label("Date & Time: Loading...")
local LocationLabel = CreditsTab:Label("Location: Loading...")

task.spawn(function()
	while DateTimeLabel and DateTimeLabel.Parent do
		DateTimeLabel.Text = "Date & Time: " .. os.date("%A, %B %d %Y | %I:%M:%S %p")
		task.wait(1)
	end
end)

task.spawn(function()
	local success, result = pcall(function()
		return game:HttpGet("http://ip-api.com/json/")
	end)
	if success and result then
		local decodeSuccess, decoded = pcall(function()
			return HttpService:JSONDecode(result)
		end)
		if decodeSuccess and decoded and decoded.city and decoded.country then
			LocationLabel.Text = "Location: " .. decoded.city .. ", " .. decoded.country
		else
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")
local Stats = game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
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

			LocationLabel.Text = "Location: Unknown (Parse Error)"
		end
	else
		LocationLabel.Text = "Location: Unknown (Fetch Error)"
	end
end)
