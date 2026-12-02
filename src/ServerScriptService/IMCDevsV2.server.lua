-- IMCDevs Mod v2: R6 lobby mannequin, safe sandbox tools, and modmaker remotes
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local starterPlayer = game:GetService("StarterPlayer")
pcall(function()
    starterPlayer.CharacterRigType = Enum.HumanoidRigType.R6
end)

local remotes = ReplicatedStorage:FindFirstChild("IMCDevsRemotes")
if not remotes then
    remotes = Instance.new("Folder")
    remotes.Name = "IMCDevsRemotes"
    remotes.Parent = ReplicatedStorage
end

local function getRemote(name)
    local r = remotes:FindFirstChild(name)
    if not r then
        r = Instance.new("RemoteFunction")
        r.Name = name
        r.Parent = remotes
    end
    return r
end

local ModAction = getRemote("ModAction")
local EquipToy = getRemote("EquipToy")
local MoveProp = getRemote("MoveProp")

local lobby = Workspace:FindFirstChild("IMCDevsLobby") or Instance.new("Folder")
lobby.Name = "IMCDevsLobby"
lobby.Parent = Workspace

if not lobby:FindFirstChild("LobbyFloor") then
    local floor = Instance.new("Part")
    floor.Name = "LobbyFloor"
    floor.Size = Vector3.new(100, 2, 100)
    floor.Position = Vector3.new(0, -1, 0)
    floor.Anchored = true
    floor.Material = Enum.Material.Plastic
    floor.Color = Color3.fromRGB(70, 150, 70)
    floor.Parent = lobby
end

if not lobby:FindFirstChild("R6Mannequin") then
    local desc = Instance.new("HumanoidDescription")
    desc.HeadColor = Color3.fromRGB(245, 205, 160)
    desc.TorsoColor = Color3.fromRGB(25, 90, 180)
    desc.LeftArmColor = Color3.fromRGB(245, 205, 160)
    desc.RightArmColor = Color3.fromRGB(245, 205, 160)
    desc.LeftLegColor = Color3.fromRGB(40, 40, 40)
    desc.RightLegColor = Color3.fromRGB(40, 40, 40)
    local mannequin = Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R6)
    mannequin.Name = "R6Mannequin"
    mannequin:PivotTo(CFrame.new(0, 4, -18))
    mannequin.Parent = lobby
    local hum = mannequin:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.DisplayName = "IMCDevs R6 Dummy"
        hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
        hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    end
    for _, obj in ipairs(mannequin:GetDescendants()) do
        if obj:IsA("BasePart") then obj.Anchored = true end
    end
end

local allowedProps = {
    Block = Vector3.new(4,4,4), BigBlock = Vector3.new(8,4,8),
    Pillar = Vector3.new(3,8,3), Ball = Vector3.new(4,4,4),
    Wedge = Vector3.new(4,4,4)
}
local palette = {
    Red = Color3.fromRGB(210,55,55), Blue = Color3.fromRGB(55,100,210),
    Green = Color3.fromRGB(65,170,85), Yellow = Color3.fromRGB(235,205,65),
    Purple = Color3.fromRGB(145,80,190), Gray = Color3.fromRGB(160,160,160)
}
local count = {}

ModAction.OnServerInvoke = function(player, action, a, b)
    if action == "SpawnProp" then
        if not allowedProps[a] or not palette[b] then return false, "Invalid modmaker selection." end
        count[player.UserId] = count[player.UserId] or 0
        if count[player.UserId] >= 35 then return false, "Build limit: 35 parts." end
        local char = player.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not root then return false, "Character is loading." end
        local pos = root.Position + root.CFrame.LookVector * 10 + Vector3.new(0,3,0)
        local part = Instance.new("Part")
        part.Name = "ModMaker_" .. a
        part.Size = allowedProps[a]
        part.Anchored = true
        part.Position = pos
        part.Color = palette[b]
        part.Material = Enum.Material.Plastic
        part.TopSurface = Enum.SurfaceType.Smooth
        part.BottomSurface = Enum.SurfaceType.Smooth
        if a == "Ball" then part.Shape = Enum.PartType.Ball end
        if a == "Wedge" then part.Shape = Enum.PartType.Wedge end
        part:SetAttribute("CreatorUserId", player.UserId)
        part.Parent = Workspace
        count[player.UserId] += 1
        return true, a .. " added to the sandbox."
    elseif action == "ClearMyProps" then
        for _, obj in ipairs(Workspace:GetChildren()) do
            if obj:IsA("BasePart") and obj:GetAttribute("CreatorUserId") == player.UserId then
                obj:Destroy()
            end
        end
        count[player.UserId] = 0
        return true, "Your created parts were cleared."
    end
    return false, "Unknown action."
end

local toyNames = {
    "Bubble Blaster", "Pixel Popper", "Confetti Caster", "Foam Wand", "Neon Sprayer",
    "Starbeam", "Prism Blaster", "Jelly Launcher", "Comet Caster", "Rainbow Ray",
    "Cloud Puffer", "Plasma Paintbrush", "Sparkle Wand", "Lemon Zapper", "Frost Popper",
    "Lava Lamp Ray", "Moonbeam", "Soda Streamer", "Candy Caster", "Holo Pointer",
    "Vortex Wand", "Aurora Blaster", "Marble Popper", "Glowstick Caster", "Cosmic Paintgun"
}
local function makeToyTool(name)
    local tool = Instance.new("Tool")
    tool.Name = name
    tool.RequiresHandle = true
    tool.CanBeDropped = false
    tool.ToolTip = "Harmless sandbox toy"
    local handle = Instance.new("Part")
    handle.Name = "Handle"
    handle.Size = Vector3.new(1,1,3)
    handle.Material = Enum.Material.Neon
    handle.Color = Color3.fromHSV((table.find(toyNames, name) or 1) / #toyNames, 0.75, 1)
    handle.CanCollide = false
    handle.Parent = tool
    return tool
end

EquipToy.OnServerInvoke = function(player, name)
    if not table.find(toyNames, name) and name ~= "Physics Glove" and name ~= "Portal Pointer" then
        return false, "Tool not available."
    end
    local backpack = player:FindFirstChildOfClass("Backpack")
    if not backpack then return false, "Backpack not ready." end
    if backpack:FindFirstChild(name) or (player.Character and player.Character:FindFirstChild(name)) then
        return true, name .. " is already equipped."
    end
    local tool
    if name == "Physics Glove" or name == "Portal Pointer" then
        tool = Instance.new("Tool")
        tool.Name = name
        tool.RequiresHandle = true
        tool.CanBeDropped = false
        local handle = Instance.new("Part")
        handle.Name = "Handle"
        handle.Size = Vector3.new(1,1,2)
        handle.Material = Enum.Material.Neon
        handle.Color = name == "Physics Glove" and Color3.fromRGB(70,180,255) or Color3.fromRGB(170,80,255)
        handle.CanCollide = false
        handle.Parent = tool
    else
        tool = makeToyTool(name)
    end
    tool.Parent = backpack
    return true, name .. " equipped."
end

MoveProp.OnServerInvoke = function(player, target, destination)
    if typeof(target) ~= "Instance" or not target:IsA("BasePart") then return false, "Invalid target." end
    if typeof(destination) ~= "Vector3" then return false, "Invalid position." end
    local char = player.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root or (target.Position - root.Position).Magnitude > 35 then return false, "Too far away." end
    if target:IsDescendantOf(lobby) or (char and target:IsDescendantOf(char)) then return false, "This object cannot be moved." end
    if (destination - root.Position).Magnitude > 40 then return false, "Move it closer." end
    target.Anchored = true
    target.Position = destination
    return true, "Object moved."
end

Players.PlayerRemoving:Connect(function(player)
    count[player.UserId] = nil
end)
