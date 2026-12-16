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
local targetSpeed = 50
local defaultSpeed = 16

-- สร้าง ScreenGui
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "CompactSpeedUI"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- กรอบหลัก (Compact & Space-Efficient)
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, 230, 0, 42)
mainFrame.Position = UDim2.new(0.5, -115, 0.1, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(28, 28, 32)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 8)
mainCorner.Parent = mainFrame

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(55, 55, 62)
stroke.Thickness = 1
stroke.Parent = mainFrame

-- จัดเรียงแนวนอนให้อยู่แถวเดียวกัน
local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Horizontal
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Center
layout.Padding = UDim.new(0, 8)
layout.Parent = mainFrame

-- ปุ่ม Toggle เปิด/ปิด Speed
local toggleBtn = Instance.new("TextButton")
toggleBtn.Name = "SpeedToggle"
toggleBtn.Size = UDim2.new(0, 120, 0, 28)
toggleBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
toggleBtn.Text = "Speed: OFF"
toggleBtn.TextColor3 = Color3.fromRGB(220, 220, 220)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.TextSize = 13
toggleBtn.Parent = mainFrame

local toggleCorner = Instance.new("UICorner")
toggleCorner.CornerRadius = UDim.new(0, 6)
toggleCorner.Parent = toggleBtn

-- ช่องกรอกตัวเลข Speed
local speedInput = Instance.new("TextBox")
speedInput.Name = "SpeedInput"
speedInput.Size = UDim2.new(0, 80, 0, 28)
speedInput.BackgroundColor3 = Color3.fromRGB(38, 38, 44)
speedInput.Text = tostring(targetSpeed)
speedInput.PlaceholderText = "Speed"
speedInput.TextColor3 = Color3.fromRGB(255, 255, 255)
speedInput.Font = Enum.Font.GothamSemibold
speedInput.TextSize = 13
speedInput.ClearTextOnFocus = false
speedInput.Parent = mainFrame

local inputCorner = Instance.new("UICorner")
inputCorner.CornerRadius = UDim.new(0, 6)
inputCorner.Parent = speedInput

-- ระบบลากหน้าต่าง (รองรับทั้ง PC และมือถือ)
local dragging, dragInput, dragStart, startPos
mainFrame.InputBegan:Connect(function(input)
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

mainFrame.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        dragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if input == dragInput and dragging then
        local delta = input.Position - dragStart
        mainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

-- ฟังก์ชันอัปเดตสถานะปุ่มและตัวเลข
local function updateUI()
    if speedEnabled then
        toggleBtn.Text = "Speed: ON"
        toggleBtn.BackgroundColor3 = Color3.fromRGB(46, 160, 67)
        toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
    else
        toggleBtn.Text = "Speed: OFF"
        toggleBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 52)
        toggleBtn.TextColor3 = Color3.fromRGB(220, 220, 220)
        
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.WalkSpeed = defaultSpeed
        end
    end
end

toggleBtn.MouseButton1Click:Connect(function()
    speedEnabled = not speedEnabled
    updateUI()
end)

speedInput.FocusLost:Connect(function()
    local num = tonumber(speedInput.Text)
    if num and num > 0 then
        targetSpeed = num
    else
        speedInput.Text = tostring(targetSpeed)
    end
end)

-- บังคับค่า WalkSpeed ต่อเนื่องตอนเปิดใช้งาน (กันเกมรีเซ็ตค่า)
RunService.Heartbeat:Connect(function()
    if speedEnabled then
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.WalkSpeed ~= targetSpeed then
            hum.WalkSpeed = targetSpeed
        end
    end
end)