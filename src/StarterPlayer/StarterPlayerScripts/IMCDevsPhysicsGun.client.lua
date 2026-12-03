-- IMCDevs Mod | Physics Tool client controller
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
-- Click to grab/release harmless loose props and approved tools; move the mouse to reposition.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("IMCDevsPhysicsRemote")
local mouse = player:GetMouse()

local MAX_RAY_DISTANCE = 28
local UPDATE_INTERVAL = 1 / 20
local equippedTool = nil
local held = false
local updateConnection = nil
local lastUpdate = 0
local boundTools = {}

local function isPhysicsTool(tool)
    return tool and tool:IsA("Tool") and tool.Name == "Physics Tool"
end

local function stopHolding()
    if not held then return end
    held = false
    remote:FireServer("Release")
    if updateConnection then
        updateConnection:Disconnect()
        updateConnection = nil
    end
end

local function startHolding()
    if not equippedTool or not isPhysicsTool(equippedTool) then return end
    local target = mouse.Target
    if not target or not target:IsA("BasePart") then return end
    if (target.Position - (player.Character and player.Character:GetPivot().Position or target.Position)).Magnitude > MAX_RAY_DISTANCE then return end

    held = true
    remote:FireServer("Grab", target)

    updateConnection = RunService.RenderStepped:Connect(function()
        if not held then return end
        local now = os.clock()
        if now - lastUpdate < UPDATE_INTERVAL then return end
        lastUpdate = now

        local camera = workspace.CurrentCamera
        if not camera then return end
        local hitPosition = mouse.Hit.Position
        local direction = hitPosition - camera.CFrame.Position
        if direction.Magnitude < 0.1 then
            direction = camera.CFrame.LookVector
        end
        local goalPosition = camera.CFrame.Position + direction.Unit * math.min(direction.Magnitude, MAX_RAY_DISTANCE)
        local goal = CFrame.lookAt(goalPosition, goalPosition + camera.CFrame.LookVector)
        remote:FireServer("Move", nil, goal)
    end)
end

local function bindTool(tool)
    if not isPhysicsTool(tool) or boundTools[tool] then return end
    boundTools[tool] = true
    tool.Equipped:Connect(function()
        equippedTool = tool
    end)
    tool.Unequipped:Connect(function()
        if equippedTool == tool then
            equippedTool = nil
            stopHolding()
        end
    end)
    tool.Activated:Connect(function()
        if held then stopHolding() else startHolding() end
    end)
end

local function watch(container)
    for _, item in ipairs(container:GetChildren()) do bindTool(item) end
    container.ChildAdded:Connect(bindTool)
end

local backpack = player:WaitForChild("Backpack")
watch(backpack)
if player.Character then watch(player.Character) end
player.CharacterAdded:Connect(watch)

UserInputService.InputBegan:Connect(function(input, processed)
    if processed then return end
    if input.KeyCode == Enum.KeyCode.Escape then stopHolding() end
end)
