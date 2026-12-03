-- IMCDevs Mod | Radial tool selector
-- Hold 1 to show the wheel. Aim at a segment and release 1 to equip it.
-- Only the approved sandbox utility tools are listed.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local gui = Instance.new("ScreenGui")
gui.Name = "IMCDevsRadialTools"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 90
gui.Enabled = false
gui.Parent = player:WaitForChild("PlayerGui")

local SAFE = {
    ["Physics Tool"] = true, ["Tool Gun"] = true, ["Weld Tool"] = true,
    ["Paint Tool"] = true, ["Camera"] = true, ["Flashlight"] = true,
}
local names, tools = {}, {}
local selected, opened = 0, false
local renderConnection

local dim = Instance.new("Frame")
dim.Size = UDim2.fromScale(1, 1)
dim.BackgroundColor3 = Color3.new(0, 0, 0)
dim.BackgroundTransparency = 0.5
dim.BorderSizePixel = 0
dim.Parent = gui

local wheel = Instance.new("Frame")
wheel.AnchorPoint = Vector2.new(0.5, 0.5)
wheel.Position = UDim2.fromScale(0.5, 0.5)
wheel.Size = UDim2.fromOffset(330, 330)
wheel.BackgroundColor3 = Color3.fromRGB(25, 31, 35)
wheel.BackgroundTransparency = 0.08
wheel.BorderSizePixel = 0
wheel.Parent = dim
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(1, 0)
round.Parent = wheel
local outline = Instance.new("UIStroke")
outline.Color = Color3.fromRGB(105, 150, 120)
outline.Thickness = 2
outline.Parent = wheel

local centerText = Instance.new("TextLabel")
centerText.AnchorPoint = Vector2.new(0.5, 0.5)
centerText.Position = UDim2.fromScale(0.5, 0.5)
centerText.Size = UDim2.fromOffset(140, 54)
centerText.BackgroundTransparency = 1
centerText.Font = Enum.Font.GothamBold
centerText.TextSize = 14
centerText.TextColor3 = Color3.fromRGB(240, 245, 240)
centerText.Text = "TOOL SELECT"
centerText.Parent = wheel

local slots = {}
for i = 1, 6 do
    local angle = math.rad(-90 + (i - 1) * 60)
    local button = Instance.new("TextLabel")
    button.AnchorPoint = Vector2.new(0.5, 0.5)
    button.Position = UDim2.new(0.5, math.cos(angle) * 116, 0.5, math.sin(angle) * 116)
    button.Size = UDim2.fromOffset(88, 62)
    button.BackgroundColor3 = Color3.fromRGB(48, 61, 55)
    button.BorderSizePixel = 0
    button.Font = Enum.Font.GothamBold
    button.TextSize = 11
    button.TextWrapped = true
    button.TextColor3 = Color3.fromRGB(240, 244, 240)
    button.Text = "EMPTY"
    button.Parent = wheel
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, 8)
    c.Parent = button
    local s = Instance.new("UIStroke")
    s.Color = Color3.fromRGB(90, 110, 98)
    s.Thickness = 1
    s.Parent = button
    slots[i] = {label = button, stroke = s}
end

local function refresh()
    tools = {}
    local seen = {}
    local function scan(container)
        if not container then return end
        for _, obj in ipairs(container:GetChildren()) do
            if obj:IsA("Tool") and SAFE[obj.Name] and not seen[obj] then
                seen[obj] = true
                table.insert(tools, obj)
            end
        end
    end
    scan(player:FindFirstChildOfClass("Backpack"))
    scan(player.Character)
    table.sort(tools, function(a, b) return a.Name:lower() < b.Name:lower() end)
    for i = 1, 6 do
        slots[i].label.Text = tools[i] and tools[i].Name or "EMPTY"
    end
end

local function chooseFromPointer()
    local pointer = UserInputService:GetMouseLocation()
    local center = Vector2.new(wheel.AbsolutePosition.X + wheel.AbsoluteSize.X / 2, wheel.AbsolutePosition.Y + wheel.AbsoluteSize.Y / 2)
    local delta = pointer - center
    if delta.Magnitude < 38 then
        selected = 0
    else
        local angle = math.deg(math.atan2(delta.Y, delta.X))
        selected = math.floor(((angle + 90 + 30) % 360) / 60) + 1
    end
    for i = 1, 6 do
        local active = i == selected
        slots[i].label.BackgroundColor3 = active and Color3.fromRGB(65, 132, 88) or Color3.fromRGB(48, 61, 55)
        slots[i].stroke.Thickness = active and 2 or 1
        slots[i].stroke.Color = active and Color3.fromRGB(190, 230, 190) or Color3.fromRGB(90, 110, 98)
    end
    centerText.Text = selected > 0 and (tools[selected] and tools[selected].Name or "EMPTY") or "TOOL SELECT"
end

local function openWheel()
    if opened then return end
    opened = true
    selected = 0
    refresh()
    gui.Enabled = true
    renderConnection = RunService.RenderStepped:Connect(chooseFromPointer)
end

local function closeWheel(equip)
    if not opened then return end
    opened = false
    gui.Enabled = false
    if renderConnection then renderConnection:Disconnect(); renderConnection = nil end
    local tool = equip and tools[selected]
    local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if tool and tool.Parent and humanoid then
        if tool.Parent == player.Character then humanoid:UnequipTools() else humanoid:EquipTool(tool) end
    end
end

UserInputService.InputBegan:Connect(function(input, processed)
    if input.KeyCode == Enum.KeyCode.One and not processed then openWheel() end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.One then closeWheel(true) end
end)
UserInputService.WindowFocusReleased:Connect(function() closeWheel(false) end)
player.CharacterAdded:Connect(function() closeWheel(false) end)
