local HUB_NAME = "FORYL"
local CREATOR_TEXT = "صنع بواسطة قطوس"

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()

local State = {
	ActiveTab = "Farm",
	AutoFarm = false,
	AutoQuest = false,
	AutoRaid = false,
	BossFarm = false,
	ChestFarm = false,
	FruitFarm = false,
	BringMobs = false,
	AutoHaki = true,
	SpeedHack = false,
	WalkSpeed = 44,
	JumpPower = 85,
	FarmHeight = 8.5,
	AttackDelay = 0.11,
	FpsBoost = false,
	AntiAfk = true,
	WeaponType = "Melee",
	Minimized = false,
}

local SavedLighting = nil
local FpsApplied = false

local Islands = {
	{ name = "Starter / Jungle", pos = Vector3.new(-1246, 12, 396) },
	{ name = "Marine Fortress", pos = Vector3.new(-4846, 20, 4373) },
	{ name = "Skylands", pos = Vector3.new(-4895, 717, -2622) },
	{ name = "Kingdom of Rose", pos = Vector3.new(-386, 73, 298) },
	{ name = "Green Zone", pos = Vector3.new(-2448, 73, -3210) },
	{ name = "Mansion / Port", pos = Vector3.new(-12550, 337, -7425) },
	{ name = "Turtle Island", pos = Vector3.new(-13274, 332, -7762) },
	{ name = "Haunted Castle", pos = Vector3.new(-9515, 142, 6078) },
}

local function Notify(title, text)
	pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title = title,
			Text = text,
			Duration = 4,
		})
	end)
end

local function GetGuiParent()
	local ok, target = pcall(function()
		return gethui and gethui() or game:GetService("CoreGui")
	end)
	if ok and target then
		return target
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

local function GetCharParts()
	local char = LocalPlayer.Character
	if not char then
		return nil, nil, nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then
		return nil, nil, nil
	end
	return char, hum, root
end

local function GetCommF()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	if remotes then
		local commF = remotes:FindFirstChild("CommF_")
		if commF and commF:IsA("RemoteFunction") then
			return commF
		end
	end
	return nil
end

local function EquipWeapon(char)
	if not char then
		return
	end
	local current = char:FindFirstChildOfClass("Tool")
	if current and current.ToolTip == State.WeaponType then
		return
	end
	local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	local firstTool = nil
	for _, tool in ipairs(backpack:GetChildren()) do
		if tool:IsA("Tool") then
			if not firstTool then
				firstTool = tool
			end
			if tool.ToolTip == State.WeaponType then
				pcall(function()
					tool.Parent = char
				end)
				return
			end
		end
	end
	if not current and firstTool then
		pcall(function()
			firstTool.Parent = char
		end)
	end
end

local function EnsureHaki(char)
	if not State.AutoHaki or not char then
		return
	end
	if not char:FindFirstChild("HasBuso") then
		local commF = GetCommF()
		if commF then
			pcall(function()
				commF:InvokeServer("Buso")
			end)
		end
	end
end

local function AttackTarget(char)
	local tool = char and char:FindFirstChildOfClass("Tool")
	if tool then
		pcall(function()
			tool:Activate()
		end)
	end
	pcall(function()
		local cam = Workspace.CurrentCamera
		local pt = cam and Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5) or Vector2.new(250, 250)
		VirtualUser:CaptureController()
		VirtualUser:Button1Down(pt, cam and cam.CFrame)
		task.wait(0.02)
		VirtualUser:Button1Up(pt, cam and cam.CFrame)
	end)
end

local function IsValidEnemy(model)
	if not model or not model:IsA("Model") or model == LocalPlayer.Character then
		return false, nil, nil
	end
	if Players:GetPlayerFromCharacter(model) then
		return false, nil, nil
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	local hrp = model:FindFirstChild("HumanoidRootPart")
	if not hum or not hrp or hum.Health <= 0 then
		return false, nil, nil
	end
	local lower = string.lower(model.Name)
	if string.find(lower, "quest", 1, true)
		or string.find(lower, "dealer", 1, true)
		or string.find(lower, "shop", 1, true)
		or string.find(lower, "npc", 1, true) then
		return false, nil, nil
	end
	return true, hum, hrp
end

local function FindEnemy(originPos, mode)
	local enemiesFolder = Workspace:FindFirstChild("Enemies")
	local bestModel, bestRoot = nil, nil
	local bestDist = math.huge

	if enemiesFolder then
		for _, mob in ipairs(enemiesFolder:GetChildren()) do
			local ok, hum, hrp = IsValidEnemy(mob)
			if ok then
				local lower = string.lower(mob.Name)
				local matches = true
				if mode == "Boss" then
					matches = string.find(lower, "boss", 1, true) ~= nil
						or hum.MaxHealth >= 15000
						or string.find(lower, "admiral", 1, true) ~= nil
						or string.find(lower, "katakuri", 1, true) ~= nil
						or string.find(lower, "rip_indra", 1, true) ~= nil
						or string.find(lower, "dough king", 1, true) ~= nil
				elseif mode == "Raid" then
					matches = string.find(lower, "raid", 1, true) ~= nil
						or string.find(lower, "core", 1, true) ~= nil
						or string.find(lower, "island", 1, true) ~= nil
						or true
				end
				if matches then
					local dist = (hrp.Position - originPos).Magnitude
					if dist < bestDist then
						bestDist = dist
						bestModel = mob
						bestRoot = hrp
					end
				end
			end
		end
	end

	if not bestRoot and (mode == "Boss" or mode == "Farm") then
		for _, stored in ipairs(ReplicatedStorage:GetChildren()) do
			local ok, hum, hrp = IsValidEnemy(stored)
			if ok then
				local lower = string.lower(stored.Name)
				local matches = (mode == "Farm") or (string.find(lower, "boss", 1, true) ~= nil or hum.MaxHealth >= 15000)
				if matches then
					local dist = (hrp.Position - originPos).Magnitude
					if dist < bestDist then
						bestDist = dist
						bestModel = stored
						bestRoot = hrp
					end
				end
			end
		end
	end

	return bestModel, bestRoot
end

local function BringMobsAround(centerPos, mobName)
	if not State.BringMobs then
		return
	end
	local enemiesFolder = Workspace:FindFirstChild("Enemies")
	if not enemiesFolder then
		return
	end
	for _, mob in ipairs(enemiesFolder:GetChildren()) do
		if mob.Name == mobName then
			local ok, _, hrp = IsValidEnemy(mob)
			if ok and (hrp.Position - centerPos).Magnitude <= 145 then
				pcall(function()
					hrp.CFrame = CFrame.new(centerPos)
					hrp.CanCollide = false
					hrp.AssemblyLinearVelocity = Vector3.zero
				end)
			end
		end
	end
end

local function FindChest(originPos)
	local bestPart, bestDist = nil, math.huge
	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("BasePart") and string.find(string.lower(obj.Name), "chest", 1, true) and obj.Transparency < 1 then
			local dist = (obj.Position - originPos).Magnitude
			if dist < bestDist then
				bestDist = dist
				bestPart = obj
			end
		end
	end
	return bestPart
end

local function FindFruitHandle()
	for _, obj in ipairs(Workspace:GetChildren()) do
		if obj:IsA("Tool") and string.find(string.lower(obj.Name), "fruit", 1, true) then
			local handle = obj:FindFirstChild("Handle")
			if handle and handle:IsA("BasePart") then
				return handle
			end
		elseif obj:IsA("BasePart") and string.find(string.lower(obj.Name), "fruit", 1, true) then
			return obj
		end
	end
	return nil
end

local function ApplyFpsBoost(enabled)
	if enabled and not FpsApplied then
		SavedLighting = {
			GlobalShadows = Lighting.GlobalShadows,
			FogEnd = Lighting.FogEnd,
			Brightness = Lighting.Brightness,
		}
		pcall(function()
			Lighting.GlobalShadows = false
			Lighting.FogEnd = 9e9
			Lighting.Brightness = 1
		end)
		for _, inst in ipairs(Workspace:GetDescendants()) do
			if inst:IsA("BasePart") then
				pcall(function()
					inst.Material = Enum.Material.SmoothPlastic
					inst.Reflectance = 0
				end)
			elseif inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("Fire") or inst:IsA("Smoke") then
				pcall(function()
					inst.Enabled = false
				end)
			elseif inst:IsA("Decal") or inst:IsA("Texture") then
				pcall(function()
					inst.Transparency = 1
				end)
			end
		end
		FpsApplied = true
	elseif not enabled and SavedLighting then
		pcall(function()
			Lighting.GlobalShadows = SavedLighting.GlobalShadows
			Lighting.FogEnd = SavedLighting.FogEnd
			Lighting.Brightness = SavedLighting.Brightness
		end)
		FpsApplied = false
	end
end

LocalPlayer.Idled:Connect(function()
	if State.AntiAfk then
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end
end)

RunService.Heartbeat:Connect(function()
	local char, hum, root = GetCharParts()
	if not char or not hum or not root then
		return
	end
	if State.SpeedHack then
		pcall(function()
			hum.WalkSpeed = State.WalkSpeed
		end)
	end
	if State.AutoFarm or State.AutoRaid or State.BossFarm or State.ChestFarm or State.FruitFarm then
		pcall(function()
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
		end)
	end
end)

task.spawn(function()
	while true do
		local char, hum, root = GetCharParts()
		if char and hum and root then
			if State.FruitFarm then
				local fruitPart = FindFruitHandle()
				if fruitPart then
					pcall(function()
						root.CFrame = fruitPart.CFrame + Vector3.new(0, 2, 0)
					end)
				end
			elseif State.ChestFarm then
				local chest = FindChest(root.Position)
				if chest then
					pcall(function()
						root.CFrame = chest.CFrame + Vector3.new(0, 2, 0)
					end)
				end
			elseif State.BossFarm or State.AutoRaid or State.AutoFarm then
				local mode = State.BossFarm and "Boss" or (State.AutoRaid and "Raid" or "Farm")
				EquipWeapon(char)
				EnsureHaki(char)
				local targetModel, targetRoot = FindEnemy(root.Position, mode)
				if targetModel and targetRoot then
					local above = targetRoot.Position + Vector3.new(0, State.FarmHeight, 0)
					pcall(function()
						root.CFrame = CFrame.new(above, targetRoot.Position)
					end)
					BringMobsAround(targetRoot.Position, targetModel.Name)
					AttackTarget(char)
				end
			end
		end
		task.wait(State.AttackDelay)
	end
end)

local function BuildUI()
	local parentGui = GetGuiParent()
	local existing = parentGui:FindFirstChild("FORYL_Full_Hub")
	if existing then
		existing:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "FORYL_Full_Hub"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = parentGui

	local main = Instance.new("Frame")
	main.Name = "MainFrame"
	main.Size = UDim2.new(0, 340, 0, 390)
	main.Position = UDim2.new(0.5, -170, 0.14, 0)
	main.BackgroundColor3 = Color3.fromRGB(16, 18, 24)
	main.BorderSizePixel = 0
	main.Active = true
	main.Draggable = true
	main.Parent = gui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = main

	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 48)
	header.BackgroundColor3 = Color3.fromRGB(26, 30, 40)
	header.BorderSizePixel = 0
	header.Parent = main

	local hCorner = Instance.new("UICorner")
	hCorner.CornerRadius = UDim.new(0, 10)
	hCorner.Parent = header

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -60, 0, 22)
	title.Position = UDim2.new(0, 12, 0, 4)
	title.BackgroundTransparency = 1
	title.Text = HUB_NAME .. " - Keyless Hub"
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.TextSize = 15
	title.Font = Enum.Font.GothamBold
	title.Parent = header

	local creator = Instance.new("TextLabel")
	creator.Size = UDim2.new(1, -60, 0, 16)
	creator.Position = UDim2.new(0, 12, 0, 26)
	creator.BackgroundTransparency = 1
	creator.Text = CREATOR_TEXT
	creator.TextXAlignment = Enum.TextXAlignment.Left
	creator.TextColor3 = Color3.fromRGB(165, 178, 200)
	creator.TextSize = 11
	creator.Font = Enum.Font.Gotham
	creator.Parent = header

	local minBtn = Instance.new("TextButton")
	minBtn.Size = UDim2.new(0, 36, 0, 28)
	minBtn.Position = UDim2.new(1, -44, 0, 10)
	minBtn.BackgroundColor3 = Color3.fromRGB(48, 54, 70)
	minBtn.BorderSizePixel = 0
	minBtn.Text = "-"
	minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	minBtn.TextSize = 16
	minBtn.Font = Enum.Font.GothamBold
	minBtn.Parent = header

	local tabBar = Instance.new("Frame")
	tabBar.Size = UDim2.new(1, -16, 0, 34)
	tabBar.Position = UDim2.new(0, 8, 0, 54)
	tabBar.BackgroundTransparency = 1
	tabBar.Parent = main

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 6)
	tabLayout.Parent = tabBar

	local contentHolder = Instance.new("Frame")
	contentHolder.Size = UDim2.new(1, -16, 1, -98)
	contentHolder.Position = UDim2.new(0, 8, 0, 94)
	contentHolder.BackgroundTransparency = 1
	contentHolder.Parent = main

	local pages = {}
	local tabButtons = {}

	local function CreatePage(tabId)
		local sf = Instance.new("ScrollingFrame")
		sf.Name = tabId .. "_Page"
		sf.Size = UDim2.new(1, 0, 1, 0)
		sf.BackgroundTransparency = 1
		sf.BorderSizePixel = 0
		sf.ScrollBarThickness = 4
		sf.CanvasSize = UDim2.new(0, 0, 0, 460)
		sf.Visible = (State.ActiveTab == tabId)
		sf.Parent = contentHolder

		local list = Instance.new("UIListLayout")
		list.Padding = UDim.new(0, 7)
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Parent = sf

		pages[tabId] = sf
		return sf
	end

	local function SwitchTab(tabId)
		State.ActiveTab = tabId
		for id, page in pairs(pages) do
			page.Visible = (id == tabId)
		end
		for id, btn in pairs(tabButtons) do
			btn.BackgroundColor3 = (id == tabId) and Color3.fromRGB(45, 115, 220) or Color3.fromRGB(32, 36, 48)
		end
	end

	local tabDefs = {
		{ id = "Farm", label = "Farm" },
		{ id = "RaidBoss", label = "Raids/Boss" },
		{ id = "TP", label = "Teleport" },
		{ id = "Misc", label = "Misc" },
	}

	for _, t in ipairs(tabDefs) do
		local tb = Instance.new("TextButton")
		tb.Size = UDim2.new(0.25, -5, 1, 0)
		tb.BackgroundColor3 = (State.ActiveTab == t.id) and Color3.fromRGB(45, 115, 220) or Color3.fromRGB(32, 36, 48)
		tb.BorderSizePixel = 0
		tb.Text = t.label
		tb.TextColor3 = Color3.fromRGB(255, 255, 255)
		tb.TextSize = 12
		tb.Font = Enum.Font.GothamBold
		tb.Parent = tabBar

		local tc = Instance.new("UICorner")
		tc.CornerRadius = UDim.new(0, 7)
		tc.Parent = tb

		tabButtons[t.id] = tb
		CreatePage(t.id)

		tb.MouseButton1Click:Connect(function()
			SwitchTab(t.id)
		end)
	end

	local function AddToggle(page, labelText, getter, setter)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -6, 0, 40)
		btn.BorderSizePixel = 0
		btn.TextSize = 13
		btn.Font = Enum.Font.GothamBold
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Parent = page

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = btn

		local function Refresh()
			local active = getter()
			btn.Text = labelText .. ": " .. (active and "شغال" or "متوقف")
			btn.BackgroundColor3 = active and Color3.fromRGB(36, 145, 84) or Color3.fromRGB(38, 43, 55)
		end

		Refresh()
		btn.MouseButton1Click:Connect(function()
			setter(not getter())
			Refresh()
		end)
	end

	local function AddCycle(page, prefix, values, getter, setter)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -6, 0, 40)
		btn.BackgroundColor3 = Color3.fromRGB(48, 72, 120)
		btn.BorderSizePixel = 0
		btn.TextSize = 13
		btn.Font = Enum.Font.GothamBold
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Parent = page

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = btn

		local idx = 1
		for i, v in ipairs(values) do
			if v == getter() then
				idx = i
				break
			end
		end

		local function Refresh()
			btn.Text = prefix .. ": " .. tostring(getter())
		end

		Refresh()
		btn.MouseButton1Click:Connect(function()
			idx = (idx % #values) + 1
			setter(values[idx])
			Refresh()
		end)
	end

	local function AddAction(page, labelText, cb)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -6, 0, 38)
		btn.BackgroundColor3 = Color3.fromRGB(55, 68, 95)
		btn.BorderSizePixel = 0
		btn.Text = labelText
		btn.TextSize = 13
		btn.Font = Enum.Font.GothamBold
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Parent = page

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 8)
		c.Parent = btn

		btn.MouseButton1Click:Connect(cb)
	end

	-- تبويب Farm
	local farmPage = pages["Farm"]
	AddCycle(farmPage, "السلاح", { "Melee", "Sword", "Blox Fruit", "Gun" }, function() return State.WeaponType end, function(v) State.WeaponType = v end)
	AddToggle(farmPage, "Auto Farm", function() return State.AutoFarm end, function(v) State.AutoFarm = v end)
	AddToggle(farmPage, "Bring Mobs", function() return State.BringMobs end, function(v) State.BringMobs = v end)
	AddToggle(farmPage, "Chest Farm", function() return State.ChestFarm end, function(v) State.ChestFarm = v end)
	AddToggle(farmPage, "Fruit Farm", function() return State.FruitFarm end, function(v) State.FruitFarm = v end)
	AddToggle(farmPage, "Auto Haki", function() return State.AutoHaki end, function(v) State.AutoHaki = v end)

	-- تبويب Raids / Boss
	local rbPage = pages["RaidBoss"]
	AddToggle(rbPage, "Auto Raid", function() return State.AutoRaid end, function(v) State.AutoRaid = v end)
	AddToggle(rbPage, "Boss Farm", function() return State.BossFarm end, function(v) State.BossFarm = v end)
	AddCycle(rbPage, "ارتفاع الفارم", { 6.5, 8.5, 11.0 }, function() return State.FarmHeight end, function(v) State.FarmHeight = v end)

	-- تبويب Teleport
	local tpPage = pages["TP"]
	for _, isl in ipairs(Islands) do
		AddAction(tpPage, "انتقال: " .. isl.name, function()
			local _, _, root = GetCharParts()
			if root then
				pcall(function()
					root.CFrame = CFrame.new(isl.pos)
				end)
			end
		end)
	end

	-- تبويب Misc
	local miscPage = pages["Misc"]
	AddToggle(miscPage, "Speed Hack (44)", function() return State.SpeedHack end, function(v)
		State.SpeedHack = v
		if not v then
			local _, hum = GetCharParts()
			if hum then
				pcall(function() hum.WalkSpeed = 16 end)
			end
		end
	end)
	AddToggle(miscPage, "FPS Boost", function() return State.FpsBoost end, function(v)
		State.FpsBoost = v
		ApplyFpsBoost(v)
	end)
	AddToggle(miscPage, "Anti-AFK", function() return State.AntiAfk end, function(v) State.AntiAfk = v end)
	AddAction(miscPage, "Jump Boost", function()
		local _, hum = GetCharParts()
		if hum then
			pcall(function()
				hum.UseJumpPower = true
				hum.JumpPower = State.JumpPower
				hum.Jump = true
			end)
		end
	end)

	minBtn.MouseButton1Click:Connect(function()
		State.Minimized = not State.Minimized
		tabBar.Visible = not State.Minimized
		contentHolder.Visible = not State.Minimized
		main.Size = State.Minimized and UDim2.new(0, 340, 0, 48) or UDim2.new(0, 340, 0, 390)
		minBtn.Text = State.Minimized and "+" or "-"
	end)
end

Notify(HUB_NAME, CREATOR_TEXT)
BuildUI()

LocalPlayer.CharacterAdded:Connect(function()
	task.wait(0.6)
	BuildUI()
	if State.FpsBoost then
		FpsApplied = false
		ApplyFpsBoost(true)
	end
end)
