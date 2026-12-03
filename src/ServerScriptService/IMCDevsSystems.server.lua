-- IMCDevs Mod 3.2 | Tickets, admin tools and cross-server meetups
-- Place this Script in ServerScriptService. Keep the normal Roblox chat filtering enabled.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local MessagingService = game:GetService("MessagingService")
local TeleportService = game:GetService("TeleportService")
local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local CONFIG = {
    -- Add extra admin UserIds here. The experience's user-owner is also an admin.
    AdminUserIds = {},
    -- Replace these example keys with your real Developer Product IDs and ticket rewards.
    -- Example: [1234567890] = 250,
    TicketProducts = {},
    MaxMeetupPlayers = 25,
    MeetupCooldown = 90,
    TicketSaveInterval = 60,
}

local ticketStore = DataStoreService:GetDataStore("IMCDevs_Tickets_v1")
local playtimeStore = DataStoreService:GetOrderedDataStore("IMCDevs_TotalPlaytime_v1")
local meetupCounts = MemoryStoreService:GetHashMap("IMCDevs_25Tome_Counts_v1")
local transferRecords = MemoryStoreService:GetHashMap("IMCDevs_25Tome_Returns_v1")
local MEETUP_TOPIC = "IMCDevs_25Tome_Request_v1"

local remotes = ReplicatedStorage:FindFirstChild("IMCDevsSystemsRemotes") or Instance.new("Folder")
remotes.Name = "IMCDevsSystemsRemotes"
remotes.Parent = ReplicatedStorage

local function getRemote(className, name)
    local item = remotes:FindFirstChild(name)
    if item and item.ClassName == className then return item end
    if item then item:Destroy() end
    item = Instance.new(className)
    item.Name = name
    item.Parent = remotes
    return item
end

local GetShopProducts = getRemote("RemoteFunction", "GetShopProducts")
local ShopNotice = getRemote("RemoteEvent", "ShopNotice")
local Announcement = getRemote("RemoteEvent", "IMCDevsAnnouncement")

local function isAdmin(player)
    if game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId then
        return true
    end
    return table.find(CONFIG.AdminUserIds, player.UserId) ~= nil
end

local function getTicketsValue(player)
    local stats = player:FindFirstChild("leaderstats")
    local value = stats and stats:FindFirstChild("Tickets")
    if value and value:IsA("IntValue") then return value end
    return nil
end

local function setTickets(player, amount)
    local value = getTicketsValue(player)
    if not value then return false end
    value.Value = math.max(0, math.floor(amount))
    return true
end

local function saveTickets(player)
    local value = getTicketsValue(player)
    if not value then return end
    local ok, err = pcall(function()
        ticketStore:SetAsync(tostring(player.UserId), value.Value)
    end)
    if not ok then
        warn("[IMCDevs Tickets] Save failed for " .. player.Name .. ": " .. tostring(err))
    end
end

local function loadPlayerData(player)
    local leaderstats = Instance.new("Folder")
    leaderstats.Name = "leaderstats"
    leaderstats.Parent = player

    local tickets = Instance.new("IntValue")
    tickets.Name = "Tickets"
    tickets.Value = 0
    tickets.Parent = leaderstats

    local ok, saved = pcall(function()
        return ticketStore:GetAsync(tostring(player.UserId))
    end)
    if ok and type(saved) == "number" then
        tickets.Value = math.max(0, math.floor(saved))
    elseif not ok then
        warn("[IMCDevs Tickets] Load failed for " .. player.Name .. ": " .. tostring(saved))
    end
    player:SetAttribute("IMCDevsTicketsLoaded", true)
end

Players.PlayerAdded:Connect(loadPlayerData)
for _, player in ipairs(Players:GetPlayers()) do
    if not player:FindFirstChild("leaderstats") then loadPlayerData(player) end
end

Players.PlayerRemoving:Connect(saveTickets)

task.spawn(function()
    while true do
        task.wait(CONFIG.TicketSaveInterval)
        for _, player in ipairs(Players:GetPlayers()) do
            saveTickets(player)
        end
    end
end)

GetShopProducts.OnServerInvoke = function()
    local products = {}
    for productId, reward in pairs(CONFIG.TicketProducts) do
        table.insert(products, {ProductId = productId, Tickets = reward})
    end
    table.sort(products, function(a, b) return a.Tickets < b.Tickets end)
    return products
end

MarketplaceService.ProcessReceipt = function(receiptInfo)
    local reward = CONFIG.TicketProducts[receiptInfo.ProductId]
    if not reward then
        warn("[IMCDevs Shop] Product ID is not configured: " .. tostring(receiptInfo.ProductId))
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
    if not player then
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    local success, err = pcall(function()
        ticketStore:UpdateAsync(tostring(player.UserId), function(oldBalance)
            return math.max(0, tonumber(oldBalance) or 0) + reward
        end)
    end)
    if not success then
        warn("[IMCDevs Shop] Receipt could not be saved: " .. tostring(err))
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end

    local current = getTicketsValue(player)
    if current then current.Value += reward end
    ShopNotice:FireClient(player, "Purchase complete! +" .. tostring(reward) .. " Tickets")
    return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function findPlayer(name)
    if not name then return nil end
    local wanted = string.lower(name)
    for _, player in ipairs(Players:GetPlayers()) do
        if string.lower(player.Name) == wanted or string.lower(player.DisplayName) == wanted then
            return player
        end
    end
    for _, player in ipairs(Players:GetPlayers()) do
        if string.sub(string.lower(player.Name), 1, #wanted) == wanted then
            return player
        end
    end
    return nil
end

local function announce(message)
    Announcement:FireAllClients(message)
end

local function targetHumanoid(player)
    local character = player.Character
    return character, character and character:FindFirstChildOfClass("Humanoid"), character and character:FindFirstChild("HumanoidRootPart")
end

local jailedPositions = {}
local frozenStates = {}

local function makeJail(player)
    local character, humanoid, root = targetHumanoid(player)
    if not character or not root or jailedPositions[player.UserId] then return end
    jailedPositions[player.UserId] = root.CFrame

    local cell = Instance.new("Model")
    cell.Name = "AdminJail_" .. player.UserId
    local origin = root.Position
    local parts = {
        {Vector3.new(12, 1, 12), Vector3.new(0, -5, 0)},
        {Vector3.new(12, 1, 12), Vector3.new(0, 5, 0)},
        {Vector3.new(1, 10, 12), Vector3.new(-5.5, 0, 0)},
        {Vector3.new(1, 10, 12), Vector3.new(5.5, 0, 0)},
        {Vector3.new(12, 10, 1), Vector3.new(0, 0, -5.5)},
        {Vector3.new(12, 10, 1), Vector3.new(0, 0, 5.5)},
    }
    for index, data in ipairs(parts) do
        local wall = Instance.new("Part")
        wall.Name = "CellWall" .. index
        wall.Size = data[1]
        wall.CFrame = CFrame.new(origin + data[2])
        wall.Anchored = true
        wall.Transparency = 0.25
        wall.Color = Color3.fromRGB(90, 90, 90)
        wall.Parent = cell
    end
    cell.Parent = Workspace
    character:PivotTo(CFrame.new(origin + Vector3.new(0, 0, 0)))
    player:SetAttribute("IMCDevsJailed", true)
    Debris:AddItem(cell, 600)
end

local function releaseJail(player)
    local saved = jailedPositions[player.UserId]
    if saved and player.Character then
        player.Character:PivotTo(saved)
    end
    jailedPositions[player.UserId] = nil
    player:SetAttribute("IMCDevsJailed", false)
    local cell = Workspace:FindFirstChild("AdminJail_" .. player.UserId)
    if cell then cell:Destroy() end
end

local function runAdminCommand(admin, rawMessage)
    local message = string.gsub(rawMessage, "^%s+", "")
    local lower = string.lower(message)
    local words = {}
    for word in string.gmatch(message, "%S+") do table.insert(words, word) end
    local command = string.lower(words[1] or "")
    if string.sub(command, 1, 1) == ";" then command = string.sub(command, 2) end

    if command == "give" and string.lower(words[2] or "") == "tckets" then
        local target = findPlayer(words[3])
        local amount = tonumber(words[4])
        if not target or not amount or amount < 1 or amount > 1000000 or amount % 1 ~= 0 then
            ShopNotice:FireClient(admin, "Usage: ;give tckets username amount")
            return
        end
        local balance = getTicketsValue(target)
        if not balance then return end
        setTickets(target, balance.Value + amount)
        saveTickets(target)
        ShopNotice:FireClient(admin, "Gave " .. amount .. " Tickets to " .. target.Name)
        ShopNotice:FireClient(target, "You received " .. amount .. " Tickets!")
        return
    end

    if command == "announce" then
        local text = string.sub(message, #words[1] + 2)
        if text ~= "" then announce("[ADMIN] " .. text) end
        return
    end

    if command == "25tome" then
        local now = os.clock()
        local last = admin:GetAttribute("IMCDevsLast25Tome") or 0
        if now - last < CONFIG.MeetupCooldown then
            ShopNotice:FireClient(admin, "25tome cooldown: please wait.")
            return
        end
        admin:SetAttribute("IMCDevsLast25Tome", now)
        local requestId = game.JobId .. "_" .. tostring(admin.UserId) .. "_" .. tostring(math.floor(os.time()))
        local ok, err = pcall(function()
            MessagingService:PublishAsync(MEETUP_TOPIC, {
                RequestId = requestId,
                TargetJobId = game.JobId,
                PlaceId = game.PlaceId,
                AdminUserId = admin.UserId,
                Limit = CONFIG.MaxMeetupPlayers,
            })
        end)
        if ok then
            ShopNotice:FireClient(admin, "25tome sent. Up to 25 random players from other servers are being invited here.")
        else
            ShopNotice:FireClient(admin, "25tome failed: " .. tostring(err))
        end
        return
    end

    if command == "25back" then
        local sent, failed = 0, 0
        for _, target in ipairs(Players:GetPlayers()) do
            if target ~= admin then
                local ok, record = pcall(function()
                    return transferRecords:GetAsync(tostring(target.UserId))
                end)
                if ok and type(record) == "table" and record.ToJobId == game.JobId then
                    local options = Instance.new("TeleportOptions")
                    options.ServerInstanceId = record.FromJobId
                    local teleported, teleportError = pcall(function()
                        TeleportService:TeleportAsync(record.PlaceId or game.PlaceId, {target}, options)
                    end)
                    if teleported then
                        sent += 1
                        pcall(function() transferRecords:RemoveAsync(tostring(target.UserId)) end)
                    else
                        failed += 1
                        warn("[IMCDevs 25back] Return failed for " .. target.Name .. ": " .. tostring(teleportError))
                        local fallbackOk = pcall(function()
                            TeleportService:TeleportAsync(record.PlaceId or game.PlaceId, {target})
                        end)
                        if fallbackOk then
                            sent += 1
                            pcall(function() transferRecords:RemoveAsync(tostring(target.UserId)) end)
                        end
                    end
                end
            end
        end
        ShopNotice:FireClient(admin, "25back: return requests sent for " .. sent .. " player(s).")
        return
    end

    local target = findPlayer(words[2])
    if not target then
        ShopNotice:FireClient(admin, "Player not found. Use a username from this server.")
        return
    end
    local character, humanoid, root = targetHumanoid(target)

    if command == "speed" and humanoid then
        local amount = math.clamp(tonumber(words[3]) or 16, 0, 100)
        humanoid.WalkSpeed = amount
    elseif command == "jump" and humanoid then
        local amount = math.clamp(tonumber(words[3]) or 50, 0, 150)
        humanoid.UseJumpPower = true
        humanoid.JumpPower = amount
    elseif command == "freeze" and humanoid and root then
        frozenStates[target.UserId] = {WalkSpeed = humanoid.WalkSpeed, JumpPower = humanoid.JumpPower}
        humanoid.WalkSpeed = 0
        humanoid.JumpPower = 0
        root.Anchored = true
    elseif command == "unfreeze" and humanoid and root then
        root.Anchored = false
        local saved = frozenStates[target.UserId]
        humanoid.WalkSpeed = saved and saved.WalkSpeed or 16
        humanoid.JumpPower = saved and saved.JumpPower or 50
        frozenStates[target.UserId] = nil
    elseif command == "bring" and root then
        local _, _, adminRoot = targetHumanoid(admin)
        if adminRoot then character:PivotTo(adminRoot.CFrame * CFrame.new(0, 0, -5)) end
    elseif command == "goto" then
        local _, _, adminRoot = targetHumanoid(admin)
        if adminRoot and root then admin.Character:PivotTo(root.CFrame * CFrame.new(0, 0, -5)) end
    elseif command == "sit" and humanoid then
        humanoid.Sit = true
    elseif command == "explode" and root then
        local effect = Instance.new("Explosion")
        effect.Position = root.Position
        effect.BlastRadius = 0
        effect.BlastPressure = 0
        effect.DestroyJointRadiusPercent = 0
        effect.Parent = Workspace
        Debris:AddItem(effect, 2)
    elseif command == "jail" then
        makeJail(target)
    elseif command == "unjail" then
        releaseJail(target)
    elseif command == "respawn" then
        target:LoadCharacter()
    else
        ShopNotice:FireClient(admin, "Unknown command. Try ;help")
    end
end

local HELP_TEXT = ";speed player 40 | ;jump player 80 | ;freeze player | ;unfreeze player | ;bring player | ;goto player | ;sit player | ;explode player | ;jail player | ;unjail player | ;respawn player | ;announce message | ;25tome | ;25back | ;give tckets player 500"

local lastAdminCommand = {}
local function onPlayerChatted(player, message)
    if not isAdmin(player) then return end
    local first = string.lower((string.match(message, "^%s*(%S+)") or ""))
    if first == ";help" or first == "help" then
        ShopNotice:FireClient(player, HELP_TEXT)
        return
    end
    if string.sub(first, 1, 1) ~= ";" and first ~= "25tome" and first ~= "25back" then
        return
    end
    local now = os.clock()
    if now - (lastAdminCommand[player.UserId] or 0) < 0.2 then return end
    lastAdminCommand[player.UserId] = now
    runAdminCommand(player, message)
end

Players.PlayerAdded:Connect(function(player)
    player.Chatted:Connect(function(message) onPlayerChatted(player, message) end)
end)
for _, player in ipairs(Players:GetPlayers()) do
    player.Chatted:Connect(function(message) onPlayerChatted(player, message) end)
end

-- A server reacts to a 25tome request by randomly selecting its own players.
-- MemoryStore reserves the global 25 slots, so the total cannot exceed the requested limit.
local function reserveMeetupSlot(requestId, limit)
    local ok, result = pcall(function()
        return meetupCounts:UpdateAsync(requestId, function(old)
            old = type(old) == "table" and old or {Count = 0}
            if old.Count >= limit then
                return {Count = old.Count, Accepted = false}
            end
            return {Count = old.Count + 1, Accepted = true}
        end, 180)
    end)
    return ok and type(result) == "table" and result.Accepted == true
end

local function releaseMeetupSlots(requestId, count)
    pcall(function()
        meetupCounts:UpdateAsync(requestId, function(old)
            old = type(old) == "table" and old or {Count = 0}
            return {Count = math.max(0, old.Count - count), Accepted = false}
        end, 180)
    end)
end

local function handleMeetupRequest(data)
    if type(data) ~= "table" or data.TargetJobId == game.JobId or data.PlaceId ~= game.PlaceId then return end
    local limit = math.clamp(tonumber(data.Limit) or 25, 1, 25)
    local candidates = Players:GetPlayers()
    for index = #candidates, 2, -1 do
        local swap = math.random(index)
        candidates[index], candidates[swap] = candidates[swap], candidates[index]
    end

    local selected = {}
    for _, candidate in ipairs(candidates) do
        if #selected >= limit then break end
        if candidate.UserId ~= data.AdminUserId and reserveMeetupSlot(data.RequestId, limit) then
            table.insert(selected, candidate)
        end
    end
    if #selected == 0 then return end

    for _, candidate in ipairs(selected) do
        pcall(function()
            transferRecords:SetAsync(tostring(candidate.UserId), {
                FromJobId = game.JobId,
                ToJobId = data.TargetJobId,
                PlaceId = game.PlaceId,
                RequestId = data.RequestId,
            }, 1800)
        end)
    end

    local options = Instance.new("TeleportOptions")
    options.ServerInstanceId = data.TargetJobId
    local ok, err = pcall(function()
        TeleportService:TeleportAsync(data.PlaceId, selected, options)
    end)
    if not ok then
        releaseMeetupSlots(data.RequestId, #selected)
        for _, candidate in ipairs(selected) do
            pcall(function() transferRecords:RemoveAsync(tostring(candidate.UserId)) end)
        end
        warn("[IMCDevs 25tome] Teleport failed: " .. tostring(err))
    end
end

task.spawn(function()
    local ok, err = pcall(function()
        MessagingService:SubscribeAsync(MEETUP_TOPIC, function(message)
            task.spawn(handleMeetupRequest, message.Data)
        end)
    end)
    if not ok then
        warn("[IMCDevs 25tome] MessagingService subscription failed: " .. tostring(err))
    end
end)

-- Physical MOST PLAYED board. Playtime totals are recorded by IMCDevsV3.server.lua.
local playtimeStore = DataStoreService:GetOrderedDataStore("IMCDevs_TotalPlaytime_v1")
local usernameCache = {}

local function formatPlaytime(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    local hours = math.floor(seconds / 3600)
    local minutes = math.floor((seconds % 3600) / 60)
    if hours > 0 then return string.format("%dh %02dm", hours, minutes) end
    return string.format("%dm", minutes)
end

local function getUsername(userId)
    if usernameCache[userId] then return usernameCache[userId] end
    local name = "User " .. tostring(userId)
    local ok, result = pcall(function()
        return Players:GetNameFromUserIdAsync(userId)
    end)
    if ok and result then name = result end
    usernameCache[userId] = name
    return name
end

local function createMostPlayedBoard()
    -- The main lobby script may start a moment later; wait for it instead of skipping the board.
    local world = Workspace:WaitForChild("IMCDevsWorld", 30)
    local lobby = world and world:WaitForChild("Lobby", 30)
    if not lobby then
        warn("[IMCDevs] Lobby did not appear; MOST PLAYED board was not created.")
        return nil
    end

    local previous = lobby:FindFirstChild("MostPlayedBoard")
    if previous then previous:Destroy() end

    local board = Instance.new("Part")
    board.Name = "MostPlayedBoard"
    board.Size = Vector3.new(25, 14, 1)
    board.Position = Vector3.new(42, 9, -12)
    board.Anchored = true
    board.Material = Enum.Material.SmoothPlastic
    board.Color = Color3.fromRGB(65, 65, 65)
    board.TopSurface = Enum.SurfaceType.Smooth
    board.BottomSurface = Enum.SurfaceType.Smooth
    board.Parent = lobby

    local surface = Instance.new("SurfaceGui")
    surface.Name = "MostPlayedSurface"
    surface.Face = Enum.NormalId.Front
    surface.CanvasSize = Vector2.new(900, 500)
    surface.LightInfluence = 0
    surface.Parent = board

    local background = Instance.new("Frame")
    background.Name = "Background"
    background.Size = UDim2.fromScale(1, 1)
    background.BackgroundColor3 = Color3.fromRGB(190, 190, 190)
    background.BorderColor3 = Color3.fromRGB(25, 25, 25)
    background.BorderSizePixel = 5
    background.Parent = surface

    local title = Instance.new("TextLabel")
    title.Name = "Title"
    title.Size = UDim2.new(1, 0, 0, 72)
    title.BackgroundColor3 = Color3.fromRGB(35, 85, 145)
    title.BorderSizePixel = 0
    title.Text = "MOST PLAYED"
    title.TextColor3 = Color3.new(1, 1, 1)
    title.Font = Enum.Font.Legacy
    title.TextScaled = true
    title.Parent = background

    local subtitle = Instance.new("TextLabel")
    subtitle.Position = UDim2.fromOffset(15, 76)
    subtitle.Size = UDim2.new(1, -30, 0, 34)
    subtitle.BackgroundTransparency = 1
    subtitle.Text = "TOP 10 PLAYERS - ALL SERVERS"
    subtitle.TextColor3 = Color3.fromRGB(25, 25, 25)
    subtitle.Font = Enum.Font.Legacy
    subtitle.TextSize = 24
    subtitle.Parent = background

    local rows = {}
    for rank = 1, 10 do
        local row = Instance.new("TextLabel")
        row.Name = "Rank" .. rank
        row.Position = UDim2.fromOffset(18, 116 + (rank - 1) * 34)
        row.Size = UDim2.new(1, -36, 0, 32)
        row.BackgroundColor3 = rank % 2 == 0 and Color3.fromRGB(215, 215, 215) or Color3.fromRGB(235, 235, 235)
        row.BorderColor3 = Color3.fromRGB(115, 115, 115)
        row.Text = string.format("%02d. Loading...", rank)
        row.TextColor3 = Color3.fromRGB(25, 25, 25)
        row.TextXAlignment = Enum.TextXAlignment.Left
        row.Font = Enum.Font.Legacy
        row.TextSize = 22
        row.Parent = background
        rows[rank] = row
    end

    local footer = Instance.new("TextLabel")
    footer.Name = "Updated"
    footer.Position = UDim2.new(0, 18, 1, -28)
    footer.Size = UDim2.new(1, -36, 0, 22)
    footer.BackgroundTransparency = 1
    footer.Text = "Loading global ranking..."
    footer.TextColor3 = Color3.fromRGB(35, 35, 35)
    footer.Font = Enum.Font.Legacy
    footer.TextSize = 16
    footer.TextXAlignment = Enum.TextXAlignment.Left
    footer.Parent = background

    return rows, footer
end

local boardRows, boardFooter = createMostPlayedBoard()

local function refreshMostPlayedBoard()
    if not boardRows then return end
    local ok, pages = pcall(function()
        return playtimeStore:GetSortedAsync(false, 10)
    end)
    if not ok then
        for rank = 1, 10 do
            boardRows[rank].Text = string.format("%02d. Ranking unavailable", rank)
        end
        boardFooter.Text = "DataStore unavailable - retrying soon"
        warn("[IMCDevs MOST PLAYED] Read failed: " .. tostring(pages))
        return
    end

    local entries = pages:GetCurrentPage()
    for rank = 1, 10 do
        local entry = entries[rank]
        if entry then
            local userId = tonumber(entry.key)
            local username = userId and getUsername(userId) or ("User " .. tostring(entry.key))
            boardRows[rank].Text = string.format("%02d. %-18s %s", rank, username, formatPlaytime(entry.value))
        else
            boardRows[rank].Text = string.format("%02d. ---", rank)
        end
    end
    boardFooter.Text = "Global ranking - refreshes every 60 seconds"
end

task.spawn(function()
    task.wait(8)
    refreshMostPlayedBoard()
    while true do
        task.wait(60)
        refreshMostPlayedBoard()
    end
end)

print("[IMCDevs] Tickets, admin commands and cross-server 25-player meetup are ready.")
