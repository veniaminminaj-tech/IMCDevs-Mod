-- IMCDevs Mod | Christmas cosmetics shop
-- Place this Script in ServerScriptService.

local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local skinStore = DataStoreService:GetDataStore("IMCDevs_ChristmasSkins_v1")
local remotes = ReplicatedStorage:WaitForChild("IMCDevsSystemsRemotes")

local function getRemote(className, name)
    local remote = remotes:FindFirstChild(name)
    if remote and remote.ClassName == className then return remote end
    if remote then remote:Destroy() end
    remote = Instance.new(className)
    remote.Name = name
    remote.Parent = remotes
    return remote
end

local GetCosmetics = getRemote("RemoteFunction", "GetChristmasCosmetics")
local DoCosmeticAction = getRemote("RemoteFunction", "ChristmasCosmeticAction")
local ShopNotice = remotes:WaitForChild("ShopNotice")

local ITEMS = {
    Santa = {
        Name = "Santa",
        Description = "Classic red suit, white trim and a festive hat.",
        Price = 250,
        Body = Color3.fromRGB(190, 35, 35),
        Arms = Color3.fromRGB(235, 205, 175),
        Legs = Color3.fromRGB(45, 45, 55),
        Hat = Color3.fromRGB(190, 35, 35),
        Accent = Color3.fromRGB(245, 245, 245),
    },
    Elf = {
        Name = "Elf",
        Description = "Green holiday outfit with a bright festive hat.",
        Price = 200,
        Body = Color3.fromRGB(35, 135, 65),
        Arms = Color3.fromRGB(235, 205, 175),
        Legs = Color3.fromRGB(35, 95, 45),
        Hat = Color3.fromRGB(35, 135, 65),
        Accent = Color3.fromRGB(220, 45, 45),
    },
    Snowman = {
        Name = "Snowman",
        Description = "Snow-white body, coal buttons and a top hat.",
        Price = 120,
        Body = Color3.fromRGB(240, 245, 250),
        Arms = Color3.fromRGB(240, 245, 250),
        Legs = Color3.fromRGB(225, 235, 245),
        Hat = Color3.fromRGB(35, 35, 40),
        Accent = Color3.fromRGB(235, 115, 35),
    },
    Gingerbread = {
        Name = "Gingerbread",
        Description = "A cookie-colored look with colorful buttons.",
        Price = 180,
        Body = Color3.fromRGB(145, 85, 45),
        Arms = Color3.fromRGB(175, 110, 60),
        Legs = Color3.fromRGB(125, 70, 40),
        Hat = Color3.fromRGB(145, 85, 45),
        Accent = Color3.fromRGB(245, 235, 215),
    },
    IceKnight = {
        Name = "Ice Knight",
        Description = "An icy blue winter look with silver details.",
        Price = 350,
        Body = Color3.fromRGB(95, 175, 225),
        Arms = Color3.fromRGB(175, 220, 245),
        Legs = Color3.fromRGB(55, 115, 170),
        Hat = Color3.fromRGB(115, 195, 240),
        Accent = Color3.fromRGB(235, 245, 255),
    },
}

local playerData = {}

local function copyOwned(source)
    local result = {}
    if type(source) == "table" then
        for id, owned in pairs(source) do
            if ITEMS[id] and owned == true then result[id] = true end
        end
    end
    return result
end

local function loadData(player)
    local ok, saved = pcall(function()
        return skinStore:GetAsync(tostring(player.UserId))
    end)
    if ok and type(saved) == "table" then
        playerData[player.UserId] = {
            Owned = copyOwned(saved.Owned),
            Equipped = ITEMS[saved.Equipped] and saved.Equipped or nil,
        }
    else
        playerData[player.UserId] = {Owned = {}, Equipped = nil}
        if not ok then warn("[IMCDevs Christmas Shop] Load failed: " .. tostring(saved)) end
    end
    player:SetAttribute("ChristmasSkinLoaded", true)
end

local function saveData(player)
    local data = playerData[player.UserId]
    if not data then return end
    local ok, err = pcall(function()
        skinStore:SetAsync(tostring(player.UserId), {
            Owned = data.Owned,
            Equipped = data.Equipped,
        })
    end)
    if not ok then warn("[IMCDevs Christmas Shop] Save failed: " .. tostring(err)) end
end

local function makeWeldedPart(parent, name, size, color, shape, target, offset)
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Color = color
    part.Material = Enum.Material.SmoothPlastic
    part.Shape = shape or Enum.PartType.Block
    part.CanCollide = false
    part.CanTouch = false
    part.CanQuery = false
    part.Massless = true
    part.Anchored = false
    part.CFrame = target.CFrame * offset
    part.Parent = parent
    local weld = Instance.new("WeldConstraint")
    weld.Part0 = target
    weld.Part1 = part
    weld.Parent = part
    return part
end

local function applySkin(character, skinId)
    local old = character:FindFirstChild("IMCDevsChristmasCosmetic")
    if old then old:Destroy() end

    local bodyColors = character:FindFirstChildOfClass("BodyColors")
    local originalColors = character:FindFirstChild("IMCDevsOriginalBodyColors")
    if not skinId or not ITEMS[skinId] then
        if bodyColors and originalColors then
            bodyColors.HeadColor3 = originalColors.HeadColor3
            bodyColors.TorsoColor3 = originalColors.TorsoColor3
            bodyColors.LeftArmColor3 = originalColors.LeftArmColor3
            bodyColors.RightArmColor3 = originalColors.RightArmColor3
            bodyColors.LeftLegColor3 = originalColors.LeftLegColor3
            bodyColors.RightLegColor3 = originalColors.RightLegColor3
            originalColors:Destroy()
        end
        return
    end

    local item = ITEMS[skinId]
    if not bodyColors then
        bodyColors = Instance.new("BodyColors")
        bodyColors.Parent = character
    end
    if not originalColors then
        originalColors = bodyColors:Clone()
        originalColors.Name = "IMCDevsOriginalBodyColors"
        originalColors.Parent = character
    end
    bodyColors.HeadColor3 = item.Arms
    bodyColors.LeftArmColor3 = item.Arms
    bodyColors.RightArmColor3 = item.Arms
    bodyColors.TorsoColor3 = item.Body
    bodyColors.LeftLegColor3 = item.Legs
    bodyColors.RightLegColor3 = item.Legs

    local head = character:FindFirstChild("Head")
    local torso = character:FindFirstChild("Torso")
    if not head or not torso then return end

    local decorations = Instance.new("Model")
    decorations.Name = "IMCDevsChristmasCosmetic"
    decorations.Parent = character

    makeWeldedPart(decorations, "HatBrim", Vector3.new(2.1, 0.22, 2.1), item.Hat,
        Enum.PartType.Cylinder, head, CFrame.new(0, 0.58, 0) * CFrame.Angles(0, 0, math.rad(90)))
    makeWeldedPart(decorations, "HatTop", Vector3.new(1.35, 0.85, 1.35), item.Hat,
        Enum.PartType.Block, head, CFrame.new(0, 1.05, 0))
    makeWeldedPart(decorations, "HatBand", Vector3.new(1.42, 0.16, 1.42), item.Accent,
        Enum.PartType.Block, head, CFrame.new(0, 0.78, 0))

    if skinId == "Snowman" then
        for index, y in ipairs({0.35, 0, -0.35}) do
            makeWeldedPart(decorations, "CoalButton" .. index, Vector3.new(0.18, 0.18, 0.12),
                Color3.fromRGB(30, 30, 30), Enum.PartType.Ball, torso, CFrame.new(0, y, -0.53))
        end
        makeWeldedPart(decorations, "CarrotNose", Vector3.new(0.18, 0.18, 0.65),
            item.Accent, Enum.PartType.Cylinder, head, CFrame.new(0, -0.08, -0.55) * CFrame.Angles(math.rad(90), 0, 0))
    else
        makeWeldedPart(decorations, "WinterScarf", Vector3.new(1.25, 0.32, 1.15),
            item.Accent, Enum.PartType.Cylinder, torso, CFrame.new(0, 0.48, 0) * CFrame.Angles(0, 0, math.rad(90)))
    end
end

local function applyToPlayer(player)
    local data = playerData[player.UserId]
    if not data then return end

    local character = player.Character
    if character then
        local humanoid = character:FindFirstChildOfClass("Humanoid") or character:WaitForChild("Humanoid", 10)
        if humanoid and humanoid.RigType == Enum.HumanoidRigType.R6 then
            applySkin(character, data.Equipped)
        end
    end

    -- Also dress this player's own R6 mannequins created by ModMaker.
    local mannequinName = "PlayerDummy_" .. tostring(player.UserId)
    for _, object in ipairs(Workspace:GetDescendants()) do
        if object:IsA("Model") and object.Name == mannequinName then
            local humanoid = object:FindFirstChildOfClass("Humanoid")
            if humanoid and humanoid.RigType == Enum.HumanoidRigType.R6 then
                applySkin(object, data.Equipped)
            end
        end
    end
end

Workspace.DescendantAdded:Connect(function(object)
    if not object:IsA("Model") then return end
    local ownerId = tonumber(string.match(object.Name, "^PlayerDummy_(%d+)$"))
    if not ownerId then return end
    task.defer(function()
        local player = Players:GetPlayerByUserId(ownerId)
        local data = player and playerData[ownerId]
        local humanoid = object:FindFirstChildOfClass("Humanoid")
        if data and humanoid and humanoid.RigType == Enum.HumanoidRigType.R6 then
            applySkin(object, data.Equipped)
        end
    end)
end)

Players.PlayerAdded:Connect(function(player)
    loadData(player)
    player.CharacterAdded:Connect(function()
        task.wait(0.5)
        applyToPlayer(player)
    end)
    if player.Character then task.defer(applyToPlayer, player) end
end)

for _, player in ipairs(Players:GetPlayers()) do
    if not playerData[player.UserId] then loadData(player) end
    player.CharacterAdded:Connect(function()
        task.wait(0.5)
        applyToPlayer(player)
    end)
end

Players.PlayerRemoving:Connect(function(player)
    saveData(player)
    playerData[player.UserId] = nil
end)

GetCosmetics.OnServerInvoke = function(player)
    if not player:GetAttribute("ChristmasSkinLoaded") then
        return false, "Your shop data is still loading."
    end
    local data = playerData[player.UserId]
    if not data then return false, "Shop data unavailable." end
    local catalog = {}
    for id, item in pairs(ITEMS) do
        table.insert(catalog, {
            Id = id,
            Name = item.Name,
            Description = item.Description,
            Price = item.Price,
        })
    end
    table.sort(catalog, function(a, b) return a.Price < b.Price end)
    return true, catalog, data.Owned, data.Equipped
end

DoCosmeticAction.OnServerInvoke = function(player, action, skinId)
    if not player:GetAttribute("ChristmasSkinLoaded") then return false, "Shop data is still loading." end
    local data = playerData[player.UserId]
    local item = ITEMS[skinId]
    if not data or not item then return false, "Unknown skin." end

    if action == "Buy" then
        if not player:GetAttribute("IMCDevsTicketsLoaded") then return false, "Tickets are still loading. Try again in a moment." end
        if data.Owned[skinId] then return false, "You already own this skin." end
        local stats = player:FindFirstChild("leaderstats")
        local tickets = stats and stats:FindFirstChild("Tickets")
        if not tickets or tickets.Value < item.Price then
            return false, "Not enough Tickets."
        end
        tickets.Value -= item.Price
        data.Owned[skinId] = true
        local ok, err = pcall(function()
            skinStore:SetAsync(tostring(player.UserId), {
                Owned = data.Owned,
                Equipped = data.Equipped,
            })
        end)
        if not ok then
            tickets.Value += item.Price
            data.Owned[skinId] = nil
            warn("[IMCDevs Christmas Shop] Purchase save failed: " .. tostring(err))
            return false, "Could not save purchase. Try again."
        end
        return true, "Purchased " .. item.Name .. "!"
    elseif action == "Equip" then
        if not data.Owned[skinId] then return false, "Buy this skin first." end
        data.Equipped = skinId
        saveData(player)
        applyToPlayer(player)
        return true, item.Name .. " equipped!"
    elseif action == "Unequip" then
        data.Equipped = nil
        saveData(player)
        applyToPlayer(player)
        return true, "Skin removed."
    end
    return false, "Unknown shop action."
end

game:BindToClose(function()
    for _, player in ipairs(Players:GetPlayers()) do saveData(player) end
end)
