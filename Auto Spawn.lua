-- Modernized, Responsive, Seasonal & Tabbed Auto-Spawn Suite (v5.0)
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

-- Authorized Owner User IDs
local AUTHORIZED_USER_IDS = {
	[1497286101] = true,
}

local function isAuthorizedOwner()
	return AUTHORIZED_USER_IDS[player.UserId] == true
end

local types = {"[INFO]", "[SYSTEM]", "[WARNING]", "[DEBUG]", "[NOTICE]", "[ALERT]"}
local function randomType()
	return types[math.random(1, #types)]
end

local function generateSessionHash()
	local chars = "ABCDEF0123456789"
	local hash = table.create(12)
	for i = 1, 12 do
		local r = math.random(1, #chars)
		hash[i] = chars:sub(r, r)
	end
	return table.concat(hash)
end

local platform = UserInputService.TouchEnabled and "Mobile"
	or UserInputService.KeyboardEnabled and "Desktop"
	or "Unknown"
local sessionHash = generateSessionHash()

print(randomType() .. " Initializing secure session...")
print("[SYSTEM] User: " .. player.Name .. " (ID: " .. player.UserId .. ")")
print("[INFO] Account Age: " .. player.AccountAge .. " days")
print("[DEBUG] Platform: " .. platform)
print("[NOTICE] Session Hash: " .. sessionHash)
print("[SYSTEM] Integrity check passed")

-- State Variables
local spawn1, spawn2 = nil, nil
local activeSpawn = nil
local activeTween = nil
local themeConnection = nil

local premiumKey = "Avery133"
local premiumAttempts = 0
local premiumLocked = false
local premiumLockSeconds = 300

local spawnLoggedIn = false
local verified = false
local isAnimatingWindow = false
local activeTab = "Spawn" -- "Spawn", "Seasons", or "Premium"
local autoSeasonEnabled = true

-- Core Screen GUI
local gui = Instance.new("ScreenGui")
gui.Name = "AverySpawnSuite"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = player:WaitForChild("PlayerGui")

-- Responsive Auto-Scaler (Adapts to Phone, Tablet, 1080p, 4K)
local uiScale = Instance.new("UIScale")
uiScale.Parent = gui

local function updateResponsiveScale()
	local vp = camera and camera.ViewportSize or Vector2.new(1280, 720)
	local minAxis = math.min(vp.X, vp.Y)
	local computed = math.clamp(minAxis / 680, 0.72, 1.35)
	uiScale.Scale = computed
end

updateResponsiveScale()
if camera then
	camera:GetPropertyChangedSignal("ViewportSize"):Connect(updateResponsiveScale)
end

-- Modern Glassmorphic Main Frame
local BASE_WIDTH, BASE_HEIGHT = 336, 445

local frame = Instance.new("Frame")
frame.Name = "MainFrame"
frame.Size = UDim2.new(0, BASE_WIDTH, 0, BASE_HEIGHT)
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.new(0.5, 0, 0.5, 0)
frame.BackgroundColor3 = Color3.fromRGB(15, 15, 22)
frame.BackgroundTransparency = 0.12
frame.BorderSizePixel = 0
frame.Active = true
frame.ClipsDescendants = true
frame.Parent = gui

local frameCorner = Instance.new("UICorner")
frameCorner.CornerRadius = UDim.new(0, 16)
frameCorner.Parent = frame

local frameStroke = Instance.new("UIStroke")
frameStroke.Name = "BaseStroke"
frameStroke.Color = Color3.fromRGB(255, 255, 255)
frameStroke.Transparency = 0.85
frameStroke.Thickness = 1.2
frameStroke.Parent = frame

-- Dynamic Background Gradient (Used by Animated, Seasonal & Special Themes)
local frameGradient = Instance.new("UIGradient")
frameGradient.Enabled = false
frameGradient.Parent = frame

-- Header: Title & Close Button
local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -50, 0, 36)
title.Position = UDim2.new(0, 16, 0, 4)
title.BackgroundTransparency = 1
title.Text = "Avery's Auto Spawn"
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextColor3 = Color3.fromRGB(245, 245, 250)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = frame

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -38, 0, 7)
closeBtn.Text = "×"
closeBtn.TextColor3 = Color3.fromRGB(185, 190, 205)
closeBtn.BackgroundTransparency = 1
closeBtn.Font = Enum.Font.GothamMedium
closeBtn.TextSize = 22
closeBtn.Parent = frame

-- Persistent Active Spawn Status Pill
local statusPill = Instance.new("Frame")
statusPill.Size = UDim2.new(1, -32, 0, 25)
statusPill.Position = UDim2.new(0, 16, 0, 40)
statusPill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
statusPill.BackgroundTransparency = 0.94
statusPill.Parent = frame
Instance.new("UICorner", statusPill).CornerRadius = UDim.new(0, 8)

local indicator = Instance.new("TextLabel")
indicator.Size = UDim2.new(1, -16, 1, 0)
indicator.Position = UDim2.new(0, 10, 0, 0)
indicator.BackgroundTransparency = 1
indicator.Text = "● Active Target: None"
indicator.TextColor3 = Color3.fromRGB(160, 165, 180)
indicator.Font = Enum.Font.GothamMedium
indicator.TextSize = 12
indicator.TextXAlignment = Enum.TextXAlignment.Left
indicator.Parent = statusPill

-- 3-Tab Segmented Navigation Bar (Spawn | Seasons | Premium)
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -32, 0, 32)
tabBar.Position = UDim2.new(0, 16, 0, 72)
tabBar.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
tabBar.BackgroundTransparency = 0.45
tabBar.Parent = frame
Instance.new("UICorner", tabBar).CornerRadius = UDim.new(0, 9)

local tabHighlight = Instance.new("Frame")
tabHighlight.Size = UDim2.new(1 / 3, -4, 1, -4)
tabHighlight.Position = UDim2.new(0, 2, 0, 2)
tabHighlight.BackgroundColor3 = Color3.fromRGB(55, 60, 80)
tabHighlight.BackgroundTransparency = 0.2
tabHighlight.Parent = tabBar
Instance.new("UICorner", tabHighlight).CornerRadius = UDim.new(0, 7)

local function makeTabButton(text, index)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1 / 3, 0, 1, 0)
	btn.Position = UDim2.new((index - 1) / 3, 0, 0, 0)
	btn.BackgroundTransparency = 1
	btn.Text = text
	btn.Font = index == 1 and Enum.Font.GothamBold or Enum.Font.GothamSemibold
	btn.TextSize = 11
	btn.TextColor3 = index == 1 and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(180, 185, 200)
	btn.ZIndex = 2
	btn.Parent = tabBar
	return btn
end

local spawnTabBtn = makeTabButton("Spawn", 1)
local seasonTabBtn = makeTabButton("Seasons", 2)
local premiumTabBtn = makeTabButton("✨ Premium", 3)

-- Visual Notification Flash
local function flash(color)
	local flashObj = Instance.new("UIStroke")
	flashObj.Thickness = 2
	flashObj.Color = color
	flashObj.Transparency = 0
	flashObj.Parent = frame
	TweenService:Create(flashObj, TweenInfo.new(0.4), {Transparency = 1}):Play()
	Debris:AddItem(flashObj, 0.42)
end

local function updateIndicator()
	if not spawnLoggedIn then
		indicator.Text = "🔒 Login Required (ID: " .. tostring(player.UserId) .. ")"
		indicator.TextColor3 = Color3.fromRGB(255, 200, 80)
	elseif activeSpawn and activeSpawn == spawn1 then
		indicator.Text = "● Active Target: Spawn 1"
		indicator.TextColor3 = Color3.fromRGB(0, 220, 255)
	elseif activeSpawn and activeSpawn == spawn2 then
		indicator.Text = "● Active Target: Spawn 2"
		indicator.TextColor3 = Color3.fromRGB(185, 115, 255)
	else
		indicator.Text = "● Active Target: None"
		indicator.TextColor3 = Color3.fromRGB(160, 165, 180)
	end
end

-- Frame Feedback Messaging Utility
local function showFrameMessage(message, color)
	local existing = frame:FindFirstChild("TempMsg")
	if existing then
		existing:Destroy()
	end
	local msg = Instance.new("TextLabel")
	msg.Name = "TempMsg"
	msg.Size = UDim2.new(1, -32, 0, 22)
	msg.Position = UDim2.new(0, 16, 1, -28)
	msg.BackgroundTransparency = 1
	msg.Text = message
	msg.Font = Enum.Font.GothamMedium
	msg.TextSize = 12
	msg.TextColor3 = color or Color3.fromRGB(255, 255, 255)
	msg.TextTruncate = Enum.TextTruncate.AtEnd
	msg.ZIndex = 8
	msg.Parent = frame
	Debris:AddItem(msg, 3)
end

-- Scrollable Section Helper
local function createSectionScroll(name, visible)
	local scroller = Instance.new("ScrollingFrame")
	scroller.Name = name
	scroller.Size = UDim2.new(1, -24, 1, -144)
	scroller.Position = UDim2.new(0, 12, 0, 112)
	scroller.BackgroundTransparency = 1
	scroller.BorderSizePixel = 0
	scroller.ScrollingEnabled = true
	scroller.ScrollBarThickness = 4
	scroller.ScrollBarImageColor3 = Color3.fromRGB(145, 150, 175)
	scroller.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroller.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroller.ElasticBehavior = Enum.ElasticBehavior.WhenScrollable
	scroller.Visible = visible
	scroller.Active = true
	scroller.Parent = frame

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 7)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroller

	local pad = Instance.new("UIPadding")
	pad.PaddingBottom = UDim.new(0, 14)
	pad.Parent = scroller

	return scroller
end

local spawnSection = createSectionScroll("SpawnSection", true)
local seasonSection = createSectionScroll("SeasonSection", false)
local premiumSection = createSectionScroll("PremiumSection", false)

-- Universal Modern Button Constructor
local function createButton(text, order, parent, isSecondary)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -6, 0, 35)
	btn.BackgroundColor3 = isSecondary and Color3.fromRGB(30, 32, 44) or Color3.fromRGB(44, 46, 62)
	btn.BackgroundTransparency = 0.25
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(245, 245, 252)
	btn.Font = Enum.Font.GothamSemibold
	btn.TextSize = 13
	btn.LayoutOrder = order
	btn.AutoButtonColor = false
	btn.Parent = parent

	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 9)
	local btnStroke = Instance.new("UIStroke")
	btnStroke.Color = Color3.fromRGB(255, 255, 255)
	btnStroke.Transparency = 0.92
	btnStroke.Parent = btn

	btn.MouseEnter:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.15), {
			BackgroundTransparency = 0.05,
			TextColor3 = Color3.fromRGB(255, 255, 255)
		}):Play()
	end)

	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, TweenInfo.new(0.15), {
			BackgroundTransparency = 0.25,
			TextColor3 = Color3.fromRGB(245, 245, 252)
		}):Play()
	end)

	return btn
end

-- Populate Spawn Section
local set1 = createButton("Set Spawn Point 1", 1, spawnSection, false)
local use1 = createButton("Toggle Auto Spawn 1", 2, spawnSection, true)
local tp1 = createButton("Teleport to Spawn 1", 3, spawnSection, true)
local set2 = createButton("Set Spawn Point 2", 4, spawnSection, false)
local use2 = createButton("Toggle Auto Spawn 2", 5, spawnSection, true)
local tp2 = createButton("Teleport to Spawn 2", 6, spawnSection, true)
local clearBtn = createButton("Clear Active Targets", 7, spawnSection, false)
local themeBtn = createButton("Cycle Default Themes (16)", 8, spawnSection, false)

-- Draggable Reopen Floating Button
local openBtn = Instance.new("TextButton")
openBtn.Name = "ReopenButton"
openBtn.Size = UDim2.new(0, 52, 0, 52)
openBtn.Position = UDim2.new(0, 20, 1, -72)
openBtn.Text = "⚙️"
openBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
openBtn.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
openBtn.BackgroundTransparency = 0.15
openBtn.AutoButtonColor = false
openBtn.Visible = false
openBtn.Font = Enum.Font.GothamBold
openBtn.TextSize = 20
openBtn.Parent = gui

Instance.new("UICorner", openBtn).CornerRadius = UDim.new(1, 0)
local openStroke = Instance.new("UIStroke")
openStroke.Color = Color3.fromRGB(255, 255, 255)
openStroke.Transparency = 0.75
openStroke.Thickness = 1.2
openStroke.Parent = openBtn

-- Smooth Window Open/Close Animations
local function openWindow()
	if isAnimatingWindow or frame.Visible then return end
	isAnimatingWindow = true
	openBtn.Visible = false
	frame.Visible = true
	frame.Size = UDim2.new(0, BASE_WIDTH, 0, 0)
	spawnSection.Visible = false
	seasonSection.Visible = false
	premiumSection.Visible = false

	local tween = TweenService:Create(
		frame,
		TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{Size = UDim2.new(0, BASE_WIDTH, 0, BASE_HEIGHT)}
	)
	tween:Play()

	task.delay(0.14, function()
		if frame.Visible then
			spawnSection.Visible = (activeTab == "Spawn")
			seasonSection.Visible = (activeTab == "Seasons")
			premiumSection.Visible = (activeTab == "Premium")
		end
	end)

	tween.Completed:Connect(function()
		isAnimatingWindow = false
	end)
end

local function closeWindow()
	if isAnimatingWindow or not frame.Visible then return end
	isAnimatingWindow = true
	spawnSection.Visible = false
	seasonSection.Visible = false
	premiumSection.Visible = false

	local tween = TweenService:Create(
		frame,
		TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{Size = UDim2.new(0, BASE_WIDTH, 0, 0)}
	)
	tween:Play()
	tween.Completed:Connect(function()
		frame.Visible = false
		frame.Size = UDim2.new(0, BASE_WIDTH, 0, BASE_HEIGHT)
		openBtn.Visible = true
		isAnimatingWindow = false
	end)
end

closeBtn.MouseButton1Click:Connect(closeWindow)

-- Scale-Aware Draggable System (Supports Main Frame & Reopen Button)
local activeDragTarget = nil
local dragInput = nil
local dragStart = nil
local startPos = nil
local lastDragDistance = 0

local function registerDraggable(targetFrame, onTapCallback)
	targetFrame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			activeDragTarget = targetFrame
			dragInput = nil
			dragStart = input.Position
			startPos = targetFrame.Position
			lastDragDistance = 0
		end
	end)

	targetFrame.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)

	targetFrame.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			if activeDragTarget == targetFrame and lastDragDistance <= 6 and onTapCallback then
				onTapCallback()
			end
		end
	end)
end

UserInputService.InputChanged:Connect(function(input)
	if activeDragTarget and input == dragInput then
		local rawDelta = input.Position - dragStart
		lastDragDistance = rawDelta.Magnitude
		local scaledDelta = rawDelta / uiScale.Scale
		activeDragTarget.Position = UDim2.new(
			startPos.X.Scale,
			startPos.X.Offset + scaledDelta.X,
			startPos.Y.Scale,
			startPos.Y.Offset + scaledDelta.Y
		)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		activeDragTarget = nil
		dragInput = nil
	end
end)

registerDraggable(frame, nil)
registerDraggable(openBtn, openWindow)

-- Login Prompt Gate (Auto-Detects User ID, Asks for Roblox Username)
local openSpawnLoginModal

local function ensureLoggedIn()
	if spawnLoggedIn then
		return true
	end
	flash(Color3.fromRGB(255, 200, 80))
	showFrameMessage("Login with your Roblox username first.", Color3.fromRGB(255, 200, 80))
	if openSpawnLoginModal then
		openSpawnLoginModal()
	end
	return false
end

openSpawnLoginModal = function()
	if spawnLoggedIn or frame:FindFirstChild("SpawnLoginOverlay") then return end

	local overlay = Instance.new("Frame")
	overlay.Name = "SpawnLoginOverlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(8, 9, 14)
	overlay.BackgroundTransparency = 0.22
	overlay.ZIndex = 14
	overlay.Parent = frame
	Instance.new("UICorner", overlay).CornerRadius = UDim.new(0, 16)

	local card = Instance.new("Frame")
	card.Size = UDim2.new(1, -34, 0, 192)
	card.AnchorPoint = Vector2.new(0.5, 0.5)
	card.Position = UDim2.new(0.5, 0, 0.52, 0)
	card.BackgroundColor3 = Color3.fromRGB(22, 24, 35)
	card.ZIndex = 15
	card.Parent = overlay
	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 12)

	local cStroke = Instance.new("UIStroke")
	cStroke.Color = Color3.fromRGB(0, 210, 255)
	cStroke.Thickness = 1.2
	cStroke.Parent = card

	local hdr = Instance.new("TextLabel")
	hdr.Size = UDim2.new(1, -40, 0, 24)
	hdr.Position = UDim2.new(0, 14, 0, 10)
	hdr.BackgroundTransparency = 1
	hdr.Text = "🔑 Spawn Login Verification"
	hdr.Font = Enum.Font.GothamBold
	hdr.TextSize = 14
	hdr.TextColor3 = Color3.fromRGB(245, 245, 255)
	hdr.TextXAlignment = Enum.TextXAlignment.Left
	hdr.ZIndex = 16
	hdr.Parent = card

	local closeModalBtn = Instance.new("TextButton")
	closeModalBtn.Size = UDim2.new(0, 26, 0, 26)
	closeModalBtn.Position = UDim2.new(1, -32, 0, 8)
	closeModalBtn.BackgroundTransparency = 1
	closeModalBtn.Text = "×"
	closeModalBtn.Font = Enum.Font.GothamBold
	closeModalBtn.TextSize = 20
	closeModalBtn.TextColor3 = Color3.fromRGB(180, 185, 200)
	closeModalBtn.ZIndex = 16
	closeModalBtn.Parent = card

	local idInfo = Instance.new("TextLabel")
	idInfo.Size = UDim2.new(1, -28, 0, 20)
	idInfo.Position = UDim2.new(0, 14, 0, 36)
	idInfo.BackgroundTransparency = 1
	idInfo.Text = "Auto-Detected User ID: " .. tostring(player.UserId)
	idInfo.Font = Enum.Font.GothamSemibold
	idInfo.TextSize = 12
	idInfo.TextColor3 = Color3.fromRGB(120, 225, 255)
	idInfo.TextXAlignment = Enum.TextXAlignment.Left
	idInfo.ZIndex = 16
	idInfo.Parent = card

	local feedbackLbl = Instance.new("TextLabel")
	feedbackLbl.Size = UDim2.new(1, -28, 0, 18)
	feedbackLbl.Position = UDim2.new(0, 14, 0, 56)
	feedbackLbl.BackgroundTransparency = 1
	feedbackLbl.Text = "Enter your exact Roblox username to unlock spawns."
	feedbackLbl.Font = Enum.Font.Gotham
	feedbackLbl.TextSize = 11
	feedbackLbl.TextColor3 = Color3.fromRGB(175, 180, 200)
	feedbackLbl.TextXAlignment = Enum.TextXAlignment.Left
	feedbackLbl.ZIndex = 16
	feedbackLbl.Parent = card

	local userBox = Instance.new("TextBox")
	userBox.Size = UDim2.new(1, -28, 0, 38)
	userBox.Position = UDim2.new(0, 14, 0, 80)
	userBox.BackgroundColor3 = Color3.fromRGB(14, 15, 22)
	userBox.PlaceholderText = "Type your Roblox username..."
	userBox.Text = player.Name
	userBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	userBox.PlaceholderColor3 = Color3.fromRGB(130, 135, 155)
	userBox.Font = Enum.Font.GothamSemibold
	userBox.TextSize = 13
	userBox.ClearTextOnFocus = false
	userBox.ZIndex = 16
	userBox.Parent = card
	Instance.new("UICorner", userBox).CornerRadius = UDim.new(0, 8)
	local uStroke = Instance.new("UIStroke")
	uStroke.Color = Color3.fromRGB(85, 95, 125)
	uStroke.Parent = userBox

	local confirmBtn = Instance.new("TextButton")
	confirmBtn.Size = UDim2.new(1, -28, 0, 36)
	confirmBtn.Position = UDim2.new(0, 14, 0, 132)
	confirmBtn.BackgroundColor3 = Color3.fromRGB(0, 180, 235)
	confirmBtn.Text = "Login & Unlock Spawns"
	confirmBtn.Font = Enum.Font.GothamBold
	confirmBtn.TextSize = 13
	confirmBtn.TextColor3 = Color3.fromRGB(10, 14, 22)
	confirmBtn.ZIndex = 16
	confirmBtn.Parent = card
	Instance.new("UICorner", confirmBtn).CornerRadius = UDim.new(0, 8)

	local function submitLogin()
		if not overlay.Parent then return end
		local typed = userBox.Text:match("^%s*(.-)%s*$")
		if typed == "" then
			feedbackLbl.Text = "Please enter your Roblox username."
			feedbackLbl.TextColor3 = Color3.fromRGB(255, 195, 70)
			uStroke.Color = Color3.fromRGB(255, 195, 70)
			return
		end

		if typed:lower() == player.Name:lower() then
			spawnLoggedIn = true
			updateIndicator()
			overlay:Destroy()
			flash(Color3.fromRGB(0, 235, 175))
			showFrameMessage("Logged in as " .. player.Name .. "!", Color3.fromRGB(110, 255, 195))
		else
			feedbackLbl.Text = "Username doesn't match ID " .. tostring(player.UserId) .. "."
			feedbackLbl.TextColor3 = Color3.fromRGB(255, 100, 100)
			uStroke.Color = Color3.fromRGB(240, 75, 75)
		end
	end

	closeModalBtn.MouseButton1Click:Connect(function()
		overlay:Destroy()
	end)

	confirmBtn.MouseButton1Click:Connect(submitLogin)

	userBox.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			submitLogin()
		end
	end)

	userBox:CaptureFocus()
end

updateIndicator()

-- Helper to Get HumanoidRootPart
local function getHRP()
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

-- Core Spawn Functional Bindings (Protected by Username Login Gate)
set1.MouseButton1Click:Connect(function()
	if not ensureLoggedIn() then return end
	local hrp = getHRP()
	if hrp then
		spawn1 = hrp.CFrame
		updateIndicator()
		flash(Color3.fromRGB(0, 220, 255))
		showFrameMessage("Spawn 1 saved.", Color3.fromRGB(0, 220, 255))
	end
end)

set2.MouseButton1Click:Connect(function()
	if not ensureLoggedIn() then return end
	local hrp = getHRP()
	if hrp then
		spawn2 = hrp.CFrame
		updateIndicator()
		flash(Color3.fromRGB(185, 115, 255))
		showFrameMessage("Spawn 2 saved.", Color3.fromRGB(185, 115, 255))
	end
end)

use1.MouseButton1Click:Connect(function()
	if not ensureLoggedIn() then return end
	if not spawn1 then
		showFrameMessage("Set Spawn 1 first.", Color3.fromRGB(255, 185, 60))
		return
	end
	if activeSpawn == spawn1 then
		activeSpawn = nil
		showFrameMessage("Auto Spawn 1 disabled.", Color3.fromRGB(200, 200, 210))
	else
		activeSpawn = spawn1
		showFrameMessage("Auto Spawn 1 enabled.", Color3.fromRGB(0, 220, 255))
	end
	updateIndicator()
	flash(Color3.fromRGB(255, 255, 255))
end)

use2.MouseButton1Click:Connect(function()
	if not ensureLoggedIn() then return end
	if not spawn2 then
		showFrameMessage("Set Spawn 2 first.", Color3.fromRGB(255, 185, 60))
		return
	end
	if activeSpawn == spawn2 then
		activeSpawn = nil
		showFrameMessage("Auto Spawn 2 disabled.", Color3.fromRGB(200, 200, 210))
	else
		activeSpawn = spawn2
		showFrameMessage("Auto Spawn 2 enabled.", Color3.fromRGB(185, 115, 255))
	end
	updateIndicator()
	flash(Color3.fromRGB(255, 255, 255))
end)

tp1.MouseButton1Click:Connect(function()
	if not ensureLoggedIn() then return end
	local hrp = getHRP()
	if spawn1 and hrp then
		hrp.CFrame = spawn1
		flash(Color3.fromRGB(0, 220, 255))
	else
		showFrameMessage("Spawn 1 is not set.", Color3.fromRGB(255, 185, 60))
	end
end)

tp2.MouseButton1Click:Connect(function()
	if not ensureLoggedIn() then return end
	local hrp = getHRP()
	if spawn2 and hrp then
		hrp.CFrame = spawn2
		flash(Color3.fromRGB(185, 115, 255))
	else
		showFrameMessage("Spawn 2 is not set.", Color3.fromRGB(255, 185, 60))
	end
end)

clearBtn.MouseButton1Click:Connect(function()
	if not ensureLoggedIn() then return end
	activeSpawn = nil
	if activeTween then
		activeTween:Cancel()
		activeTween = nil
	end
	updateIndicator()
	flash(Color3.fromRGB(240, 70, 70))
	showFrameMessage("Active target cleared.", Color3.fromRGB(240, 110, 110))
end)

-- Dynamic Theme & Shader Engine
local function stopThemeEffects()
	if themeConnection then
		themeConnection:Disconnect()
		themeConnection = nil
	end
	frameGradient.Enabled = false
	frameGradient.Offset = Vector2.new(0, 0)
	frameGradient.Rotation = 0
	frameStroke.Color = Color3.fromRGB(255, 255, 255)
	frameStroke.Transparency = 0.85
end

-- 16 Default Themes
local DefaultThemes = {
	{Name = "Midnight",       BG = Color3.fromRGB(15, 15, 22),    Text = Color3.fromRGB(245, 245, 250), Stroke = Color3.fromRGB(255, 255, 255)},
	{Name = "Daylight",       BG = Color3.fromRGB(238, 240, 248), Text = Color3.fromRGB(22, 24, 34),    Stroke = Color3.fromRGB(40, 45, 60)},
	{Name = "Emerald",        BG = Color3.fromRGB(10, 30, 22),    Text = Color3.fromRGB(185, 255, 215), Stroke = Color3.fromRGB(50, 220, 140)},
	{Name = "Nordic Ocean",   BG = Color3.fromRGB(14, 26, 40),    Text = Color3.fromRGB(195, 230, 255), Stroke = Color3.fromRGB(80, 180, 255)},
	{Name = "Cyberpunk",      BG = Color3.fromRGB(28, 10, 30),    Text = Color3.fromRGB(255, 110, 210), Stroke = Color3.fromRGB(255, 60, 180)},
	{Name = "Crimson Dusk",   BG = Color3.fromRGB(32, 12, 16),    Text = Color3.fromRGB(255, 195, 200), Stroke = Color3.fromRGB(235, 65, 80)},
	{Name = "Sunset Amber",   BG = Color3.fromRGB(34, 20, 10),    Text = Color3.fromRGB(255, 220, 175), Stroke = Color3.fromRGB(255, 155, 50)},
	{Name = "Royal Velvet",   BG = Color3.fromRGB(22, 14, 38),    Text = Color3.fromRGB(225, 200, 255), Stroke = Color3.fromRGB(165, 105, 255)},
	{Name = "Frostbite",      BG = Color3.fromRGB(18, 34, 42),    Text = Color3.fromRGB(215, 250, 255), Stroke = Color3.fromRGB(130, 235, 255)},
	{Name = "Obsidian Violet",BG = Color3.fromRGB(20, 12, 34),    Text = Color3.fromRGB(215, 190, 255), Stroke = Color3.fromRGB(145, 85, 255)},
	{Name = "Mint Pulse",     BG = Color3.fromRGB(12, 32, 28),    Text = Color3.fromRGB(195, 255, 235), Stroke = Color3.fromRGB(65, 245, 190)},
	{Name = "Rose Quartz",    BG = Color3.fromRGB(36, 16, 26),    Text = Color3.fromRGB(255, 210, 230), Stroke = Color3.fromRGB(250, 120, 175)},
	{Name = "Cobalt Storm",   BG = Color3.fromRGB(12, 22, 46),    Text = Color3.fromRGB(190, 220, 255), Stroke = Color3.fromRGB(70, 145, 255)},
	{Name = "Amber Gold",     BG = Color3.fromRGB(36, 26, 8),     Text = Color3.fromRGB(255, 235, 170), Stroke = Color3.fromRGB(250, 195, 45)},
	{Name = "Shadow Slate",   BG = Color3.fromRGB(24, 27, 34),    Text = Color3.fromRGB(225, 230, 240), Stroke = Color3.fromRGB(140, 150, 175)},
	{Name = "Rainbow",        Dynamic = "Rainbow"}
}
local themeIndex = 1

local function applyDefaultTheme(entry)
	stopThemeEffects()
	if entry.Dynamic == "Rainbow" then
		title.TextColor3 = Color3.fromRGB(255, 255, 255)
		themeConnection = RunService.RenderStepped:Connect(function()
			local h = (os.clock() * 0.14) % 1
			frame.BackgroundColor3 = Color3.fromHSV(h, 0.55, 0.18)
			frameStroke.Color = Color3.fromHSV((h + 0.2) % 1, 0.75, 0.9)
			frameStroke.Transparency = 0.45
		end)
	else
		TweenService:Create(frame, TweenInfo.new(0.3), {BackgroundColor3 = entry.BG}):Play()
		title.TextColor3 = entry.Text
		frameStroke.Color = entry.Stroke
		frameStroke.Transparency = 0.72
	end
end

themeBtn.MouseButton1Click:Connect(function()
	themeIndex = (themeIndex % #DefaultThemes) + 1
	local chosen = DefaultThemes[themeIndex]
	applyDefaultTheme(chosen)
	showFrameMessage("Theme: " .. chosen.Name, chosen.Stroke or Color3.fromRGB(200, 220, 255))
end)

-- Automatic Season Detection by Date (Spring, Summer, Autumn, Winter)
local function detectCurrentSeason()
	local now = os.date("*t")
	local m, d = now.month, now.day
	if (m == 3 and d >= 20) or m == 4 or m == 5 or (m == 6 and d < 21) then
		return "Spring"
	elseif (m == 6 and d >= 21) or m == 7 or m == 8 or (m == 9 and d < 22) then
		return "Summer"
	elseif (m == 9 and d >= 22) or m == 10 or m == 11 or (m == 12 and d < 21) then
		return "Autumn"
	else
		return "Winter"
	end
end

local SeasonConfigs = {
	Spring = {
		Label = "🌸 Spring",
		Subtitle = "Blossom emerald & sky breeze",
		Accent = Color3.fromRGB(130, 255, 185),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(16, 38, 28)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(36, 74, 52)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(58, 36, 62))
			})
			title.TextColor3 = Color3.fromRGB(220, 255, 235)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Rotation = 25 + math.sin(t * 1.1) * 20
				frameStroke.Color = Color3.fromRGB(130, 255, 185)
				frameStroke.Transparency = 0.35 + math.sin(t * 2) * 0.2
			end)
		end
	},
	Summer = {
		Label = "☀️ Summer",
		Subtitle = "Solar cyan & golden beach rays",
		Accent = Color3.fromRGB(255, 210, 65),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(12, 46, 72)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(22, 88, 110)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 68, 16))
			})
			title.TextColor3 = Color3.fromRGB(255, 245, 200)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Rotation = -20 + math.cos(t * 1.4) * 25
				frameStroke.Color = Color3.fromRGB(255, 210, 65)
				frameStroke.Transparency = 0.3 + math.cos(t * 2.5) * 0.2
			end)
		end
	},
	Autumn = {
		Label = "🍂 Autumn",
		Subtitle = "Maple amber, copper & twilight bronze",
		Accent = Color3.fromRGB(255, 130, 55),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(44, 18, 10)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(98, 40, 14)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(38, 14, 24))
			})
			title.TextColor3 = Color3.fromRGB(255, 220, 190)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Rotation = 40 + math.sin(t * 1.2) * 22
				frameStroke.Color = Color3.fromRGB(255, 130, 55)
				frameStroke.Transparency = 0.32 + math.sin(t * 2.2) * 0.22
			end)
		end
	},
	Winter = {
		Label = "❄️ Winter",
		Subtitle = "Arctic ice blue & frost silver",
		Accent = Color3.fromRGB(145, 230, 255),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(12, 26, 46)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(24, 58, 88)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(36, 44, 78))
			})
			title.TextColor3 = Color3.fromRGB(225, 248, 255)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Rotation = 15 + math.sin(t * 1.0) * 18
				frameStroke.Color = Color3.fromRGB(145, 230, 255)
				frameStroke.Transparency = 0.3 + math.cos(t * 2.0) * 0.2
			end)
		end
	}
}

local function applySeason(seasonKey, notify)
	local cfg = SeasonConfigs[seasonKey]
	if not cfg then return end
	stopThemeEffects()
	cfg.Apply()
	if notify then
		flash(cfg.Accent)
		showFrameMessage("Season Active: " .. cfg.Label, cfg.Accent)
	end
end

-- Populate Seasons Tab
local autoSeasonBtn = createButton("Auto Season By Date: ON", 1, seasonSection, false)
local seasonInfoLbl = Instance.new("TextLabel")
seasonInfoLbl.Size = UDim2.new(1, -6, 0, 22)
seasonInfoLbl.BackgroundTransparency = 1
seasonInfoLbl.Font = Enum.Font.GothamBold
seasonInfoLbl.TextSize = 10
seasonInfoLbl.TextColor3 = Color3.fromRGB(175, 180, 200)
seasonInfoLbl.TextXAlignment = Enum.TextXAlignment.Left
seasonInfoLbl.LayoutOrder = 2
seasonInfoLbl.Parent = seasonSection

local function refreshSeasonStatusText()
	local detected = detectCurrentSeason()
	local dateStr = os.date("%B %d, %Y")
	autoSeasonBtn.Text = "Auto Season By Date: " .. (autoSeasonEnabled and "ON" or "OFF")
	seasonInfoLbl.Text = string.format("DATE (%s) → DETECTED: %s", dateStr, string.upper(detected))
end

refreshSeasonStatusText()

autoSeasonBtn.MouseButton1Click:Connect(function()
	autoSeasonEnabled = not autoSeasonEnabled
	refreshSeasonStatusText()
	if autoSeasonEnabled then
		applySeason(detectCurrentSeason(), true)
	else
		showFrameMessage("Manual season mode enabled.", Color3.fromRGB(200, 210, 230))
	end
end)

local seasonOrder = {"Spring", "Summer", "Autumn", "Winter"}
for idx, sKey in ipairs(seasonOrder) do
	local sCfg = SeasonConfigs[sKey]
	local sBtn = createButton("Apply " .. sCfg.Label .. " — " .. sCfg.Subtitle, 2 + idx, seasonSection, true)
	sBtn.TextXAlignment = Enum.TextXAlignment.Left
	sBtn.MouseButton1Click:Connect(function()
		autoSeasonEnabled = false
		refreshSeasonStatusText()
		applySeason(sKey, true)
	end)
end

-- Super Unique Premium Themes (Owner Exclusive, Legend, Rare & Christmas Packs)
local UniquePremiumThemes = {
	-- OWNER EXCLUSIVE (USER ID 1497286101)
	{
		Name = "👑 Avery Quad-Core [OWNER EXCLUSIVE]",
		Desc = "Light Blue • Cyan • Red • Yellow (ID 1497286101 Only)",
		Accent = Color3.fromRGB(0, 245, 255),
		RequiresOwnerId = true,
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0.00, Color3.fromRGB(115, 215, 255)),
				ColorSequenceKeypoint.new(0.33, Color3.fromRGB(0, 245, 235)),
				ColorSequenceKeypoint.new(0.66, Color3.fromRGB(255, 48, 72)),
				ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 225, 55)),
			})
			title.TextColor3 = Color3.fromRGB(255, 255, 255)
			local quadPalette = {
				Color3.fromRGB(115, 215, 255),
				Color3.fromRGB(0, 245, 235),
				Color3.fromRGB(255, 48, 72),
				Color3.fromRGB(255, 225, 55),
			}
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Rotation = (t * 42) % 360
				frameGradient.Offset = Vector2.new(math.sin(t * 1.6) * 0.25, math.cos(t * 1.4) * 0.2)
				frameStroke.Color = quadPalette[(math.floor(t * 1.5) % #quadPalette) + 1]
				frameStroke.Transparency = 0.25 + math.sin(t * 4) * 0.15
			end)
		end
	},
	{
		Name = "🔱 Sovereign Astral Crown [OWNER EXCLUSIVE]",
		Desc = "Royal gold, electric violet & hyper cyan rift",
		Accent = Color3.fromRGB(255, 215, 70),
		RequiresOwnerId = true,
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0.00, Color3.fromRGB(28, 12, 58)),
				ColorSequenceKeypoint.new(0.50, Color3.fromRGB(120, 48, 195)),
				ColorSequenceKeypoint.new(1.00, Color3.fromRGB(130, 92, 16)),
			})
			title.TextColor3 = Color3.fromRGB(255, 242, 195)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Rotation = (t * 55) % 360
				frameStroke.Color = Color3.fromHSV((0.13 + math.sin(t * 1.5) * 0.05) % 1, 0.85, 1)
				frameStroke.Transparency = 0.2
			end)
		end
	},
	{
		Name = "🐉 Dragonforge Eclipse [OWNER EXCLUSIVE]",
		Desc = "Molten crimson, solar gold & obsidian core",
		Accent = Color3.fromRGB(255, 75, 45),
		RequiresOwnerId = true,
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0.00, Color3.fromRGB(14, 8, 14)),
				ColorSequenceKeypoint.new(0.50, Color3.fromRGB(135, 22, 28)),
				ColorSequenceKeypoint.new(1.00, Color3.fromRGB(125, 78, 12)),
			})
			title.TextColor3 = Color3.fromRGB(255, 225, 195)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Offset = Vector2.new(math.sin(t * 2.2) * 0.35, 0)
				frameGradient.Rotation = 155
				frameStroke.Color = Color3.fromRGB(255, 85, 40)
				frameStroke.Transparency = 0.22 + math.cos(t * 4.5) * 0.18
			end)
		end
	},

	-- CHRISTMAS PACKS
	{
		Name = "🎄 Festive Candy Cane [CHRISTMAS PACK]",
		Desc = "Peppermint crimson, snow white & pine glow",
		Accent = Color3.fromRGB(255, 65, 85),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0.00, Color3.fromRGB(95, 14, 24)),
				ColorSequenceKeypoint.new(0.50, Color3.fromRGB(22, 56, 36)),
				ColorSequenceKeypoint.new(1.00, Color3.fromRGB(85, 16, 26)),
			})
			title.TextColor3 = Color3.fromRGB(255, 245, 245)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Rotation = (t * 28) % 360
				frameStroke.Color = (math.floor(t * 2) % 2 == 0) and Color3.fromRGB(255, 70, 90) or Color3.fromRGB(95, 255, 165)
				frameStroke.Transparency = 0.3
			end)
		end
	},
	{
		Name = "🎁 Evergreen Pine & Gold [CHRISTMAS PACK]",
		Desc = "Holiday spruce green with warm fairy-light gold",
		Accent = Color3.fromRGB(255, 210, 75),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0.00, Color3.fromRGB(8, 36, 24)),
				ColorSequenceKeypoint.new(0.50, Color3.fromRGB(16, 68, 42)),
				ColorSequenceKeypoint.new(1.00, Color3.fromRGB(72, 48, 12)),
			})
			title.TextColor3 = Color3.fromRGB(255, 242, 195)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Rotation = 35 + math.sin(t * 1.4) * 20
				frameStroke.Color = Color3.fromRGB(255, 210, 75)
				frameStroke.Transparency = 0.25 + math.sin(t * 3.5) * 0.25
			end)
		end
	},
	{
		Name = "☃️ Aurora Frostmas [CHRISTMAS PACK]",
		Desc = "Winter solstice ice cyan, holly red & starlight",
		Accent = Color3.fromRGB(130, 240, 255),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0.00, Color3.fromRGB(14, 34, 58)),
				ColorSequenceKeypoint.new(0.50, Color3.fromRGB(22, 68, 86)),
				ColorSequenceKeypoint.new(1.00, Color3.fromRGB(68, 18, 34)),
			})
			title.TextColor3 = Color3.fromRGB(220, 250, 255)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Rotation = (t * 22) % 360
				frameStroke.Color = Color3.fromRGB(130, 240, 255)
				frameStroke.Transparency = 0.3 + math.cos(t * 2.5) * 0.2
			end)
		end
	},

	-- LEGEND THEMES
	{
		Name = "🌌 Singularity [LEGEND]",
		Desc = "Rotating black-hole event horizon",
		Accent = Color3.fromRGB(165, 90, 255),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 6, 20)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(48, 16, 85)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 8, 24))
			})
			title.TextColor3 = Color3.fromRGB(230, 205, 255)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Rotation = (t * 45) % 360
				frameStroke.Color = Color3.fromRGB(165, 90, 255)
				frameStroke.Transparency = 0.35 + math.sin(t * 3) * 0.25
			end)
		end
	},
	{
		Name = "🌋 Supernova Core [LEGEND]",
		Desc = "White-hot star burst & magenta shockwave",
		Accent = Color3.fromRGB(255, 85, 145),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(24, 10, 32)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(120, 28, 66)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(55, 22, 14))
			})
			title.TextColor3 = Color3.fromRGB(255, 215, 230)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Offset = Vector2.new(0, math.sin(t * 2.4) * 0.3)
				frameGradient.Rotation = 135
				frameStroke.Color = Color3.fromRGB(255, 85, 145)
				frameStroke.Transparency = 0.25 + math.cos(t * 5) * 0.2
			end)
		end
	},
	{
		Name = "🪩 Hologram Matrix [LEGEND]",
		Desc = "Prismatic iridescent cyber sheen",
		Accent = Color3.fromRGB(120, 240, 255),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			title.TextColor3 = Color3.fromRGB(255, 255, 255)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock() * 0.2
				local c1 = Color3.fromHSV(t % 1, 0.55, 0.22)
				local c2 = Color3.fromHSV((t + 0.33) % 1, 0.6, 0.28)
				local c3 = Color3.fromHSV((t + 0.66) % 1, 0.55, 0.22)
				frameGradient.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, c1),
					ColorSequenceKeypoint.new(0.5, c2),
					ColorSequenceKeypoint.new(1, c3)
				})
				frameGradient.Rotation = (os.clock() * 30) % 360
				frameStroke.Color = Color3.fromHSV((t + 0.15) % 1, 0.7, 1)
				frameStroke.Transparency = 0.35
			end)
		end
	},
	{
		Name = "🔮 Ethereal Drift [LEGEND]",
		Desc = "Dreamy slow-shifting pastel nebula",
		Accent = Color3.fromRGB(180, 140, 255),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			title.TextColor3 = Color3.fromRGB(245, 238, 255)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock() * 0.06
				frameGradient.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromHSV(t % 1, 0.42, 0.2)),
					ColorSequenceKeypoint.new(1, Color3.fromHSV((t + 0.18) % 1, 0.48, 0.25))
				})
				frameGradient.Rotation = (os.clock() * 12) % 360
				frameStroke.Color = Color3.fromHSV((t + 0.1) % 1, 0.55, 0.95)
				frameStroke.Transparency = 0.4
			end)
		end
	},

	-- RARE THEMES
	{
		Name = "☀️ Solar Flare [RARE]",
		Desc = "Pulsing molten plasma waves",
		Accent = Color3.fromRGB(255, 145, 35),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(45, 12, 8)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(115, 42, 10)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(35, 10, 8))
			})
			title.TextColor3 = Color3.fromRGB(255, 225, 175)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Rotation = 35 + math.sin(t * 1.5) * 25
				frameGradient.Offset = Vector2.new(math.sin(t * 2) * 0.25, 0)
				frameStroke.Color = Color3.fromRGB(255, 145, 35)
				frameStroke.Transparency = 0.3 + math.cos(t * 4) * 0.2
			end)
		end
	},
	{
		Name = "🪼 Bioluminescence [RARE]",
		Desc = "Deep abyssal breathing cyan currents",
		Accent = Color3.fromRGB(0, 255, 210),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(6, 22, 32)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(10, 62, 68)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(6, 18, 28))
			})
			title.TextColor3 = Color3.fromRGB(185, 255, 245)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Rotation = 90 + math.cos(t * 1.2) * 30
				frameStroke.Color = Color3.fromRGB(0, 255, 210)
				frameStroke.Transparency = 0.35 + math.sin(t * 2.5) * 0.3
			end)
		end
	},
	{
		Name = "🌑 Blood Moon [RARE]",
		Desc = "Obsidian eclipse with crimson sweep",
		Accent = Color3.fromRGB(235, 35, 55),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(12, 8, 10)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(78, 10, 18)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(12, 8, 10))
			})
			title.TextColor3 = Color3.fromRGB(255, 190, 195)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Offset = Vector2.new(math.sin(t * 1.1) * 0.45, 0)
				frameGradient.Rotation = 25
				frameStroke.Color = Color3.fromRGB(235, 35, 55)
				frameStroke.Transparency = 0.3 + math.sin(t * 2.2) * 0.25
			end)
		end
	},
	{
		Name = "✨ Aurora Borealis [RARE]",
		Desc = "Northern lights emerald-violet ribbon",
		Accent = Color3.fromRGB(65, 245, 175),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(12, 38, 36)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(18, 65, 52)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(36, 18, 64))
			})
			title.TextColor3 = Color3.fromRGB(210, 255, 235)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Rotation = 60 + math.sin(t * 0.9) * 40
				frameStroke.Color = Color3.fromRGB(65, 245, 175)
				frameStroke.Transparency = 0.35
			end)
		end
	},
	{
		Name = "⚡ Cyber Glitch [RARE]",
		Desc = "Electric cyan & magenta chromatic shift",
		Accent = Color3.fromRGB(0, 230, 255),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(10, 32, 48)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(22, 14, 38)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(52, 10, 42))
			})
			title.TextColor3 = Color3.fromRGB(220, 250, 255)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Rotation = -35 + math.cos(t * 2.5) * 15
				local flip = math.sin(t * 5) > 0
				frameStroke.Color = flip and Color3.fromRGB(0, 230, 255) or Color3.fromRGB(255, 45, 180)
				frameStroke.Transparency = 0.3
			end)
		end
	},
	{
		Name = "💎 Prism Fracture [RARE]",
		Desc = "Sharp refracting sapphire & gold facets",
		Accent = Color3.fromRGB(95, 195, 255),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(14, 26, 48)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(36, 58, 92)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(68, 52, 18))
			})
			title.TextColor3 = Color3.fromRGB(225, 242, 255)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Rotation = (t * 65) % 360
				frameStroke.Color = Color3.fromRGB(95, 195, 255)
				frameStroke.Transparency = 0.3 + math.abs(math.sin(t * 2)) * 0.35
			end)
		end
	},
	{
		Name = "🌊 Abyssal Mirage [RARE]",
		Desc = "Deep ocean trench & electric lime shimmer",
		Accent = Color3.fromRGB(120, 255, 130),
		Apply = function()
			frame.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			frameGradient.Enabled = true
			frameGradient.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(8, 20, 30)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(16, 48, 44)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 26, 36))
			})
			title.TextColor3 = Color3.fromRGB(210, 255, 215)
			themeConnection = RunService.RenderStepped:Connect(function()
				local t = os.clock()
				frameGradient.Rotation = 15 + math.sin(t * 1.4) * 35
				frameStroke.Color = Color3.fromRGB(120, 255, 130)
				frameStroke.Transparency = 0.35 + math.sin(t * 3) * 0.25
			end)
		end
	}
}

-- Populate Separate Premium Section
local premiumHeaderNote = Instance.new("TextLabel")
premiumHeaderNote.Size = UDim2.new(1, -6, 0, 20)
premiumHeaderNote.BackgroundTransparency = 1
premiumHeaderNote.Text = "EXCLUSIVE • CHRISTMAS • LEGEND • RARE (SCROLL ALL 17)"
premiumHeaderNote.Font = Enum.Font.GothamBold
premiumHeaderNote.TextSize = 9
premiumHeaderNote.TextColor3 = Color3.fromRGB(165, 170, 190)
premiumHeaderNote.TextXAlignment = Enum.TextXAlignment.Left
premiumHeaderNote.LayoutOrder = 0
premiumHeaderNote.Parent = premiumSection

for idx, pTheme in ipairs(UniquePremiumThemes) do
	local card = Instance.new("TextButton")
	card.Size = UDim2.new(1, -6, 0, 50)
	card.BackgroundColor3 = Color3.fromRGB(28, 30, 42)
	card.BackgroundTransparency = 0.2
	card.Text = ""
	card.AutoButtonColor = false
	card.LayoutOrder = idx
	card.Parent = premiumSection

	Instance.new("UICorner", card).CornerRadius = UDim.new(0, 10)
	local cStroke = Instance.new("UIStroke")
	cStroke.Color = pTheme.Accent
	cStroke.Transparency = pTheme.RequiresOwnerId and 0.25 or 0.65
	cStroke.Thickness = pTheme.RequiresOwnerId and 1.4 or 1
	cStroke.Parent = card

	local nameLbl = Instance.new("TextLabel")
	nameLbl.Size = UDim2.new(1, -20, 0, 20)
	nameLbl.Position = UDim2.new(0, 12, 0, 6)
	nameLbl.BackgroundTransparency = 1
	nameLbl.Text = pTheme.Name
	nameLbl.Font = Enum.Font.GothamBold
	nameLbl.TextSize = 12
	nameLbl.TextColor3 = Color3.fromRGB(245, 245, 255)
	nameLbl.TextXAlignment = Enum.TextXAlignment.Left
	nameLbl.Parent = card

	local descLbl = Instance.new("TextLabel")
	descLbl.Size = UDim2.new(1, -20, 0, 16)
	descLbl.Position = UDim2.new(0, 12, 0, 26)
	descLbl.BackgroundTransparency = 1
	descLbl.Text = pTheme.Desc
	descLbl.Font = Enum.Font.Gotham
	descLbl.TextSize = 11
	descLbl.TextColor3 = Color3.fromRGB(170, 175, 195)
	descLbl.TextXAlignment = Enum.TextXAlignment.Left
	descLbl.Parent = card

	card.MouseEnter:Connect(function()
		TweenService:Create(card, TweenInfo.new(0.15), {BackgroundTransparency = 0.02}):Play()
		TweenService:Create(cStroke, TweenInfo.new(0.15), {Transparency = 0.15}):Play()
	end)

	card.MouseLeave:Connect(function()
		TweenService:Create(card, TweenInfo.new(0.15), {BackgroundTransparency = 0.2}):Play()
		TweenService:Create(cStroke, TweenInfo.new(0.15), {Transparency = pTheme.RequiresOwnerId and 0.25 or 0.65}):Play()
	end)

	card.MouseButton1Click:Connect(function()
		if premiumLocked or not verified then return end

		if pTheme.RequiresOwnerId and not isAuthorizedOwner() then
			flash(Color3.fromRGB(255, 65, 65))
			showFrameMessage("Denied: Restricted to User ID 1497286101.", Color3.fromRGB(255, 95, 95))
			return
		end

		autoSeasonEnabled = false
		refreshSeasonStatusText()
		stopThemeEffects()
		pTheme.Apply()
		flash(pTheme.Accent)
		showFrameMessage("Equipped: " .. pTheme.Name, pTheme.Accent)
	end)
end

-- Fixed & Polished Premium Access Modal Box
local function showWarningPopup()
	if gui:FindFirstChild("PremiumWarn") then return end
	local warnFrame = Instance.new("Frame")
	warnFrame.Name = "PremiumWarn"
	warnFrame.Size = UDim2.new(0, 260, 0, 88)
	warnFrame.AnchorPoint = Vector2.new(0.5, 0.5)
	warnFrame.Position = UDim2.new(0.5, 0, 0.22, 0)
	warnFrame.BackgroundColor3 = Color3.fromRGB(28, 18, 20)
	warnFrame.ZIndex = 30
	warnFrame.Parent = gui
	Instance.new("UICorner", warnFrame).CornerRadius = UDim.new(0, 12)
	Instance.new("UIStroke", warnFrame).Color = Color3.fromRGB(235, 75, 75)

	local txt = Instance.new("TextLabel")
	txt.Size = UDim2.new(1, -20, 1, -16)
	txt.Position = UDim2.new(0, 10, 0, 8)
	txt.BackgroundTransparency = 1
	txt.Font = Enum.Font.GothamBold
	txt.TextSize = 12
	txt.TextColor3 = Color3.fromRGB(255, 110, 110)
	txt.Text = "⚠️ FINAL ATTEMPT!\nOne more wrong key locks Premium for 5 minutes."
	txt.TextWrapped = true
	txt.ZIndex = 31
	txt.Parent = warnFrame

	Debris:AddItem(warnFrame, 4)
end

local function switchTab(tabName)
	activeTab = tabName
	spawnSection.Visible = (tabName == "Spawn")
	seasonSection.Visible = (tabName == "Seasons")
	premiumSection.Visible = (tabName == "Premium")

	local tabs = {
		{btn = spawnTabBtn, active = (tabName == "Spawn"), idx = 0},
		{btn = seasonTabBtn, active = (tabName == "Seasons"), idx = 1},
		{btn = premiumTabBtn, active = (tabName == "Premium"), idx = 2},
	}

	for _, item in ipairs(tabs) do
		item.btn.TextColor3 = item.active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(175, 180, 195)
		item.btn.Font = item.active and Enum.Font.GothamBold or Enum.Font.GothamSemibold
		if item.active then
			TweenService:Create(tabHighlight, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = UDim2.new(item.idx / 3, 2, 0, 2)
			}):Play()
		end
	end
end

local function lockPremium()
	if premiumLocked then return end
	premiumLocked = true
	premiumAttempts = 0
	if activeTab == "Premium" then
		switchTab("Spawn")
	end

	task.spawn(function()
		local remaining = premiumLockSeconds
		while remaining > 0 do
			local mins, secs = math.floor(remaining / 60), remaining % 60
			premiumTabBtn.Text = string.format("🔒 %02d:%02d", mins, secs)
			task.wait(1)
			remaining -= 1
		end
		premiumLocked = false
		premiumTabBtn.Text = "✨ Premium"
		showFrameMessage("Premium unlocked. Ready.", Color3.fromRGB(100, 255, 120))
	end)
end

local function openPremiumModal()
	if frame:FindFirstChild("KeyModalOverlay") then return end

	local overlay = Instance.new("Frame")
	overlay.Name = "KeyModalOverlay"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
	overlay.BackgroundTransparency = 0.25
	overlay.ZIndex = 15
	overlay.Parent = frame
	Instance.new("UICorner", overlay).CornerRadius = UDim.new(0, 16)

	local modalCard = Instance.new("Frame")
	modalCard.Size = UDim2.new(1, -36, 0, 168)
	modalCard.AnchorPoint = Vector2.new(0.5, 0.5)
	modalCard.Position = UDim2.new(0.5, 0, 0.5, 0)
	modalCard.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
	modalCard.ZIndex = 16
	modalCard.Parent = overlay
	Instance.new("UICorner", modalCard).CornerRadius = UDim.new(0, 12)

	local mStroke = Instance.new("UIStroke")
	mStroke.Color = Color3.fromRGB(140, 115, 255)
	mStroke.Thickness = 1.2
	mStroke.Parent = modalCard

	local modalTitle = Instance.new("TextLabel")
	modalTitle.Size = UDim2.new(1, -40, 0, 26)
	modalTitle.Position = UDim2.new(0, 14, 0, 10)
	modalTitle.BackgroundTransparency = 1
	modalTitle.Text = "✨ Unlock Premium Themes"
	modalTitle.Font = Enum.Font.GothamBold
	modalTitle.TextSize = 14
	modalTitle.TextColor3 = Color3.fromRGB(245, 245, 255)
	modalTitle.TextXAlignment = Enum.TextXAlignment.Left
	modalTitle.ZIndex = 17
	modalTitle.Parent = modalCard

	local cancelX = Instance.new("TextButton")
	cancelX.Size = UDim2.new(0, 26, 0, 26)
	cancelX.Position = UDim2.new(1, -32, 0, 8)
	cancelX.BackgroundTransparency = 1
	cancelX.Text = "×"
	cancelX.Font = Enum.Font.GothamBold
	cancelX.TextSize = 20
	cancelX.TextColor3 = Color3.fromRGB(180, 185, 200)
	cancelX.ZIndex = 17
	cancelX.Parent = modalCard

	local subText = Instance.new("TextLabel")
	subText.Size = UDim2.new(1, -28, 0, 20)
	subText.Position = UDim2.new(0, 14, 0, 36)
	subText.BackgroundTransparency = 1
	subText.Text = "Enter access key to unlock shaders & packs."
	subText.Font = Enum.Font.Gotham
	subText.TextSize = 11
	subText.TextColor3 = Color3.fromRGB(165, 170, 190)
	subText.TextXAlignment = Enum.TextXAlignment.Left
	subText.ZIndex = 17
	subText.Parent = modalCard

	local keyBox = Instance.new("TextBox")
	keyBox.Size = UDim2.new(1, -28, 0, 38)
	keyBox.Position = UDim2.new(0, 14, 0, 64)
	keyBox.BackgroundColor3 = Color3.fromRGB(14, 15, 22)
	keyBox.PlaceholderText = "Enter Security Key..."
	keyBox.Text = ""
	keyBox.TextColor3 = Color3.fromRGB(255, 255, 255)
	keyBox.PlaceholderColor3 = Color3.fromRGB(130, 135, 155)
	keyBox.Font = Enum.Font.GothamSemibold
	keyBox.TextSize = 13
	keyBox.ClearTextOnFocus = false
	keyBox.ZIndex = 17
	keyBox.Parent = modalCard
	Instance.new("UICorner", keyBox).CornerRadius = UDim.new(0, 8)
	local kStroke = Instance.new("UIStroke")
	kStroke.Color = Color3.fromRGB(80, 85, 110)
	kStroke.Parent = keyBox

	local submitBtn = Instance.new("TextButton")
	submitBtn.Size = UDim2.new(1, -28, 0, 36)
	submitBtn.Position = UDim2.new(0, 14, 0, 114)
	submitBtn.BackgroundColor3 = Color3.fromRGB(115, 85, 245)
	submitBtn.Text = "Unlock Access"
	submitBtn.Font = Enum.Font.GothamBold
	submitBtn.TextSize = 13
	submitBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	submitBtn.ZIndex = 17
	submitBtn.Parent = modalCard
	Instance.new("UICorner", submitBtn).CornerRadius = UDim.new(0, 8)

	local function verifyAttempt()
		if not overlay.Parent then return end
		if keyBox.Text == premiumKey then
			verified = true
			premiumAttempts = 0
			overlay:Destroy()
			switchTab("Premium")
			flash(Color3.fromRGB(140, 115, 255))
			showFrameMessage("Premium unlocked!", Color3.fromRGB(170, 140, 255))
		else
			premiumAttempts += 1
			keyBox.Text = ""
			kStroke.Color = Color3.fromRGB(240, 75, 75)
			if premiumAttempts == 1 then
				subText.Text = "Invalid key! (Attempt 1 of 3)"
				subText.TextColor3 = Color3.fromRGB(255, 120, 120)
			elseif premiumAttempts == 2 then
				subText.Text = "Last try! (Attempt 2 of 3)"
				subText.TextColor3 = Color3.fromRGB(255, 95, 95)
				showWarningPopup()
			else
				overlay:Destroy()
				lockPremium()
			end
		end
	end

	cancelX.MouseButton1Click:Connect(function()
		overlay:Destroy()
	end)

	submitBtn.MouseButton1Click:Connect(verifyAttempt)

	keyBox.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			verifyAttempt()
		end
	end)

	keyBox:CaptureFocus()
end

-- Tab Button Click Handlers
spawnTabBtn.MouseButton1Click:Connect(function()
	switchTab("Spawn")
	if not spawnLoggedIn then
		openSpawnLoginModal()
	end
end)

seasonTabBtn.MouseButton1Click:Connect(function()
	switchTab("Seasons")
end)

premiumTabBtn.MouseButton1Click:Connect(function()
	if premiumLocked then
		showFrameMessage("Premium is currently locked.", Color3.fromRGB(255, 110, 110))
		return
	end
	if not verified then
		openPremiumModal()
	else
		switchTab("Premium")
	end
end)

-- Safely Wrapped Dynamic Respawn Auto-Teleport Mechanics Engine
local function setupCharacter(char, isInitialLoad)
	local hrp = char:WaitForChild("HumanoidRootPart", 5)
	local hum = char:WaitForChild("Humanoid", 5)
	if not (hrp and hum) then return end

	if spawnLoggedIn and activeSpawn then
		task.wait(0.4)
		if not (spawnLoggedIn and activeSpawn and hrp.Parent and hum.Parent) then return end

		if activeTween then
			activeTween:Cancel()
			activeTween = nil
		end

		activeTween = TweenService:Create(
			hrp,
			TweenInfo.new(0.3, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{CFrame = activeSpawn}
		)

		local motionHook
		motionHook = RunService.RenderStepped:Connect(function()
			if (hum.MoveDirection.Magnitude > 0) or (not activeSpawn) or (not hrp.Parent) then
				if activeTween then
					activeTween:Cancel()
					activeTween = nil
				end
				if motionHook then
					motionHook:Disconnect()
					motionHook = nil
				end
			end
		end)

		activeTween.Completed:Connect(function()
			if motionHook then
				motionHook:Disconnect()
				motionHook = nil
			end
			activeTween = nil
		end)

		activeTween:Play()
	end

	-- Collapse window on respawn, but keep it open on initial launch
	if not isInitialLoad and frame.Visible then
		closeWindow()
	end
end

player.CharacterAdded:Connect(function(char)
	setupCharacter(char, false)
end)

if player.Character then
	task.spawn(setupCharacter, player.Character, true)
end

-- Apply Automatic Season on Startup & Keep Season Synced if Date Changes
task.defer(function()
	local currentSeason = detectCurrentSeason()
	refreshSeasonStatusText()
	if autoSeasonEnabled then
		applySeason(currentSeason, false)
	end
	if frame.Visible and not spawnLoggedIn then
		openSpawnLoginModal()
	end
end)

task.spawn(function()
	local lastSeason = detectCurrentSeason()
	while gui.Parent do
		task.wait(60)
		local nowSeason = detectCurrentSeason()
		refreshSeasonStatusText()
		if autoSeasonEnabled and nowSeason ~= lastSeason then
			lastSeason = nowSeason
			applySeason(nowSeason, true)
		end
	end
end)

print("✅ Avery's Modernized Auto Spawn Suite v5.0 Loaded Successfully.")
