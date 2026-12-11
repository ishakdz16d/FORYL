-- Blox Fruits Combined Script: Auto Farm + Fruit ESP + Kill Aura + Auto Raid (< 1M Fruits)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local VirtualInputManager = game:GetService("VirtualInputManager")

local player = Players.LocalPlayer

local Config = {
    -- Auto Farm
    AutoFarmEnabled = true,
    WeaponName = "", -- اتركه فارغاً أو ضع اسم السلاح/الفاكهة مثلاً "Magma-Magma" أو "Sanguine Art"
    HeightOffset = 18,
    OrbitRadius = 4,
    OrbitSpeed = 3,

    -- Fruit ESP
    FruitESPEnabled = true,
    NotifyOnFruitSpawn = true,

    -- Kill Aura
    KillAuraEnabled = true,
    KillAuraRange = 65,

    -- Auto Raid & Weak Fruits (< 1,000,000)
    AutoRaidEnabled = false,
    MaxWeakFruitValue = 999999,

    -- Combat / Skills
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
    ["Ghost"] = 940000,
    ["Magma"] = 960000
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

-- فرز الفواكه الأقل من مليون من الشنطة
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

-- كاشف الفواكه (Fruit ESP)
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

-- حلقة التلفيل والكيل أورا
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

-- حلقة Auto Raid والفواكه الضعيفة (< 1M)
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
