local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ปิด/ล้างเวอร์ชันเก่าที่เคยรันไว้ก่อน
local env = (type(getgenv) == "function" and getgenv()) or shared
env.Farm3Cleanup = env.Farm3Cleanup or {}
if type(env.Farm3Cleanup.stop) == "function" then
	pcall(env.Farm3Cleanup.stop)
end

local running = true
local connections = {}

local function trackConn(conn)
	if conn then
		table.insert(connections, conn)
	end
	return conn
end

-- สถานะ Toggle แยกกัน
local orbEnabled = false
local attackEnabled = false
local evoLoopEnabled = false
local isMinimized = false
local cleaningUp = false

local screenGui
local heartbeatConn

local function stopAll()
	if cleaningUp then return end
	cleaningUp = true
	running = false
	orbEnabled = false
	attackEnabled = false
	evoLoopEnabled = false

	if heartbeatConn and heartbeatConn.Connected then
		heartbeatConn:Disconnect()
		heartbeatConn = nil
	end

	for i = #connections, 1, -1 do
		local conn = connections[i]
		if conn and conn.Connected then
			conn:Disconnect()
		end
		connections[i] = nil
	end

	if screenGui and screenGui.Parent then
		screenGui:Destroy()
	end

	local existingGui = playerGui:FindFirstChild("Farm3ToggleUI")
	if existingGui then
		existingGui:Destroy()
	end
end

env.Farm3Cleanup.stop = stopAll

-- ตั้งค่าการทำงาน
local scanRadius = 45
local pullOffset = Vector3.new(0, -1.5, 0)
local maxPerTick = 20

local attackCooldown = 1.2
local attackBusy = false

local evoCheckInterval = 5.0
local evoBusy = false
local evoPayload = "\001\005Evolve"

screenGui = Instance.new("ScreenGui")
screenGui.Name = "Farm3ToggleUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

trackConn(screenGui.Destroying:Connect(function()
	stopAll()
end))

local expandedWidth = 374
local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, expandedWidth, 0, 42)
mainFrame.Position = UDim2.new(0.5, -math.floor(expandedWidth / 2), 0.16, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(28, 28, 32)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Parent = screenGui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 8)
local stroke = Instance.new("UIStroke", mainFrame)
stroke.Color = Color3.fromRGB(55, 55, 62)
stroke.Thickness = 1

local layout = Instance.new("UIListLayout", mainFrame)
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.Padding = UDim.new(0, 6)

local function makeBtn(text, width, bgColor, order)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0, width, 0, 28)
	btn.BackgroundColor3 = bgColor
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(230, 230, 235)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.LayoutOrder = order
	btn.Parent = mainFrame
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
	return btn
end

local orbBtn = makeBtn("Orb: OFF", 82, Color3.fromRGB(45, 45, 52), 1)
local attackBtn = makeBtn("Atk(E): OFF", 92, Color3.fromRGB(45, 45, 52), 2)
local evoBtn = makeBtn("Evo: OFF", 104, Color3.fromRGB(45, 45, 52), 3)
local minBtn = makeBtn("–", 28, Color3.fromRGB(45, 45, 52), 4)
minBtn.TextSize = 15
local closeBtn = makeBtn("X", 28, Color3.fromRGB(190, 50, 50), 5)

local function paintToggle(btn, state, onLabel, offLabel)
	if state then
		btn.Text = onLabel
		btn.BackgroundColor3 = Color3.fromRGB(46, 160, 67)
		btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	else
		btn.Text = offLabel
		btn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
		btn.TextColor3 = Color3.fromRGB(230, 230, 235)
	end
end

local function refreshMinColor()
	if not isMinimized then return end
	local anyOn = orbEnabled or attackEnabled or evoLoopEnabled
	minBtn.BackgroundColor3 = anyOn and Color3.fromRGB(46, 160, 67) or Color3.fromRGB(45, 45, 52)
end

-- ลากหน้าต่าง
local dragging, dragInput, dragStart, startPos
local function hookDrag(obj)
	trackConn(obj.InputBegan:Connect(function(input)
		if not running then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = mainFrame.Position
			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end))
	trackConn(obj.InputChanged:Connect(function(input)
		if not running then return end
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end))
end
hookDrag(mainFrame)
hookDrag(minBtn)

trackConn(UserInputService.InputChanged:Connect(function(input)
	if not running then return end
	if input == dragInput and dragging then
		local delta = input.Position - dragStart
		mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
	end
end))

-- 1. Orb Magnet Loop
local function getTargetPart(item)
	if item:IsA("BasePart") then
		return item
	elseif item:IsA("Model") then
		return item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local accum = 0
heartbeatConn = trackConn(RunService.Heartbeat:Connect(function(dt)
	if not running or not orbEnabled then return end
	accum += dt
	if accum < 0.1 then return end
	accum = 0

	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local orbsFolder = workspace:FindFirstChild("Orbs")
	if not root or not orbsFolder then return end

	local targetPos = root.Position + pullOffset
	local count = 0

	for _, child in ipairs(orbsFolder:GetChildren()) do
		local part = getTargetPart(child)
		if part then
			local dist = (part.Position - root.Position).Magnitude
			if dist <= scanRadius then
				part.CFrame = CFrame.new(targetPos)
				count += 1
				if count >= maxPerTick then
					break
				end
			end
		end
	end
end))

-- 2. Attack (กด E) Loop
local function tapKeyE()
	pcall(function()
		VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
		task.wait(0.08)
		VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
	end)
end

local function attackLoop()
	if attackBusy then return end
	attackBusy = true
	while running and attackEnabled and screenGui.Parent do
		tapKeyE()
		task.wait(attackCooldown)
	end
	attackBusy = false
end

-- 3. Loop Check Evo (ยิง Evolve แบบเช็กเงื่อนไขก่อนกันยิงเสียเปล่า)
local function canTryEvolve()
	local char = player.Character
	if not char then return false end
	if char:GetAttribute("CanEvolve") == false then
		return false
	end
	return true
end

local function getReliableRemote()
	local net = ReplicatedStorage:FindFirstChild("LizardNet")
	return net and net:FindFirstChild("LIZARD_RELIABLE") or nil
end

local function evoCheckLoop()
	if evoBusy then return end
	evoBusy = true
	while running and evoLoopEnabled and screenGui.Parent do
		if canTryEvolve() then
			local reliable = getReliableRemote()
			if reliable then
				pcall(function()
					reliable:FireServer(buffer.fromstring(evoPayload), {})
				end)
			end
		end
		task.wait(evoCheckInterval)
	end
	evoBusy = false
end

-- Events ปุ่ม
trackConn(orbBtn.MouseButton1Click:Connect(function()
	orbEnabled = not orbEnabled
	paintToggle(orbBtn, orbEnabled, "Orb: ON", "Orb: OFF")
	refreshMinColor()
end))

trackConn(attackBtn.MouseButton1Click:Connect(function()
	attackEnabled = not attackEnabled
	paintToggle(attackBtn, attackEnabled, "Atk(E): ON", "Atk(E): OFF")
	if attackEnabled then
		task.spawn(attackLoop)
	end
	refreshMinColor()
end))

trackConn(evoBtn.MouseButton1Click:Connect(function()
	evoLoopEnabled = not evoLoopEnabled
	paintToggle(evoBtn, evoLoopEnabled, "Evo: ON", "Evo: OFF")
	if evoLoopEnabled then
		task.spawn(evoCheckLoop)
	end
	refreshMinColor()
end))

trackConn(minBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	orbBtn.Visible = not isMinimized
	attackBtn.Visible = not isMinimized
	evoBtn.Visible = not isMinimized
	closeBtn.Visible = not isMinimized

	if isMinimized then
		mainFrame.Size = UDim2.new(0, 42, 0, 42)
		minBtn.Text = "+"
		refreshMinColor()
	else
		mainFrame.Size = UDim2.new(0, expandedWidth, 0, 42)
		minBtn.Text = "–"
		minBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
	end
end))

trackConn(closeBtn.MouseButton1Click:Connect(function()
	stopAll()
end))
