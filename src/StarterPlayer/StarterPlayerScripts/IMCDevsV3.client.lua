--!strict
-- IMCDevs Mod 3.0 | Client UI + Tool Gun controls
-- Classic 2008-2012 Roblox visual language: grey windows, blue title bars, Legacy font.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local remote = ReplicatedStorage:WaitForChild("IMCDevsRemotes"):WaitForChild("ModAction") :: RemoteFunction

local gui = Instance.new("ScreenGui")
gui.Name = "IMCDevsClassicUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.Parent = player:WaitForChild("PlayerGui")

local function make(className: string, props: {[string]: any}, parent: Instance): Instance
    local object = Instance.new(className)
    for key, value in pairs(props) do (object :: any)[key] = value end
    object.Parent = parent
    return object
end

local function button(parent: Instance, caption: string, position: UDim2, size: UDim2, callback: () -> ())
    local item = make("TextButton", {
        Text = caption, Position = position, Size = size,
        Font = Enum.Font.Legacy, TextSize = 16,
        TextColor3 = Color3.fromRGB(20, 20, 20),
        BackgroundColor3 = Color3.fromRGB(195, 195, 195),
        BorderColor3 = Color3.fromRGB(70, 70, 70),
        AutoButtonColor = true,
    }, parent) :: TextButton
    item.MouseButton1Click:Connect(callback)
    return item
end

local panel = make("Frame", {
    Name = "MainWindow", Size = UDim2.fromOffset(520, 430),
    Position = UDim2.new(0.5, -260, 0.5, -215),
    BackgroundColor3 = Color3.fromRGB(205, 205, 205),
    BorderColor3 = Color3.fromRGB(35, 35, 35), BorderSizePixel = 2,
    Visible = false,
}, gui) :: Frame

make("Frame", {Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Color3.fromRGB(35, 85, 145), BorderSizePixel = 0}, panel)
make("TextLabel", {
    BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -20, 0, 34),
    Text = "IMCDevs ModMaker 3.0", Font = Enum.Font.Legacy, TextSize = 21,
    TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local status = make("TextLabel", {
    Position = UDim2.fromOffset(12, 393), Size = UDim2.new(1, -24, 0, 25),
    BackgroundTransparency = 1, Text = "Welcome! Press F6 to open or close this window.",
    Font = Enum.Font.Legacy, TextSize = 14, TextColor3 = Color3.fromRGB(30, 70, 30),
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel) :: TextLabel

local pages: {[string]: Frame} = {}
local pageNames = {"BUILD", "TOOL GUN", "DUMMIES", "RULES"}
for index, pageName in ipairs(pageNames) do
    button(panel, pageName, UDim2.fromOffset(12 + (index - 1) * 124, 43), UDim2.fromOffset(118, 30), function()
        for name, page in pairs(pages) do page.Visible = name == pageName end
    end)
    local page = make("Frame", {
        Name = pageName, Position = UDim2.fromOffset(12, 82),
        Size = UDim2.fromOffset(496, 300), BackgroundTransparency = 1,
        Visible = index == 1,
    }, panel) :: Frame
    pages[pageName] = page
end

local selectedShape = "Block"
local selectedColor = "Blue"
local buildPage = pages.BUILD
make("TextLabel", {
    BackgroundTransparency = 1, Size = UDim2.fromOffset(480, 25),
    Text = "SELECT A CLASSIC PART", Font = Enum.Font.Legacy, TextSize = 17,
    TextColor3 = Color3.fromRGB(25, 25, 25), TextXAlignment = Enum.TextXAlignment.Left,
}, buildPage)
local shapes = {"Block", "BigBlock", "LongBlock", "Pillar", "Ball", "Wedge", "FlatPlate"}
for i, shape in ipairs(shapes) do
    button(buildPage, shape, UDim2.fromOffset(((i - 1) % 4) * 122, 34 + math.floor((i - 1) / 4) * 38), UDim2.fromOffset(116, 32), function()
        selectedShape = shape
        status.Text = "Selected shape: " .. shape
    end)
end
make("TextLabel", {
    Position = UDim2.fromOffset(0, 115), Size = UDim2.fromOffset(480, 24),
    BackgroundTransparency = 1, Text = "COLOR", Font = Enum.Font.Legacy, TextSize = 17,
    TextColor3 = Color3.fromRGB(25, 25, 25), TextXAlignment = Enum.TextXAlignment.Left,
}, buildPage)
local colors = {"Blue", "Red", "Green", "Yellow", "Purple", "Orange", "White", "Black"}
for i, color in ipairs(colors) do
    button(buildPage, color, UDim2.fromOffset(((i - 1) % 4) * 122, 142 + math.floor((i - 1) / 4) * 36), UDim2.fromOffset(116, 30), function()
        selectedColor = color
        status.Text = "Selected color: " .. color
    end)
end
button(buildPage, "CREATE PART", UDim2.fromOffset(0, 225), UDim2.fromOffset(235, 38), function()
    local ok, message = remote:InvokeServer("SpawnProp", selectedShape, selectedColor)
    status.Text = tostring(message or ok)
end)
button(buildPage, "CLEAR MY BUILD", UDim2.fromOffset(245, 225), UDim2.fromOffset(235, 38), function()
    local ok, message = remote:InvokeServer("ClearMyProps")
    status.Text = tostring(message or ok)
end)

local activeTool = "OFF"
local toolPage = pages["TOOL GUN"]
make("TextLabel", {
    BackgroundTransparency = 1, Size = UDim2.fromOffset(480, 40),
    Text = "TOOL GUN  |  Select a mode, then click one of your own parts.",
    TextWrapped = true, Font = Enum.Font.Legacy, TextSize = 17, TextColor3 = Color3.fromRGB(25, 25, 25),
}, toolPage)
local modes = {"OFF", "MOVE", "ROTATE", "DELETE", "FREEZE", "DUPLICATE"}
for i, mode in ipairs(modes) do
    button(toolPage, mode, UDim2.fromOffset(((i - 1) % 3) * 160, 54 + math.floor((i - 1) / 3) * 42), UDim2.fromOffset(152, 34), function()
        activeTool = mode
        status.Text = "Tool Gun mode: " .. mode .. ". Click a part in the world."
    end)
end
make("TextLabel", {
    Position = UDim2.fromOffset(0, 155), Size = UDim2.fromOffset(480, 80),
    BackgroundTransparency = 1,
    Text = "Move places the selected part at the point you click. Rotate turns it 90 degrees. You can only edit parts you created.",
    TextWrapped = true, Font = Enum.Font.Legacy, TextSize = 16, TextColor3 = Color3.fromRGB(40, 40, 40),
}, toolPage)

local dummyPage = pages.DUMMIES
make("TextLabel", {
    BackgroundTransparency = 1, Size = UDim2.fromOffset(480, 48),
    Text = "Create classic R6 mannequins for posing and building. Maximum: 8 per player.",
    TextWrapped = true, Font = Enum.Font.Legacy, TextSize = 17, TextColor3 = Color3.fromRGB(25, 25, 25),
}, dummyPage)
button(dummyPage, "SPAWN R6 MANNEQUIN", UDim2.fromOffset(0, 65), UDim2.fromOffset(240, 38), function()
    local ok, message = remote:InvokeServer("SpawnDummy")
    status.Text = tostring(message or ok)
end)

local rulesPage = pages.RULES
make("TextLabel", {
    BackgroundTransparency = 1, Size = UDim2.fromOffset(480, 285),
    Text = "IMCDEVS COMMUNITY RULES\n\n1. Be respectful. No bullying, hate, threats or harassment.\n2. Do not share personal information.\n3. No scams, spam, exploit scripts or attempts to crash servers.\n4. Use only appropriate names and builds.\n5. Do not bypass Roblox chat or safety filters.\n6. Report problems using Roblox's built-in Report option.\n\nThis game uses Roblox's standard filtered chat. Moderators should review reports through Roblox tools.",
    TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
    Font = Enum.Font.Legacy, TextSize = 17, TextColor3 = Color3.fromRGB(25, 25, 25),
}, rulesPage)

local clickBusy = false
mouse.Button1Down:Connect(function()
    if not panel.Visible or activeTool == "OFF" or clickBusy then return end
    local target = mouse.Target
    if not target then return end
    clickBusy = true
    local ok, message
    if activeTool == "MOVE" then
        ok, message = remote:InvokeServer("Move", target, mouse.Hit.Position + Vector3.new(0, target.Size.Y / 2, 0))
    else
        ok, message = remote:InvokeServer(activeTool:sub(1, 1) .. activeTool:sub(2):lower(), target)
    end
    status.Text = tostring(message or ok)
    task.wait(0.2)
    clickBusy = false
end)

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.F6 then
        panel.Visible = not panel.Visible
    elseif input.KeyCode == Enum.KeyCode.Escape then
        panel.Visible = false
    end
end)
