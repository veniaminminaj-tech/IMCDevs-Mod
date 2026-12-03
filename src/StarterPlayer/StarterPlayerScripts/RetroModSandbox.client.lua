-- Retro Mod spawn menu + Physics Gun controls
-- Press S while the original Tool Gun is equipped. Works only in suburban/baseplate.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local mapName = string.lower(tostring(Workspace:GetAttribute("RetroModMap") or ""))
if mapName ~= "suburban" and mapName ~= "baseplate" then return end

local remote = ReplicatedStorage:WaitForChild("RetroModSandboxRemote")
local getCatalog = ReplicatedStorage:WaitForChild("RetroModGetCatalog")
local mouse = player:GetMouse()

local function make(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties) do object[key] = value end
    object.Parent = parent
    return object
end

local gui = make("ScreenGui", {Name = "RetroModSpawnMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 120, Enabled = false}, player:WaitForChild("PlayerGui"))
local shade = make("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, BorderSizePixel = 0}, gui)
local window = make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(640, 490), BackgroundColor3 = Color3.fromRGB(190, 190, 190), BorderColor3 = Color3.fromRGB(35, 35, 35), BorderSizePixel = 2}, shade)
make("Frame", {Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = Color3.fromRGB(35, 75, 125), BorderSizePixel = 0}, window)
make("TextLabel", {Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -60, 0, 38), BackgroundTransparency = 1, Text = "RETRO MOD  |  SPAWN MENU", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Legacy, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left}, window)
local close = make("TextButton", {AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -5, 0, 5), Size = UDim2.fromOffset(28, 28), BackgroundColor3 = Color3.fromRGB(175, 55, 50), BorderColor3 = Color3.fromRGB(45, 25, 25), Text = "X", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Legacy, TextSize = 18}, window)
make("TextLabel", {Position = UDim2.fromOffset(14, 44), Size = UDim2.new(1, -28, 0, 22), BackgroundTransparency = 1, Text = "Original Tools assets and character models. House assets are excluded.", TextColor3 = Color3.fromRGB(30, 30, 30), Font = Enum.Font.Legacy, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Left}, window)

local assetsTab = make("TextButton", {Position = UDim2.fromOffset(14, 72), Size = UDim2.fromOffset(145, 32), BackgroundColor3 = Color3.fromRGB(55, 105, 165), BorderColor3 = Color3.fromRGB(40, 40, 40), Text = "ASSETS", TextColor3 = Color3.new(1, 1, 1), Font = Enum.Font.Legacy, TextSize = 16}, window)
local charactersTab = make("TextButton", {Position = UDim2.fromOffset(167, 72), Size = UDim2.fromOffset(145, 32), BackgroundColor3 = Color3.fromRGB(225, 225, 225), BorderColor3 = Color3.fromRGB(70, 70, 70), Text = "CHARACTERS", TextColor3 = Color3.fromRGB(25, 25, 25), Font = Enum.Font.Legacy, TextSize = 16}, window)
local search = make("TextBox", {Position = UDim2.fromOffset(14, 112), Size = UDim2.new(1, -28, 0, 32), BackgroundColor3 = Color3.fromRGB(245, 245, 245), BorderColor3 = Color3.fromRGB(80, 80, 80), PlaceholderText = "Search...", Text = "", TextColor3 = Color3.fromRGB(25, 25, 25), Font = Enum.Font.Legacy, TextSize = 16, ClearTextOnFocus = false}, window)
local list = make("ScrollingFrame", {Position = UDim2.fromOffset(14, 153), Size = UDim2.new(1, -28, 1, -198), BackgroundColor3 = Color3.fromRGB(215, 215, 215), BorderColor3 = Color3.fromRGB(90, 90, 90), ScrollBarThickness = 10, CanvasSize = UDim2.fromOffset(0, 0)}, window)
local grid = make("UIGridLayout", {CellSize = UDim2.fromOffset(190, 38), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder}, list)
local status = make("TextLabel", {Position = UDim2.new(0, 14, 1, -36), Size = UDim2.new(1, -28, 0, 25), BackgroundTransparency = 1, Text = "Equip Tool Gun and press S. Physics Gun grabs movable objects.", TextColor3 = Color3.fromRGB(30, 70, 40), Font = Enum.Font.Legacy, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left}, window)

local catalog = {assets = {}, characters = {}}
local activeTab = "assets"
local function refreshCanvas()
    list.CanvasSize = UDim2.fromOffset(0, grid.AbsoluteContentSize.Y + 10)
end
grid:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(refreshCanvas)

local function renderList()
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    local source = catalog[activeTab] or {}
    local filter = string.lower(search.Text)
    local order = 0
    for _, item in ipairs(source) do
        if filter == "" or string.find(string.lower(item.name), filter, 1, true) then
            order += 1
            local label = item.name .. (activeTab == "assets" and ("  [" .. item.kind .. "]") or "")
            local button = make("TextButton", {LayoutOrder = order, BackgroundColor3 = Color3.fromRGB(235, 235, 235), BorderColor3 = Color3.fromRGB(75, 75, 75), Text = label, TextColor3 = Color3.fromRGB(25, 25, 25), Font = Enum.Font.Legacy, TextSize = 14, TextTruncate = Enum.TextTruncate.AtEnd}, list)
            button.MouseButton1Click:Connect(function()
                if activeTab == "assets" then
                    remote:FireServer("Spawn", item.id)
                    status.Text = "Spawning asset: " .. item.name
                else
                    remote:FireServer("SpawnCharacter", item.id)
                    status.Text = "Spawning character: " .. item.name
                end
            end)
        end
    end
    task.defer(refreshCanvas)
    if order == 0 then
        status.Text = activeTab == "assets" and "No matching assets." or "No character models found in Players."
    end
end

local function setTab(tab)
    activeTab = tab
    assetsTab.BackgroundColor3 = tab == "assets" and Color3.fromRGB(55, 105, 165) or Color3.fromRGB(225, 225, 225)
    assetsTab.TextColor3 = tab == "assets" and Color3.new(1, 1, 1) or Color3.fromRGB(25, 25, 25)
    charactersTab.BackgroundColor3 = tab == "characters" and Color3.fromRGB(55, 105, 165) or Color3.fromRGB(225, 225, 225)
    charactersTab.TextColor3 = tab == "characters" and Color3.new(1, 1, 1) or Color3.fromRGB(25, 25, 25)
    renderList()
end
assetsTab.MouseButton1Click:Connect(function() setTab("assets") end)
charactersTab.MouseButton1Click:Connect(function() setTab("characters") end)
search:GetPropertyChangedSignal("Text"):Connect(renderList)

local ok, result = pcall(function() return getCatalog:InvokeServer() end)
if ok and type(result) == "table" then
    catalog.assets = type(result.assets) == "table" and result.assets or {}
    catalog.characters = type(result.characters) == "table" and result.characters or {}
    renderList()
else
    status.Text = "Could not load lists. Check ServerStorage.Tools and ServerStorage.Players."
end

local function setMenu(open)
    gui.Enabled = open
    if open then status.Text = "Choose an asset or character. Press S or X to close." end
end
close.MouseButton1Click:Connect(function() setMenu(false) end)

local currentToolGun, currentPhysicsGun
local physicsHeld = false
local moveConnection
local lastMove = 0
local function stopPhysics()
    if not physicsHeld then return end
    physicsHeld = false
    if moveConnection then moveConnection:Disconnect(); moveConnection = nil end
    remote:FireServer("PhysicsDrop")
end

local function bindTool(tool)
    if not tool:IsA("Tool") then return end
    if tool:GetAttribute("RetroModToolRole") == "ToolGun" then
        tool.Equipped:Connect(function() currentToolGun = tool end)
        tool.Unequipped:Connect(function()
            if currentToolGun == tool then currentToolGun = nil; setMenu(false) end
        end)
    elseif tool:GetAttribute("RetroModToolRole") == "PhysicsGun" then
        tool.Equipped:Connect(function() currentPhysicsGun = tool end)
        tool.Unequipped:Connect(function()
            if currentPhysicsGun == tool then currentPhysicsGun = nil; stopPhysics() end
        end)
        tool.Activated:Connect(function()
            if not currentPhysicsGun or gui.Enabled then return end
            if physicsHeld then stopPhysics(); return end
            local target = mouse.Target
            if not target then return end
            physicsHeld = true
            remote:FireServer("PhysicsGrab", target)
            moveConnection = RunService.RenderStepped:Connect(function()
                if not physicsHeld then return end
                if os.clock() - lastMove < 0.05 then return end
                lastMove = os.clock()
                local camera = Workspace.CurrentCamera
                if camera then
                    local hit = mouse.Hit.Position
                    local direction = hit - camera.CFrame.Position
                    if direction.Magnitude > 0.1 then
                        local goal = camera.CFrame.Position + direction.Unit * math.min(direction.Magnitude, 40)
                        remote:FireServer("PhysicsMove", goal)
                    end
                end
            end)
        end)
    end
end

local function watch(container)
    for _, item in ipairs(container:GetChildren()) do bindTool(item) end
    container.ChildAdded:Connect(bindTool)
end
local backpack = player:WaitForChild("Backpack")
watch(backpack)
if player.Character then watch(player.Character) end
player.CharacterAdded:Connect(function(character)
    stopPhysics()
    setMenu(false)
    currentToolGun = nil
    currentPhysicsGun = nil
    watch(character)
end)

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.S and currentToolGun and currentToolGun.Parent == player.Character then
        setMenu(not gui.Enabled)
    elseif input.KeyCode == Enum.KeyCode.Escape then
        setMenu(false)
        stopPhysics()
    end
end)

remote.OnClientEvent:Connect(function(kind, message, success)
    if kind == "Notice" then
        status.Text = tostring(message or "")
        status.TextColor3 = success and Color3.fromRGB(25, 90, 35) or Color3.fromRGB(150, 35, 35)
    end
end)
