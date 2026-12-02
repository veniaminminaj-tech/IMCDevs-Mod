--!strict
-- IMCDevs Mod 3.0 | Server
-- Classic Roblox sandbox. All world-changing actions are validated on the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local CONFIG = {
    MaxPropsPerPlayer = 50,
    MaxActionDistance = 70,
    MaxSpawnDistance = 35,
    ActionCooldown = 0.18,
    DummyLimit = 8,
}

pcall(function()
    Players.CharacterAutoLoads = true
    game:GetService("StarterPlayer").CharacterRigType = Enum.HumanoidRigType.R6
end)

local remotes = ReplicatedStorage:FindFirstChild("IMCDevsRemotes") or Instance.new("Folder")
remotes.Name = "IMCDevsRemotes"
remotes.Parent = ReplicatedStorage

local function remoteFunction(name: string): RemoteFunction
    local existing = remotes:FindFirstChild(name)
    if existing and existing:IsA("RemoteFunction") then return existing end
    local item = Instance.new("RemoteFunction")
    item.Name = name
    item.Parent = remotes
    return item
end

local ModAction = remoteFunction("ModAction")

local world = Workspace:FindFirstChild("IMCDevsWorld") or Instance.new("Folder")
world.Name = "IMCDevsWorld"
world.Parent = Workspace

local buildFolder = world:FindFirstChild("PlayerBuilds") or Instance.new("Folder")
buildFolder.Name = "PlayerBuilds"
buildFolder.Parent = world

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.CFrame = cf
    p.Color = color
    p.Material = material or Enum.Material.Plastic
    p.Anchored = true
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    p.Parent = parent
    return p
end

local function buildLobby()


-- Global MOST PLAYED board.
-- OrderedDataStore keeps the ranking shared between every server in this experience.
local DataStoreService = game:GetService("DataStoreService")
local playtimeStore = DataStoreService:GetOrderedDataStore("IMCDevs_TotalPlaytime_v1")
local sessionSavedAt: {[number]: number} = {}
local usernameCache: {[number]: string} = {}

local function formatPlaytime(totalSeconds: number): string
    totalSeconds = math.max(0, math.floor(totalSeconds))
    local hours = math.floor(totalSeconds / 3600)
    local minutes = math.floor((totalSeconds % 3600) / 60)
    if hours > 0 then
        return string.format("%dh %02dm", hours, minutes)
    end
    return string.format("%dm", minutes)
end

local function createMostPlayedBoard()
    local lobby = world:FindFirstChild("Lobby")
    if not lobby then
        warn("[IMCDevs] Lobby is missing; MOST PLAYED board could not be created.")
        return nil
    end

    local oldBoard = lobby:FindFirstChild("MostPlayedBoard")
    if oldBoard then oldBoard:Destroy() end

    local board = Instance.new("Part")
    board.Name = "MostPlayedBoard"
    board.Size = Vector3.new(26, 15, 1)
    board.Position = Vector3.new(42, 9, -12)
    board.Anchored = true
    board.CanCollide = true
    board.Material = Enum.Material.SmoothPlastic
    board.Color = Color3.fromRGB(65, 65, 65)
    board.TopSurface = Enum.SurfaceType.Smooth
    board.BottomSurface = Enum.SurfaceType.Smooth
    board.Parent = lobby

    local surface = Instance.new("SurfaceGui")
    surface.Name = "MostPlayedSurface"
    surface.Face = Enum.NormalId.Front
    surface.CanvasSize = Vector2.new(900, 520)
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
    title.Size = UDim2.new(1, 0, 0, 78)
    title.BackgroundColor3 = Color3.fromRGB(35, 85, 145)
    title.BorderSizePixel = 0
    title.Text = "MOST PLAYED"
    title.TextColor3 = Color3.new(1, 1, 1)
    title.Font = Enum.Font.Legacy
    title.TextScaled = true
    title.Parent = background

    local subtitle = Instance.new("TextLabel")
    subtitle.Name = "Subtitle"
    subtitle.Position = UDim2.fromOffset(15, 82)
    subtitle.Size = UDim2.new(1, -30, 0, 36)
    subtitle.BackgroundTransparency = 1
    subtitle.Text = "TOP 10 PLAYERS - ALL SERVERS"
    subtitle.TextColor3 = Color3.fromRGB(25, 25, 25)
    subtitle.Font = Enum.Font.Legacy
    subtitle.TextSize = 25
    subtitle.Parent = background

    local rows = {}
    for rank = 1, 10 do
        local row = Instance.new("TextLabel")
        row.Name = "Rank" .. rank
        row.Position = UDim2.fromOffset(18, 125 + (rank - 1) * 37)
        row.Size = UDim2.new(1, -36, 0, 34)
        row.BackgroundColor3 = rank % 2 == 0 and Color3.fromRGB(215, 215, 215) or Color3.fromRGB(235, 235, 235)
        row.BorderColor3 = Color3.fromRGB(115, 115, 115)
        row.Text = string.format("%02d. Loading...", rank)
        row.TextColor3 = Color3.fromRGB(25, 25, 25)
        row.TextXAlignment = Enum.TextXAlignment.Left
        row.Font = Enum.Font.Legacy
        row.TextSize = 23
        row.Parent = background
        rows[rank] = row
    end

    local updated = Instance.new("TextLabel")
    updated.Name = "Updated"
    updated.Position = UDim2.new(0, 18, 1, -31)
    updated.Size = UDim2.new(1, -36, 0, 25)
    updated.BackgroundTransparency = 1
    updated.Text = "Loading global ranking..."
    updated.TextColor3 = Color3.fromRGB(35, 35, 35)
    updated.Font = Enum.Font.Legacy
    updated.TextSize = 17
    updated.TextXAlignment = Enum.TextXAlignment.Left
    updated.Parent = background

    return rows, updated
end

local boardRows, boardUpdated = createMostPlayedBoard()

local function saveSessionTime(player: Player)
    local userId = player.UserId
    local lastSaved = sessionSavedAt[userId]
    if not lastSaved then return end

    local now = os.clock()
    local elapsed = math.floor(now - lastSaved)
    if elapsed < 1 then return end

    local ok, err = pcall(function()
        playtimeStore:IncrementAsync(tostring(userId), elapsed)
    end)

    if ok then
        sessionSavedAt[userId] = now
    else
        warn("[IMCDevs Playtime] Could not save " .. player.Name .. ": " .. tostring(err))
    end
end

local function getUsername(userId: number): string
    if usernameCache[userId] then
        return usernameCache[userId]
    end

    local username = "User " .. tostring(userId)
    local ok, result = pcall(function()
        return Players:GetNameFromUserIdAsync(userId)
    end)
    if ok and result then
        username = result
    end

    usernameCache[userId] = username
    return username
end

local function refreshMostPlayedBoard()
    if not boardRows then return end

    local ok, pagesOrError = pcall(function()
        return playtimeStore:GetSortedAsync(false, 10)
    end)

    if not ok then
        for rank = 1, 10 do
            boardRows[rank].Text = string.format("%02d. Ranking unavailable", rank)
        end
        boardUpdated.Text = "Enable API Services and publish the experience."
        warn("[IMCDevs Playtime] Could not read ranking: " .. tostring(pagesOrError))
        return
    end

    local page = pagesOrError:GetCurrentPage()
    for rank = 1, 10 do
        local entry = page[rank]
        if entry then
            local userId = tonumber(entry.key)
            local username = userId and getUsername(userId) or ("User " .. tostring(entry.key))
            boardRows[rank].Text = string.format("%02d. %-18s %s", rank, username, formatPlaytime(entry.value))
        else
            boardRows[rank].Text = string.format("%02d. ---", rank)
        end
    end

    boardUpdated.Text = "Global ranking - refreshes every 60 seconds"
end

local function startPlaytimeSession(player: Player)
    sessionSavedAt[player.UserId] = os.clock()
end

Players.PlayerAdded:Connect(startPlaytimeSession)
for _, player in ipairs(Players:GetPlayers()) do
    startPlaytimeSession(player)
end

Players.PlayerRemoving:Connect(function(player)
    saveSessionTime(player)
    sessionSavedAt[player.UserId] = nil
end)

game:BindToClose(function()
    for _, player in ipairs(Players:GetPlayers()) do
        saveSessionTime(player)
    end
end)

task.spawn(function()
    task.wait(5)
    refreshMostPlayedBoard()

    while true do
        task.wait(60)
        for _, player in ipairs(Players:GetPlayers()) do
            saveSessionTime(player)
        end
        refreshMostPlayedBoard()
    end
end)

    if world:FindFirstChild("Lobby") then return end
    local lobby = Instance.new("Folder")
    lobby.Name = "Lobby"
    lobby.Parent = world

    part(lobby, "GrassBase", Vector3.new(240, 4, 240), CFrame.new(0, -2, 0), Color3.fromRGB(75, 145, 75), Enum.Material.Grass)
    part(lobby, "SpawnPlatform", Vector3.new(64, 2, 64), CFrame.new(0, 1, 0), Color3.fromRGB(165, 165, 165))
    part(lobby, "SpawnBlueTrim", Vector3.new(66, 1, 66), CFrame.new(0, 0, 0), Color3.fromRGB(35, 90, 160))
    part(lobby, "WelcomeBoard", Vector3.new(34, 16, 1), CFrame.new(0, 12, -42), Color3.fromRGB(45, 90, 150))
    local board = lobby.WelcomeBoard
    local surface = Instance.new("SurfaceGui")
    surface.Face = Enum.NormalId.Front
    surface.Parent = board
    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Text = "IMCDEVS MOD\nCLASSIC SANDBOX"
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextScaled = true
    label.Font = Enum.Font.Legacy
    label.Parent = surface

    local colors = {
        Color3.fromRGB(190, 55, 55), Color3.fromRGB(55, 105, 190),
        Color3.fromRGB(70, 165, 85), Color3.fromRGB(220, 190, 60),
    }
    for i = 1, 4 do
        local x = (i - 2.5) * 28
        part(lobby, "RetroPillar" .. i, Vector3.new(5, 18, 5), CFrame.new(x, 10, -29), colors[i])
        part(lobby, "PillarCap" .. i, Vector3.new(7, 2, 7), CFrame.new(x, 20, -29), Color3.fromRGB(210, 210, 210))
    end

    local spawn = Instance.new("SpawnLocation")
    spawn.Name = "ClassicSpawn"
    spawn.Size = Vector3.new(8, 1, 8)
    spawn.Position = Vector3.new(0, 3, 0)
    spawn.Anchored = true
    spawn.Neutral = true
    spawn.Color = Color3.fromRGB(80, 160, 80)
    spawn.Parent = lobby

    local dummyDescription = Instance.new("HumanoidDescription")
    dummyDescription.HeadColor = Color3.fromRGB(245, 205, 160)
    dummyDescription.TorsoColor = Color3.fromRGB(35, 95, 180)
    dummyDescription.LeftArmColor = Color3.fromRGB(245, 205, 160)
    dummyDescription.RightArmColor = Color3.fromRGB(245, 205, 160)
    dummyDescription.LeftLegColor = Color3.fromRGB(35, 35, 35)
    dummyDescription.RightLegColor = Color3.fromRGB(35, 35, 35)
    local ok, mannequin = pcall(function()
        return Players:CreateHumanoidModelFromDescription(dummyDescription, Enum.HumanoidRigType.R6)
    end)
    if ok and mannequin then
        mannequin.Name = "ClassicR6Mannequin"
        mannequin:PivotTo(CFrame.new(18, 3, -14))
        mannequin.Parent = lobby
        for _, object in ipairs(mannequin:GetDescendants()) do
            if object:IsA("BasePart") then object.Anchored = true end
        end
        local humanoid = mannequin:FindFirstChildOfClass("Humanoid")
        if humanoid then
            humanoid.DisplayName = "R6 Dummy"
            humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
            humanoid.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
        end
    end
end
buildLobby()

local shapes: {[string]: Vector3} = {
    Block = Vector3.new(4, 4, 4),
    BigBlock = Vector3.new(8, 4, 8),
    LongBlock = Vector3.new(12, 2, 4),
    Pillar = Vector3.new(3, 9, 3),
    Ball = Vector3.new(4, 4, 4),
    Wedge = Vector3.new(4, 4, 4),
    FlatPlate = Vector3.new(8, 1, 8),
}
local palette: {[string]: Color3} = {
    Red = Color3.fromRGB(210, 55, 55),
    Blue = Color3.fromRGB(55, 105, 210),
    Green = Color3.fromRGB(65, 165, 80),
    Yellow = Color3.fromRGB(235, 205, 65),
    Purple = Color3.fromRGB(145, 80, 190),
    Orange = Color3.fromRGB(225, 130, 45),
    White = Color3.fromRGB(235, 235, 235),
    Black = Color3.fromRGB(45, 45, 45),
}
local actionTimes: {[number]: number} = {}
local propCounts: {[number]: number} = {}
local dummyCounts: {[number]: number} = {}

local function canAct(player: Player): (boolean, string?)
    local now = os.clock()
    local previous = actionTimes[player.UserId] or 0
    if now - previous < CONFIG.ActionCooldown then return false, "Please wait a moment." end
    actionTimes[player.UserId] = now
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return false, "Your character is still loading." end
    return true
end

local function ownedPart(player: Player, target: any): BasePart?
    if typeof(target) ~= "Instance" or not target:IsA("BasePart") then return nil end
    if target:GetAttribute("CreatorUserId") ~= player.UserId then return nil end
    if not target:IsDescendantOf(buildFolder) then return nil end
    return target
end

ModAction.OnServerInvoke = function(player: Player, action: string, a: any, b: any)
    local allowed, reason = canAct(player)
    if not allowed then return false, reason end
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then return false, "Character unavailable." end

    if action == "SpawnProp" then
        if type(a) ~= "string" or not shapes[a] or type(b) ~= "string" or not palette[b] then
            return false, "Choose a valid shape and color."
        end
        local count = propCounts[player.UserId] or 0
        if count >= CONFIG.MaxPropsPerPlayer then return false, "Build limit reached (50)." end
        local position = root.Position + root.CFrame.LookVector * 12 + Vector3.new(0, 3, 0)
        if (position - root.Position).Magnitude > CONFIG.MaxSpawnDistance then return false, "Too far away." end
        local p = part(buildFolder, a, shapes[a], CFrame.new(position), palette[b])
        p:SetAttribute("CreatorUserId", player.UserId)
        p:SetAttribute("Frozen", true)
        if a == "Ball" then p.Shape = Enum.PartType.Ball end
        if a == "Wedge" then p.Shape = Enum.PartType.Wedge end
        propCounts[player.UserId] = count + 1
        return true, a .. " created."
    elseif action == "ClearMyProps" then
        for _, object in ipairs(buildFolder:GetChildren()) do
            if object:GetAttribute("CreatorUserId") == player.UserId then object:Destroy() end
        end
        propCounts[player.UserId] = 0
        return true, "Your build has been cleared."
    elseif action == "SpawnDummy" then
        local count = dummyCounts[player.UserId] or 0
        if count >= CONFIG.DummyLimit then return false, "Dummy limit reached (8)." end
        local description = Instance.new("HumanoidDescription")
        local ok, model = pcall(function()
            return Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R6)
        end)
        if not ok or not model then return false, "Could not create R6 dummy." end
        model.Name = "PlayerDummy_" .. player.UserId
        model:PivotTo(CFrame.new(root.Position + root.CFrame.LookVector * 12))
        model.Parent = buildFolder
        model:SetAttribute("CreatorUserId", player.UserId)
        for _, object in ipairs(model:GetDescendants()) do
            if object:IsA("BasePart") then object.Anchored = true end
        end
        dummyCounts[player.UserId] = count + 1
        return true, "R6 dummy created."
    elseif action == "Delete" or action == "Freeze" or action == "Move" or action == "Rotate" or action == "Duplicate" then
        local target = ownedPart(player, a)
        if not target then return false, "You can only edit your own sandbox parts." end
        if (target.Position - root.Position).Magnitude > CONFIG.MaxActionDistance then return false, "That object is too far away." end
        if action == "Delete" then
            target:Destroy()
            propCounts[player.UserId] = math.max(0, (propCounts[player.UserId] or 1) - 1)
            return true, "Object deleted."
        elseif action == "Freeze" then
            target.Anchored = not target.Anchored
            target:SetAttribute("Frozen", target.Anchored)
            return true, target.Anchored and "Object frozen." or "Object unfrozen."
        elseif action == "Move" then
            if typeof(b) ~= "Vector3" then return false, "Invalid move position." end
            if (b - root.Position).Magnitude > CONFIG.MaxSpawnDistance then return false, "Move position is too far away." end
            target.Position = b
            return true, "Object moved."
        elseif action == "Rotate" then
            target.CFrame = target.CFrame * CFrame.Angles(0, math.rad(90), 0)
            return true, "Object rotated 90 degrees."
        elseif action == "Duplicate" then
            local count = propCounts[player.UserId] or 0
            if count >= CONFIG.MaxPropsPerPlayer then return false, "Build limit reached (50)." end
            local clone = target:Clone()
            clone.CFrame = target.CFrame + Vector3.new(5, 0, 0)
            clone:SetAttribute("CreatorUserId", player.UserId)
            clone.Parent = buildFolder
            propCounts[player.UserId] = count + 1
            return true, "Object duplicated."
        end
    end
    return false, "Unknown action."
end

Players.PlayerRemoving:Connect(function(player)
    actionTimes[player.UserId] = nil
    propCounts[player.UserId] = nil
    dummyCounts[player.UserId] = nil
end)
