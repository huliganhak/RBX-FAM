local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ลบ UI เก่าออกก่อนหากรันซ้ำ
local existingGui = playerGui:FindFirstChild("CompactSpeedUI")
if existingGui then
    existingGui:Destroy()
end

-- ตั้งค่าเริ่มต้น
local speedEnabled = false
local isMinimized = false
local targetSpeed = 30

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CompactSpeedUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- กรอบหลัก (แถวเดียวกะทัดรัด)
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 276, 0, 42)
mainFrame.Position = UDim2.new(0.5, -138, 0.1, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(28, 28, 32)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 8)
mainCorner.Parent = mainFrame

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(55, 55, 62)
stroke.Thickness = 1
stroke.Parent = mainFrame

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.Padding = UDim.new(0, 6)
layout.Parent = mainFrame

-- 1. ช่องกรอกตัวเลข Speed
local speedInput = Instance.new("TextBox")
speedInput.Name = "SpeedInput"
speedInput.Size = UDim2.new(0, 68, 0, 28)
speedInput.BackgroundColor3 = Color3.fromRGB(38, 38, 44)
speedInput.Text = tostring(targetSpeed)
speedInput.PlaceholderText = "Speed"
speedInput.TextColor3 = Color3.fromRGB(255, 255, 255)
speedInput.Font = Enum.Font.GothamSemibold
speedInput.TextSize = 13
speedInput.ClearTextOnFocus = false
speedInput.LayoutOrder = 1
speedInput.Parent = mainFrame

local inputCorner = Instance.new("UICorner")
inputCorner.CornerRadius = UDim.new(0, 6)
inputCorner.Parent = speedInput

-- 2. ปุ่ม Toggle เปิด/ปิด Speed
local toggleBtn = Instance.new("TextButton")
toggleBtn.Name = "SpeedToggle"
toggleBtn.Size = UDim2.new(0, 118, 0, 28)
toggleBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
toggleBtn.Text = "Speed: OFF"
toggleBtn.TextColor3 = Color3.fromRGB(220, 220, 220)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 13
toggleBtn.LayoutOrder = 2
toggleBtn.Parent = mainFrame

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 6)
toggleCorner.Parent = toggleBtn

-- 3. ปุ่ม Toggle ย่อ/ขยาย UI (– / +)
local minBtn = Instance.new("TextButton")
minBtn.Name = "MinimizeToggle"
minBtn.Size = UDim2.new(0, 28, 0, 28)
minBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
minBtn.Text = "–"
minBtn.TextColor3 = Color3.fromRGB(220, 220, 220)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 15
minBtn.LayoutOrder = 3
minBtn.Parent = mainFrame

local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 6)
minCorner.Parent = minBtn

-- 4. ปุ่ม X ปิดจริง
local closeBtn = Instance.new("TextButton")
closeBtn.Name = "CloseButton"
closeBtn.Size = UDim2.new(0, 28, 0, 28)
closeBtn.BackgroundColor3 = Color3.fromRGB(190, 50, 50)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 13
closeBtn.LayoutOrder = 4
closeBtn.Parent = mainFrame

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 6)
closeCorner.Parent = closeBtn

-- ระบบลากหน้าต่าง (ลากได้ทั้งตอนเปิดเต็มและตอนย่อเล็ก)
local dragging, dragInput, dragStart, startPos
local function enableDrag(guiObj)
    guiObj.InputBegan:Connect(function(input)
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
    guiObj.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
end

enableDrag(mainFrame)
enableDrag(minBtn)

UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

-- อัปเดตสถานะปุ่ม Speed
local function updateSpeedUI()
    if speedEnabled then
        toggleBtn.Text = "Speed: ON"
        toggleBtn.BackgroundColor3 = Color3.fromRGB(46, 160, 67)
        toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    else
        toggleBtn.Text = "Speed: OFF"
        toggleBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
        toggleBtn.TextColor3 = Color3.fromRGB(220, 220, 220)
    end
end

toggleBtn.MouseButton1Click:Connect(function()
    speedEnabled = not speedEnabled
    updateSpeedUI()
end)

speedInput.FocusLost:Connect(function()
    local num = tonumber(speedInput.Text)
    if num and num > 0 then
        targetSpeed = num
    else
        speedInput.Text = tostring(targetSpeed)
    end
end)

-- ระบบย่อ/ขยาย UI ให้เหลือปุ่มเล็ก
minBtn.MouseButton1Click:Connect(function()
    isMinimized = not isMinimized
    speedInput.Visible = not isMinimized
    toggleBtn.Visible = not isMinimized
    closeBtn.Visible = not isMinimized

    if isMinimized then
        mainFrame.Size = UDim2.new(0, 42, 0, 42)
        minBtn.Text = "+"
        minBtn.BackgroundColor3 = speedEnabled and Color3.fromRGB(46, 160, 67) or Color3.fromRGB(45, 45, 52)
    else
        mainFrame.Size = UDim2.new(0, 276, 0, 42)
        minBtn.Text = "–"
        minBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
    end
end)

-- ลูป CFrame Speed
local heartbeatConn
heartbeatConn = RunService.Heartbeat:Connect(function(dt)
    if not speedEnabled then return end

    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")

    if hum and root and hum.MoveDirection.Magnitude > 0 then
        local moveDelta = hum.MoveDirection * (targetSpeed * dt)
        root.CFrame = root.CFrame + moveDelta
    end
end)

-- ระบบปุ่ม X ปิดจริงและล้างการทำงานทั้งหมด
closeBtn.MouseButton1Click:Connect(function()
    speedEnabled = false
    if heartbeatConn then
        heartbeatConn:Disconnect()
        heartbeatConn = nil
    end
    screenGui:Destroy()
end)
