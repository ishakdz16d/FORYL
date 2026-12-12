local API_CONFIG = {}

local Directory = "https://raw.githubusercontent.com/flazhy/QuantumOnyx/refs/heads/main/Games"
local Scripts = {
 Free = {
 [994732206] = Directory .. "/BloxFruits.lua",
 [9186719164] = Directory .. "/SailorPiece.lua",
 [8191429227] = Directory .. "/CutTrees.lua",
 },
}

local STOCK_LOADER_URL = "https://api.luarmor.net/files/v4/loaders/0ae9fe4cf963e3a13d25eed0e2ce5940.lua"

local FOLDER = "FORYL"

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local GameId = game.GameId
local gameId = GameId

local IsFileFunc = isfile or function() return false end
local ReadFileFunc = readfile or function() return "" end
local WriteFileFunc = writefile or function() end
local MakeFolderFunc= makefolder or function() end
local IsFolderFunc = isfolder or function() return false end

local function GetExecutorName()
 if identifyexecutor then return identifyexecutor() end
 if syn then return "Synapse X" end
 if KRNL_LOADED then return "Krnl" end
 if fluxus then return "Fluxus" end
 if is_sirhurt_closure then return "SirHurt" end
 return "Unknown Executor"
end

local function GetHWID()
 local hwid
 if gethwid then pcall(function() hwid = gethwid() end) end
 if get_hwid then pcall(function() hwid = get_hwid() end) end
 if not hwid or tostring(hwid) == "" then
 pcall(function()
 hwid = game:GetService("RbxAnalyticsService"):GetClientId()
 end)
 end
 if not hwid or tostring(hwid) == "" then
 hwid = "FALLBACK-" .. tostring(LocalPlayer.UserId) .. "-" .. tostring(game.PlaceId)
 end
 return tostring(hwid)
end

local function Tween(obj, props, t, style, dir)
 style = style or Enum.EasingStyle.Quint
 dir = dir or Enum.EasingDirection.Out
 TweenService:Create(obj, TweenInfo.new(t, style, dir), props):Play()
end

local function Protect(gui)
 local env = (getgenv and getgenv()) or _G
 if env.HIDEUI then
 gui.Parent = env.HIDEUI
 elseif gethui then
 gui.Parent = gethui()
 elseif syn and syn.protect_gui then
 syn.protect_gui(gui)
 gui.Parent = game:GetService("CoreGui")
 else
 gui.Parent = game:GetService("CoreGui")
 end
end

local function New(class, props, parent)
 local inst = Instance.new(class)
 for k, v in pairs(props) do
 if k ~= "Children" and k ~= "Parent" then
 pcall(function() inst[k] = v end)
 end
 end
 if props.Children then
 for _, c in ipairs(props.Children) do
 pcall(function() c.Parent = inst end)
 end
 end
 inst.Parent = props.Parent or parent
 return inst
end

local function CircleRipple(btn, mx, my)
 task.spawn(function()
 btn.ClipsDescendants = true
 local nx = mx - btn.AbsolutePosition.X
 local ny = my - btn.AbsolutePosition.Y
 local sz = math.max(btn.AbsoluteSize.X, btn.AbsoluteSize.Y) * 1.6
 local c = New("ImageLabel", {
 Name = "Ripple",
 Image = "rbxassetid://266543268",
 ImageColor3 = Color3.fromRGB(255, 255, 255),
 ImageTransparency = 0.82,
 BackgroundTransparency = 1,
 ZIndex = btn.ZIndex + 5,
 Size = UDim2.new(0, 0, 0, 0),
 Position = UDim2.new(0, nx, 0, ny),
 }, btn)
 Tween(c, { Size = UDim2.new(0, sz, 0, sz), Position = UDim2.new(0.5, -sz/2, 0.5, -sz/2) }, 0.45, Enum.EasingStyle.Quad)
 Tween(c, { ImageTransparency = 1 }, 0.45, Enum.EasingStyle.Linear)
 task.wait(0.46)
 c:Destroy()
 end)
end

local function Notify(title, desc, accent, duration)
 pcall(function()
 StarterGui:SetCore("SendNotification", {
 Title = title or "FORYL",
 Text = desc or "",
 Duration = duration or 5,
 })
 end)
end

local function ToTime(expire)
 if not expire or expire <= 0 then return "Lifetime" end
 local left = expire - os.time()
 if left < 0 then return "Expired" end
 local days = math.floor(left / 86400)
 local hours = math.floor((left % 86400) / 3600)
 local minutes = math.floor((left % 3600) / 60)
 if days > 0 then return string.format("%dd %dh", days, hours) end
 if hours > 0 then return string.format("%dh %dm", hours, minutes) end
 return string.format("%dm", minutes)
end

local function LoadStockLoader()
 pcall(function()
 loadstring(game:HttpGet(STOCK_LOADER_URL))()
 end)
end

local function LoadScript(tier)
 if tier == "Free" then
 local url = Scripts.Free[GameId]
 if url then
 pcall(function() loadstring(game:HttpGet(url))() end)
 else
 warn("[FORYL] No free script for GameId: " .. tostring(GameId))
 end
 elseif tier == "Premium" then
 LoadStockLoader()
 end
end

local function ShowFORYLUI()
 local supportInfo = {
 { label = "Creator", value = "صنع بواسطة قطوس" },
 { label = "Game", value = (pcall(function()
 return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name
 end) and game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId).Name)
 or "Unknown" },
 { label = "Version", value = "FORYL - No Key" },
 }

 local SG = Instance.new("ScreenGui")
 SG.Name = "FORYL_" .. tostring(math.random(1e6))
 SG.ZIndexBehavior = Enum.ZIndexBehavior.Global
 SG.ResetOnSpawn = false
 SG.IgnoreGuiInset = true
 Protect(SG)

 local Backdrop = New("Frame", {
 BackgroundColor3 = Color3.fromRGB(0, 0, 0),
 BackgroundTransparency = 0.45,
 BorderSizePixel = 0,
 Size = UDim2.new(1, 0, 1, 0),
 ZIndex = 200,
 Parent = SG,
 })

 local W, H = 450, 310
 local Card = New("Frame", {
 AnchorPoint = Vector2.new(0.5, 0.5),
 Position = UDim2.new(0.5, 0, 0.5, 0),
 Size = UDim2.new(0, W, 0, H),
 BackgroundColor3 = Color3.fromRGB(15, 12, 24),
 BackgroundTransparency = 0,
 BorderSizePixel = 0,
 ZIndex = 201,
 ClipsDescendants = true,
 Parent = SG,
 Children = {
 New("UICorner", { CornerRadius = UDim.new(0, 14) }),
 New("UIStroke", {
 Color = Color3.fromRGB(120, 60, 220),
 Transparency = 0.3,
 Thickness = 1.5,
 ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
 }),
 }
 })

 New("Frame", {
 BackgroundColor3 = Color3.fromRGB(80, 20, 160),
 BackgroundTransparency = 0.85,
 BorderSizePixel = 0,
 Position = UDim2.new(0, -60, 0, -60),
 Size = UDim2.new(0, 220, 0, 220),
 ZIndex = 201,
 Parent = Card,
 Children = { New("UICorner", { CornerRadius = UDim.new(1, 0) }) }
 })
 New("Frame", {
 BackgroundColor3 = Color3.fromRGB(40, 10, 110),
 BackgroundTransparency = 0.85,
 BorderSizePixel = 0,
 Position = UDim2.new(1, -100, 1, -100),
 Size = UDim2.new(0, 180, 0, 180),
 ZIndex = 201,
 Parent = Card,
 Children = { New("UICorner", { CornerRadius = UDim.new(1, 0) }) }
 })

 local Header = New("Frame", {
 BackgroundColor3 = Color3.fromRGB(22, 16, 36),
 BackgroundTransparency = 0,
 BorderSizePixel = 0,
 Size = UDim2.new(1, 0, 0, 44),
 ZIndex = 202,
 Parent = Card,
 Children = {
 New("UICorner", { CornerRadius = UDim.new(0, 14) }),
 New("Frame", {
 BackgroundColor3 = Color3.fromRGB(22, 16, 36),
 BackgroundTransparency = 0,
 BorderSizePixel = 0,
 Position = UDim2.new(0, 0, 0.5, 0),
 Size = UDim2.new(1, 0, 0.5, 0),
 ZIndex = 202
 }),
 }
 })

 New("ImageLabel", {
 BackgroundTransparency = 1,
 Position = UDim2.new(0, 13, 0.5, -8),
 Size = UDim2.new(0, 16, 0, 16),
 Image = "rbxassetid://7733992528",
 ImageColor3 = Color3.fromRGB(155, 90, 255),
 ZIndex = 203,
 Parent = Header
 })

 New("TextLabel", {
 BackgroundTransparency = 1,
 Position = UDim2.new(0, 35, 0, 0),
 Size = UDim2.new(1, -130, 1, 0),
 Font = Enum.Font.FredokaOne,
 Text = "FORYL — صنع بواسطة قطوس",
 TextColor3 = Color3.fromRGB(220, 200, 255),
 TextSize = 14,
 TextXAlignment = Enum.TextXAlignment.Left,
 ZIndex = 203,
 Parent = Header
 })

 New("Frame", {
 AnchorPoint = Vector2.new(1, 0.5),
 BackgroundColor3 = Color3.fromRGB(30, 60, 20),
 BackgroundTransparency = 0,
 BorderSizePixel = 0,
 Position = UDim2.new(1, -40, 0.5, 0),
 Size = UDim2.new(0, 72, 0, 20),
 ZIndex = 203,
 Parent = Header,
 Children = {
 New("UICorner", { CornerRadius = UDim.new(0, 5) }),
 New("UIStroke", { Color = Color3.fromRGB(80, 200, 110), Transparency = 0.3, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
 New("TextLabel", {
 BackgroundTransparency = 1,
 Size = UDim2.new(1, 0, 1, 0),
 Font = Enum.Font.GothamBold,
 Text = "FORYL",
 TextColor3 = Color3.fromRGB(130, 235, 160),
 TextSize = 10,
 TextXAlignment = Enum.TextXAlignment.Center,
 ZIndex = 204
 }),
 }
 })

 local CloseBtn = New("ImageButton", {
 BackgroundTransparency = 1,
 AnchorPoint = Vector2.new(1, 0.5),
 Position = UDim2.new(1, -8, 0.5, 0),
 Size = UDim2.new(0, 20, 0, 20),
 Image = "rbxassetid://79324227570635",
 ImageColor3 = Color3.fromRGB(200, 80, 80),
 ZIndex = 203,
 Parent = Header
 })
 CloseBtn.MouseButton1Click:Connect(function() SG:Destroy() end)

 New("Frame", {
 BackgroundColor3 = Color3.fromRGB(120, 60, 220),
 BackgroundTransparency = 0.3,
 BorderSizePixel = 0,
 Position = UDim2.new(0, 0, 0, 44),
 Size = UDim2.new(1, 0, 0, 1),
 ZIndex = 202,
 Parent = Card,
 })

 local LW = 180
 local RX = LW + 18
 local RW = W - RX - 10

 New("Frame", {
 BackgroundColor3 = Color3.fromRGB(100, 50, 200),
 BackgroundTransparency = 0.5,
 BorderSizePixel = 0,
 Position = UDim2.new(0, LW + 8, 0, 52),
 Size = UDim2.new(0, 1, 0, H - 60),
 ZIndex = 202,
 Parent = Card,
 })

 local InfoBox = New("Frame", {
 BackgroundColor3 = Color3.fromRGB(22, 16, 36),
 BackgroundTransparency = 0,
 BorderSizePixel = 0,
 Position = UDim2.new(0, 8, 0, 52),
 Size = UDim2.new(0, LW, 0, 112),
 ZIndex = 202,
 Parent = Card,
 Children = {
 New("UICorner", { CornerRadius = UDim.new(0, 8) }),
 New("UIStroke", { Color = Color3.fromRGB(100, 50, 190), Transparency = 0.4, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }),
 }
 })
 New("TextLabel", {
 BackgroundTransparency = 1,
 Position = UDim2.new(0, 9, 0, 5),
 Size = UDim2.new(1, -14, 0, 13),
 Font = Enum.Font.GothamBold,
 Text = "Information",
 TextColor3 = Color3.fromRGB(160, 110, 240),
 TextSize = 9,
 TextXAlignment = Enum.TextXAlignment.Left,
 ZIndex = 203,
 Parent = InfoBox
 })
 New("Frame", {
 BackgroundColor3 = Color3.fromRGB(110, 60, 200),
 BackgroundTransparency = 0.6,
 BorderSizePixel = 0,
 Position = UDim2.new(0, 7, 0, 20),
 Size = UDim2.new(1, -14, 0, 1),
 ZIndex = 203,
 Parent = InfoBox,
 })

 local rowY = 26
 for _, info in ipairs(supportInfo) do
 New("TextLabel", {
 BackgroundTransparency = 1,
 Position = UDim2.new(0, 9, 0, rowY),
 Size = UDim2.new(0, 55, 0, 12),
 Font = Enum.Font.GothamBold,
 Text = (info.label or "") .. ":",
 TextColor3 = Color3.fromRGB(140, 110, 190),
 TextSize = 9,
 TextXAlignment = Enum.TextXAlignment.Left,
 ZIndex = 203,
 Parent = InfoBox
 })
 New("TextLabel", {
 BackgroundTransparency = 1,
 Position = UDim2.new(0, 64, 0, rowY),
 Size = UDim2.new(1, -70, 0, 12),
 Font = Enum.Font.Gotham,
 Text = tostring(info.value or ""),
 TextColor3 = Color3.fromRGB(200, 180, 240),
 TextSize = 9,
 TextXAlignment = Enum.TextXAlignment.Left,
 TextTruncate = Enum.TextTruncate.AtEnd,
 ZIndex = 203,
 Parent = InfoBox
 })
 rowY = rowY + 16
 if rowY > 96 then break end
 end

 local ProfileBox = New("Frame", {
 BackgroundColor3 = Color3.fromRGB(22, 16, 36),
 BackgroundTransparency = 0,
 BorderSizePixel = 0,
 Position = UDim2.new(0, 8, 0, 170),
 Size = UDim2.new(0, LW, 0, 128),
 ZIndex =
