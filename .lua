-- init
if not game:IsLoaded() then game.Loaded:Wait() end

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

-- settings
local SilentAimSettings = {
    Enabled = true,       
    TeamCheck = false,
    VisibleCheck = true,  
    SilentAimMethod = "Raycast",
    HitChance = 100,
    FOVRadius = 130,
    FOVVisible = true
}

-- tracer
local tracer = Drawing.new("Line")
tracer.Visible = false
tracer.Color = Color3.fromRGB(54,57,241)
tracer.Thickness = 2
tracer.Transparency = 1

local tracerOutline = Drawing.new("Line")
tracerOutline.Visible = false
tracerOutline.Color = Color3.fromRGB(0,0,0)
tracerOutline.Thickness = 4
tracerOutline.Transparency = 0.5

-- FOV circle
local fovCircle = Drawing.new("Circle")
fovCircle.Visible = SilentAimSettings.FOVVisible
fovCircle.Color = Color3.fromRGB(54,57,241)
fovCircle.Thickness = 2
fovCircle.NumSides = 100
fovCircle.Radius = SilentAimSettings.FOVRadius
fovCircle.Filled = false
fovCircle.Transparency = 1

local fovCircleOutline = Drawing.new("Circle")
fovCircleOutline.Visible = SilentAimSettings.FOVVisible
fovCircleOutline.Color = Color3.fromRGB(0,0,0)
fovCircleOutline.Thickness = 4
fovCircleOutline.NumSides = 100
fovCircleOutline.Radius = SilentAimSettings.FOVRadius
fovCircleOutline.Filled = false
fovCircleOutline.Transparency = 0.5

-- helper functions
local function CalculateChance(Percentage)
    return true -- always hit
end

local function IsPlayerVisible(Player)
    local Char = Player.Character
    local LPChar = LocalPlayer.Character
    if not (Char and LPChar) then return false end
    local positions = {}
    for _, p in pairs(Char:GetChildren()) do
        if p:IsA("BasePart") then
            table.insert(positions, p.Position)
        end
    end
    local Obscuring = Camera:GetPartsObscuringTarget(positions, {LPChar, Char})
    return #Obscuring == 0
end

local function getClosestPlayerPart()
    local closestPart, dist = nil, math.huge
    local mousePos = UserInputService:GetMouseLocation()

    for _, Player in pairs(Players:GetPlayers()) do
        if Player == LocalPlayer then continue end
        if SilentAimSettings.TeamCheck and Player.Team == LocalPlayer.Team then continue end
        if SilentAimSettings.VisibleCheck and not IsPlayerVisible(Player) then continue end

        local Char = Player.Character
        if not Char then continue end
        for _, part in pairs(Char:GetChildren()) do
            if part:IsA("BasePart") then
                local screenPos = Camera:WorldToViewportPoint(part.Position)
                if screenPos.Z < 0 then continue end
                local distance = (Vector2.new(screenPos.X, screenPos.Y) - Vector2.new(mousePos.X, mousePos.Y)).Magnitude
                
                -- only consider if inside FOV
                if distance <= SilentAimSettings.FOVRadius and distance < dist then
                    closestPart, dist = part, distance
                end
            end
        end
    end

    return closestPart
end

-- update tracer and FOV
RunService.RenderStepped:Connect(function()
    local mousePos = UserInputService:GetMouseLocation()
    local target = getClosestPlayerPart()

    -- update tracer
    if SilentAimSettings.Enabled and target then
        local screenPos = Camera:WorldToViewportPoint(target.Position)
        if screenPos.Z > 0 then
            tracer.Visible = true
            tracer.From = Vector2.new(mousePos.X, mousePos.Y)
            tracer.To = Vector2.new(screenPos.X, screenPos.Y)

            tracerOutline.Visible = true
            tracerOutline.From = Vector2.new(mousePos.X, mousePos.Y)
            tracerOutline.To = Vector2.new(screenPos.X, screenPos.Y)
        else
            tracer.Visible = false
            tracerOutline.Visible = false
        end
    else
        tracer.Visible = false
        tracerOutline.Visible = false
    end

    -- update FOV circle
    if SilentAimSettings.FOVVisible then
        fovCircle.Visible = true
        fovCircle.Position = Vector2.new(mousePos.X, mousePos.Y)
        fovCircle.Radius = SilentAimSettings.FOVRadius

        fovCircleOutline.Visible = true
        fovCircleOutline.Position = Vector2.new(mousePos.X, mousePos.Y)
        fovCircleOutline.Radius = SilentAimSettings.FOVRadius
    else
        fovCircle.Visible = false
        fovCircleOutline.Visible = false
    end
end)

-- hooks
local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(self, ...)
    local method = getnamecallmethod()
    local args = {...}

    if SilentAimSettings.Enabled and self == workspace and not checkcaller() and CalculateChance(SilentAimSettings.HitChance) then
        if method == "Raycast" and SilentAimSettings.SilentAimMethod == "Raycast" and #args >= 3 then
            local origin = args[2]
            local targetPart = getClosestPlayerPart()
            if targetPart then
                args[3] = (targetPart.Position - origin).Unit * 1000
                return oldNamecall(self, unpack(args))
            end
        end
    end

    return oldNamecall(self, ...)
end))
