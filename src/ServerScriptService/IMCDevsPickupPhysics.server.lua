-- IMCDevs Mod | E pickup + safe Physics Tool
-- Place this Script in ServerScriptService.
-- Only harmless sandbox tools can be picked up. Player characters are never physics targets.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local SAFE_TOOL_NAMES = {
    ["Physics Tool"] = true,
    ["Tool Gun"] = true,
    ["Weld Tool"] = true,
    ["Paint Tool"] = true,
    ["Camera"] = true,
    ["Flashlight"] = true,
}

local MAX_PICKUP_DISTANCE = 12
local MAX_GRAB_DISTANCE = 28
local remote = ReplicatedStorage:FindFirstChild("IMCDevsPhysicsRemote")
if not remote then
    remote = Instance.new("RemoteEvent")
    remote.Name = "IMCDevsPhysicsRemote"
    remote.Parent = ReplicatedStorage
end

local activeHolds = {}

local function getRoot(player)
    local character = player.Character
    return character and character:FindFirstChild("HumanoidRootPart")
end

local function isCharacterPart(part)
    local model = part:FindFirstAncestorOfClass("Model")
    return model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
end

local function getToolFromPrompt(prompt)
    local parent = prompt.Parent
    if not parent then return nil end
    return parent:FindFirstAncestorOfClass("Tool")
end

local function addPickupPrompt(tool)
    if not tool:IsA("Tool") or not SAFE_TOOL_NAMES[tool.Name] then return end
    if not tool:IsDescendantOf(Workspace) then return end
    local handle = tool:FindFirstChild("Handle")
    if not handle or not handle:IsA("BasePart") then return end
    if handle:FindFirstChild("IMCDevsPickupPrompt") then return end

    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "IMCDevsPickupPrompt"
    prompt.ActionText = "Pick up"
    prompt.ObjectText = tool.Name
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.HoldDuration = 0
    prompt.MaxActivationDistance = MAX_PICKUP_DISTANCE
    prompt.RequiresLineOfSight = false
    prompt.Parent = handle

    prompt.Triggered:Connect(function(player)
        if not tool.Parent or not tool:IsDescendantOf(Workspace) then return end
        local root = getRoot(player)
        if not root or (root.Position - handle.Position).Magnitude > MAX_PICKUP_DISTANCE + 2 then return end
        local backpack = player:FindFirstChildOfClass("Backpack")
        if not backpack then return end
        prompt.Enabled = false
        tool.Parent = backpack
    end)
end

local function watchContainer(container)
    for _, item in ipairs(container:GetChildren()) do
        if item:IsA("Tool") then addPickupPrompt(item) end
    end
    container.ChildAdded:Connect(function(item)
        if item:IsA("Tool") then task.defer(addPickupPrompt, item) end
    end)
end

for _, item in ipairs(Workspace:GetDescendants()) do
    if item:IsA("Tool") then task.defer(addPickupPrompt, item) end
end
Workspace.DescendantAdded:Connect(function(item)
    if item:IsA("Tool") then task.defer(addPickupPrompt, item) end
end)

local function release(player)
    local hold = activeHolds[player]
    if not hold then return end
    activeHolds[player] = nil
    if hold.alignPosition then hold.alignPosition:Destroy() end
    if hold.alignOrientation then hold.alignOrientation:Destroy() end
    if hold.attachment then hold.attachment:Destroy() end
    if hold.part and hold.part.Parent then
        pcall(function() hold.part:SetNetworkOwner(nil) end)
    end
end

remote.OnServerEvent:Connect(function(player, action, target, goalCFrame)
    if action == "Release" then
        release(player)
        return
    end

    if action == "Grab" then
        release(player)
        if typeof(target) ~= "Instance" or not target:IsA("BasePart") then return end
        if not target:IsDescendantOf(Workspace) or target.Anchored or isCharacterPart(target) then return end
        local root = getRoot(player)
        if not root or (root.Position - target.Position).Magnitude > MAX_GRAB_DISTANCE then return end
        local targetTool = target:FindFirstAncestorOfClass("Tool")
        if targetTool and not SAFE_TOOL_NAMES[targetTool.Name] then return end

        local attachment = Instance.new("Attachment")
        attachment.Name = "IMCDevsPhysicsAttachment"
        attachment.Parent = target

        local alignPosition = Instance.new("AlignPosition")
        alignPosition.Name = "IMCDevsPhysicsPosition"
        alignPosition.Mode = Enum.PositionAlignmentMode.OneAttachment
        alignPosition.Attachment0 = attachment
        alignPosition.MaxForce = 45000
        alignPosition.MaxVelocity = 65
        alignPosition.Responsiveness = 22
        alignPosition.RigidityEnabled = false
        alignPosition.Parent = target

        local alignOrientation = Instance.new("AlignOrientation")
        alignOrientation.Name = "IMCDevsPhysicsOrientation"
        alignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
        alignOrientation.Attachment0 = attachment
        alignOrientation.MaxTorque = 45000
        alignOrientation.MaxAngularVelocity = 18
        alignOrientation.Responsiveness = 18
        alignOrientation.RigidityEnabled = false
        alignOrientation.Parent = target

        pcall(function() target:SetNetworkOwner(player) end)
        activeHolds[player] = {
            part = target,
            attachment = attachment,
            alignPosition = alignPosition,
            alignOrientation = alignOrientation,
        }
        return
    end

    if action == "Move" then
        local hold = activeHolds[player]
        local root = getRoot(player)
        if not hold or not hold.part.Parent or not root then
            release(player)
            return
        end
        if typeof(goalCFrame) ~= "CFrame" then return end
        local offset = goalCFrame.Position - root.Position
        if offset.Magnitude > MAX_GRAB_DISTANCE then
            goalCFrame = CFrame.new(root.Position + offset.Unit * MAX_GRAB_DISTANCE) * (goalCFrame - goalCFrame.Position)
        end
        hold.alignPosition.Position = goalCFrame.Position
        hold.alignOrientation.CFrame = goalCFrame.Rotation
    end
end)

Players.PlayerRemoving:Connect(release)
