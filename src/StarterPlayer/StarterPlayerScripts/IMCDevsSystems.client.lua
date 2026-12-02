-- IMCDevs Mod 3.2 | Tickets HUD and donation shop
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("IMCDevsSystemsRemotes")
local getProducts = remotes:WaitForChild("GetShopProducts")
local shopNotice = remotes:WaitForChild("ShopNotice")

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
    Size = UDim2.fromOffset(220, 48),
    BackgroundColor3 = Color3.fromRGB(195, 195, 195),
    BorderColor3 = Color3.fromRGB(35, 35, 35),
    BorderSizePixel = 2,
}, gui)

local balance = make("TextLabel", {
    Position = UDim2.fromOffset(8, 5),
    Size = UDim2.fromOffset(112, 36),
    BackgroundTransparency = 1,
    Text = "Tickets: ...",
    TextColor3 = Color3.fromRGB(25, 25, 25),
    Font = Enum.Font.Legacy,
    TextSize = 17,
    TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local shopButton = make("TextButton", {
    Position = UDim2.fromOffset(124, 6),
    Size = UDim2.fromOffset(88, 34),
    Text = "GET TICKETS",
    TextColor3 = Color3.fromRGB(255, 255, 255),
    BackgroundColor3 = Color3.fromRGB(35, 85, 145),
    BorderColor3 = Color3.fromRGB(25, 45, 70),
    Font = Enum.Font.Legacy,
    TextSize = 14,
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
    Size = UDim2.fromOffset(340, 270),
    BackgroundColor3 = Color3.fromRGB(195, 195, 195),
    BorderColor3 = Color3.fromRGB(30, 30, 30),
    BorderSizePixel = 2,
    Visible = false,
}, gui)

make("TextLabel", {
    Size = UDim2.new(1, 0, 0, 36),
    BackgroundColor3 = Color3.fromRGB(35, 85, 145),
    BorderSizePixel = 0,
    Text = "IMCDEVS TICKET SHOP",
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.Legacy,
    TextSize = 20,
}, shop)

local close = make("TextButton", {
    Position = UDim2.new(1, -32, 0, 3),
    Size = UDim2.fromOffset(27, 28),
    Text = "X",
    BackgroundColor3 = Color3.fromRGB(200, 80, 80),
    TextColor3 = Color3.new(1, 1, 1),
    Font = Enum.Font.Legacy,
    TextSize = 18,
}, shop)
close.MouseButton1Click:Connect(function() shop.Visible = false end)

local products = {}
local ok, result = pcall(function() return getProducts:InvokeServer() end)
if ok and type(result) == "table" then products = result end

if #products == 0 then
    make("TextLabel", {
        Position = UDim2.fromOffset(15, 55),
        Size = UDim2.new(1, -30, 0, 150),
        BackgroundTransparency = 1,
        Text = "Ticket purchases will appear here.\nThe game owner must add Developer Product IDs\nin IMCDevsSystems.server.lua first.",
        TextWrapped = true,
        TextColor3 = Color3.fromRGB(35, 35, 35),
        Font = Enum.Font.Legacy,
        TextSize = 17,
    }, shop)
else
    for index, product in ipairs(products) do
        local button = make("TextButton", {
            Position = UDim2.fromOffset(18, 48 + (index - 1) * 44),
            Size = UDim2.new(1, -36, 0, 36),
            Text = tostring(product.Tickets) .. " Tickets",
            TextColor3 = Color3.fromRGB(20, 20, 20),
            BackgroundColor3 = Color3.fromRGB(220, 220, 220),
            BorderColor3 = Color3.fromRGB(80, 80, 80),
            Font = Enum.Font.Legacy,
            TextSize = 17,
        }, shop)
        button.MouseButton1Click:Connect(function()
            MarketplaceService:PromptProductPurchase(player, product.ProductId)
        end)
    end
end

shopButton.MouseButton1Click:Connect(function()
    shop.Visible = not shop.Visible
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

-- Show global admin announcements in the same classic-style notification bar.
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
