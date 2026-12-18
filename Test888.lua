local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local existingGui = playerGui:FindFirstChild("FarmCompactUI")
if existingGui then
	existingGui:Destroy()
end

-- ตั้งค่า
local magnetEnabled = false
local autoEEnabled = false
local isMinimized = false

local scanRadius = 45
local pullOffset = Vector3.new(0, -1.5, 0)
local maxPerTick = 20
local eCooldown = 1.2
local eBusy = false

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "FarmCompactUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 294, 0, 42)
mainFrame.Position = UDim2.new(0.5, -147, 0.16, 0)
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

local orbBtn = makeBtn("Orb: OFF", 92, Color3.fromRGB(45, 45, 52), 1)
local evolveBtn = makeBtn("Evolve: OFF", 104, Color3.fromRGB(45, 45, 52), 2)
local minBtn = makeBtn("–", 28, Color3.fromRGB(45, 45, 52), 3)
minBtn.TextSize = 15
local closeBtn = makeBtn("X", 28, Color3.fromRGB(190, 50, 50), 4)

-- ลากหน้าต่าง
local dragging, dragInput, dragStart, startPos
local function hookDrag(obj)
	obj.InputBegan:Connect(function(input)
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
	end)
	obj.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)
end
hookDrag(mainFrame)
hookDrag(minBtn)

UserInputService.InputChanged:Connect(function(input)
	if input == dragInput and dragging then
		local delta = input.Position - dragStart
		mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
	end
end)

local function refreshMinColor()
	if not isMinimized then return end
	local anyOn = magnetEnabled or autoEEnabled
	minBtn.BackgroundColor3 = anyOn and Color3.fromRGB(46, 160, 67) or Color3.fromRGB(45, 45, 52)
end

local function tapKeyE()
	pcall(function()
		VirtualInputManager:SendKeyEvent(true, Enum.KeyCode.E, false, game)
		task.wait(0.08)
		VirtualInputManager:SendKeyEvent(false, Enum.KeyCode.E, false, game)
	end)
end

local function evolveLoop()
	if eBusy then return end
	eBusy = true
	while autoEEnabled and screenGui.Parent do
		tapKeyE()
		task.wait(eCooldown)
	end
	eBusy = false
end

orbBtn.MouseButton1Click:Connect(function()
	magnetEnabled = not magnetEnabled
	if magnetEnabled then
		orbBtn.Text = "Orb: ON"
		orbBtn.BackgroundColor3 = Color3.fromRGB(46, 160, 67)
		orbBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	else
		orbBtn.Text = "Orb: OFF"
		orbBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
		orbBtn.TextColor3 = Color3.fromRGB(230, 230, 235)
	end
	refreshMinColor()
end)

evolveBtn.MouseButton1Click:Connect(function()
	autoEEnabled = not autoEEnabled
	if autoEEnabled then
		evolveBtn.Text = "Evolve: ON"
		evolveBtn.BackgroundColor3 = Color3.fromRGB(46, 160, 67)
		evolveBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
		task.spawn(evolveLoop)
	else
		evolveBtn.Text = "Evolve: OFF"
		evolveBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
		evolveBtn.TextColor3 = Color3.fromRGB(230, 230, 235)
	end
	refreshMinColor()
end)

minBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	orbBtn.Visible = not isMinimized
	evolveBtn.Visible = not isMinimized
	closeBtn.Visible = not isMinimized
	if isMinimized then
		mainFrame.Size = UDim2.new(0, 42, 0, 42)
		minBtn.Text = "+"
		refreshMinColor()
	else
		mainFrame.Size = UDim2.new(0, 294, 0, 42)
		minBtn.Text = "–"
		minBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
	end
end)

local function getTargetPart(item)
	if item:IsA("BasePart") then
		return item
	elseif item:IsA("Model") then
		return item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

local accum = 0
local heartbeatConn
heartbeatConn = RunService.Heartbeat:Connect(function(dt)
	if not magnetEnabled then return end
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
end)

closeBtn.MouseButton1Click:Connect(function()
	magnetEnabled = false
	autoEEnabled = false
	if heartbeatConn then
		heartbeatConn:Disconnect()
		heartbeatConn = nil
	end
	screenGui:Destroy()
end)
