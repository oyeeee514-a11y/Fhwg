-- Silent Aim v7.0 + ESP (исправленный)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local Mouse = LocalPlayer:GetMouse()

local Enabled = false
local FOV = 150
local Prediction = 0.135
local AimPart = "Head"
local TeamCheck = true
local Smoothness = 2
local ShowFOV = true
local FOVColor = Color3.fromRGB(255, 50, 50)
local AutoShoot = false
local WallCheck = true

local ESPEnabled = false
local espObjects = {}

local function removeESP(player)
    local data = espObjects[player]
    if data then
        if data.Billboard then data.Billboard:Destroy() end
        if data.Adornment then data.Adornment:Destroy() end
        espObjects[player] = nil
    end
end

local function createESP(player)
    if player == LocalPlayer then return end
    if TeamCheck and player.Team == LocalPlayer.Team then return end
    local char = player.Character
    if not char then return end
    local head = char:FindFirstChild("Head")
    local primary = char.PrimaryPart
    if not head or not primary then return end
    local humanoid = char:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return end

    removeESP(player)

    local billboard = Instance.new("BillboardGui")
    billboard.Size = UDim2.new(0, 200, 0, 50)
    billboard.StudsOffset = Vector3.new(0, 3, 0)
    billboard.Adornee = head
    billboard.AlwaysOnTop = true
    billboard.Parent = CoreGui

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(1, 0, 1, 0)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = player.Name
    nameLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    nameLabel.TextStrokeTransparency = 0.5
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.TextSize = 18
    nameLabel.Parent = billboard

    local adornment = Instance.new("BoxHandleAdornment")
    adornment.Size = primary.Size + Vector3.new(2, 2, 2)
    adornment.Adornee = primary
    adornment.Color3 = Color3.fromRGB(50, 200, 50)
    adornment.Transparency = 0.3
    adornment.AlwaysOnTop = true
    adornment.ZIndex = 2
    adornment.Parent = Workspace

    espObjects[player] = {
        Billboard = billboard,
        Adornment = adornment
    }
end

local function updateESP()
    if not ESPEnabled then
        for player in pairs(espObjects) do removeESP(player) end
        return
    end

    for _, player in pairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if TeamCheck and player.Team == LocalPlayer.Team then continue end
        local char = player.Character
        if char and char:FindFirstChild("Head") and char.PrimaryPart then
            local humanoid = char:FindFirstChildOfClass("Humanoid")
            if humanoid and humanoid.Health > 0 then
                local data = espObjects[player]
                if not data then
                    createESP(player)
                else
                    local newHead = char.Head
                    local newPrimary = char.PrimaryPart
                    if data.Billboard.Adornee ~= newHead then
                        data.Billboard.Adornee = newHead
                    end
                    if data.Adornment.Adornee ~= newPrimary then
                        data.Adornment.Adornee = newPrimary
                        data.Adornment.Size = newPrimary.Size + Vector3.new(2, 2, 2)
                    end
                end
            else
                removeESP(player)
            end
        else
            removeESP(player)
        end
    end
end

local function isVisible(targetPart)
    if not targetPart then return false end
    local char = LocalPlayer.Character
    if not char then return false end
    local origin = char:FindFirstChild("Head") or char.PrimaryPart
    if not origin then return false end

    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Blacklist
    raycastParams.FilterDescendantsInstances = {char, targetPart.Parent}

    local direction = (targetPart.Position - origin.Position).Unit * (targetPart.Position - origin.Position).Magnitude
    local rayResult = workspace:Raycast(origin.Position, direction, raycastParams)

    if rayResult then
        local hit = rayResult.Instance
        if hit and hit:IsDescendantOf(targetPart.Parent) then
            return true
        else
            return false
        end
    end
    return true
end

local function getTarget()
    local char = LocalPlayer.Character
    if not char or not char.PrimaryPart then return nil end

    local best = nil
    local bestDist = FOV
    local center = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)

    for _, plr in pairs(Players:GetPlayers()) do
        if plr == LocalPlayer then continue end
        if TeamCheck and plr.Team == LocalPlayer.Team then continue end

        local c = plr.Character
        if not c then continue end
        local h = c:FindFirstChildOfClass("Humanoid")
        if not h or h.Health <= 0 then continue end

        local part = c:FindFirstChild(AimPart) or c:FindFirstChild("UpperTorso") or c.PrimaryPart
        if not part then continue end

        if WallCheck and not isVisible(part) then continue end

        local pos, onScreen = Camera:WorldToViewportPoint(part.Position)
        if not onScreen then continue end

        local dist = (Vector2.new(pos.X, pos.Y) - center).Magnitude
        if dist < bestDist then
            bestDist = dist
            best = {Part = part, Player = plr, ViewportPos = Vector2.new(pos.X, pos.Y)}
        end
    end
    return best
end

local function updateAim()
    if not Enabled then return end
    local targetData = getTarget()
    if not targetData then return end

    local targetPos = targetData.Part.Position + targetData.Part.Velocity * Prediction
    local currentCF = Camera.CFrame
    local targetCF = CFrame.new(currentCF.Position, targetPos)

    if Smoothness > 1 then
        Camera.CFrame = currentCF:Lerp(targetCF, 1 / Smoothness)
    else
        Camera.CFrame = targetCF
    end
end

local function doShoot()
    if not AutoShoot or not Enabled then return end
    local targetData = getTarget()
    if targetData and targetData.ViewportPos then
        local x, y = targetData.ViewportPos.X, targetData.ViewportPos.Y
        local VirtualInput = game:GetService("VirtualInputManager")
        if VirtualInput then
            VirtualInput:SendMouseButtonEvent(x, y, 0, true, game, 0)
            task.wait(0.05)
            VirtualInput:SendMouseButtonEvent(x, y, 0, false, game, 0)
        end
    end
end

local FOVCircle
if Drawing and Drawing.new then
    FOVCircle = Drawing.new("Circle")
    FOVCircle.Visible = false
    FOVCircle.Thickness = 2
    FOVCircle.Radius = FOV
    FOVCircle.Color = FOVColor
    FOVCircle.Transparency = 0.3
    FOVCircle.Filled = false
end

RunService.RenderStepped:Connect(function()
    if FOVCircle then
        FOVCircle.Visible = Enabled and ShowFOV
        FOVCircle.Radius = FOV
        FOVCircle.Position = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
        FOVCircle.Color = FOVColor
    end
    updateAim()
    updateESP()
end)

RunService.Heartbeat:Connect(function()
    doShoot()
end)

local function fixMovement()
    local char = LocalPlayer.Character
    if char then
        local humanoid = char:FindFirstChildOfClass("Humanoid")
        if humanoid then humanoid.AutoRotate = true end
        local root = char:FindFirstChild("HumanoidRootPart")
        if root then root.Anchored = false end
    end
end

spawn(function()
    while task.wait(1) do fixMovement() end
end)

LocalPlayer.CharacterAdded:Connect(function()
    task.wait(0.5)
    fixMovement()
end)

Players.PlayerAdded:Connect(function(player)
    player.CharacterAdded:Connect(function()
        task.wait(0.5)
        if ESPEnabled then createESP(player) end
    end)
end)

Players.PlayerRemoving:Connect(function(player)
    removeESP(player)
end)

local gui = Instance.new("ScreenGui", CoreGui)
gui.Name = "SilentAimGUI"
gui.ResetOnSpawn = false

local main = Instance.new("Frame", gui)
main.Size = UDim2.new(0, 400, 0, 500)
main.Position = UDim2.new(0.5, -200, 0.5, -250)
main.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
main.BackgroundTransparency = 0.1
main.BorderSizePixel = 0
main.Active = true
main.Draggable = true

local corner = Instance.new("UICorner", main)
corner.CornerRadius = UDim.new(0, 10)

local title = Instance.new("TextLabel", main)
title.Size = UDim2.new(1, 0, 0, 50)
title.BackgroundTransparency = 1
title.Text = "SILENT AIM v7.0 + ESP"
title.TextColor3 = Color3.fromRGB(255, 50, 50)
title.TextSize = 24
title.Font = Enum.Font.GothamBlack

local toggleBtn = Instance.new("TextButton", main)
toggleBtn.Size = UDim2.new(0, 300, 0, 60)
toggleBtn.Position = UDim2.new(0.5, -150, 0.16, 0)
toggleBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
toggleBtn.Text = "ENABLE SILENT AIM"
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.TextSize = 18
toggleBtn.Font = Enum.Font.GothamBold

local btnCorner = Instance.new("UICorner", toggleBtn)
btnCorner.CornerRadius = UDim.new(0, 10)

local status = Instance.new("TextLabel", main)
status.Size = UDim2.new(1, 0, 0, 30)
status.Position = UDim2.new(0, 0, 0.36, 0)
status.BackgroundTransparency = 1
status.Text = "STATUS: DISABLED"
status.TextColor3 = Color3.fromRGB(255, 100, 100)
status.TextSize = 16
status.Font = Enum.Font.GothamBold

local fovSlider = Instance.new("TextBox", main)
fovSlider.Size = UDim2.new(0, 150, 0, 35)
fovSlider.Position = UDim2.new(0.5, -160, 0.44, 0)
fovSlider.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
fovSlider.Text = "FOV: " .. FOV
fovSlider.TextColor3 = Color3.fromRGB(255, 255, 255)
fovSlider.TextSize = 14
fovSlider.Font = Enum.Font.Gotham

local fovCorner = Instance.new("UICorner", fovSlider)
fovCorner.CornerRadius = UDim.new(0, 5)

local predSlider = Instance.new("TextBox", main)
predSlider.Size = UDim2.new(0, 150, 0, 35)
predSlider.Position = UDim2.new(0.5, 10, 0.44, 0)
predSlider.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
predSlider.Text = "PRED: " .. Prediction
predSlider.TextColor3 = Color3.fromRGB(255, 255, 255)
predSlider.TextSize = 14
predSlider.Font = Enum.Font.Gotham

local predCorner = Instance.new("UICorner", predSlider)
predCorner.CornerRadius = UDim.new(0, 5)

local smoothSlider = Instance.new("TextBox", main)
smoothSlider.Size = UDim2.new(0, 150, 0, 35)
smoothSlider.Position = UDim2.new(0.5, -160, 0.56, 0)
smoothSlider.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
smoothSlider.Text = "SMOOTH: " .. Smoothness
smoothSlider.TextColor3 = Color3.fromRGB(255, 255, 255)
smoothSlider.TextSize = 14
smoothSlider.Font = Enum.Font.Gotham

local smoothCorner = Instance.new("UICorner", smoothSlider)
smoothCorner.CornerRadius = UDim.new(0, 5)

local espBtn = Instance.new("TextButton", main)
espBtn.Size = UDim2.new(0, 300, 0, 40)
espBtn.Position = UDim2.new(0.5, -150, 0.68, 0)
espBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
espBtn.Text = "ESP: OFF"
espBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
espBtn.TextSize = 14
espBtn.Font = Enum.Font.Gotham

local espCorner = Instance.new("UICorner", espBtn)
espCorner.CornerRadius = UDim.new(0, 5)

local wallCheckBtn = Instance.new("TextButton", main)
wallCheckBtn.Size = UDim2.new(0, 300, 0, 40)
wallCheckBtn.Position = UDim2.new(0.5, -150, 0.78, 0)
wallCheckBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
wallCheckBtn.Text = "WALL CHECK: ON"
wallCheckBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
wallCheckBtn.TextSize = 14
wallCheckBtn.Font = Enum.Font.Gotham

local wallCorner = Instance.new("UICorner", wallCheckBtn)
wallCorner.CornerRadius = UDim.new(0, 5)

local autoShootBtn = Instance.new("TextButton", main)
autoShootBtn.Size = UDim2.new(0, 300, 0, 40)
autoShootBtn.Position = UDim2.new(0.5, -150, 0.88, 0)
autoShootBtn.BackgroundColor3 = Color3.fromRGB(50, 50, 50)
autoShootBtn.Text = "AUTO SHOOT: OFF"
autoShootBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
autoShootBtn.TextSize = 14
autoShootBtn.Font = Enum.Font.Gotham

local autoCorner = Instance.new("UICorner", autoShootBtn)
autoCorner.CornerRadius = UDim.new(0, 5)

local teamBtn = Instance.new("TextButton", main)
teamBtn.Size = UDim2.new(0, 300, 0, 40)
teamBtn.Position = UDim2.new(0.5, -150, 0.98, 0)
teamBtn.BackgroundColor3 = Color3.fromRGB(50, 200, 50)
teamBtn.Text = "TEAM CHECK: ON"
teamBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
teamBtn.TextSize = 14
teamBtn.Font = Enum.Font.Gotham

local teamCorner = Instance.new("UICorner", teamBtn)
teamCorner.CornerRadius = UDim.new(0, 5)

local menuBtn = Instance.new("TextButton", gui)
menuBtn.Size = UDim2.new(0, 50, 0, 50)
menuBtn.Position = UDim2.new(0, 20, 0, 20)
menuBtn.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
menuBtn.BackgroundTransparency = 0.2
menuBtn.BorderSizePixel = 0
menuBtn.Text = "🎯"
menuBtn.TextSize = 24
menuBtn.Font = Enum.Font.GothamBlack

local menuCorner = Instance.new("UICorner", menuBtn)
menuCorner.CornerRadius = UDim.new(1, 0)

menuBtn.MouseButton1Click:Connect(function()
    main.Visible = not main.Visible
end)

toggleBtn.MouseButton1Click:Connect(function()
    Enabled = not Enabled
    toggleBtn.BackgroundColor3 = Enabled and Color3.fromRGB(50, 200, 50) or Color3.fromRGB(255, 50, 50)
    toggleBtn.Text = Enabled and "DISABLE SILENT AIM" or "ENABLE SILENT AIM"
    status.Text = Enabled and "STATUS: ENABLED" or "STATUS: DISABLED"
    status.TextColor3 = Enabled and Color3.fromRGB(100, 255, 100) or Color3.fromRGB(255, 100, 100)
end)

espBtn.MouseButton1Click:Connect(function()
    ESPEnabled = not ESPEnabled
    espBtn.BackgroundColor3 = ESPEnabled and Color3.fromRGB(50, 200, 50) or Color3.fromRGB(50, 50, 50)
    espBtn.Text = "ESP: " .. (ESPEnabled and "ON" or "OFF")
    if ESPEnabled then
        for _, player in pairs(Players:GetPlayers()) do
            createESP(player)
        end
    else
        for player in pairs(espObjects) do removeESP(player) end
    end
end)

fovSlider.FocusLost:Connect(function()
    local num = tonumber(fovSlider.Text:gsub("FOV: ", ""))
    if num then
        FOV = math.clamp(num, 50, 1000)
        fovSlider.Text = "FOV: " .. FOV
    end
end)

predSlider.FocusLost:Connect(function()
    local num = tonumber(predSlider.Text:gsub("PRED: ", ""))
    if num then
        Prediction = math.clamp(num, 0, 1)
        predSlider.Text = "PRED: " .. Prediction
    end
end)

smoothSlider.FocusLost:Connect(function()
    local num = tonumber(smoothSlider.Text:gsub("SMOOTH: ", ""))
    if num then
        Smoothness = math.clamp(num, 1, 10)
        smoothSlider.Text = "SMOOTH: " .. Smoothness
    end
end)

wallCheckBtn.MouseButton1Click:Connect(function()
    WallCheck = not WallCheck
    wallCheckBtn.BackgroundColor3 = WallCheck and Color3.fromRGB(50, 200, 50) or Color3.fromRGB(50, 50, 50)
    wallCheckBtn.Text = "WALL CHECK: " .. (WallCheck and "ON" or "OFF")
end)

autoShootBtn.MouseButton1Click:Connect(function()
    AutoShoot = not AutoShoot
    autoShootBtn.BackgroundColor3 = AutoShoot and Color3.fromRGB(50, 200, 50) or Color3.fromRGB(50, 50, 50)
    autoShootBtn.Text = "AUTO SHOOT: " .. (AutoShoot and "ON" or "OFF")
end)

teamBtn.MouseButton1Click:Connect(function()
    TeamCheck = not TeamCheck
    teamBtn.BackgroundColor3 = TeamCheck and Color3.fromRGB(50, 200, 50) or Color3.fromRGB(50, 50, 50)
    teamBtn.Text = "TEAM CHECK: " .. (TeamCheck and "ON" or "OFF")
end)

UserInputService.InputBegan:Connect(function(input)
    if input.KeyCode == Enum.KeyCode.RightShift then
        main.Visible = not main.Visible
    end
end)
