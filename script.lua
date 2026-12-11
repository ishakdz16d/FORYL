-- Blox Fruits Combined Script + Simple Toggle UI (Luau)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local VirtualInputManager = game:GetService("VirtualInputManager")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local Config = {
    AutoFarmEnabled = true,
    WeaponName = "", -- مثال: "Magma-Magma" أو "Sanguine Art" أو اتركه فارغاً
    HeightOffset = 18,
    OrbitRadius = 4,
    OrbitSpeed = 3,

    FruitESPEnabled = true,
    NotifyOnFruitSpawn = true,

    KillAuraEnabled = false,
    KillAuraRange = 65,

    AutoRaidEnabled = false,
    MaxWeakFruitValue = 999999,

    Skills = { "V", "Z", "X", "C" },
    SkillCooldown = 1.1,
    UseM1 = true
}

local FruitValues = {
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

local trackedFruits = {}

local function getCharacter()
    return player.Character or player.CharacterAdded:Wait()
end

local function getRoot()
    local char = getCharacter()
    return char and char:FindFirstChild("HumanoidRootPart")
end

local function notify(title, text)
    if not Config.NotifyOnFruitSpawn then return end
    pcall(function()
        StarterGui:SetCore("SendNotification", {
            Title = title,
            Text = text,
            Duration = 5
        })
    end)
end

local function equipConfiguredWeapon()
    if Config.WeaponName == "" then return end
    local char = getCharacter()
    local backpack = player:FindFirstChildOfClass("Backpack")
    if not backpack then return end

    local tool = char:FindFirstChild(Config.WeaponName) or backpack:FindFirstChild(Config.WeaponName)
    if tool and tool:IsA("Tool") and tool.Parent ~= char then
        tool.Parent = char
    end
end

local function tapKey(keyName)
    local keyCode = Enum.KeyCode[keyName]
    if not keyCode then return end
    VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
    task.wait(0.05)
    VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
end

local function doM1()
    if not Config.UseM1 then return end
    VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 1)
    task.wait(0.04)
    VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 1)
end

local function getNearestEnemy()
    local root = getRoot()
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

local function equipWeakFruit()
    local backpack = player:FindFirstChildOfClass("Backpack")
    if not backpack then return nil end

    for _, item in ipairs(backpack:GetChildren()) do
        if item:IsA("Tool") then
            local cleanName = item.Name:gsub("%s*Fruit%s*", ""):match("^[^%-]+") or item.Name
            local val = FruitValues[cleanName]
            if val and val <= Config.MaxWeakFruitValue then
                local char = getCharacter()
                if char and item.Parent ~= char then
                    item.Parent = char
                end
                return item
            end
        end
    end
    return nil
end

-- Fruit ESP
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
    if trackedFruits[fruitObj] or not Config.FruitESPEnabled then return end
    local handle = fruitObj:FindFirstChild("Handle")
    if not handle then return end

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "FruitESP"
    billboard.Adornee = handle
    billboard.Size = UDim2.new(0, 180, 0, 40)
    billboard.StudsOffset = Vector3.new(0, 2.5, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = handle

    local label = Instance.new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.TextColor3 = Color3.fromRGB(255, 215, 0)
    label.TextStrokeTransparency = 0
    label.Font = Enum.Font.GothamBold
    label.TextSize = 14
    label.Text = fruitObj.Name
    label.Parent = billboard

    trackedFruits[fruitObj] = { gui = billboard, label = label, handle = handle }
    notify("فاكهة ظهرت!", "تم رصد: " .. fruitObj.Name)
end

for _, item in ipairs(workspace:GetChildren()) do
    if isFruitObject(item) then
        attachFruitESP(item)
    end
end

workspace.ChildAdded:Connect(function(item)
    task.wait(0.2)
    if isFruitObject(item) then
        attachFruitESP(item)
    end
end)

RunService.RenderStepped:Connect(function()
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")

    for fruitObj, data in pairs(trackedFruits) do
        if not fruitObj.Parent or not data.handle.Parent or not Config.FruitESPEnabled then
            if data.gui then data.gui:Destroy() end
            trackedFruits[fruitObj] = nil
        elseif root then
            local dist = math.floor((data.handle.Position - root.Position).Magnitude)
            data.label.Text = string.format("%s [%dm]", fruitObj.Name, dist)
        end
    end
end)

-- Simple UI
local function createToggleUI()
    local oldGui = playerGui:FindFirstChild("BF_SimplePanel")
    if oldGui then oldGui:Destroy() end

    local screenGui = Instance.new("ScreenGui")
    screenGui.Name = "BF_SimplePanel"
    screenGui.ResetOnSpawn = false
    screenGui.Parent = playerGui

    local mainFrame = Instance.new("Frame")
    mainFrame.Size = UDim2.new(0, 210, 0, 225)
    mainFrame.Position = UDim2.new(0, 20, 0.35, 0)
    mainFrame.BackgroundColor3 = Color3.fromRGB(24, 24, 28)
    mainFrame.BorderSizePixel = 0
    mainFrame.Active = true
    mainFrame.Draggable = true
    mainFrame.Parent = screenGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = mainFrame

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -36, 0, 32)
    title.Position = UDim2.new(0, 8, 0, 0)
    title.BackgroundTransparency = 1
    title.Text = "Blox Fruits Panel"
    title.TextColor3 = Color3.fromRGB(255, 255, 255)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 14
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = mainFrame

    local minBtn = Instance.new("TextButton")
    minBtn.Size = UDim2.new(0, 26, 0, 24)
    minBtn.Position = UDim2.new(1, -30, 0, 4)
    minBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
    minBtn.Text = "-"
    minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    minBtn.Font = Enum.Font.GothamBold
    minBtn.TextSize = 14
    minBtn.Parent = mainFrame

    local listHolder = Instance.new("Frame")
    listHolder.Size = UDim2.new(1, -16, 1, -40)
    listHolder.Position = UDim2.new(0, 8, 0, 36)
    listHolder.BackgroundTransparency = 1
    listHolder.Parent = mainFrame

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.Parent = listHolder

    local function makeToggle(text, keyName)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 36)
        btn.BorderSizePixel = 0
        btn.Font = Enum.Font.GothamBold
        btn.TextSize = 13
        btn.TextColor3 = Color3.fromRGB(255, 255, 255)
        btn.Parent = listHolder

        local bCorner = Instance.new("UICorner")
        bCorner.CornerRadius = UDim.new(0, 6)
        bCorner.Parent = btn

        local function refresh()
            local active = Config[keyName]
            btn.Text = text .. ": " .. (active and "ON" or "OFF")
            btn.BackgroundColor3 = active and Color3.fromRGB(34, 139, 87) or Color3.fromRGB(60, 60, 68)
        end

        refresh()
        btn.MouseButton1Click:Connect(function()
            Config[keyName] = not Config[keyName]
            refresh()
        end)
    end

    makeToggle("Auto Farm", "AutoFarmEnabled")
    makeToggle("Fruit ESP", "FruitESPEnabled")
    makeToggle("Kill Aura", "KillAuraEnabled")
    makeToggle("Auto Raid (<1M)", "AutoRaidEnabled")

    local minimized = false
    minBtn.MouseButton1Click:Connect(function()
        minimized = not minimized
        listHolder.Visible = not minimized
        minBtn.Text = minimized and "+" or "-"
        mainFrame.Size = minimized and UDim2.new(0, 210, 0, 34) or UDim2.new(0, 210, 0, 225)
    end)
end

createToggleUI()

-- Auto Farm & Kill Aura Loop
task.spawn(function()
    local lastSkillTime = 0
    local angle = 0

    while task.wait(0.1) do
        local root = getRoot()
        local char = getCharacter()
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not root or not hum or hum.Health <= 0 then continue end

        equipConfiguredWeapon()

        if Config.AutoFarmEnabled then
            local target = getNearestEnemy()
            local tRoot = target and target:FindFirstChild("HumanoidRootPart")
            local tHum = target and target:FindFirstChildOfClass("Humanoid")

            if target and tRoot and tHum and tHum.Health > 0 then
                angle += Config.OrbitSpeed * 0.1
                local hoverPos = tRoot.Position + Vector3.new(
                    math.cos(angle) * Config.OrbitRadius,
                    Config.HeightOffset,
                    math.sin(angle) * Config.OrbitRadius
                )
                root.CFrame = CFrame.lookAt(hoverPos, tRoot.Position)
                doM1()
            end
        end

        if Config.KillAuraEnabled then
            local enemiesFolder = workspace:FindFirstChild("Enemies")
            if enemiesFolder then
                for _, enemy in ipairs(enemiesFolder:GetChildren()) do
                    local eRoot = enemy:FindFirstChild("HumanoidRootPart")
                    local eHum = enemy:FindFirstChildOfClass("Humanoid")
                    if eRoot and eHum and eHum.Health > 0 then
                        local dist = (eRoot.Position - root.Position).Magnitude
                        if dist <= Config.KillAuraRange then
                            eRoot.CFrame = root.CFrame * CFrame.new(0, 0, -8)
                            doM1()
                        end
                    end
                end
            end
        end

        if (Config.AutoFarmEnabled or Config.KillAuraEnabled) and (os.clock() - lastSkillTime >= Config.SkillCooldown) then
            lastSkillTime = os.clock()
            for _, key in ipairs(Config.Skills) do
                tapKey(key)
                task.wait(0.06)
            end
        end
    end
end)

-- Auto Raid & Weak Fruits (< 1M) Loop
task.spawn(function()
    while task.wait(1) do
        if not Config.AutoRaidEnabled then continue end

        equipWeakFruit()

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
