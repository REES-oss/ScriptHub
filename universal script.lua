-- Safeguard / Early exit if environment is broken or not loaded yet
if not game then
    warn("[SkibidiScripts] game is not available - bad executor or not in Roblox?")
    return
end
if not game:IsLoaded() then
    game.Loaded:Wait()
end
local Players = game:WaitForChild("Players", 10)
if not Players then
    warn("[SkibidiScripts] Players service not found")
    return
end
local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then
    warn("[SkibidiScripts] LocalPlayer is nil - cannot continue")
    return
end

-- ────────────────────────────────────────────────────────────────
-- Normal services & cloneref
-- ────────────────────────────────────────────────────────────────
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")
local cloneref = (cloneref or clonereference or function(i) return i end)
local ReplicatedStorage = cloneref(game:GetService("ReplicatedStorage"))

local WindUI
do
    local ok, result = pcall(function()
        return require("./src/Init")
    end)
 
    if ok then
        WindUI = result
    else
        if RunService:IsStudio() then
            WindUI = require(cloneref(ReplicatedStorage:WaitForChild("WindUI"):WaitForChild("Init")))
        else
            local success, err = pcall(function()
                WindUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua", true))()
            end)
            if not success then
                warn("WindUI loadstring failed: " .. tostring(err))
            end
        end
    end
end

if not WindUI then
    warn("WindUI library failed to load. Script stopping.")
    return
end

-- Window
local Window = WindUI:CreateWindow({
    Title = "SkibidiScripts | https://discord.gg/HdKyqSQn4a",
    Folder = "ftgshub",
    Icon = "solar:folder-2-bold-duotone",
    NewElements = true,
    HideSearchBar = false,
 
    OpenButton = {
        Title = "Open SkibidiScripts",
        CornerRadius = UDim.new(1,0),
        StrokeThickness = 3,
        Enabled = true,
        Draggable = true,
        OnlyMobile = false,
        Scale = 0.5,
        Color = ColorSequence.new(
            Color3.fromHex("#30FF6A"),
            Color3.fromHex("#e7ff2f")
        )
    },
    Topbar = {
        Height = 44,
        ButtonsType = "Mac",
    },
})

if not Window then
    warn("Window creation failed")
    return
end

Window:Tag({
    Title = "v" .. WindUI.Version,
    Icon = "github",
    Color = Color3.fromHex("#1c1c1c"),
    Border = true,
})

-- Home Tab
local HomeTab = Window:Tab({
    Title = "Home",
    Icon = "solar:home-2-bold",
    IconColor = Color3.fromHex("#30FF6A"),
    Border = true,
})

do
    local username = LocalPlayer.Name
    local thumbType = Enum.ThumbnailType.HeadShot
    local thumbSize = Enum.ThumbnailSize.Size420x420
    local content, isReady = Players:GetUserThumbnailAsync(LocalPlayer.UserId, thumbType, thumbSize)
    local PLACEHOLDER = "rbxassetid://0"
    
    HomeTab:Image({
        Image = isReady and content or PLACEHOLDER,
        AspectRatio = "1:1",
        Radius = 999,
    })
 
    HomeTab:Paragraph({
        Title = "Welcome, " .. username,
        Desc = "",
        Justify = "Center",
        TextSize = 20,
    })
  
    local executorName = "Unknown"
    if syn then executorName = "Synapse X"
    elseif scriptware then executorName = "Script-Ware"
    elseif fluxus then executorName = "Fluxus"
    elseif electron then executorName = "Electron"
    elseif identifyexecutor then
        local id = identifyexecutor()
        if typeof(id) == "string" and id ~= "" then executorName = id end
    elseif getexecutorname then
        local name = getexecutorname()
        if typeof(name) == "string" and name ~= "" then executorName = name end
    elseif Delta then executorName = "Delta"
    elseif Solara then executorName = "Solara"
    elseif Krnl then executorName = "Krnl"
    end
  
    local status = "Off"
    local success, result = pcall(function()
        return game:HttpGet("https://pastebin.com/raw/K2UmUmvF", true)
    end)
 
    if success and result then
        local lower = result:lower()
        if lower:find("on") then status = "On"
        elseif lower:find("off") then status = "Off" end
    end
 
    HomeTab:Paragraph({
        Title = "Your executor is: " .. executorName,
        Desc = "",
        Justify = "Center",
        TextSize = 18,
    })
 
    HomeTab:Paragraph({
        Title = "Status: " .. status,
        Desc = "",
        Justify = "Center",
        TextSize = 18,
    })
end

-- ────────────────────────────────────────────────────────────────
-- ESP (only other players, small "health: xxx" text)
-- ────────────────────────────────────────────────────────────────
local espEnabled = false
local espHighlights = {}
local espBillboards = {}
local connections = {}

local function createESP(player)
    if player == LocalPlayer then return end
    if not player.Character then return end
    local char = player.Character
    local head = char:FindFirstChild("Head")
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not head or not humanoid then return end
    
    -- Highlight
    local hl = Instance.new("Highlight")
    hl.Name = player.Name .. "_Highlight"
    hl.FillColor = Color3.fromRGB(200, 40, 255)
    hl.FillTransparency = 0.6
    hl.OutlineColor = Color3.fromRGB(255, 255, 255)
    hl.OutlineTransparency = 0
    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    hl.Adornee = char
    hl.Parent = CoreGui
    espHighlights[player] = hl
    
    -- Small billboard
    local bb = Instance.new("BillboardGui")
    bb.Name = player.Name .. "_ESP"
    bb.Adornee = head
    bb.Size = UDim2.new(0, 140, 0, 38)
    bb.StudsOffset = Vector3.new(0, 3.2, 0)
    bb.AlwaysOnTop = true
    bb.LightInfluence = 0
    bb.MaxDistance = 900
    
    local frame = Instance.new("Frame", bb)
    frame.Size = UDim2.new(1,0,1,0)
    frame.BackgroundTransparency = 1
    
    -- Name
    local nameLabel = Instance.new("TextLabel", frame)
    nameLabel.Size = UDim2.new(1,0,0.55,0)
    nameLabel.Position = UDim2.new(0,0,0,0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = player.DisplayName or player.Name
    nameLabel.TextColor3 = Color3.new(1,1,1)
    nameLabel.TextStrokeTransparency = 0.4
    nameLabel.TextStrokeColor3 = Color3.new(0,0,0)
    nameLabel.Font = Enum.Font.SourceSansBold
    nameLabel.TextSize = 14
    
    -- health: xxx
    local healthLabel = Instance.new("TextLabel", frame)
    healthLabel.Size = UDim2.new(1,0,0.45,0)
    healthLabel.Position = UDim2.new(0,0,0.55,0)
    healthLabel.BackgroundTransparency = 1
    healthLabel.TextColor3 = Color3.fromRGB(200,255,200)
    healthLabel.TextStrokeTransparency = 0.5
    healthLabel.TextStrokeColor3 = Color3.new(0,0,0)
    healthLabel.Font = Enum.Font.SourceSans
    healthLabel.TextSize = 12
    healthLabel.TextXAlignment = Enum.TextXAlignment.Center
    
    local function updateHealth()
        if not humanoid or not humanoid.Parent then return end
        local hp = math.floor(humanoid.Health + 0.1)
        healthLabel.Text = "health: " .. hp
        
        if hp > 70 then
            healthLabel.TextColor3 = Color3.fromRGB(100, 255, 120)
        elseif hp > 30 then
            healthLabel.TextColor3 = Color3.fromRGB(255, 220, 80)
        else
            healthLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
        end
    end
    
    updateHealth()
    local healthConn = humanoid.HealthChanged:Connect(updateHealth)
    
    local charAddedConn = player.CharacterAdded:Connect(function(newChar)
        task.wait(0.4)
        if espEnabled and newChar then
            local newHead = newChar:WaitForChild("Head", 6)
            local newHum = newChar:WaitForChild("Humanoid", 6)
            if newHead and newHum then
                hl.Adornee = newChar
                bb.Adornee = newHead
                humanoid = newHum
                pcall(function() healthConn:Disconnect() end)
                healthConn = newHum.HealthChanged:Connect(updateHealth)
                updateHealth()
            end
        end
    end)
    
    bb.Parent = CoreGui
    espBillboards[player] = bb
    connections[player] = {healthConn, charAddedConn}
end

local function removeESP(player)
    if espHighlights[player] then
        espHighlights[player]:Destroy()
        espHighlights[player] = nil
    end
    if espBillboards[player] then
        espBillboards[player]:Destroy()
        espBillboards[player] = nil
    end
    if connections[player] then
        for _, c in pairs(connections[player]) do
            pcall(function() c:Disconnect() end)
        end
        connections[player] = nil
    end
end

local function toggleESP(state)
    espEnabled = state
    if state then
        for _, plr in Players:GetPlayers() do
            task.spawn(createESP, plr)
        end
        connections.playerAdded = Players.PlayerAdded:Connect(function(plr)
            task.delay(0.8, createESP, plr)
        end)
        connections.playerRemoving = Players.PlayerRemoving:Connect(removeESP)
    else
        for _, plr in Players:GetPlayers() do
            removeESP(plr)
        end
        for k, v in pairs(connections) do
            if typeof(v) == "RBXScriptConnection" then
                pcall(function() v:Disconnect() end)
            end
        end
        connections = {}
    end
end

-- Main Scripts Tab ───────────────────────────────────────────────
local MainScriptsTab = Window:Tab({
    Title = "Main Scripts",
    Icon = "solar:folder-with-files-bold",
    IconColor = Color3.fromHex("#30FF6A"),
    Border = true,
})

MainScriptsTab:Toggle({
    Title = "Player ESP",
    Desc = "can see player thru walls can see player and their health",
    Value = false,
    Callback = toggleESP
})

-- Misc Tab ───────────────────────────────────────────────────────
local MiscTab = Window:Tab({
    Title = "Misc",
    Icon = "solar:settings-bold",
    IconColor = Color3.fromHex("#30FF6A"),
    Border = true,
})

-- EmoteClaimer
local emoteClaimerEnabled = false
MiscTab:Toggle({
    Title = "EmoteClaimer",
    Desc = "Auto spins emotes",
    Value = false,
    Callback = function(state)
        emoteClaimerEnabled = state
        if state then
            task.spawn(function()
                while emoteClaimerEnabled do
                    task.wait(0.1)
                    local comm = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("Communicate")
                    if comm then
                        comm:FireServer({Goal = "Emote Spin"})
                    end
                end
            end)
        end
    end,
})

-- Anti-AFK
local antiAfkEnabled = false
local antiAfkConnection
MiscTab:Toggle({
    Title = "Anti-AFK",
    Desc = "Prevents idle kick",
    Value = false,
    Callback = function(state)
        antiAfkEnabled = state
        local VirtualUser = game:GetService("VirtualUser")
        if state then
            if not antiAfkConnection then
                antiAfkConnection = LocalPlayer.Idled:Connect(function()
                    pcall(function()
                        VirtualUser:CaptureController()
                        VirtualUser:ClickButton2(Vector2.new())
                    end)
                end)
            end
        else
            if antiAfkConnection then
                antiAfkConnection:Disconnect()
                antiAfkConnection = nil
            end
        end
    end,
})

-- Rejoin Button
MiscTab:Button({
    Title = "Rejoin Server",
    Desc = "Rejoins the same server (script usually auto-runs again)",
    Callback = function()
        local TeleportService = game:GetService("TeleportService")
        
        WindUI:Notify({
            Title = "Rejoining...",
            Content = "Attempting to rejoin the current server",
            Duration = 4,
        })
        
        task.wait(0.6)
        
        local success, err = pcall(function()
            -- Some executors support queuing code to run after teleport
            if syn and syn.queue_on_teleport then
                syn.queue_on_teleport("loadstring(game:HttpGet('YOUR_SCRIPT_URL_HERE'))()")
            elseif fluxus and fluxus.queue_on_teleport then
                fluxus.queue_on_teleport("")
            end
            
            TeleportService:Teleport(game.PlaceId, LocalPlayer)
        end)
        
        if not success then
            warn("[Rejoin] Failed: " .. tostring(err))
            WindUI:Notify({
                Title = "Rejoin Failed",
                Content = "Could not teleport. Try again or check executor.",
                Duration = 6,
            })
        end
    end,
})

-- Loaded
WindUI:Notify({
    Title = "SkibidiScripts Loaded",
    Content = "version 1.1",
    Duration = 6,
})
