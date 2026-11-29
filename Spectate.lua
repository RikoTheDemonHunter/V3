pcall(function()
    local Players = game:GetService("Players")
    local ContentProvider = game:GetService("ContentProvider")
    local TweenService = game:GetService("TweenService")
    local UserInputService = game:GetService("UserInputService")
    local StarterGui = game:GetService("StarterGui")
    local LocalPlayer = Players.LocalPlayer

    getgenv().AverySelectedPack = getgenv().AverySelectedPack or nil
    getgenv().AveryDefaultAnims = getgenv().AveryDefaultAnims or {}
    getgenv().AveryResolvedCache = getgenv().AveryResolvedCache or {}

    -- Clean up old connections and previous GUI instance
    if getgenv().AveryConnections then
        for _, conn in ipairs(getgenv().AveryConnections) do
            pcall(function() conn:Disconnect() end)
        end
    end
    getgenv().AveryConnections = {}

    local cloneref = cloneref or function(o) return o end
    local CoreGui = cloneref(game:GetService("CoreGui")) or LocalPlayer:WaitForChild("PlayerGui")
    local oldGui = CoreGui:FindFirstChild("AveryHubGui")
    if oldGui then oldGui:Destroy() end

    -- R15 Check
    local function checkR15(char)
        local humanoid = char and char:WaitForChild("Humanoid", 5)
        if humanoid and humanoid.RigType ~= Enum.HumanoidRigType.R15 then
            StarterGui:SetCore("SendNotification", {
                Title = "Avery Hub • Rig Check",
                Text = "R15 rig required for Animation Swapper.",
                Duration = 5
            })
            return false
        end
        return humanoid ~= nil
    end

    if LocalPlayer.Character and not checkR15(LocalPlayer.Character) then return end

    -- ANIMATIONS DICTIONARY
    local OriginalAnimations = {
        ["Idle"] = {
            ["Adidas Aura"] = "73137983344853",
            ["Adidas Community"] = "126354114956642",
            ["2016 Animation (mm2)"] = {"387947158", "387947464"},
            ["Astronaut"] = {"891621366", "891633237"},
            ["Bold"] = {"16738333868", "16738334710"},
            ["Borock"] = {"3293641938", "3293642554"},
            ["Bubbly"] = {"910004836", "910009958"},
            ["Cartoony"] = {"742637544", "742638445"},
            ["Confident"] = {"1069977950", "1069987858"},
            ["Cowboy"] = {"1014390418", "1014398616"},
            ["Elder"] = {"10921101664", "10921102574"},
            ["Knight"] = {"657595757", "657568135"},
            ["Levitation"] = {"616006778", "616008087"},
            ["Mage"] = {"707742142", "707855907"},
            ["Ninja"] = {"656117400", "656118341"},
            ["OldSchool"] = {"10921230744", "10921232093"},
            ["Pirate"] = {"750781874", "750782770"},
            ["Robot"] = {"616088211", "616089559"},
            ["Sneaky"] = {"1132473842", "1132477671"},
            ["Stylish"] = {"616136790", "616138447"},
            ["Superhero"] = {"10921288909", "10921290167"},
            ["Toy"] = {"782841498", "782845736"},
            ["Vampire"] = {"1083445855", "1083450166"},
            ["Werewolf"] = {"1083195517", "1083214717"},
            ["Zombie"] = {"616158929", "616160636"}
        },
        ["Walk"] = {
            ["Adidas Community"] = "106810508343012",
            ["Adidas Sports"] = "18538146480",
            ["Patrol"] = "1151231493",
            ["Levitation"] = "616013216",
            ["Knight"] = "10921127095",
            ["Pirate"] = "750785693",
            ["Bold"] = "16738340646",
            ["Zombie"] = "616168032",
            ["Astronaut"] = "891667138",
            ["Cartoony"] = "742640026",
            ["Ninja"] = "656121766",
            ["Confident"] = "1070017263",
            ["Vampire"] = "1083473930",
            ["Mage"] = "707897309",
            ["Bubbly"] = "910034870",
            ["OldSchool"] = "10921244891",
            ["Elder"] = "10921111375",
            ["Stylish"] = "616146177",
            ["Robot"] = "616095330",
            ["Sneaky"] = "1132510133",
            ["Superhero"] = "10921298616",
            ["Toy"] = "782843345",
            ["Cowboy"] = "1014421541"
        },
        ["Run"] = {
            ["Adidas Community"] = "124765145869332",
            ["Robot"] = "10921250460",
            ["Patrol"] = "1150967949",
            ["Knight"] = "10921121197",
            ["Pirate"] = "750783738",
            ["Bold"] = "16738337225",
            ["Zombie"] = "616163682",
            ["Astronaut"] = "10921039308",
            ["Cartoony"] = "10921076136",
            ["Ninja"] = "656118852",
            ["Sneaky"] = "1132494274",
            ["Mage"] = "10921148209",
            ["Confident"] = "1070001516",
            ["Elder"] = "10921104374",
            ["Werewolf"] = "10921336997",
            ["Stylish"] = "10921276116",
            ["Levitation"] = "616010382",
            ["OldSchool"] = "10921240218",
            ["Vampire"] = "10921320299",
            ["Bubbly"] = "10921057244",
            ["Superhero"] = "10921291831",
            ["Toy"] = "10921306285",
            ["Cowboy"] = "1014401683"
        },
        ["Jump"] = {
            ["Adidas Community"] = "115715495289805",
            ["Robot"] = "616090535",
            ["Patrol"] = "1148811837",
            ["Levitation"] = "616008936",
            ["Knight"] = "910016857",
            ["Pirate"] = "750782230",
            ["Bold"] = "16738336650",
            ["Zombie"] = "616161997",
            ["Astronaut"] = "891627522",
            ["Cartoony"] = "742637942",
            ["Ninja"] = "656117878",
            ["Confident"] = "1069984524",
            ["Sneaky"] = "1132489853",
            ["Superhero"] = "10921294559",
            ["Elder"] = "10921107367",
            ["OldSchool"] = "10921242013",
            ["Stylish"] = "616139451",
            ["Bubbly"] = "910016857",
            ["Vampire"] = "1083455352",
            ["Toy"] = "10921308158",
            ["Cowboy"] = "1014394726"
        },
        ["Fall"] = {
            ["Adidas Sports"] = "18538164337",
            ["Robot"] = "616087089",
            ["Patrol"] = "1148863382",
            ["Levitation"] = "616005863",
            ["Knight"] = "10921122579",
            ["Pirate"] = "750780242",
            ["Bold"] = "16738333171",
            ["Zombie"] = "616157476",
            ["Astronaut"] = "891617961",
            ["Cartoony"] = "742637151",
            ["Ninja"] = "656115606",
            ["Confident"] = "1069973677",
            ["Mage"] = "707829716",
            ["OldSchool"] = "10921241244",
            ["Sneaky"] = "1132469004",
            ["Elder"] = "10921105765",
            ["Bubbly"] = "910001910",
            ["Stylish"] = "616134815",
            ["Vampire"] = "1083443587",
            ["Superhero"] = "10921293373",
            ["Toy"] = "782846423",
            ["Cowboy"] = "1014384571"
        },
        ["Climb"] = {
            ["Adidas Community"] = "123695349157584",
            ["Robot"] = "616086039",
            ["Patrol"] = "1148811837",
            ["Levitation"] = "10921132092",
            ["Knight"] = "10921125160",
            ["Bold"] = "16738332169",
            ["Zombie"] = "616156119",
            ["Astronaut"] = "10921032124",
            ["Cartoony"] = "742636889",
            ["Ninja"] = "656114359",
            ["Confident"] = "1069946257",
            ["Mage"] = "707826056",
            ["OldSchool"] = "10921229866",
            ["Sneaky"] = "1132461372",
            ["Elder"] = "845392038",
            ["Stylish"] = "10921271391",
            ["Superhero"] = "10921286911",
            ["Werewolf"] = "10921329322",
            ["Vampire"] = "1083439238",
            ["Toy"] = "10921300839"
        }
    }

    local function FormatAssetId(id)
        if not id or id == "0" or id == "" then return "" end
        local str = tostring(id)
        return str:find("rbxassetid://") and str or ("rbxassetid://" .. str)
    end

    local function ResolveAnimationId(rawId)
        if not rawId or rawId == "" then return nil end
        local key = tostring(rawId)
        if getgenv().AveryResolvedCache[key] then
            return getgenv().AveryResolvedCache[key]
        end

        local formatted = FormatAssetId(key)
        if #key >= 10 then
            local ok, objects = pcall(function()
                return game:GetObjects(formatted)
            end)
            if ok and objects and objects[1] then
                local animObj = objects[1]:IsA("Animation") and objects[1] or objects[1]:FindFirstChildWhichIsA("Animation", true)
                if animObj and animObj.AnimationId ~= "" then
                    getgenv().AveryResolvedCache[key] = animObj.AnimationId
                    objects[1]:Destroy()
                    return animObj.AnimationId
                end
                objects[1]:Destroy()
            end
        end

        getgenv().AveryResolvedCache[key] = formatted
        return formatted
    end

    local function CacheDefaultAnimations(animateScript)
        if next(getgenv().AveryDefaultAnims) ~= nil then return end
        local slots = {
            idle1 = {"idle", "Animation1"},
            idle2 = {"idle", "Animation2"},
            walk  = {"walk", "WalkAnim"},
            run   = {"run", "RunAnim"},
            jump  = {"jump", "JumpAnim"},
            fall  = {"fall", "FallAnim"},
            climb = {"climb", "ClimbAnim"},
        }
        for key, path in pairs(slots) do
            local folder = animateScript:FindFirstChild(path[1])
            local anim = folder and (folder:FindFirstChild(path[2]) or folder:FindFirstChildOfClass("Animation"))
            if anim and anim.AnimationId ~= "" then
                getgenv().AveryDefaultAnims[key] = anim.AnimationId
            end
        end
    end

    local statusLabel
    local function setStatus(text, color)
        if statusLabel then
            statusLabel.Text = text
            if color then
                statusLabel.TextColor3 = color
            end
        end
    end

    local function ApplyAnimationPack(char, packName)
        if not char then return end
        local humanoid = char:WaitForChild("Humanoid", 5)
        local animateScript = char:WaitForChild("Animate", 5)
        if not humanoid or not animateScript then return end

        CacheDefaultAnimations(animateScript)

        local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
        for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
            track:Stop(0)
        end

        local function setAnim(folderName, animName, rawId, fallbackKey)
            local folder = animateScript:FindFirstChild(folderName)
            if not folder then return end
            local anim = folder:FindFirstChild(animName) or folder:FindFirstChildOfClass("Animation")
            if not anim then return end

            if rawId then
                local resolved = ResolveAnimationId(rawId)
                if resolved then
                    anim.AnimationId = resolved
                end
            elseif fallbackKey and getgenv().AveryDefaultAnims[fallbackKey] then
                anim.AnimationId = getgenv().AveryDefaultAnims[fallbackKey]
            end
        end

        if packName == "Default" or not packName then
            setAnim("idle", "Animation1", nil, "idle1")
            setAnim("idle", "Animation2", nil, "idle2")
            setAnim("walk", "WalkAnim", nil, "walk")
            setAnim("run", "RunAnim", nil, "run")
            setAnim("jump", "JumpAnim", nil, "jump")
            setAnim("fall", "FallAnim", nil, "fall")
            setAnim("climb", "ClimbAnim", nil, "climb")
            setStatus("Status: Default Rig Animations", Color3.fromRGB(165, 175, 190))
        else
            local function getPackAsset(category)
                return OriginalAnimations[category] and OriginalAnimations[category][packName] or nil
            end

            local idleAsset = getPackAsset("Idle")
            if type(idleAsset) == "table" then
                setAnim("idle", "Animation1", idleAsset[1], "idle1")
                setAnim("idle", "Animation2", idleAsset[2] or idleAsset[1], "idle2")
            else
                setAnim("idle", "Animation1", idleAsset, "idle1")
                setAnim("idle", "Animation2", idleAsset, "idle2")
            end

            setAnim("walk", "WalkAnim", getPackAsset("Walk"), "walk")
            setAnim("run", "RunAnim", getPackAsset("Run"), "run")
            setAnim("jump", "JumpAnim", getPackAsset("Jump"), "jump")
            setAnim("fall", "FallAnim", getPackAsset("Fall"), "fall")
            setAnim("climb", "ClimbAnim", getPackAsset("Climb"), "climb")

            setStatus("Active: " .. packName, Color3.fromRGB(0, 230, 255))

            task.spawn(function()
                local toPreload = {}
                for _, category in ipairs({"Idle", "Walk", "Run", "Jump", "Fall", "Climb"}) do
                    local asset = getPackAsset(category)
                    if type(asset) == "table" then
                        for _, id in ipairs(asset) do
                            local resolved = ResolveAnimationId(id)
                            if resolved then
                                local a = Instance.new("Animation")
                                a.AnimationId = resolved
                                table.insert(toPreload, a)
                            end
                        end
                    elseif asset then
                        local resolved = ResolveAnimationId(asset)
                        if resolved then
                            local a = Instance.new("Animation")
                            a.AnimationId = resolved
                            table.insert(toPreload, a)
                        end
                    end
                end
                if #toPreload > 0 then
                    pcall(function() ContentProvider:PreloadAsync(toPreload) end)
                    for _, inst in ipairs(toPreload) do
                        inst:Destroy()
                    end
                end
            end)
        end

        animateScript.Disabled = true
        task.wait(0.05)
        animateScript.Disabled = false
        humanoid:ChangeState(Enum.HumanoidStateType.Landed)
    end

    local function setupCharacter(char)
        if not checkR15(char) then return end
        task.wait(0.3)
        local animateScript = char:FindFirstChild("Animate")
        if animateScript then
            CacheDefaultAnimations(animateScript)
        end
        if getgenv().AverySelectedPack and getgenv().AverySelectedPack ~= "Default" then
            ApplyAnimationPack(char, getgenv().AverySelectedPack)
        end
    end

    if LocalPlayer.Character then
        setupCharacter(LocalPlayer.Character)
    end
    table.insert(getgenv().AveryConnections, LocalPlayer.CharacterAdded:Connect(setupCharacter))

    -- Smooth Cross-Platform Drag Helper
    local function MakeDraggable(dragHandle, targetFrame)
        local dragging, dragInput, dragStart, startPos
        table.insert(getgenv().AveryConnections, dragHandle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPos = targetFrame.Position
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        dragging = false
                    end
                end)
            end
        end))
        table.insert(getgenv().AveryConnections, dragHandle.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                dragInput = input
            end
        end))
        table.insert(getgenv().AveryConnections, UserInputService.InputChanged:Connect(function(input)
            if input == dragInput and dragging then
                local delta = input.Position - dragStart
                targetFrame.Position = UDim2.new(
                    startPos.X.Scale, startPos.X.Offset + delta.X,
                    startPos.Y.Scale, startPos.Y.Offset + delta.Y
                )
            end
        end))
    end

    -- MODERNIZED UI
    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "AveryHubGui"
    screenGui.ResetOnSpawn = false
    screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    screenGui.Parent = CoreGui

    local toggleBtn = Instance.new("TextButton")
    toggleBtn.Name = "AveryToggle"
    toggleBtn.Size = UDim2.new(0, 128, 0, 38)
    toggleBtn.Position = UDim2.new(0.02, 0, 0.16, 0)
    toggleBtn.BackgroundColor3 = Color3.fromRGB(20, 22, 29)
    toggleBtn.Text = "⚡ AVERY HUB"
    toggleBtn.TextColor3 = Color3.fromRGB(0, 230, 255)
    toggleBtn.Font = Enum.Font.GothamBold
    toggleBtn.TextSize = 13
    toggleBtn.Parent = screenGui

    Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 10)
    local toggleStroke = Instance.new("UIStroke", toggleBtn)
    toggleStroke.Color = Color3.fromRGB(0, 210, 255)
    toggleStroke.Thickness = 1.5
    MakeDraggable(toggleBtn, toggleBtn)

    local mainFrame = Instance.new("Frame")
    mainFrame.Name = "MainFrame"
    mainFrame.Size = UDim2.new(0, 360, 0, 420)
    mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
    mainFrame.AnchorPoint = Vector2.new(0.5, 0.5)
    mainFrame.BackgroundColor3 = Color3.fromRGB(16, 17, 23)
    mainFrame.BorderSizePixel = 0
    mainFrame.ClipsDescendants = true
    mainFrame.Parent = screenGui

    local sizeConstraint = Instance.new("UISizeConstraint", mainFrame)
    sizeConstraint.MinSize = Vector2.new(270, 280)
    sizeConstraint.MaxSize = Vector2.new(440, 520)

    local uiScale = Instance.new("UIScale", mainFrame)
    uiScale.Scale = 1

    Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 14)
    local mainStroke = Instance.new("UIStroke", mainFrame)
    mainStroke.Color = Color3.fromRGB(38, 42, 54)
    mainStroke.Thickness = 1.5

    local header = Instance.new("Frame", mainFrame)
    header.Name = "Header"
    header.Size = UDim2.new(1, 0, 0, 50)
    header.BackgroundColor3 = Color3.fromRGB(23, 25, 33)
    header.BorderSizePixel = 0
    MakeDraggable(header, mainFrame)

    local headerDivider = Instance.new("Frame", header)
    headerDivider.Size = UDim2.new(1, 0, 0, 1)
    headerDivider.Position = UDim2.new(0, 0, 1, -1)
    headerDivider.BackgroundColor3 = Color3.fromRGB(36, 40, 52)
    headerDivider.BorderSizePixel = 0

    local titleLabel = Instance.new("TextLabel", header)
    titleLabel.Size = UDim2.new(1, -100, 0, 22)
    titleLabel.Position = UDim2.new(0, 14, 0, 7)
    titleLabel.Text = "AVERY ANIMATION HUB"
    titleLabel.Font = Enum.Font.GothamBold
    titleLabel.TextSize = 15
    titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    titleLabel.TextXAlignment = Enum.TextXAlignment.Left
    titleLabel.BackgroundTransparency = 1

    local subLabel = Instance.new("TextLabel", header)
    subLabel.Size = UDim2.new(1, -100, 0, 16)
    subLabel.Position = UDim2.new(0, 14, 0, 27)
    subLabel.Text = "R15 Locomotion Swapper"
    subLabel.Font = Enum.Font.GothamMedium
    subLabel.TextSize = 11
    subLabel.TextColor3 = Color3.fromRGB(0, 210, 255)
    subLabel.TextXAlignment = Enum.TextXAlignment.Left
    subLabel.BackgroundTransparency = 1

    local refreshBtn = Instance.new("TextButton", header)
    refreshBtn.Size = UDim2.new(0, 30, 0, 30)
    refreshBtn.Position = UDim2.new(1, -74, 0.5, -15)
    refreshBtn.Text = "↻"
    refreshBtn.Font = Enum.Font.GothamBold
    refreshBtn.TextSize = 16
    refreshBtn.TextColor3 = Color3.fromRGB(0, 230, 255)
    refreshBtn.BackgroundColor3 = Color3.fromRGB(32, 36, 48)
    refreshBtn.BorderSizePixel = 0
    Instance.new("UICorner", refreshBtn).CornerRadius = UDim.new(0, 8)

    local closeBtn = Instance.new("TextButton", header)
    closeBtn.Size = UDim2.new(0, 30, 0, 30)
    closeBtn.Position = UDim2.new(1, -38, 0.5, -15)
    closeBtn.Text = "✕"
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 14
    closeBtn.TextColor3 = Color3.fromRGB(255, 105, 105)
    closeBtn.BackgroundColor3 = Color3.fromRGB(32, 36, 48)
    closeBtn.BorderSizePixel = 0
    Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)

    local isOpen = true
    local function setMenuVisible(state)
        isOpen = state
        if state then
            mainFrame.Visible = true
            TweenService:Create(uiScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
        else
            local tween = TweenService:Create(uiScale, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Scale = 0})
            tween:Play()
            tween.Completed:Connect(function()
                if not isOpen then mainFrame.Visible = false end
            end)
        end
    end

    closeBtn.MouseButton1Click:Connect(function() setMenuVisible(false) end)
    toggleBtn.MouseButton1Click:Connect(function() setMenuVisible(not isOpen) end)

    local searchBar = Instance.new("TextBox", mainFrame)
    searchBar.PlaceholderText = "Search animation packs..."
    searchBar.Font = Enum.Font.Gotham
    searchBar.TextSize = 13
    searchBar.TextColor3 = Color3.fromRGB(240, 244, 250)
    searchBar.PlaceholderColor3 = Color3.fromRGB(125, 132, 148)
    searchBar.BackgroundColor3 = Color3.fromRGB(24, 26, 35)
    searchBar.BorderSizePixel = 0
    searchBar.ClearTextOnFocus = false
    searchBar.Size = UDim2.new(1, -24, 0, 36)
    searchBar.Position = UDim2.new(0, 12, 0, 62)
    Instance.new("UICorner", searchBar).CornerRadius = UDim.new(0, 8)

    local searchStroke = Instance.new("UIStroke", searchBar)
    searchStroke.Color = Color3.fromRGB(40, 44, 58)
    searchStroke.Thickness = 1

    local searchPad = Instance.new("UIPadding", searchBar)
    searchPad.PaddingLeft = UDim.new(0, 10)
    searchPad.PaddingRight = UDim.new(0, 10)

    local scrollFrame = Instance.new("ScrollingFrame", mainFrame)
    scrollFrame.Size = UDim2.new(1, -24, 1, -142)
    scrollFrame.Position = UDim2.new(0, 12, 0, 108)
    scrollFrame.BackgroundColor3 = Color3.fromRGB(13, 14, 19)
    scrollFrame.BorderSizePixel = 0
    scrollFrame.ScrollBarThickness = 3
    scrollFrame.ScrollBarImageColor3 = Color3.fromRGB(0, 210, 255)
    scrollFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
    Instance.new("UICorner", scrollFrame).CornerRadius = UDim.new(0, 10)

    local scrollPad = Instance.new("UIPadding", scrollFrame)
    scrollPad.PaddingTop = UDim.new(0, 8)
    scrollPad.PaddingBottom = UDim.new(0, 8)
    scrollPad.PaddingLeft = UDim.new(0, 8)
    scrollPad.PaddingRight = UDim.new(0, 8)

    local scrollLayout = Instance.new("UIListLayout", scrollFrame)
    scrollLayout.SortOrder = Enum.SortOrder.LayoutOrder
    scrollLayout.Padding = UDim.new(0, 6)

    local function updateCanvas()
        scrollFrame.CanvasSize = UDim2.new(0, 0, 0, scrollLayout.AbsoluteContentSize.Y + 16)
    end
    scrollLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas)

    local packNamesList = {}
    local addedPacks = {}
    for _, category in pairs(OriginalAnimations) do
        for packName in pairs(category) do
            if not addedPacks[packName] then
                addedPacks[packName] = true
                table.insert(packNamesList, packName)
            end
        end
    end
    table.sort(packNamesList)
    table.insert(packNamesList, 1, "Default")

    local buttons = {}
    local function highlightSelected(selectedBtn)
        for _, b in ipairs(buttons) do
            b.BackgroundColor3 = Color3.fromRGB(25, 28, 37)
            b.TextColor3 = Color3.fromRGB(215, 222, 232)
        end
        if selectedBtn then
            selectedBtn.BackgroundColor3 = Color3.fromRGB(0, 145, 190)
            selectedBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        end
    end

    for index, packName in ipairs(packNamesList) do
        local isDefault = (packName == "Default")
        local btn = Instance.new("TextButton")
        btn.Name = packName
        btn.LayoutOrder = index
        btn.Text = isDefault and "↺  Reset to Default" or ("✦  " .. packName)
        btn.Font = Enum.Font.GothamSemibold
        btn.TextSize = 13
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.TextColor3 = Color3.fromRGB(215, 222, 232)
        btn.BackgroundColor3 = Color3.fromRGB(25, 28, 37)
        btn.Size = UDim2.new(1, 0, 0, 38)
        btn.BorderSizePixel = 0
        btn.Parent = scrollFrame

        Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
        local btnPad = Instance.new("UIPadding", btn)
        btnPad.PaddingLeft = UDim.new(0, 12)

        if getgenv().AverySelectedPack == packName then
            btn.BackgroundColor3 = Color3.fromRGB(0, 145, 190)
            btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        end

        btn.MouseButton1Click:Connect(function()
            getgenv().AverySelectedPack = packName
            ApplyAnimationPack(LocalPlayer.Character, packName)
            highlightSelected(btn)
        end)

        table.insert(buttons, btn)
    end

    task.defer(updateCanvas)

    refreshBtn.MouseButton1Click:Connect(function()
        if LocalPlayer.Character and getgenv().AverySelectedPack then
            ApplyAnimationPack(LocalPlayer.Character, getgenv().AverySelectedPack)
        end
    end)

    local footer = Instance.new("Frame", mainFrame)
    footer.Size = UDim2.new(1, -24, 0, 24)
    footer.Position = UDim2.new(0, 12, 1, -30)
    footer.BackgroundTransparency = 1

    statusLabel = Instance.new("TextLabel", footer)
    statusLabel.Size = UDim2.new(0.7, 0, 1, 0)
    statusLabel.Position = UDim2.new(0, 0, 0, 0)
    statusLabel.Text = getgenv().AverySelectedPack and ("Active: " .. getgenv().AverySelectedPack) or "Status: Ready"
    statusLabel.Font = Enum.Font.GothamMedium
    statusLabel.TextSize = 11
    statusLabel.TextColor3 = Color3.fromRGB(150, 160, 178)
    statusLabel.TextXAlignment = Enum.TextXAlignment.Left
    statusLabel.BackgroundTransparency = 1

    local countLabel = Instance.new("TextLabel", footer)
    countLabel.Size = UDim2.new(0.3, 0, 1, 0)
    countLabel.Position = UDim2.new(0.7, 0, 0, 0)
    countLabel.Text = tostring(#packNamesList - 1) .. " Packs"
    countLabel.Font = Enum.Font.GothamMedium
    countLabel.TextSize = 11
    countLabel.TextColor3 = Color3.fromRGB(115, 125, 145)
    countLabel.TextXAlignment = Enum.TextXAlignment.Right
    countLabel.BackgroundTransparency = 1

    searchBar:GetPropertyChangedSignal("Text"):Connect(function()
        local filter = searchBar.Text:lower()
        for _, btn in ipairs(buttons) do
            btn.Visible = (filter == "" or btn.Name:lower():find(filter, 1, true) ~= nil)
        end
        task.defer(updateCanvas)
    end)
end)
