local HUB_NAME = "FORYL"
local CREATOR_TEXT = "صنع بواسطة قطوس"

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer or Players.PlayerAdded:Wait()

local State = {
	AutoFarm = false,
	AutoRaid = false,
	BossFarm = false,
	AutoHaki = false,
	FpsBoost = false,
	AntiAfk = true,
	SpeedHack = false,
	WalkSpeedValue = 36,
	AttackInterval = 0.14,
	Minimized = false,
}

local SavedLighting = nil
local FpsApplied = false

local function Notify(title, text)
	pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title = title,
			Text = text,
			Duration = 4,
		})
	end)
end

local function GetParentGui()
	local ok, parent = pcall(function()
		return gethui and gethui() or game:GetService("CoreGui")
	end)
	if ok and parent then
		return parent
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

local function EquipWeapon(char)
	if not char then
		return
	end
	if char:FindFirstChildOfClass("Tool") then
		return
	end
	local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
	if not backpack then
		return
	end
	for _, item in ipairs(backpack:GetChildren()) do
		if item:IsA("Tool") then
			pcall(function()
				item.Parent = char
			end)
			break
		end
	end
end

local function DoAttack(char)
	local tool = char and char:FindFirstChildOfClass("Tool")
	if tool then
		pcall(function()
			tool:Activate()
		end)
	end
	pcall(function()
		local cam = Workspace.CurrentCamera
		local pos = cam and Vector2.new(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5) or Vector2.new(200, 200)
		VirtualUser:Button1Down(pos, cam and cam.CFrame)
		task.wait(0.025)
		VirtualUser:Button1Up(pos, cam and cam.CFrame)
	end)
end

local function TryAutoHaki(char)
	if not State.AutoHaki or not char then
		return
	end
	pcall(function()
		local remotes = game:GetService("ReplicatedStorage"):FindFirstChild("Remotes")
		if remotes then
			local commF = remotes:FindFirstChild("CommF_")
			if commF and commF:IsA("RemoteFunction") then
				pcall(function()
					commF:InvokeServer("Buso")
				end)
			end
		end
	end)
	pcall(function()
		VirtualUser:SendKeyEvent(true, Enum.KeyCode.J, false, game)
		task.wait(0.02)
		VirtualUser:SendKeyEvent(false, Enum.KeyCode.J, false, game)
	end)
end

local function FindTarget(originPos, mode)
	local searchContainers = {}
	local enemies = Workspace:FindFirstChild("Enemies")
	if enemies then
		table.insert(searchContainers, enemies)
	end
	table.insert(searchContainers, Workspace)

	local bestRoot = nil
	local bestDist = math.huge

	for _, folder in ipairs(searchContainers) do
		for _, obj in ipairs(folder:GetDescendants()) do
			if obj:IsA("Model") and obj ~= LocalPlayer.Character then
				local hum = obj:FindFirstChildOfClass("Humanoid")
				local hrp = obj:FindFirstChild("HumanoidRootPart")
				if hum and hrp and hum.Health > 0 and not Players:GetPlayerFromCharacter(obj) then
					local lowerName = string.lower(obj.Name)
					local matched = true
					if mode == "Boss" then
						matched = string.find(lowerName, "boss", 1, true) ~= nil
							or string.find(lowerName, "raid", 1, true) ~= nil
							or hum.MaxHealth >= 2500
					elseif mode == "Raid" then
						matched = string.find(lowerName, "raid", 1, true) ~= nil
							or string.find(lowerName, "core", 1, true) ~= nil
							or string.find(lowerName, "boss", 1, true) ~= nil
					end

					if matched then
						local dist = (hrp.Position - originPos).Magnitude
						if dist < bestDist then
							bestDist = dist
							bestRoot = hrp
						end
					end
				end
			end
		end
		if bestRoot and folder == enemies then
			break
		end
	end

	return bestRoot
end

local function ApplyFpsBoost(enable)
	if enable and not FpsApplied then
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
	elseif not enable and SavedLighting then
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
	if State.SpeedHack then
		local _, hum = GetCharParts()
		if hum then
			pcall(function()
				hum.WalkSpeed = State.WalkSpeedValue
			end)
		end
	end
end)

task.spawn(function()
	while true do
		local activeMode = nil
		if State.BossFarm then
			activeMode = "Boss"
		elseif State.AutoRaid then
			activeMode = "Raid"
		elseif State.AutoFarm then
			activeMode = "Farm"
		end

		if activeMode then
			local char, hum, root = GetCharParts()
			if char and hum and root then
				EquipWeapon(char)
				TryAutoHaki(char)
				local targetRoot = FindTarget(root.Position, activeMode)
				if not targetRoot and activeMode ~= "Farm" then
					targetRoot = FindTarget(root.Position, "Farm")
				end
				if targetRoot then
					local abovePos = targetRoot.Position + Vector3.new(0, 6.5, 0)
					pcall(function()
						root.AssemblyLinearVelocity = Vector3.zero
						root.AssemblyAngularVelocity = Vector3.zero
						root.CFrame = CFrame.lookAt(abovePos, targetRoot.Position)
					end)
					DoAttack(char)
				end
			end
		end

		task.wait(State.AttackInterval)
	end
end)

local function BuildUI()
	local parentGui = GetParentGui()
	local old = parentGui:FindFirstChild("FORYL_Multi_UI")
	if old then
		old:Destroy()
	end

	local gui = Instance.new("ScreenGui")
	gui.Name = "FORYL_Multi_UI"
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.Parent = parentGui

	local main = Instance.new("Frame")
	main.Name = "Main"
	main.Size = UDim2.new(0, 310, 0, 340)
	main.Position = UDim2.new(0.5, -155, 0.18, 0)
	main.BackgroundColor3 = Color3.fromRGB(18, 20, 26)
	main.BorderSizePixel = 0
	main.Active = true
	main.Draggable = true
	main.Parent = gui

	local mCorner = Instance.new("UICorner")
	mCorner.CornerRadius = UDim.new(0, 10)
	mCorner.Parent = main

	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 46)
	header.BackgroundColor3 = Color3.fromRGB(28, 32, 42)
	header.BorderSizePixel = 0
	header.Parent = main

	local hCorner = Instance.new("UICorner")
	hCorner.CornerRadius = UDim.new(0, 10)
	hCorner.Parent = header

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -56, 0, 22)
	title.Position = UDim2.new(0, 12, 0, 4)
	title.BackgroundTransparency = 1
	title.Text = HUB_NAME
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.TextColor3 = Color3.fromRGB(255, 255, 255)
	title.TextSize = 15
	title.Font = Enum.Font.GothamBold
	title.Parent = header

	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.new(1, -56, 0, 16)
	sub.Position = UDim2.new(0, 12, 0, 25)
	sub.BackgroundTransparency = 1
	sub.Text = CREATOR_TEXT
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.TextColor3 = Color3.fromRGB(165, 175, 195)
	sub.TextSize = 11
	sub.Font = Enum.Font.Gotham
	sub.Parent = header

	local minBtn = Instance.new("TextButton")
	minBtn.Size = UDim2.new(0, 36, 0, 28)
	minBtn.Position = UDim2.new(1, -44, 0, 9)
	minBtn.BackgroundColor3 = Color3.fromRGB(48, 54, 70)
	minBtn.BorderSizePixel = 0
	minBtn.Text = "-"
	minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	minBtn.TextSize = 16
	minBtn.Font = Enum.Font.GothamBold
	minBtn.Parent = header

	local scroll = Instance.new("ScrollingFrame")
	scroll.Name = "List"
	scroll.Size = UDim2.new(1, -16, 1, -56)
	scroll.Position = UDim2.new(0, 8, 0, 50)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 4
	scroll.CanvasSize = UDim2.new(0, 0, 0, 390)
	scroll.Parent = main

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 7)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll

	local orderCounter = 0
	local function AddToggle(name, getter, setter)
		orderCounter += 1
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -6, 0, 40)
		btn.LayoutOrder = orderCounter
		btn.BorderSizePixel = 0
		btn.TextSize = 13
		btn.Font = Enum.Font.GothamBold
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Parent = scroll

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = btn

		local function Refresh()
			local on = getter()
			btn.Text = name .. ": " .. (on and "شغال" or "متوقف")
			btn.BackgroundColor3 = on and Color3.fromRGB(36, 145, 84) or Color3.fromRGB(38, 43, 55)
		end

		Refresh()
		btn.MouseButton1Click:Connect(function()
			setter(not getter())
			Refresh()
		end)
	end

	local function AddAction(name, callback)
		orderCounter += 1
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, -6, 0, 38)
		btn.LayoutOrder = orderCounter
		btn.BackgroundColor3 = Color3.fromRGB(52, 78, 128)
		btn.BorderSizePixel = 0
		btn.Text = name
		btn.TextSize = 13
		btn.Font = Enum.Font.GothamBold
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
		btn.Parent = scroll

		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, 8)
		corner.Parent = btn

		btn.MouseButton1Click:Connect(callback)
	end

	AddToggle("Auto Farm", function() return State.AutoFarm end, function(v) State.AutoFarm = v end)
	AddToggle("Auto Raid", function() return State.AutoRaid end, function(v) State.AutoRaid = v end)
	AddToggle("Boss Farm", function() return State.BossFarm end, function(v) State.BossFarm = v end)
	AddToggle("Auto Haki", function() return State.AutoHaki end, function(v) State.AutoHaki = v end)
	AddToggle("Speed Boost (36)", function() return State.SpeedHack end, function(v)
		State.SpeedHack = v
		if not v then
			local _, hum = GetCharParts()
			if hum then
				pcall(function() hum.WalkSpeed = 16 end)
			end
		end
	end)
	AddToggle("FPS Boost", function() return State.FpsBoost end, function(v)
		State.FpsBoost = v
		ApplyFpsBoost(v)
	end)
	AddToggle("Anti-AFK", function() return State.AntiAfk end, function(v) State.AntiAfk = v end)
	AddAction("Jump Boost", function()
		local _, hum = GetCharParts()
		if hum then
			pcall(function()
				hum.UseJumpPower = true
				hum.JumpPower = 85
				hum.Jump = true
			end)
		end
	end)

	minBtn.MouseButton1Click:Connect(function()
		State.Minimized = not State.Minimized
		scroll.Visible = not State.Minimized
		main.Size = State.Minimized and UDim2.new(0, 310, 0, 46) or UDim2.new(0, 310, 0, 340)
		minBtn.Text = State.Minimized and "+" or "-"
	end)
end

Notify(HUB_NAME, CREATOR_TEXT)
BuildUI()

LocalPlayer.CharacterAdded:Connect(function()
	task.wait(0.5)
	BuildUI()
	if State.FpsBoost then
		FpsApplied = false
		ApplyFpsBoost(true)
	end
end)
