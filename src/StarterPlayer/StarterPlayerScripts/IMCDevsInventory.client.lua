-- IMCDevs Mod | Custom Railside-inspired inventory
-- Place in StarterPlayer > StarterPlayerScripts.
-- Uses standard Roblox Tool instances in Backpack/Character; no external assets required.

local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Hide Roblox's default hotbar so only the custom inventory is visible.
task.spawn(function()
    for _ = 1, 12 do
        local ok = pcall(function()
            StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
        end)
        if ok then break end
        task.wait(0.5)
    end
end)

local HOTBAR_SIZE = 6
local hotbarItems = {}
local selectedTool = nil
local selectedSlot = 1
local inventoryOpen = false
local toolConnections = {}
local refreshQueued = false

local function getCharacter()
    return player.Character
end

local function getHumanoid()
    local character = getCharacter()
    return character and character:FindFirstChildOfClass("Humanoid")
end

local function isSafeInventoryTool(tool)
    -- Only show harmless sandbox/building utilities. Other Tool types are intentionally excluded.
    local category = tool:GetAttribute("InventoryCategory")
    if category == "Building" or category == "Utility" or category == "Food" or category == "Cosmetic" then
        return true
    end
    local safeNames = {
        ["Physics Tool"] = true,
        ["Tool Gun"] = true,
        ["Weld Tool"] = true,
        ["Paint Tool"] = true,
        ["Camera"] = true,
        ["Flashlight"] = true,
    }
    return safeNames[tool.Name] == true
end

local function getTools()
    local result, seen = {}, {}
    local backpack = player:FindFirstChildOfClass("Backpack")
    local character = getCharacter()
    local function collect(container)
        if not container then return end
        for _, child in ipairs(container:GetChildren()) do
            if child:IsA("Tool") and isSafeInventoryTool(child) and not seen[child] then
                seen[child] = true
                table.insert(result, child)
            end
        end
    end
    collect(backpack)
    collect(character)
    table.sort(result, function(a, b)
        return string.lower(a.Name) < string.lower(b.Name)
    end)
    return result
end

local function isEquipped(tool)
    return tool and tool.Parent == getCharacter()
end

local gui = Instance.new("ScreenGui")
gui.Name = "IMCDevsInventory"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.DisplayOrder = 40
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = playerGui

local function make(className, props, parent)
    local object = Instance.new(className)
    for key, value in pairs(props) do object[key] = value end
    object.Parent = parent
    return object
end

local function corner(parent, radius)
    make("UICorner", {CornerRadius = UDim.new(0, radius or 6)}, parent)
end

local function stroke(parent, color, thickness)
    make("UIStroke", {Color = color or Color3.fromRGB(85, 100, 105), Thickness = thickness or 1}, parent)
end

local function styleButton(button, active)
    button.BackgroundColor3 = active and Color3.fromRGB(73, 126, 103) or Color3.fromRGB(42, 51, 57)
    button.TextColor3 = Color3.fromRGB(238, 242, 238)
end

-- Bottom hotbar
local hotbar = make("Frame", {
    Name = "Hotbar",
    AnchorPoint = Vector2.new(0.5, 1),
    Position = UDim2.new(0.5, 0, 1, -18),
    Size = UDim2.fromOffset(420, 64),
    BackgroundColor3 = Color3.fromRGB(22, 28, 32),
    BackgroundTransparency = 0.08,
    BorderSizePixel = 0,
}, gui)
corner(hotbar, 9)
stroke(hotbar, Color3.fromRGB(88, 111, 105), 1)

local hotbarLayout = make("UIListLayout", {
    FillDirection = Enum.FillDirection.Horizontal,
    HorizontalAlignment = Enum.HorizontalAlignment.Center,
    VerticalAlignment = Enum.VerticalAlignment.Center,
    Padding = UDim.new(0, 5),
}, hotbar)

local hotbarButtons = {}
for i = 1, HOTBAR_SIZE do
    local slot = make("TextButton", {
        Name = "Slot" .. i,
        Size = UDim2.fromOffset(59, 52),
        BackgroundColor3 = Color3.fromRGB(42, 51, 57),
        BorderSizePixel = 0,
        Text = "",
        AutoButtonColor = true,
    }, hotbar)
    corner(slot, 6)
    stroke(slot, Color3.fromRGB(91, 103, 105), 1)

    make("TextLabel", {
        Name = "Number",
        Position = UDim2.fromOffset(4, 2),
        Size = UDim2.fromOffset(15, 14),
        BackgroundTransparency = 1,
        Text = tostring(i),
        TextColor3 = Color3.fromRGB(190, 205, 196),
        Font = Enum.Font.GothamBold,
        TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, slot)

    local icon = make("ImageLabel", {
        Name = "Icon",
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.48, 0),
        Size = UDim2.fromOffset(29, 29),
        BackgroundTransparency = 1,
        Image = "",
        ScaleType = Enum.ScaleType.Fit,
    }, slot)

    local name = make("TextLabel", {
        Name = "ItemName",
        AnchorPoint = Vector2.new(0.5, 1),
        Position = UDim2.new(0.5, 0, 1, -2),
        Size = UDim2.new(1, -4, 0, 13),
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = Color3.fromRGB(235, 239, 235),
        Font = Enum.Font.Gotham,
        TextSize = 9,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, slot)

    slot.Activated:Connect(function()
        selectedSlot = i
        local tool = hotbarItems[i]
        if tool and tool.Parent then
            local humanoid = getHumanoid()
            if humanoid then
                if isEquipped(tool) then humanoid:UnequipTools()
                else humanoid:EquipTool(tool) end
            end
        elseif inventoryOpen then
            -- Selecting an empty slot lets the next inventory item be assigned there.
            selectedTool = nil
        end
        task.defer(function() end)
    end)

    hotbarButtons[i] = {button = slot, icon = icon, name = name}
end

local openButton = make("TextButton", {
    Name = "BagButton",
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -16, 1, -20),
    Size = UDim2.fromOffset(78, 48),
    BackgroundColor3 = Color3.fromRGB(42, 74, 62),
    BorderSizePixel = 0,
    Text = "BAG  [TAB]",
    TextColor3 = Color3.fromRGB(245, 248, 244),
    Font = Enum.Font.GothamBold,
    TextSize = 12,
}, gui)
corner(openButton, 8)
stroke(openButton, Color3.fromRGB(100, 145, 119), 1)

-- Main backpack window
local panel = make("Frame", {
    Name = "InventoryWindow",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.48),
    Size = UDim2.fromOffset(590, 390),
    BackgroundColor3 = Color3.fromRGB(24, 31, 35),
    BorderSizePixel = 0,
    Visible = false,
}, gui)
corner(panel, 10)
stroke(panel, Color3.fromRGB(92, 120, 108), 1)

local header = make("Frame", {
    Size = UDim2.new(1, 0, 0, 48),
    BackgroundColor3 = Color3.fromRGB(39, 62, 55),
    BorderSizePixel = 0,
}, panel)
corner(header, 10)
make("Frame", {
    Position = UDim2.new(0, 0, 1, -10),
    Size = UDim2.new(1, 0, 0, 10),
    BackgroundColor3 = Color3.fromRGB(39, 62, 55),
    BorderSizePixel = 0,
}, header)

make("TextLabel", {
    Position = UDim2.fromOffset(16, 0),
    Size = UDim2.new(1, -70, 1, 0),
    BackgroundTransparency = 1,
    Text = "BACKPACK  /  INVENTORY",
    TextColor3 = Color3.fromRGB(245, 248, 243),
    Font = Enum.Font.GothamBold,
    TextSize = 17,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)

local closeButton = make("TextButton", {
    AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -9, 0.5, 0),
    Size = UDim2.fromOffset(30, 30),
    BackgroundColor3 = Color3.fromRGB(89, 61, 58),
    BorderSizePixel = 0,
    Text = "X",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.GothamBold,
    TextSize = 14,
}, header)
corner(closeButton, 5)

local search = make("TextBox", {
    Position = UDim2.fromOffset(14, 60),
    Size = UDim2.new(1, -28, 0, 34),
    BackgroundColor3 = Color3.fromRGB(39, 47, 52),
    BorderColor3 = Color3.fromRGB(72, 88, 86),
    ClearTextOnFocus = false,
    PlaceholderText = "Search items...",
    PlaceholderColor3 = Color3.fromRGB(155, 165, 160),
    Text = "",
    TextColor3 = Color3.fromRGB(240, 242, 239),
    Font = Enum.Font.Gotham,
    TextSize = 13,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)
corner(search, 6)

local list = make("ScrollingFrame", {
    Name = "ItemGrid",
    Position = UDim2.fromOffset(14, 105),
    Size = UDim2.new(1, -28, 1, -164),
    BackgroundColor3 = Color3.fromRGB(31, 39, 43),
    BorderSizePixel = 0,
    ScrollBarThickness = 6,
    ScrollBarImageColor3 = Color3.fromRGB(112, 143, 127),
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, panel)
corner(list, 6)

local grid = make("UIGridLayout", {
    CellSize = UDim2.fromOffset(88, 82),
    CellPadding = UDim2.fromOffset(7, 7),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, list)
make("UIPadding", {
    PaddingTop = UDim.new(0, 9),
    PaddingLeft = UDim.new(0, 9),
    PaddingRight = UDim.new(0, 9),
    PaddingBottom = UDim.new(0, 9),
}, list)

local footer = make("TextLabel", {
    Position = UDim2.new(0, 14, 1, -49),
    Size = UDim2.new(1, -28, 0, 38),
    BackgroundTransparency = 1,
    Text = "Select an item to equip it. Click a hotbar slot, then an item to assign it.",
    TextColor3 = Color3.fromRGB(171, 184, 176),
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local function toggleInventory(force)
    inventoryOpen = force == nil and not inventoryOpen or force
    panel.Visible = inventoryOpen
end

openButton.Activated:Connect(function() toggleInventory() end)
closeButton.Activated:Connect(function() toggleInventory(false) end)

local function updateHotbar()
    for i = 1, HOTBAR_SIZE do
        local ui = hotbarButtons[i]
        local tool = hotbarItems[i]
        local active = tool and isEquipped(tool)
        ui.button.BackgroundColor3 = active and Color3.fromRGB(62, 119, 87) or Color3.fromRGB(42, 51, 57)
        ui.icon.Image = tool and tool.TextureId or ""
        ui.name.Text = tool and tool.Name or "EMPTY"
        ui.name.TextColor3 = tool and Color3.fromRGB(235, 239, 235) or Color3.fromRGB(125, 137, 132)
        if tool and not tool.Parent then hotbarItems[i] = nil end
    end
end

local function assignToSlot(tool, slot)
    if not tool or not tool.Parent then return end
    for i = 1, HOTBAR_SIZE do
        if hotbarItems[i] == tool then hotbarItems[i] = nil end
    end
    local previous = hotbarItems[slot]
    hotbarItems[slot] = tool
    if previous and previous ~= tool then
        for i = 1, HOTBAR_SIZE do
            if not hotbarItems[i] then
                hotbarItems[i] = previous
                break
            end
        end
    end
    selectedSlot = slot
    updateHotbar()
end

local function clearItemCards()
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("GuiObject") and child ~= grid then child:Destroy() end
    end
end

local function renderInventory()
    clearItemCards()
    local tools = getTools()
    local query = string.lower(search.Text)
    local shown = 0

    for _, tool in ipairs(tools) do
        if query == "" or string.find(string.lower(tool.Name), query, 1, true) then
            shown += 1
            local card = make("TextButton", {
                Name = "Item_" .. tool.Name,
                LayoutOrder = shown,
                BackgroundColor3 = selectedTool == tool and Color3.fromRGB(60, 103, 81) or Color3.fromRGB(49, 59, 63),
                BorderSizePixel = 0,
                Text = "",
                AutoButtonColor = true,
            }, list)
            corner(card, 6)
            stroke(card, selectedTool == tool and Color3.fromRGB(125, 183, 139) or Color3.fromRGB(76, 91, 91), 1)

            local image = make("ImageLabel", {
                AnchorPoint = Vector2.new(0.5, 0),
                Position = UDim2.new(0.5, 0, 0, 7),
                Size = UDim2.fromOffset(38, 38),
                BackgroundTransparency = 1,
                Image = tool.TextureId,
                ScaleType = Enum.ScaleType.Fit,
            }, card)

            if tool.TextureId == "" then
                make("TextLabel", {
                    AnchorPoint = Vector2.new(0.5, 0),
                    Position = UDim2.new(0.5, 0, 0, 9),
                    Size = UDim2.fromOffset(36, 32),
                    BackgroundTransparency = 1,
                    Text = "ITEM",
                    TextColor3 = Color3.fromRGB(208, 218, 210),
                    Font = Enum.Font.GothamBold,
                    TextSize = 10,
                }, card)
            end

            make("TextLabel", {
                AnchorPoint = Vector2.new(0.5, 1),
                Position = UDim2.new(0.5, 0, 1, -5),
                Size = UDim2.new(1, -8, 0, 23),
                BackgroundTransparency = 1,
                Text = tool.Name,
                TextColor3 = Color3.fromRGB(235, 239, 235),
                Font = Enum.Font.Gotham,
                TextSize = 10,
                TextWrapped = true,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, card)

            card.Activated:Connect(function()
                selectedTool = tool
                if hotbarItems[selectedSlot] == nil then
                    assignToSlot(tool, selectedSlot)
                    footer.Text = tool.Name .. " assigned to hotbar slot " .. tostring(selectedSlot) .. "."
                else
                    local humanoid = getHumanoid()
                    if humanoid then
                        if isEquipped(tool) then humanoid:UnequipTools()
                        else humanoid:EquipTool(tool) end
                    end
                    footer.Text = tool.Name .. (isEquipped(tool) and " equipped." or " selected.")
                end
                renderInventory()
                updateHotbar()
            end)
        end
    end

    if shown == 0 then
        make("TextLabel", {
            Size = UDim2.new(1, -10, 0, 60),
            BackgroundTransparency = 1,
            Text = #tools == 0 and "Your backpack is empty." or "No items match your search.",
            TextColor3 = Color3.fromRGB(165, 178, 169),
            Font = Enum.Font.Gotham,
            TextSize = 13,
        }, list)
    end

    footer.Text = string.format("%d item(s)  •  Click an item to equip; choose an empty hotbar slot to assign it.", #tools)
end

local function queueRefresh()
    if refreshQueued then return end
    refreshQueued = true
    task.defer(function()
        task.wait(0.08)
        refreshQueued = false
        local tools = getTools()
        for i = 1, HOTBAR_SIZE do
            if hotbarItems[i] and not table.find(tools, hotbarItems[i]) then
                hotbarItems[i] = nil
            end
        end
        for _, tool in ipairs(tools) do
            local assigned = false
            for i = 1, HOTBAR_SIZE do
                if hotbarItems[i] == tool then assigned = true break end
            end
            if not assigned then
                for i = 1, HOTBAR_SIZE do
                    if not hotbarItems[i] then hotbarItems[i] = tool break end
                end
            end
        end
        updateHotbar()
        if inventoryOpen then renderInventory() end
    end)
end

search:GetPropertyChangedSignal("Text"):Connect(renderInventory)

local function watchContainer(container)
    if not container then return end
    if toolConnections[container] then
        for _, connection in ipairs(toolConnections[container]) do connection:Disconnect() end
    end
    toolConnections[container] = {
        container.ChildAdded:Connect(queueRefresh),
        container.ChildRemoved:Connect(queueRefresh),
    }
end

local function bindCharacter(character)
    watchContainer(character)
    local backpack = player:WaitForChild("Backpack")
    watchContainer(backpack)
    queueRefresh()
end

player.CharacterAdded:Connect(bindCharacter)
if getCharacter() then bindCharacter(getCharacter()) else
    watchContainer(player:WaitForChild("Backpack"))
end

local keyCodes = {
    Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three,
    Enum.KeyCode.Four, Enum.KeyCode.Five, Enum.KeyCode.Six,
}
UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.Tab or input.KeyCode == Enum.KeyCode.B then
        toggleInventory()
        return
    end
    if input.KeyCode == Enum.KeyCode.Escape and inventoryOpen then
        toggleInventory(false)
        return
    end
    for i, keyCode in ipairs(keyCodes) do
        if input.KeyCode == keyCode then
            local tool = hotbarItems[i]
            local humanoid = getHumanoid()
            if tool and tool.Parent and humanoid then
                if isEquipped(tool) then humanoid:UnequipTools()
                else humanoid:EquipTool(tool) end
                updateHotbar()
            end
            break
        end
    end
end)

-- Keep the panel usable on phones and narrow windows.
local function resize()
    local camera = workspace.CurrentCamera
    if not camera then return end
    local viewport = camera.ViewportSize
    if viewport.X < 650 then
        panel.Size = UDim2.new(1, -20, 0, math.min(390, viewport.Y - 150))
        hotbar.Size = UDim2.fromOffset(math.min(420, viewport.X - 105), 64)
        for _, ui in ipairs(hotbarButtons) do
            ui.button.Size = UDim2.fromOffset(math.max(42, math.floor((hotbar.AbsoluteSize.X - 42) / HOTBAR_SIZE)), 52)
        end
        grid.CellSize = UDim2.fromOffset(76, 78)
    else
        panel.Size = UDim2.fromOffset(590, 390)
        hotbar.Size = UDim2.fromOffset(420, 64)
        grid.CellSize = UDim2.fromOffset(88, 82)
    end
end

if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
end
resize()
queueRefresh()
