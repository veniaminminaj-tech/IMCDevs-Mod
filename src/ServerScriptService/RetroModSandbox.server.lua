-- Retro Mod sandbox system
-- Install ONLY in the suburban and baseplate places.
-- All spawned assets and both guns are cloned from the user's original asset folders.

local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local mapName = string.lower(tostring(Workspace:GetAttribute("RetroModMap") or ""))
if mapName ~= "suburban" and mapName ~= "baseplate" then
    warn("[RetroMod] Disabled: this system is only for suburban/baseplate.")
    return
end

local MAX_SPAWNED_PER_PLAYER = 80
local MAX_CHARACTERS_PER_PLAYER = 8
local MAX_GRAB_DISTANCE = 40
local SPAWN_COOLDOWN = 0.2
local lastSpawn = {}
local held = {}

local function findFolder(folderName)
    for _, container in ipairs({ServerStorage, ReplicatedStorage, Workspace}) do
        local folder = container:FindFirstChild(folderName)
        if folder and (folder:IsA("Folder") or folder:IsA("Model")) then
            return folder
        end
    end
    return nil
end

local toolsFolder = findFolder("Tools")
local playersFolder = findFolder("Players")
if not toolsFolder then
    warn("[RetroMod] Missing original Tools folder. Copy Tools from ASSETS TO GAME.rbxl into ServerStorage.")
    return
end

local function isExcluded(object, root)
    local current = object
    while current and current ~= root do
        if string.find(string.lower(current.Name), "house", 1, true) then return true end
        current = current.Parent
    end
    return false
end

local function collectAssets(root)
    local result = {}
    local function visit(parent)
        for _, child in ipairs(parent:GetChildren()) do
            if not isExcluded(child, root) then
                if child:IsA("Tool") or child:IsA("Model") or child:IsA("BasePart") then
                    table.insert(result, child)
                elseif child:IsA("Folder") then
                    visit(child)
                end
            end
        end
    end
    visit(root)
    table.sort(result, function(a, b)
        local an, bn = string.lower(a.Name), string.lower(b.Name)
        if an == bn then return a:GetFullName() < b:GetFullName() end
        return an < bn
    end)
    return result
end

local assetSources = collectAssets(toolsFolder)
local characterSources = playersFolder and collectAssets(playersFolder) or {}
local assetById, characterById = {}, {}
for index, object in ipairs(assetSources) do assetById[tostring(index)] = object end
for index, object in ipairs(characterSources) do
    if object:IsA("Model") then characterById[tostring(index)] = object end
end

local physicsSource, toolGunSource
for _, object in ipairs(assetSources) do
    if object:IsA("Tool") then
        local name = string.lower(object.Name)
        if not physicsSource and (string.find(name, "physics", 1, true) or string.find(name, "physgun", 1, true)) then
            physicsSource = object
        end
        if not toolGunSource and (string.find(name, "toolgun", 1, true) or string.find(name, "tool gun", 1, true)) then
            toolGunSource = object
        end
    end
end
if not physicsSource or not toolGunSource then
    warn("[RetroMod] Could not identify the original Physics Gun and Tool Gun in Tools. Available Tool names:")
    for _, object in ipairs(assetSources) do
        if object:IsA("Tool") then warn("[RetroMod] " .. object:GetFullName()) end
    end
    return
end

local function getOrCreate(className, name, parent)
    local object = parent:FindFirstChild(name)
    if object and object.ClassName == className then return object end
    if object then object:Destroy() end
    object = Instance.new(className)
    object.Name = name
    object.Parent = parent
    return object
end

local remote = getOrCreate("RemoteEvent", "RetroModSandboxRemote", ReplicatedStorage)
local catalogFunction = getOrCreate("RemoteFunction", "RetroModGetCatalog", ReplicatedStorage)
local propsFolder = getOrCreate("Folder", "RetroModPlayerProps", Workspace)
local charactersFolder = getOrCreate("Folder", "RetroModSpawnedCharacters", Workspace)

catalogFunction.OnServerInvoke = function()
    local assets, characters = {}, {}
    for index, source in ipairs(assetSources) do
        if source.Parent and not isExcluded(source, toolsFolder) then
            table.insert(assets, {id = tostring(index), name = source.Name, kind = source.ClassName})
        end
    end
    for index, source in ipairs(characterSources) do
        if source:IsA("Model") and source.Parent and not isExcluded(source, playersFolder) then
            table.insert(characters, {id = tostring(index), name = source.Name, kind = "Character"})
        end
    end
    return {assets = assets, characters = characters}
end

local function getRoot(player)
    local character = player.Character
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function hasEquippedRole(player, role)
    local character = player.Character
    if not character then return false end
    for _, object in ipairs(character:GetChildren()) do
        if object:IsA("Tool") and object:GetAttribute("RetroModToolRole") == role then return true end
    end
    return false
end

local function countOwned(folder, player)
    local count = 0
    for _, object in ipairs(folder:GetChildren()) do
        if object:GetAttribute("RetroModOwnerId") == player.UserId then count += 1 end
    end
    return count
end

local function release(player)
    local state = held[player]
    if not state then return end
    held[player] = nil
    if state.alignPosition then state.alignPosition:Destroy() end
    if state.alignOrientation then state.alignOrientation:Destroy() end
    if state.attachment then state.attachment:Destroy() end
    if state.part and state.part.Parent then
        pcall(function() state.part:SetNetworkOwner(nil) end)
    end
end

local function giveOriginalTools(player)
    local backpack = player:FindFirstChildOfClass("Backpack") or player:WaitForChild("Backpack", 10)
    if not backpack then return end
    local function give(source, role)
        if backpack:FindFirstChild(source.Name) or (player.Character and player.Character:FindFirstChild(source.Name)) then return end
        local clone = source:Clone()
        clone:SetAttribute("RetroModToolRole", role)
        clone.CanBeDropped = false
        clone.Parent = backpack
    end
    give(physicsSource, "PhysicsGun")
    give(toolGunSource, "ToolGun")
end

local function disableScripts(model)
    for _, item in ipairs(model:GetDescendants()) do
        if item:IsA("Script") or item:IsA("LocalScript") then item.Disabled = true end
    end
end

local function makeMovable(object)
    if object:IsA("BasePart") then object.Anchored = false end
    for _, item in ipairs(object:GetDescendants()) do
        if item:IsA("BasePart") then item.Anchored = false end
    end
end

local function placeObject(object, position)
    if object:IsA("Model") then
        local pivot = object:GetPivot()
        object:PivotTo(CFrame.new(position) * (pivot - pivot.Position))
    elseif object:IsA("BasePart") then
        object.CFrame = CFrame.new(position) * (object.CFrame - object.Position)
    elseif object:IsA("Tool") then
        local handle = object:FindFirstChild("Handle")
        if handle and handle:IsA("BasePart") then
            handle.CFrame = CFrame.new(position) * (handle.CFrame - handle.Position)
        end
    end
end

local function spawnAsset(player, id)
    local root = getRoot(player)
    if not root then return false, "Character is loading." end
    if not hasEquippedRole(player, "ToolGun") then return false, "Equip the original Tool Gun first." end
    if countOwned(propsFolder, player) >= MAX_SPAWNED_PER_PLAYER then return false, "Build limit reached (80 objects)." end
    local source = assetById[id]
    if not source or not source.Parent or isExcluded(source, toolsFolder) then return false, "Asset unavailable." end
    local clone = source:Clone()
    clone:SetAttribute("RetroModOwnerId", player.UserId)
    clone:SetAttribute("RetroModSpawnedAsset", true)
    makeMovable(clone)
    clone.Parent = propsFolder
    placeObject(clone, root.Position + root.CFrame.LookVector * 12 + Vector3.new(0, 3, 0))
    return true, source.Name .. " spawned."
end

local function spawnCharacter(player, id)
    local root = getRoot(player)
    if not root then return false, "Character is loading." end
    if not hasEquippedRole(player, "ToolGun") then return false, "Equip the original Tool Gun first." end
    if countOwned(charactersFolder, player) >= MAX_CHARACTERS_PER_PLAYER then return false, "Character limit reached (8)." end
    local source = characterById[id]
    if not source or not source.Parent or isExcluded(source, playersFolder) then return false, "Character unavailable." end
    local clone = source:Clone()
    clone:SetAttribute("RetroModOwnerId", player.UserId)
    clone:SetAttribute("RetroModSpawnedCharacter", true)
    disableScripts(clone)
    makeMovable(clone)
    clone.Parent = charactersFolder
    clone:PivotTo(root.CFrame * CFrame.new(0, 0, -10))
    return true, source.Name .. " spawned."
end

remote.OnServerEvent:Connect(function(player, action, value)
    local root = getRoot(player)
    if not root then return end
    if action == "Spawn" then
        if not hasEquippedRole(player, "ToolGun") then return end
        local now = os.clock()
        if now - (lastSpawn[player] or 0) < SPAWN_COOLDOWN then return end
        lastSpawn[player] = now
        local ok, message = spawnAsset(player, tostring(value or ""))
        remote:FireClient(player, "Notice", message, ok)
    elseif action == "SpawnCharacter" then
        if not hasEquippedRole(player, "ToolGun") then return end
        local now = os.clock()
        if now - (lastSpawn[player] or 0) < SPAWN_COOLDOWN then return end
        lastSpawn[player] = now
        local ok, message = spawnCharacter(player, tostring(value or ""))
        remote:FireClient(player, "Notice", message, ok)
    elseif action == "PhysicsGrab" then
        if not hasEquippedRole(player, "PhysicsGun") then return end
        release(player)
        if typeof(value) ~= "Instance" or not value:IsA("BasePart") then return end
        if not value:IsDescendantOf(Workspace) then return end
        if player.Character and value:IsDescendantOf(player.Character) then return end
        local model = value:FindFirstAncestorOfClass("Model")
        if model and model:FindFirstChildOfClass("Humanoid") then return end
        local clickedTool = value:FindFirstAncestorOfClass("Tool")
        local spawnedProp = value:IsDescendantOf(propsFolder) or value:IsDescendantOf(charactersFolder)
        if clickedTool then
            makeMovable(clickedTool)
        elseif not spawnedProp and value.Anchored then
            return
        end
        local movablePart = value.AssemblyRootPart or value
        if movablePart.Anchored then return end
        if (movablePart.Position - root.Position).Magnitude > MAX_GRAB_DISTANCE then return end
        local attachment = Instance.new("Attachment")
        attachment.Name = "RetroModPhysicsAttachment"
        attachment.Parent = movablePart
        local alignPosition = Instance.new("AlignPosition")
        alignPosition.Mode = Enum.PositionAlignmentMode.OneAttachment
        alignPosition.Attachment0 = attachment
        alignPosition.MaxForce = 100000
        alignPosition.MaxVelocity = 90
        alignPosition.Responsiveness = 35
        alignPosition.Parent = movablePart
        local alignOrientation = Instance.new("AlignOrientation")
        alignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
        alignOrientation.Attachment0 = attachment
        alignOrientation.MaxTorque = 100000
        alignOrientation.Responsiveness = 25
        alignOrientation.Parent = movablePart
        pcall(function() movablePart:SetNetworkOwner(player) end)
        held[player] = {part = movablePart, attachment = attachment, alignPosition = alignPosition, alignOrientation = alignOrientation}
    elseif action == "PhysicsMove" then
        if not hasEquippedRole(player, "PhysicsGun") then release(player); return end
        local state = held[player]
        if not state or not state.part.Parent or typeof(value) ~= "Vector3" then release(player); return end
        local offset = value - root.Position
        if offset.Magnitude > MAX_GRAB_DISTANCE then value = root.Position + offset.Unit * MAX_GRAB_DISTANCE end
        state.alignPosition.Position = value
        state.alignOrientation.CFrame = CFrame.lookAt(state.part.Position, state.part.Position + root.CFrame.LookVector).Rotation
    elseif action == "PhysicsDrop" then
        release(player)
    end
end)

local function setupPlayer(player)
    player.CharacterAdded:Connect(function()
        task.wait(0.6)
        giveOriginalTools(player)
    end)
    if player.Character then task.defer(giveOriginalTools, player) end
end

Players.PlayerAdded:Connect(setupPlayer)
for _, player in ipairs(Players:GetPlayers()) do setupPlayer(player) end
Players.PlayerRemoving:Connect(function(player)
    release(player)
    lastSpawn[player] = nil
end)
