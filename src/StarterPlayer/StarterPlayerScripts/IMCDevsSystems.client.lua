-- IMCDevs Mod | Tickets and Christmas cosmetics shop
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("IMCDevsSystemsRemotes")
local getProducts = remotes:WaitForChild("GetShopProducts")
local shopNotice = remotes:WaitForChild("ShopNotice")
local getCosmetics = remotes:WaitForChild("GetChristmasCosmetics")
local cosmeticAction = remotes:WaitForChild("ChristmasCosmeticAction")

local gui = Instance.new("ScreenGui")
gui.Name = "IMCDevsTicketsUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 30
gui.Parent = player:WaitForChild("PlayerGui")

local function make(className, properties, parent)
    local object = Instance.new(className)
    for key, value in pairs(properties) do object[key] = value end
    object.Parent = parent
    return object
end

local panel = make("Frame", {
    Name = "TicketsPanel",
    AnchorPoint = Vector2.new(1, 0),
    Position = UDim2.new(1, -16, 0, 16),
    Size = UDim2.fromOffset(230, 48),
    BackgroundColor3 = Color3.fromRGB(195, 195, 195),
    BorderColor3 = Color3.fromRGB(35, 35, 35),
    BorderSizePixel = 2,
}, gui)

local balance = make("TextLabel", {
    Position = UDim2.fromOffset(8, 5),
    Size = UDim2.fromOffset(108, 36),
    BackgroundTransparency = 1,
    Text = "Tickets: ...",
    TextColor3 = Color3.fromRGB(25, 25, 25),
    Font = Enum.Font.Legacy,
    TextSize = 17,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local shopButton = make("TextButton", {
    Position = UDim2.fromOffset(120, 6),
    Size = UDim2.fromOffset(102, 34),
    Text = "CHRISTMAS SHOP",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    BackgroundColor3 = Color3.fromRGB(35, 105, 65),
    BorderColor3 = Color3.fromRGB(20, 65, 40),
    Font = Enum.Font.Legacy,
    TextSize = 13,
}, panel)

local notice = make("TextLabel", {
    AnchorPoint = Vector2.new(0.5, 0),
    Position = UDim2.new(0.5, 0, 0, 74),
    Size = UDim2.fromOffset(500, 42),
    BackgroundColor3 = Color3.fromRGB(45, 45, 45),
    BackgroundTransparency = 0.1,
    BorderSizePixel = 0,
    Text = "",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.Legacy,
    TextSize = 17,
    Visible = false,
}, gui)

local shop = make("Frame", {
    Name = "ShopWindow",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(430, 390),
    BackgroundColor3 = Color3.fromRGB(195, 195, 195),
    BorderColor3 = Color3.fromRGB(30, 30, 30),
    BorderSizePixel = 2,
    Visible = false,
}, gui)

make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 38),
    BackgroundColor3 = Color3.fromRGB(35, 105, 65),
    BorderSizePixel = 0,
    Text = "IMCDEVS WINTER SHOP",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.Legacy,
    TextSize = 21,
}, shop)

local close = make("TextButton", {
    Position = UDim2.new(1, -33, 0, 4),
    Size = UDim2.fromOffset(27, 28),
    Text = "X",
    BackgroundColor3 = Color3.fromRGB(190, 65, 65),
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.Legacy,
    TextSize = 18,
}, shop)

local tabs = make("Frame", {
    Position = UDim2.fromOffset(10, 45),
    Size = UDim2.new(1, -20, 0, 34),
    BackgroundTransparency = 1,
}, shop)

local ticketsTab = make("TextButton", {
    Size = UDim2.new(0.5, -3, 1, 0),
    Text = "GET TICKETS",
    BackgroundColor3 = Color3.fromRGB(65, 95, 145),
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.Legacy,
    TextSize = 16,
}, tabs)

local skinsTab = make("TextButton", {
    Position = UDim2.new(0.5, 3, 0, 0),
    Size = UDim2.new(0.5, -3, 1, 0),
    Text = "CHRISTMAS SKINS",
    BackgroundColor3 = Color3.fromRGB(45, 125, 75),
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.Legacy,
    TextSize = 16,
}, tabs)

local content = make("ScrollingFrame", {
    Name = "ShopContent",
    Position = UDim2.fromOffset(10, 87),
    Size = UDim2.new(1, -20, 1, -98),
    BackgroundColor3 = Color3.fromRGB(225, 225, 225),
    BorderColor3 = Color3.fromRGB(90, 90, 90),
    BorderSizePixel = 1,
    ScrollBarThickness = 8,
    CanvasSize = UDim2.fromOffset(0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, shop)

local layout = make("UIListLayout", {
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, content)

make("UIPadding", {
    PaddingTop = UDim.new(0, 8),
    PaddingBottom = UDim.new(0, 8),
    PaddingLeft = UDim.new(0, 8),
    PaddingRight = UDim.new(0, 8),
}, content)

local products = {}
local activeTab = "skins"
local currentOwned = {}
local currentEquipped = nil
local catalog = {}

local function clearContent()
    for _, child in ipairs(content:GetChildren()) do
        if child:IsA("GuiObject") and child ~= layout then child:Destroy() end
    end
end

local function showMessage(message)
    notice.Text = tostring(message)
    notice.Visible = true
    task.delay(4, function()
        if notice.Text == tostring(message) then notice.Visible = false end
    end)
end

local function renderTickets()
    clearContent()
    if #products == 0 then
        make("TextLabel", {
            Size = UDim2.new(1, -8, 0, 100),
            BackgroundTransparency = 1,
            Text = "Ticket packs will appear here after the game owner adds Developer Product IDs.",
            TextWrapped = true,
            TextColor3 = Color3.fromRGB(35, 35, 35),
            Font = Enum.Font.Legacy,
            TextSize = 17,
        }, content)
        return
    end
    for index, product in ipairs(products) do
        local button = make("TextButton", {
            LayoutOrder = index,
            Size = UDim2.new(1, -8, 0, 42),
            Text = tostring(product.Tickets) .. " Tickets",
            TextColor3 = Color3.fromRGB(20, 20, 20),
            BackgroundColor3 = Color3.fromRGB(235, 235, 235),
            BorderColor3 = Color3.fromRGB(80, 80, 80),
            Font = Enum.Font.Legacy,
            TextSize = 17,
        }, content)
        button.MouseButton1Click:Connect(function()
            MarketplaceService:PromptProductPurchase(player, product.ProductId)
        end)
    end
end

local function renderSkins()
    clearContent()
    if #catalog == 0 then
        make("TextLabel", {
            Size = UDim2.new(1, -8, 0, 80),
            BackgroundTransparency = 1,
            Text = "Loading Christmas skins...",
            TextColor3 = Color3.fromRGB(35, 35, 35),
            Font = Enum.Font.Legacy,
            TextSize = 17,
        }, content)
        return
    end

    for index, item in ipairs(catalog) do
        local card = make("Frame", {
            LayoutOrder = index,
            Size = UDim2.new(1, -8, 0, 83),
            BackgroundColor3 = Color3.fromRGB(240, 240, 240),
            BorderColor3 = Color3.fromRGB(105, 105, 105),
            BorderSizePixel = 1,
        }, content)

        make("TextLabel", {
            Position = UDim2.fromOffset(8, 5),
            Size = UDim2.new(1, -125, 0, 24),
            BackgroundTransparency = 1,
            Text = item.Name .. "  |  " .. tostring(item.Price) .. " Tickets",
            TextColor3 = Color3.fromRGB(25, 25, 25),
            Font = Enum.Font.Legacy,
            TextSize = 17,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, card)

        make("TextLabel", {
            Position = UDim2.fromOffset(8, 31),
            Size = UDim2.new(1, -125, 0, 44),
            BackgroundTransparency = 1,
            Text = item.Description,
            TextColor3 = Color3.fromRGB(65, 65, 65),
            Font = Enum.Font.Legacy,
            TextSize = 14,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
        }, card)

        local owned = currentOwned[item.Id] == true
        local equipped = currentEquipped == item.Id
        local action = owned and (equipped and "Equipped" or "WEAR") or "BUY"
        local button = make("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -8, 0.5, 0),
            Size = UDim2.fromOffset(105, 38),
            Text = action,
            TextColor3 = Color3.new(1, 1, 1),
            BackgroundColor3 = equipped and Color3.fromRGB(90, 90, 90)
                or (owned and Color3.fromRGB(45, 105, 65) or Color3.fromRGB(45, 95, 150)),
            BorderColor3 = Color3.fromRGB(30, 30, 30),
            Font = Enum.Font.Legacy,
            TextSize = 15,
            AutoButtonColor = not equipped,
        }, card)

        if not equipped then
            button.MouseButton1Click:Connect(function()
                button.Active = false
                local ok, success, message = pcall(function()
                    return cosmeticAction:InvokeServer(owned and "Equip" or "Buy", item.Id)
                end)
                if ok and success then
                    showMessage(message)
                    local refreshOk, ready, newCatalog, newOwned, newEquipped = pcall(function()
                        return getCosmetics:InvokeServer()
                    end)
                    if refreshOk and ready then
                        catalog, currentOwned, currentEquipped = newCatalog, newOwned, newEquipped
                        renderSkins()
                    end
                else
                    showMessage(ok and message or "Shop request failed.")
                    button.Active = true
                end
            end)
        end
    end

    if currentEquipped then
        local removeButton = make("TextButton", {
            LayoutOrder = 100,
            Size = UDim2.new(1, -8, 0, 36),
            Text = "REMOVE CURRENT SKIN",
            TextColor3 = Color3.new(1, 1, 1),
            BackgroundColor3 = Color3.fromRGB(125, 65, 65),
            BorderColor3 = Color3.fromRGB(55, 30, 30),
            Font = Enum.Font.Legacy,
            TextSize = 15,
        }, content)
        removeButton.MouseButton1Click:Connect(function()
            local ok, success, message = pcall(function()
                return cosmeticAction:InvokeServer("Unequip", currentEquipped)
            end)
            showMessage(ok and message or "Could not remove skin.")
            if ok and success then
                local ready, newCatalog, newOwned, newEquipped = getCosmetics:InvokeServer()
                if ready then
                    catalog, currentOwned, currentEquipped = newCatalog, newOwned, newEquipped
                    renderSkins()
                end
            end
        end)
    end
end

local function refreshCosmetics()
    local ok, ready, newCatalog, newOwned, newEquipped = pcall(function()
        return getCosmetics:InvokeServer()
    end)
    if ok and ready then
        catalog, currentOwned, currentEquipped = newCatalog, newOwned, newEquipped
        return true
    end
    return false
end

local function setTab(tab)
    activeTab = tab
    if tab == "skins" and #catalog == 0 then refreshCosmetics() end
    ticketsTab.BackgroundColor3 = tab == "tickets" and Color3.fromRGB(35, 75, 130) or Color3.fromRGB(65, 95, 145)
    skinsTab.BackgroundColor3 = tab == "skins" and Color3.fromRGB(25, 100, 55) or Color3.fromRGB(45, 125, 75)
    if tab == "tickets" then renderTickets() else renderSkins() end
end

ticketsTab.MouseButton1Click:Connect(function() setTab("tickets") end)
skinsTab.MouseButton1Click:Connect(function() setTab("skins") end)
close.MouseButton1Click:Connect(function() shop.Visible = false end)

local productOk, productResult = pcall(function() return getProducts:InvokeServer() end)
if productOk and type(productResult) == "table" then products = productResult end

local cosmeticOk, ready, skinCatalog, owned, equipped = pcall(function()
    return getCosmetics:InvokeServer()
end)
if cosmeticOk and ready then
    catalog = skinCatalog
    currentOwned = owned
    currentEquipped = equipped
end

shopButton.MouseButton1Click:Connect(function()
    shop.Visible = not shop.Visible
    if shop.Visible then
        refreshCosmetics()
        setTab("skins")
    end
end)

local function bindTickets()
    local stats = player:WaitForChild("leaderstats", 30)
    local value = stats and stats:WaitForChild("Tickets", 30)
    if not value then
        balance.Text = "Tickets: 0"
        return
    end
    local function update()
        balance.Text = "Tickets: " .. tostring(value.Value)
    end
    update()
    value:GetPropertyChangedSignal("Value"):Connect(update)
end
task.spawn(bindTickets)

local noticeId = 0
shopNotice.OnClientEvent:Connect(function(message)
    noticeId += 1
    local thisNotice = noticeId
    notice.Text = tostring(message)
    notice.Visible = true
    task.delay(4, function()
        if noticeId == thisNotice then notice.Visible = false end
    end)
end)

local announcement = ReplicatedStorage:WaitForChild("IMCDevsAnnouncement", 10)
if announcement then
    announcement.OnClientEvent:Connect(function(message)
        noticeId += 1
        local thisNotice = noticeId
        notice.Text = tostring(message)
        notice.Visible = true
        task.delay(6, function()
            if noticeId == thisNotice then notice.Visible = false end
        end)
    end)
end
