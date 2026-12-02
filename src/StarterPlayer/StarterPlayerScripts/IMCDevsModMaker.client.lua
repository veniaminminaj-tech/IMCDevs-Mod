-- IMCDevs Mod v2: lobby ModMaker and toy-tool catalogue
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("IMCDevsRemotes")
local ModAction = remotes:WaitForChild("ModAction")
local EquipToy = remotes:WaitForChild("EquipToy")

local gui = Instance.new("ScreenGui")
gui.Name = "IMCDevsModMaker"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local function make(class, props, parent)
    local obj = Instance.new(class)
    for k,v in pairs(props) do obj[k] = v end
    obj.Parent = parent
    return obj
end
local function addButton(parent, text, pos, size, callback)
    local b = make("TextButton", {
        Text=text, Position=pos, Size=size, Font=Enum.Font.Legacy, TextSize=16,
        TextColor3=Color3.fromRGB(25,25,25), BackgroundColor3=Color3.fromRGB(195,195,195),
        BorderColor3=Color3.fromRGB(65,65,65)
    }, parent)
    b.MouseButton1Click:Connect(callback)
    return b
end
local panel = make("Frame", {
    Name="ModMakerPanel", Size=UDim2.fromOffset(420,390), Position=UDim2.new(0.5,-210,0.5,-195),
    BackgroundColor3=Color3.fromRGB(215,215,215), BorderSizePixel=2,
    BorderColor3=Color3.fromRGB(55,55,55), Visible=false
}, gui)
make("Frame", {Size=UDim2.new(1,0,0,38), BackgroundColor3=Color3.fromRGB(45,95,155), BorderSizePixel=0}, panel)
make("TextLabel", {
    BackgroundTransparency=1, Position=UDim2.fromOffset(10,2), Size=UDim2.new(1,-20,0,32),
    Text="IMCDevs ModMaker", Font=Enum.Font.Legacy, TextSize=22,
    TextColor3=Color3.new(1,1,1), TextXAlignment=Enum.TextXAlignment.Left
}, panel)
local status = make("TextLabel", {
    BackgroundTransparency=1, Position=UDim2.fromOffset(12,355), Size=UDim2.new(1,-24,0,25),
    Text="Choose a category. Press F6 to toggle this menu.", Font=Enum.Font.Legacy,
    TextSize=14, TextColor3=Color3.fromRGB(35,70,35), TextXAlignment=Enum.TextXAlignment.Left
}, panel)

local tabs = {"BUILD","TOOLS","MANNEQUIN"}
for i, tab in ipairs(tabs) do
    addButton(panel, tab, UDim2.fromOffset(12+(i-1)*132,48), UDim2.fromOffset(126,30), function()
        for _, child in ipairs(panel:GetChildren()) do
            if child:GetAttribute("Page") then child.Visible = child.Name == tab end
        end
    end)
end

local build = make("Frame", {Name="BUILD", BackgroundTransparency=1, Position=UDim2.fromOffset(12,88), Size=UDim2.fromOffset(396,255)}, panel)
build:SetAttribute("Page", true)
local props = {"Block","BigBlock","Pillar","Ball","Wedge"}
local colors = {"Blue","Red","Green","Yellow","Purple","Gray"}
local selectedProp, selectedColor = "Block", "Blue"
for i, p in ipairs(props) do
    addButton(build, p, UDim2.fromOffset(((i-1)%3)*130, math.floor((i-1)/3)*42), UDim2.fromOffset(122,34), function()
        selectedProp = p; status.Text = "Selected shape: " .. p
    end)
end
for i, c in ipairs(colors) do
    addButton(build, c, UDim2.fromOffset(((i-1)%3)*130, 90+math.floor((i-1)/3)*42), UDim2.fromOffset(122,34), function()
        selectedColor = c; status.Text = "Selected color: " .. c
    end)
end
addButton(build, "CREATE PART", UDim2.fromOffset(0,190), UDim2.fromOffset(190,38), function()
    local ok, msg = ModAction:InvokeServer("SpawnProp", selectedProp, selectedColor)
    status.Text = msg or tostring(ok)
end)
addButton(build, "CLEAR MY PARTS", UDim2.fromOffset(200,190), UDim2.fromOffset(190,38), function()
    local ok, msg = ModAction:InvokeServer("ClearMyProps")
    status.Text = msg or tostring(ok)
end)

local toolsPage = make("ScrollingFrame", {
    Name="TOOLS", BackgroundTransparency=1, Position=UDim2.fromOffset(12,88),
    Size=UDim2.fromOffset(396,255), CanvasSize=UDim2.fromOffset(0,800),
    ScrollBarThickness=8, Visible=false
}, panel)
toolsPage:SetAttribute("Page", true)
local toolNames = {
    "Physics Glove","Portal Pointer","Bubble Blaster","Pixel Popper","Confetti Caster",
    "Foam Wand","Neon Sprayer","Starbeam","Prism Blaster","Jelly Launcher",
    "Comet Caster","Rainbow Ray","Cloud Puffer","Plasma Paintbrush","Sparkle Wand",
    "Lemon Zapper","Frost Popper","Lava Lamp Ray","Moonbeam","Soda Streamer",
    "Candy Caster","Holo Pointer","Vortex Wand","Aurora Blaster","Marble Popper",
    "Glowstick Caster","Cosmic Paintgun"
}
make("UIListLayout", {Padding=UDim.new(0,4)}, toolsPage)
for _, name in ipairs(toolNames) do
    addButton(toolsPage, "EQUIP  " .. name, UDim2.new(), UDim2.new(1,-8,0,28), function()
        local ok, msg = EquipToy:InvokeServer(name)
        status.Text = msg or tostring(ok)
    end)
end
toolsPage.CanvasSize = UDim2.fromOffset(0, #toolNames*32)

local mannequinPage = make("Frame", {Name="MANNEQUIN", BackgroundTransparency=1,
    Position=UDim2.fromOffset(12,88), Size=UDim2.fromOffset(396,255), Visible=false}, panel)
mannequinPage:SetAttribute("Page", true)
make("TextLabel", {BackgroundTransparency=1, Size=UDim2.new(1,0,0,65),
    Text="Classic R6 mannequin is displayed in the lobby. Player characters are configured for R6.",
    TextWrapped=true, Font=Enum.Font.Legacy, TextSize=18, TextColor3=Color3.fromRGB(30,30,30)}, mannequinPage)
addButton(mannequinPage, "BACK TO LOBBY", UDim2.fromOffset(0,90), UDim2.fromOffset(190,38), function()
    panel.Visible = false
end)

UserInputService.InputBegan:Connect(function(input, processed)
    if not processed and input.KeyCode == Enum.KeyCode.F6 then
        panel.Visible = not panel.Visible
    end
end)
