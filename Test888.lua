local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local existingGui = playerGui:FindFirstChild("OrbMagnetUI")
if existingGui then
	existingGui:Destroy()
end

-- ตั้งค่าหลัก (ปรับระยะรอบตัวได้ตรงนี้)
local magnetEnabled = false
local isMinimized = false
local scanRadius = 45      -- ระยะรอบตัวที่เช็ก (studs) ลองเริ่มที่ 30-60 ก่อน
local pullOffset = Vector3.new(0, -1.5, 0) -- ดึงมาไว้ระดับลำตัว/เท้า ไม่ให้ทับหัว
local maxPerTick = 20      -- จำกัดจำนวนชิ้นต่อรอบ กันตัวละครกระตุก

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "OrbMagnetUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 196, 0, 42)
mainFrame.Position = UDim2.new(0.5, -98, 0.16, 0)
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

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.new(0, 114, 0, 28)
toggleBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
toggleBtn.Text = "Orb: OFF"
toggleBtn.TextColor3 = Color3.fromRGB(220, 220, 220)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 13
toggleBtn.LayoutOrder = 1
toggleBtn.Parent = mainFrame
Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(0, 6)

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 28, 0, 28)
minBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
minBtn.Text = "–"
minBtn.TextColor3 = Color3.fromRGB(220, 220, 220)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 15
minBtn.LayoutOrder = 2
minBtn.Parent = mainFrame
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 6)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 28, 0, 28)
closeBtn.BackgroundColor3 = Color3.fromRGB(190, 50, 50)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 13
closeBtn.LayoutOrder = 3
closeBtn.Parent = mainFrame
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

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

toggleBtn.MouseButton1Click:Connect(function()
	magnetEnabled = not magnetEnabled
	if magnetEnabled then
		toggleBtn.Text = "Orb: ON"
		toggleBtn.BackgroundColor3 = Color3.fromRGB(46, 160, 67)
		toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	else
		toggleBtn.Text = "Orb: OFF"
		toggleBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
		toggleBtn.TextColor3 = Color3.fromRGB(220, 220, 220)
	end
end)

minBtn.MouseButton1Click:Connect(function()
	isMinimized = not isMinimized
	toggleBtn.Visible = not isMinimized
	closeBtn.Visible = not isMinimized
	if isMinimized then
		mainFrame.Size = UDim2.new(0, 42, 0, 42)
		minBtn.Text = "+"
		minBtn.BackgroundColor3 = magnetEnabled and Color3.fromRGB(46, 160, 67) or Color3.fromRGB(45, 45, 52)
	else
		mainFrame.Size = UDim2.new(0, 196, 0, 42)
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
	if heartbeatConn then
		heartbeatConn:Disconnect()
		heartbeatConn = nil
	end
	screenGui:Destroy()
end)
