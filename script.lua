-- FORLY | No-Key All-in-One Lightweight Blox Fruits Script (Luau)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local VirtualUser = game:GetService("VirtualUser")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local ForlyConfig = {
    -- Script Info
    CreatorName = "صنع بواسطة قطوس",

    -- Main Farm, Secret Quests & Server Hop
    AutoFarm = false,
    AutoQuest = true,
    SecretQuests = false,
    ServerHopNoQuest = false,
    NoQuestHopDelaySec = 18,
    AutoBoss = false,
    AutoHaki = true,
    AntiAFK = true,
    SafeHover = true,
    HeightOffset = 18,
    OrbitRadius = 4,
    OrbitSpeed = 3,

    -- Bounty Hunter
    AutoBounty = false,
    BountyRange = 350,

    -- Sea Events
    AutoSeaEvents = false,
    SeaHoverHeight = 22,

    -- Combat / Speed / Weapons / Skills
    KillAura = false,
    KillAuraRange = 65,
    WeaponName = "", -- اتركه فارغاً لاستخدام الأداة الحالية أو اكتب اسم السلاح/الفاكهة
    AttackDelayMs = 120, -- سرعة الهجوم بالميلي ثانية (ms)
    UseM1 = true,
    EnabledSkills = {
        Z = true,
        X = true,
        C = true,
        V = true
    },
    SkillCooldownMs = 1000, -- فاصل الضربات بالميلي ثانية (ms)

    -- Raids & Fruits
    AutoRaid = false,
    UseWeakFruitsUnder1M = true,
    FruitESP = true,
    AutoCollectFruit = false,

    -- Mirage & Items
    MirageGearESP = true,

    -- External Scripts
    ExternalUrls = {}
}

local SavedPreset = nil

local WeakFruitValues = {
    ["Rocket"] = 5000,
    ["Spin"] = 7500,
    ["Blade"] = 30000,
    ["Spring"] = 60000,
    ["Bomb"] = 80000,
    ["Smoke"] = 100000,
    ["Spike"] = 180000,
    ["Flame"] = 250000,
    ["Falcon"] = 300000,
    ["Ice"] = 350000,
    ["Sand"] = 420000,
    ["Dark"] = 500000,
    ["Diamond"] = 600000,
    ["Light"] = 650000,
    ["Rubber"] = 750000,
    ["Barrier"] = 800000,
    ["Ghost"] = 940000
}

local SecretKeywords = {
    "secret", "hidden", "mystery", "ancient", "cursed",
    "rip_indra", "dough king", "darkbeard", "cake queen",
    "tiki", "hydra", "cyborg", "ghoul", "skull", "ghost"
}

local SkillOrder = { "Z", "X", "C", "V" }
local trackedFruits = {}
local trackedSpecials = {}
local loadedExternalUrls = {}
local toggleUpdaters = {}
local uiConnections = {}
local lastHakiAttempt = 0
local lastQuestActivityTime = os.clock()
local isHoppingServer = false

local function notify(text, duration)
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = "FORLY",
            Text = text,
            Duration = duration or 3.5
        })
    end)
end

local function cloneConfig(src)
    return {
        CreatorName = src.CreatorName,
        AutoFarm = src.AutoFarm,
        AutoQuest = src.AutoQuest,
        SecretQuests = src.SecretQuests,
        ServerHopNoQuest = src.ServerHopNoQuest,
        NoQuestHopDelaySec = src.NoQuestHopDelaySec,
        AutoBoss = src.AutoBoss,
        AutoHaki = src.AutoHaki,
        AntiAFK = src.AntiAFK,
        SafeHover = src.SafeHover,
        HeightOffset = src.HeightOffset,
        OrbitRadius = src.OrbitRadius,
        OrbitSpeed = src.OrbitSpeed,
        AutoBounty = src.AutoBounty,
        BountyRange = src.BountyRange,
        AutoSeaEvents = src.AutoSeaEvents,
        SeaHoverHeight = src.SeaHoverHeight,
        KillAura = src.KillAura,
        KillAuraRange = src.KillAuraRange,
        WeaponName = src.WeaponName,
        AttackDelayMs = src.AttackDelayMs,
        UseM1 = src.UseM1,
        EnabledSkills = {
            Z = src.EnabledSkills.Z,
            X = src.EnabledSkills.X,
            C = src.EnabledSkills.C,
            V = src.EnabledSkills.V
        },
        SkillCooldownMs = src.SkillCooldownMs,
        AutoRaid = src.AutoRaid,
        UseWeakFruitsUnder1M = src.UseWeakFruitsUnder1M,
        FruitESP = src.FruitESP,
        AutoCollectFruit = src.AutoCollectFruit,
        MirageGearESP = src.MirageGearESP
    }
end

local function applyPreset(preset)
    if not preset then return end
    for k, v in pairs(preset) do
        if k == "EnabledSkills" and type(v) == "table" then
            for sk, sv in pairs(v) do
                ForlyConfig.EnabledSkills[sk] = sv
            end
        elseif ForlyConfig[k] ~= nil then
            ForlyConfig[k] = v
        end
    end
    for _, fn in ipairs(toggleUpdaters) do
        pcall(fn)
    end
end

SavedPreset = cloneConfig(ForlyConfig)

-- Anti-AFK
player.Idled:Connect(function()
    if not ForlyConfig.AntiAFK then return end
    local cam = workspace.CurrentCamera
    pcall(function()
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new(0, 0), cam and cam.CFrame or CFrame.new())
    end)
end)

local function getRoot()
    local char = player.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function getHumanoid()
    local char = player.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end

local function invokeCommF(...)
    local args = { ... }
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    local commF = remotes and remotes:FindFirstChild("CommF_")
    if commF and commF:IsA("RemoteFunction") then
        local ok, res = pcall(function()
            return commF:InvokeServer(unpack(args))
        end)
        return ok, res
    end
    return false, "CommF_ unavailable"
end

local function tryEnableHaki(force)
    if not ForlyConfig.AutoHaki then return end
    local char = player.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return end

    if not force and (os.clock() - lastHakiAttempt < 6) then
        return
    end
    lastHakiAttempt = os.clock()

    if char:FindFirstChild("HasBuso") or char:FindFirstChild("Buso") then return end
    pcall(function()
        invokeCommF("Buso")
    end)
end

local function tryStartQuest()
    if not ForlyConfig.AutoQuest then return end
    local questGui = playerGui:FindFirstChild("Main") and playerGui.Main:FindFirstChild("Quest")
    if questGui and questGui.Visible then return end
    pcall(function()
        invokeCommF("StartQuest")
    end)
end

local function hopToOtherServer()
    if isHoppingServer then return end
    isHoppingServer = true
    notify("FORLY: لا توجد مهام سرية، جاري تغيير السيرفر...")

    local targetServerId = nil
    pcall(function()
        local url = string.format(
            "https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=50",
            game.PlaceId
        )
        local raw = game:HttpGet(url)
        local decoded = HttpService:JSONDecode(raw)
        if decoded and type(decoded.data) == "table" then
            for _, srv in ipairs(decoded.data) do
                if srv.id and srv.id ~= game.JobId and (srv.playing or 0) < (srv.maxPlayers or 12) then
                    targetServerId = srv.id
                    break
                end
            end
        end
    end)

    if targetServerId then
        pcall(function()
            TeleportService:TeleportToPlaceInstance(game.PlaceId, targetServerId, player)
        end)
    else
        pcall(function()
            TeleportService:Teleport(game.PlaceId, player)
        end)
    end

    task.delay(6, function()
        isHoppingServer = false
    end)
end

local function getSecretQuestTarget(root)
    if not root then return nil end

    local bestObj, bestDist = nil, math.huge

    local enemiesFolder = workspace:FindFirstChild("Enemies")
    if enemiesFolder then
        for _, enemy in ipairs(enemiesFolder:GetChildren()) do
            local hum = enemy:FindFirstChildOfClass("Humanoid")
            local eRoot = enemy:FindFirstChild("HumanoidRootPart")
            if hum and eRoot and hum.Health > 0 then
                local lowerName = string.lower(enemy.Name)
                local matched = false
                for _, kw in ipairs(SecretKeywords) do
                    if string.find(lowerName, kw, 1, true) then
                        matched = true
                        break
                    end
                end
                if matched then
                    local dist = (eRoot.Position - root.Position).Magnitude
                    if dist < bestDist then
                        bestDist = dist
                        bestObj = enemy
                    end
                end
            end
        end
    end

    if bestObj then
        return bestObj
    end

    local map = workspace:FindFirstChild("Map")
    if map then
        for _, desc in ipairs(map:GetDescendants()) do
            if desc:IsA("BasePart") or desc:IsA("Model") then
                local lowerName = string.lower(desc.Name)
                for _, kw in ipairs(SecretKeywords) do
                    if string.find(lowerName, kw, 1, true) then
                        local part = desc:IsA("BasePart") and desc or desc:FindFirstChildWhichIsA("BasePart")
                        if part then
                            local dist = (part.Position - root.Position).Magnitude
                            if dist < bestDist then
                                bestDist = dist
                                bestObj = part
                            end
                        end
                        break
                    end
                end
            end
        end
    end

    return bestObj
end

local function getBountyTarget(root)
    if not root then return nil end
    local closestChar, bestDist = nil, ForlyConfig.BountyRange or 350

    for _, other in ipairs(Players:GetPlayers()) do
        if other ~= player and other.Character then
            local oHum = other.Character:FindFirstChildOfClass("Humanoid")
            local oRoot = other.Character:FindFirstChild("HumanoidRootPart")
            local ff = other.Character:FindFirstChildOfClass("ForceField")
            if oHum and oRoot and oHum.Health > 0 and not ff then
                local dist = (oRoot.Position - root.Position).Magnitude
                if dist <= bestDist then
                    bestDist = dist
                    closestChar = other.Character
                end
            end
        end
    end

    return closestChar
end

local function stopAllModes()
    ForlyConfig.AutoFarm = false
    ForlyConfig.SecretQuests = false
    ForlyConfig.ServerHopNoQuest = false
    ForlyConfig.AutoBoss = false
    ForlyConfig.AutoBounty = false
    ForlyConfig.AutoSeaEvents = false
    ForlyConfig.KillAura = false
    ForlyConfig.AutoRaid = false
    ForlyConfig.AutoCollectFruit = false
    for _, fn in ipairs(toggleUpdaters) do
        pcall(fn)
    end
    notify("FORLY: تم إيقاف جميع الأوضاع النشطة.")
end

local function buyFightingStyle(styleCmd, displayName)
    local ok = invokeCommF(styleCmd)
    if ok then
        notify("FORLY: تم إرسال طلب شراء " .. displayName)
    else
        notify("FORLY: تعذر شراء " .. displayName .. " حالياً.")
    end
end

local function runExternalUrl(url)
    if type(url) ~= "string" or url == "" then
        notify("FORLY: ضع رابط Raw صحيح أولاً.")
        return false
    end

    local okGet, src = pcall(function()
        return game:HttpGet(url)
    end)

    if not okGet or type(src) ~= "string" or #src == 0 then
        notify("FORLY: فشل جلب السكربت الخارجي.")
        return false
    end

    local fn, compileErr = loadstring(src)
    if not fn then
        warn("[FORLY] Syntax Error:", compileErr)
        notify("FORLY: خطأ في صياغة السكربت الخارجي.")
        return false
    end

    task.spawn(function()
        pcall(fn)
    end)

    loadedExternalUrls[url] = true
    notify("FORLY: تم تشغيل السكربت الخارجي.")
    return true
end

local function runAllConfiguredExternalUrls()
    for _, url in ipairs(ForlyConfig.ExternalUrls) do
        if not loadedExternalUrls[url] then
            runExternalUrl(url)
            task.wait(0.15)
        end
    end
end

local function equipWeapon()
    if ForlyConfig.WeaponName == "" then return end
    local char = player.Character
    local backpack = player:FindFirstChildOfClass("Backpack")
    if not char or not backpack then return end

    local tool = char:FindFirstChild(ForlyConfig.WeaponName) or backpack:FindFirstChild(ForlyConfig.WeaponName)
    if tool and tool:IsA("Tool") and tool.Parent ~= char then
        tool.Parent = char
    end
end

local function tapKey(keyName)
    local keyCode = Enum.KeyCode[keyName]
    if not keyCode then return end
    VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
    task.wait(0.025)
    VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
end

local function doM1()
    if not ForlyConfig.UseM1 then return end
    VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 1)
    task.wait(0.02)
    VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 1)
end

local function getNearestEnemy(root)
    local enemiesFolder = workspace:FindFirstChild("Enemies")
    if not root or not enemiesFolder then return nil end

    local closest, shortestDist = nil, math.huge
    for _, enemy in ipairs(enemiesFolder:GetChildren()) do
        local hum = enemy:FindFirstChildOfClass("Humanoid")
        local eRoot = enemy:FindFirstChild("HumanoidRootPart")
        if hum and eRoot and hum.Health > 0 then
            local dist = (eRoot.Position - root.Position).Magnitude
            if dist < shortestDist then
                shortestDist = dist
                closest = enemy
            end
        end
    end
    return closest
end

local function getActiveBoss(root)
    local enemiesFolder = workspace:FindFirstChild("Enemies")
    if not root or not enemiesFolder then return nil end

    local bestBoss, bestDist = nil, math.huge
    for _, enemy in ipairs(enemiesFolder:GetChildren()) do
        local hum = enemy:FindFirstChildOfClass("Humanoid")
        local eRoot = enemy:FindFirstChild("HumanoidRootPart")
        if hum and eRoot and hum.Health > 0 then
            local isBoss = hum.MaxHealth >= 25000
                or string.find(string.lower(enemy.Name), "boss", 1, true)
                or string.find(enemy.Name, "%[Boss%]")
            if isBoss then
                local dist = (eRoot.Position - root.Position).Magnitude
                if dist < bestDist then
                    bestDist = dist
                    bestBoss = enemy
                end
            end
        end
    end
    return bestBoss
end

local function getSeaTarget(root)
    if not root then return nil end

    local containers = {
        workspace:FindFirstChild("SeaBeasts"),
        workspace:FindFirstChild("Enemies")
    }

    local seaKeywords = { "sea beast", "terror shark", "piranha", "shark", "leviathan", "ship" }
    local bestPart, bestDist = nil, math.huge

    for _, folder in ipairs(containers) do
        if folder then
            for _, obj in ipairs(folder:GetChildren()) do
                local lowerName = string.lower(obj.Name)
                local matched = (folder.Name == "SeaBeasts")
                if not matched then
                    for _, kw in ipairs(seaKeywords) do
                        if string.find(lowerName, kw, 1, true) then
                            matched = true
                            break
                        end
                    end
                end

                if matched then
                    local targetPart = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChildWhichIsA("BasePart")
                    local hum = obj:FindFirstChildOfClass("Humanoid")
                    if targetPart and (not hum or hum.Health > 0) then
                        local dist = (targetPart.Position - root.Position).Magnitude
                        if dist < bestDist then
                            bestDist = dist
                            bestPart = targetPart
                        end
                    end
                end
            end
        end
    end

    return bestPart
end

local function equipWeakFruitUnder1M()
    if not ForlyConfig.UseWeakFruitsUnder1M then return nil end
    local char = player.Character
    local backpack = player:FindFirstChildOfClass("Backpack")
    if not char or not backpack then return nil end

    for _, item in ipairs(backpack:GetChildren()) do
        if item:IsA("Tool") then
            local cleanName = item.Name:gsub("%s*Fruit%s*", ""):match("^[^%-]+") or item.Name
            local val = WeakFruitValues[cleanName]
            if val and val < 1000000 then
                if item.Parent ~= char then
                    item.Parent = char
                end
                return item
            end
        end
    end
    return nil
end

local function findMirageOrGearPart()
    local map = workspace:FindFirstChild("Map")
    local locations = workspace:FindFirstChild("_WorldOrigin") and workspace._WorldOrigin:FindFirstChild("Locations")

    if map then
        local mirage = map:FindFirstChild("MysticIsland") or map:FindFirstChild("MirageIsland")
        if mirage then
            local gear = mirage:FindFirstChild("BlueGear", true) or mirage:FindFirstChild("Gear", true)
            if gear and gear:IsA("BasePart") then
                return gear, "Blue Gear"
            end
            local part = mirage:FindFirstChildWhichIsA("BasePart", true)
            if part then
                return part, "Mirage Island"
            end
        end
    end

    if locations then
        local loc = locations:FindFirstChild("Mirage Island")
        if loc and loc:IsA("BasePart") then
            return loc, "Mirage Island"
        end
    end

    return nil, nil
end

local function createBillboard(adornee, text, color)
    local billboard = Instance.new("BillboardGui")
    billboard.Name = "ForlyESP"
    billboard.Adornee = adornee
    billboard.Size = UDim2.new(0, 190, 0, 36)
    billboard.StudsOffset = Vector3.new(0, 2.5, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = adornee

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.TextColor3 = color
    label.TextStrokeTransparency = 0
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.Text = text
    label.Parent = billboard

    return billboard, label
end

local function isFruitObject(obj)
    if not obj:IsA("Tool") and not obj:IsA("Model") then return false end
    local handle = obj:FindFirstChild("Handle")
    if handle and string.find(string.lower(obj.Name), "fruit") then
        if not Players:GetPlayerFromCharacter(obj.Parent) then
            return true
        end
    end
    return false
end

local function attachFruitESP(fruitObj)
    if trackedFruits[fruitObj] then return end
    local handle = fruitObj:FindFirstChild("Handle")
    if not handle then return end

    local gui, label = createBillboard(handle, fruitObj.Name, Color3.fromRGB(255, 215, 0))
    gui.Enabled = ForlyConfig.FruitESP
    trackedFruits[fruitObj] = { gui = gui, label = label, handle = handle }
    notify("FORLY: تم رصد فاكهة " .. fruitObj.Name)
end

for _, item in ipairs(workspace:GetChildren()) do
    if isFruitObject(item) then
        attachFruitESP(item)
    end
end

workspace.ChildAdded:Connect(function(item)
    task.wait(0.25)
    if isFruitObject(item) then
        attachFruitESP(item)
    end
end)

task.spawn(function()
    while task.wait(0.35) do
        local root = getRoot()

        for fruitObj, data in pairs(trackedFruits) do
            if not fruitObj.Parent or not data.handle.Parent then
                if data.gui then data.gui:Destroy() end
                trackedFruits[fruitObj] = nil
            else
                data.gui.Enabled = ForlyConfig.FruitESP
                if root then
                    local dist = math.floor((data.handle.Position - root.Position).Magnitude)
                    data.label.Text = string.format("%s [%dm]", fruitObj.Name, dist)
                    if ForlyConfig.AutoCollectFruit then
                        root.CFrame = data.handle.CFrame
                    end
                end
            end
        end

        local miragePart, mirageLabel = findMirageOrGearPart()
        if miragePart and ForlyConfig.MirageGearESP then
            if not trackedSpecials["Mirage"] or trackedSpecials["Mirage"].part ~= miragePart then
                if trackedSpecials["Mirage"] and trackedSpecials["Mirage"].gui then
                    trackedSpecials["Mirage"].gui:Destroy()
                end
                local gui, label = createBillboard(miragePart, mirageLabel, Color3.fromRGB(56, 189, 248))
                trackedSpecials["Mirage"] = { gui = gui, label = label, part = miragePart, title = mirageLabel }
                notify("FORLY: تم رصد " .. mirageLabel)
            elseif root and trackedSpecials["Mirage"] then
                local dist = math.floor((miragePart.Position - root.Position).Magnitude)
                trackedSpecials["Mirage"].label.Text = string.format("%s [%dm]", trackedSpecials["Mirage"].title, dist)
            end
        elseif trackedSpecials["Mirage"] then
            if trackedSpecials["Mirage"].gui then trackedSpecials["Mirage"].gui:Destroy() end
            trackedSpecials["Mirage"] = nil
        end
    end
end)

local function clearUiConnections()
    for _, conn in ipairs(uiConnections) do
        if conn and conn.Connected then
            conn:Disconnect()
        end
    end
    table.clear(uiConnections)
end

local function buildForlyUI(isRebuild)
    clearUiConnections()
    local old = playerGui:FindFirstChild("FORLY_UI")
    if old then old:Destroy() end
    table.clear(toggleUpdaters)

    local gui = Instance.new("ScreenGui")
    gui.Name = "FORLY_UI"
    gui.ResetOnSpawn = false
    gui.Parent = playerGui

    local floatBtn = Instance.new("TextButton")
    floatBtn.Size = UDim2.new(0, 96, 0, 32)
    floatBtn.Position = UDim2.new(0, 16, 0.2, 0)
    floatBtn.BackgroundColor3 = Color3.fromRGB(220, 38, 38)
    floatBtn.Text = "FORLY"
    floatBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    floatBtn.Font = Enum.Font.GothamBold
    floatBtn.TextSize = 13
    floatBtn.Active = true
    floatBtn.Draggable = true
    floatBtn.Parent = gui

    local floatCorner = Instance.new("UICorner")
    floatCorner.CornerRadius = UDim.new(0, 8)
    floatCorner.Parent = floatBtn

    local main = Instance.new("Frame")
    main.Size = UDim2.new(0, 520, 0, 345)
    main.Position = UDim2.new(0.5, -260, 0.23, 0)
    main.BackgroundColor3 = Color3.fromRGB(18, 19, 24)
    main.BorderSizePixel = 0
    main.Active = true
    main.Draggable = true
    main.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = main

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(220, 38, 38)
    stroke.Thickness = 1.2
    stroke.Parent = main

    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 40)
    header.BackgroundColor3 = Color3.fromRGB(26, 28, 36)
    header.BorderSizePixel = 0
    header.Parent = main

    local headerCorner = Instance.new("UICorner")
    headerCorner.CornerRadius = UDim.new(0, 10)
    headerCorner.Parent = header

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -80, 1, 0)
    title.Position = UDim2.new(0, 14, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "FORLY  |  " .. (ForlyConfig.CreatorName or "صنع بواسطة قطوس")
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Font = Enum.Font.GothamBlack
    title.TextSize = 12
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    local minBtn = Instance.new("TextButton")
    minBtn.Size = UDim2.new(0, 28, 0, 26)
    minBtn.Position = UDim2.new(1, -66, 0, 7)
    minBtn.BackgroundColor3 = Color3.fromRGB(45, 48, 60)
    minBtn.Text = "-"
    minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    minBtn.Font = Enum.Font.GothamBold
    minBtn.TextSize = 15
    minBtn.Parent = header

    local closeBtn = Instance.new("TextButton")
    closeBtn.Size = UDim2.new(0, 28, 0, 26)
    closeBtn.Position = UDim2.new(1, -34, 0, 7)
    closeBtn.BackgroundColor3 = Color3.fromRGB(185, 28, 28)
    closeBtn.Text = "X"
    closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    closeBtn.Font = Enum.Font.GothamBold
    closeBtn.TextSize = 13
    closeBtn.Parent = header

    local sidebar = Instance.new("Frame")
    sidebar.Size = UDim2.new(0, 146, 1, -50)
    sidebar.Position = UDim2.new(0, 8, 0, 44)
    sidebar.BackgroundColor3 = Color3.fromRGB(24, 26, 33)
    sidebar.BorderSizePixel = 0
    sidebar.Parent = main

    local sideCorner = Instance.new("UICorner")
    sideCorner.CornerRadius = UDim.new(0, 8)
    sideCorner.Parent = sidebar

    local sideLayout = Instance.new("UIListLayout")
    sideLayout.Padding = UDim.new(0, 5)
    sideLayout.Parent = sidebar

    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, -169, 1, -50)
    content.Position = UDim2.new(0, 161, 0, 44)
    content.BackgroundColor3 = Color3.fromRGB(24, 26, 33)
    content.BorderSizePixel = 0
    content.Parent = main

    local contentCorner = Instance.new("UICorner")
    contentCorner.CornerRadius = UDim.new(0, 8)
    contentCorner.Parent = content

    local pages = {}
    local tabButtons = {}

    local function createTab(name)
        local page = Instance.new("ScrollingFrame")
        page.Size = UDim2.new(1, -12, 1, -12)
        page.Position = UDim2.new(0, 6, 0, 6)
        page.BackgroundTransparency = 1
        page.BorderSizePixel = 0
        page.ScrollBarThickness = 3
        page.AutomaticCanvasSize = Enum.AutomaticSize.Y
        page.CanvasSize = UDim2.new(0, 0, 0, 0)
        page.Visible = false
        page.Parent = content

        local layout = Instance.new("UIListLayout")
        layout.Padding = UDim.new(0, 7)
        layout.Parent = page

        local tabBtn = Instance.new("TextButton")
        tabBtn.Size = UDim2.new(1, -10, 0, 31)
        tabBtn.BackgroundColor3 = Color3.fromRGB(34, 37, 47)
        tabBtn.Text = name
        tabBtn.TextColor3 = Color3.fromRGB(215, 218, 228)
        tabBtn.Font = Enum.Font.GothamBold
        tabBtn.TextSize = 12
        tabBtn.Parent = sidebar

        local btnCorner = Instance.new("UICorner")
        btnCorner.CornerRadius = UDim.new(0, 6)
        btnCorner.Parent = tabBtn

        tabBtn.MouseButton1Click:Connect(function()
            for _, p in pairs(pages) do p.Visible = false end
            for _, b in pairs(tabButtons) do
                b.BackgroundColor3 = Color3.fromRGB(34, 37, 47)
                b.TextColor3 = Color3.fromRGB(215, 218, 228)
            end
            page.Visible = true
            tabBtn.BackgroundColor3 = Color3.fromRGB(220, 38, 38)
            tabBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
        end)

        pages[name] = page
        tabButtons[name] = tabBtn
        return page, tabBtn
    end

    local function addToggle(page, labelText, getState, setState)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -6, 0, 34)
        btn.BorderSizePixel = 0
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 12
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Parent = page

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = btn

        local function update()
            local state = getState()
            btn.Text = labelText .. "  •  " .. (state and "ON" or "OFF")
            btn.BackgroundColor3 = state and Color3.fromRGB(22, 163, 74) or Color3.fromRGB(45, 48, 60)
        end

        update()
        table.insert(toggleUpdaters, update)

        btn.MouseButton1Click:Connect(function()
            setState(not getState())
            update()
        end)
    end

    local function addConfigToggle(page, labelText, configKey)
        addToggle(page, labelText, function()
            return ForlyConfig[configKey]
        end, function(val)
            ForlyConfig[configKey] = val
        end)
    end

    local function addInputBox(page, placeholder, initialText, onSubmit)
        local box = Instance.new("TextBox")
        box.Size = UDim2.new(1, -6, 0, 34)
        box.BackgroundColor3 = Color3.fromRGB(34, 37, 47)
        box.TextColor3 = Color3.fromRGB(255, 255, 255)
        box.PlaceholderText = placeholder
        box.PlaceholderColor3 = Color3.fromRGB(150, 155, 170)
        box.Text = initialText or ""
        box.Font = Enum.Font.Code
        box.TextSize = 11
        box.ClearTextOnFocus = false
        box.Parent = page

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = box

        box.FocusLost:Connect(function()
            onSubmit(box.Text, box)
        end)

        return box
    end

    local function addAction(page, labelText, callback, accentColor)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -6, 0, 34)
        btn.BackgroundColor3 = accentColor or Color3.fromRGB(37, 99, 235)
        btn.BorderSizePixel = 0
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 12
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Text = labelText
        btn.Parent = page

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = btn

        btn.MouseButton1Click:Connect(callback)
    end

    local farmPage, farmBtn = createTab("Main Farm")
    local bountyPage = createTab("Bounty")
    local combatPage = createTab("Combat & Speed")
    local seaPage = createTab("Sea Events")
    local itemsPage = createTab("Styles & Gear")
    local raidPage = createTab("Raids")
    local fruitPage = createTab("Fruits")
    local extPage = createTab("External")

    -- Main Farm + Secret Quests + Server Hop
    addConfigToggle(farmPage, "Auto Farm Level", "AutoFarm")
    addConfigToggle(farmPage, "Auto Quest", "AutoQuest")
    addConfigToggle(farmPage, "Secret Quests", "SecretQuests")
    addConfigToggle(farmPage, "Hop If No Secret Quest", "ServerHopNoQuest")
    addInputBox(farmPage, "No Quest Hop Delay Sec (مثال: 18)", tostring(ForlyConfig.NoQuestHopDelaySec), function(txt, box)
        local num = tonumber(txt)
        if num then
            num = math.clamp(math.floor(num), 5, 180)
            ForlyConfig.NoQuestHopDelaySec = num
            box.Text = tostring(num)
            notify("FORLY: مهلة تغيير السيرفر " .. num .. "s")
        else
            box.Text = tostring(ForlyConfig.NoQuestHopDelaySec)
        end
    end)
    addConfigToggle(farmPage, "Auto Farm Bosses", "AutoBoss")
    addConfigToggle(farmPage, "Auto Haki", "AutoHaki")
    addConfigToggle(farmPage, "Anti-AFK", "AntiAFK")
    addConfigToggle(farmPage, "Safe Hover", "SafeHover")
    addAction(farmPage, "Hop Server Now", hopToOtherServer, Color3.fromRGB(124, 58, 237))
    addAction(farmPage, "Stop All Modes", stopAllModes, Color3.fromRGB(185, 28, 28))

    -- Bounty
    addConfigToggle(bountyPage, "Auto Bounty", "AutoBounty")
    addInputBox(bountyPage, "Bounty Max Range (مثال: 350)", tostring(ForlyConfig.BountyRange), function(txt, box)
        local num = tonumber(txt)
        if num then
            num = math.clamp(math.floor(num), 50, 2000)
            ForlyConfig.BountyRange = num
            box.Text = tostring(num)
            notify("FORLY: مدى صيد الباونتي " .. num)
        else
            box.Text = tostring(ForlyConfig.BountyRange)
        end
    end)

    -- Combat & Speed
    addConfigToggle(combatPage, "Kill Aura", "KillAura")
    addConfigToggle(combatPage, "Basic Attack (M1)", "UseM1")

    addInputBox(combatPage, "Weapon Name (فارغ = الحالية)", ForlyConfig.WeaponName, function(txt)
        ForlyConfig.WeaponName = txt:match("^%s*(.-)%s*$") or ""
        notify("FORLY: " .. (ForlyConfig.WeaponName ~= "" and ("السلاح: " .. ForlyConfig.WeaponName) or "السلاح تلقائي"))
    end)

    addInputBox(combatPage, "Attack Speed ms (مثال: 120)", tostring(ForlyConfig.AttackDelayMs), function(txt, box)
        local num = tonumber(txt)
        if num then
            num = math.clamp(math.floor(num), 30, 5000)
            ForlyConfig.AttackDelayMs = num
            box.Text = tostring(num)
            notify("FORLY: سرعة الهجوم " .. num .. " ms")
        else
            box.Text = tostring(ForlyConfig.AttackDelayMs)
        end
    end)

    addInputBox(combatPage, "Skill Cooldown ms (مثال: 1000)", tostring(ForlyConfig.SkillCooldownMs), function(txt, box)
        local num = tonumber(txt)
        if num then
            num = math.clamp(math.floor(num), 100, 15000)
            ForlyConfig.SkillCooldownMs = num
            box.Text = tostring(num)
            notify("FORLY: فاصل المهارات " .. num .. " ms")
        else
            box.Text = tostring(ForlyConfig.SkillCooldownMs)
        end
    end)

    for _, key in ipairs(SkillOrder) do
        addToggle(combatPage, "Skill [" .. key .. "]", function()
            return ForlyConfig.EnabledSkills[key]
        end, function(val)
            ForlyConfig.EnabledSkills[key] = val
        end)
    end

    addAction(combatPage, "Save Settings Preset", function()
        SavedPreset = cloneConfig(ForlyConfig)
        notify("FORLY: تم حفظ الإعدادات.")
    end, Color3.fromRGB(22, 163, 74))

    addAction(combatPage, "Load Saved Preset", function()
        applyPreset(SavedPreset)
        notify("FORLY: تم استعادة الإعدادات المحفوظة.")
    end, Color3.fromRGB(75, 85, 99))

    -- Sea Events
    addConfigToggle(seaPage, "Auto Sea Beasts", "AutoSeaEvents")

    -- Styles, Mirage & Gear
    addConfigToggle(itemsPage, "Mirage / Blue Gear ESP", "MirageGearESP")
    addAction(itemsPage, "TP to Mirage / Blue Gear", function()
        local root = getRoot()
        local part, label = findMirageOrGearPart()
        if root and part then
            root.CFrame = part.CFrame * CFrame.new(0, 8, 0)
            notify("FORLY: تم الانتقال إلى " .. label)
        else
            notify("FORLY: الهدف غير ظاهر حالياً.")
        end
    end)
    addAction(itemsPage, "Buy Water Kung Fu", function()
        buyFightingStyle("BuyWaterKungFu", "Water Kung Fu")
    end)
    addAction(itemsPage, "Buy Sharkman Karate", function()
        buyFightingStyle("BuySharkmanKarate", "Sharkman Karate")
    end)
    addAction(itemsPage, "Buy Dragon Talon", function()
        buyFightingStyle("BuyDragonTalon", "Dragon Talon")
    end)
    addAction(itemsPage, "Buy Electric Claw", function()
        buyFightingStyle("BuyElectricClaw", "Electric Claw")
    end)

    -- Raids
    addConfigToggle(raidPage, "Auto Raid", "AutoRaid")
    addConfigToggle(raidPage, "Weak Fruits <1M", "UseWeakFruitsUnder1M")

    -- Fruits
    addConfigToggle(fruitPage, "Fruit ESP", "FruitESP")
    addConfigToggle(fruitPage, "Auto Collect Fruit", "AutoCollectFruit")

    -- External Loader
    local urlBox = addInputBox(extPage, "الصق رابط Raw هنا...", "", function() end)
    addAction(extPage, "Load External Script", function()
        runExternalUrl(urlBox.Text)
    end)

    farmPage.Visible = true
    farmBtn.BackgroundColor3 = Color3.fromRGB(220, 38, 38)
    farmBtn.TextColor3 = Color3.fromRGB(255, 255, 255)

    local minimized = false
    minBtn.MouseButton1Click:Connect(function()
        minimized = not minimized
        sidebar.Visible = not minimized
        content.Visible = not minimized
        minBtn.Text = minimized and "+" or "-"
        main.Size = minimized and UDim2.new(0, 520, 0, 40) or UDim2.new(0, 520, 0, 345)
    end)

    closeBtn.MouseButton1Click:Connect(function()
        main.Visible = false
    end)

    floatBtn.MouseButton1Click:Connect(function()
        main.Visible = not main.Visible
    end)

    table.insert(uiConnections, UserInputService.InputBegan:Connect(function(input, gameProcessed)
        if not gameProcessed and input.KeyCode == Enum.KeyCode.RightControl then
            main.Visible = not main.Visible
        end
    end))

    if not isRebuild then
        notify("FORLY | " .. (ForlyConfig.CreatorName or "صنع بواسطة قطوس"), 4.5)
    end
end

player.CharacterAdded:Connect(function()
    task.wait(0.8)
    lastQuestActivityTime = os.clock()
    tryEnableHaki(true)
    if not playerGui:FindFirstChild("FORLY_UI") then
        buildForlyUI(true)
    end
end)

task.spawn(function()
    while task.wait(2.5) do
        if not playerGui:FindFirstChild("FORLY_UI") then
            buildForlyUI(true)
        end
    end
end)

buildForlyUI(false)
tryEnableHaki(true)
task.defer(runAllConfiguredExternalUrls)

task.spawn(function()
    local lastSkillTime = 0
    local angle = 0

    while true do
        local stepSec = math.max(0.03, (ForlyConfig.AttackDelayMs or 120) / 1000)
        task.wait(stepSec)

        local root = getRoot()
        local hum = getHumanoid()
        if not root or not hum or hum.Health <= 0 then continue end

        local hasCombatTask = ForlyConfig.AutoFarm
            or ForlyConfig.SecretQuests
            or ForlyConfig.AutoBoss
            or ForlyConfig.AutoBounty
            or ForlyConfig.AutoSeaEvents
            or ForlyConfig.KillAura
        if not hasCombatTask then continue end

        tryEnableHaki(false)
        equipWeapon()
        if ForlyConfig.AutoFarm or ForlyConfig.SecretQuests then
            tryStartQuest()
        end

        local didAction = false

        if ForlyConfig.AutoBounty then
            local bountyChar = getBountyTarget(root)
            local pRoot = bountyChar and bountyChar:FindFirstChild("HumanoidRootPart")
            local pHum = bountyChar and bountyChar:FindFirstChildOfClass("Humanoid")
            if bountyChar and pRoot and pHum and pHum.Health > 0 then
                angle += ForlyConfig.OrbitSpeed * stepSec
                local targetPos = pRoot.Position + Vector3.new(
                    math.cos(angle) * (ForlyConfig.OrbitRadius + 1),
                    ForlyConfig.SafeHover and 6 or 0,
                    math.sin(angle) * (ForlyConfig.OrbitRadius + 1)
                )
                root.CFrame = CFrame.lookAt(targetPos, pRoot.Position)
                doM1()
                didAction = true
            end
        end

        if not didAction and ForlyConfig.SecretQuests then
            local secretTarget = getSecretQuestTarget(root)
            local sPart = secretTarget and (secretTarget:IsA("BasePart") and secretTarget or secretTarget:FindFirstChild("HumanoidRootPart"))
            if secretTarget and sPart then
                lastQuestActivityTime = os.clock()
                angle += ForlyConfig.OrbitSpeed * stepSec
                local sPos = sPart.Position + Vector3.new(
                    math.cos(angle) * ForlyConfig.OrbitRadius,
                    ForlyConfig.SafeHover and ForlyConfig.HeightOffset or 6,
                    math.sin(angle) * ForlyConfig.OrbitRadius
                )
                root.CFrame = CFrame.lookAt(sPos, sPart.Position)
                if secretTarget:IsA("Model") then
                    doM1()
                end
                didAction = true
            elseif ForlyConfig.ServerHopNoQuest then
                if (os.clock() - lastQuestActivityTime) >= (ForlyConfig.NoQuestHopDelaySec or 18) then
                    lastQuestActivityTime = os.clock()
                    hopToOtherServer()
                end
            end
        end

        if not didAction and ForlyConfig.AutoBoss then
            local boss = getActiveBoss(root)
            local bRoot = boss and boss:FindFirstChild("HumanoidRootPart")
            if bRoot then
                lastQuestActivityTime = os.clock()
                angle += ForlyConfig.OrbitSpeed * stepSec
                local hoverPos = bRoot.Position + Vector3.new(
                    math.cos(angle) * ForlyConfig.OrbitRadius,
                    ForlyConfig.HeightOffset + 2,
                    math.sin(angle) * ForlyConfig.OrbitRadius
                )
                root.CFrame = CFrame.lookAt(hoverPos, bRoot.Position)
                doM1()
                didAction = true
            end
        end

        if not didAction and ForlyConfig.AutoFarm then
            local target = getNearestEnemy(root)
            local tRoot = target and target:FindFirstChild("HumanoidRootPart")
            local tHum = target and target:FindFirstChildOfClass("Humanoid")
            if target and tRoot and tHum and tHum.Health > 0 then
                lastQuestActivityTime = os.clock()
                angle += ForlyConfig.OrbitSpeed * stepSec
                local heightY = ForlyConfig.SafeHover and ForlyConfig.HeightOffset or 6
                local hoverPos = tRoot.Position + Vector3.new(
                    math.cos(angle) * ForlyConfig.OrbitRadius,
                    heightY,
                    math.sin(angle) * ForlyConfig.OrbitRadius
                )
                root.CFrame = CFrame.lookAt(hoverPos, tRoot.Position)
                doM1()
                didAction = true
            end
        end

        if not didAction and ForlyConfig.AutoSeaEvents then
            local seaPart = getSeaTarget(root)
            if seaPart then
                angle += ForlyConfig.OrbitSpeed * stepSec
                local seaPos = seaPart.Position + Vector3.new(
                    math.cos(angle) * 10,
                    ForlyConfig.SeaHoverHeight,
                    math.sin(angle) * 10
                )
                root.CFrame = CFrame.lookAt(seaPos, seaPart.Position)
                doM1()
                didAction = true
            end
        end

        if ForlyConfig.KillAura then
            local enemiesFolder = workspace:FindFirstChild("Enemies")
            if enemiesFolder then
                for _, enemy in ipairs(enemiesFolder:GetChildren()) do
                    local eRoot = enemy:FindFirstChild("HumanoidRootPart")
                    local eHum = enemy:FindFirstChildOfClass("Humanoid")
                    if eRoot and eHum and eHum.Health > 0 then
                        if (eRoot.Position - root.Position).Magnitude <= ForlyConfig.KillAuraRange then
                            eRoot.CFrame = root.CFrame * CFrame.new(0, 0, -8)
                            doM1()
                            didAction = true
                        end
                    end
                end
            end
        end

        local skillCooldownSec = math.max(0.1, (ForlyConfig.SkillCooldownMs or 1000) / 1000)
        if didAction and (os.clock() - lastSkillTime >= skillCooldownSec) then
            lastSkillTime = os.clock()
            for _, key in ipairs(SkillOrder) do
                if ForlyConfig.EnabledSkills[key] then
                    tapKey(key)
                    task.wait(0.04)
                end
            end
        end
    end
end)

task.spawn(function()
    while task.wait(1.2) do
        if not ForlyConfig.AutoRaid then continue end

        equipWeakFruitUnder1M()

        local root = getRoot()
        local enemiesFolder = workspace:FindFirstChild("Enemies")
        if root and enemiesFolder then
            for _, enemy in ipairs(enemiesFolder:GetChildren()) do
                local eRoot = enemy:FindFirstChild("HumanoidRootPart")
                local eHum = enemy:FindFirstChildOfClass("Humanoid")
                if eRoot and eHum and eHum.Health > 0 then
                    root.CFrame = eRoot.CFrame * CFrame.new(0, 16, 0)
                    break
                end
            end
        end
    end
end)
