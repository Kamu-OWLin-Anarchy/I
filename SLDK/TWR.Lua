
local startTime = os.clock()
wait(1.3)

pcall(function()
    loadstring(game:HttpGet("https://raw.githubusercontent.com/Pixeluted/adoniscries/main/Source.lua", true))()
end)

if not game:IsLoaded() then
    game.Loaded:Wait()
end

if not syn or not protectgui then
    getgenv().protectgui = function() end
end

--=============================================================
--  NextUI
--=============================================================
local NextUI = loadstring(game:HttpGet("https://diser.me/nextui/source.lua"))()
local F = NextUI.Flags
local C = Color3.fromRGB

NextUI:AddThemes({
    Phoenix  = { Window = C(17, 18, 22), Side = C(10, 11, 13), Panel = C(21, 22, 27), Card = C(25, 27, 33), Element = C(34, 37, 45), Hover = C(45, 48, 60), Border = C(102, 105, 114), Accent = C(241, 137, 101), Text = C(228, 232, 247), Sub = C(149, 155, 180), Off = C(58, 61, 70) },
    Nocturne = { Window = C(16, 24, 33), Side = C(12, 17, 24), Panel = C(20, 30, 42), Card = C(25, 37, 51), Element = C(33, 48, 66), Hover = C(42, 62, 86), Border = C(106, 115, 126), Accent = C(230, 88, 162), Text = C(237, 242, 248), Sub = C(136, 155, 178), Off = C(50, 70, 93) },
    Sun      = { Window = C(245, 243, 245), Side = C(236, 232, 236), Panel = C(248, 247, 248), Card = C(252, 252, 252), Element = C(240, 236, 240), Hover = C(233, 228, 233), Border = C(176, 176, 176), Accent = C(214, 135, 0), Text = C(0, 0, 0), Sub = C(122, 104, 121), Off = C(206, 198, 206) },
    Gecko    = { Window = C(25, 27, 28), Side = C(19, 21, 21), Panel = C(30, 32, 33), Card = C(36, 39, 40), Element = C(48, 52, 53), Hover = C(62, 67, 68), Border = C(115, 118, 119), Accent = C(203, 244, 85), Text = C(245, 246, 247), Sub = C(139, 170, 179), Off = C(70, 72, 73), OnAccent = C(24, 29, 12) },
    Midnight = { Window = C(13, 11, 15), Side = C(6, 5, 7), Panel = C(18, 15, 20), Card = C(25, 21, 29), Element = C(36, 30, 41), Hover = C(49, 41, 56), Border = C(108, 103, 112), Accent = C(156, 100, 232), Text = C(243, 238, 248), Sub = C(158, 140, 172), Off = C(61, 54, 68) },
    Gold     = { Window = C(12, 12, 14), Side = C(8, 8, 10), Panel = C(15, 15, 18), Card = C(20, 20, 24), Element = C(28, 28, 33), Hover = C(47, 47, 47), Border = C(109, 109, 112), Accent = C(136, 110, 68), Text = C(255, 255, 255), Sub = C(130, 132, 144), Off = C(48, 48, 58) },
    Doir     = { Window = C(10, 8, 9), Side = C(5, 4, 5), Panel = C(8, 6, 7), Card = C(14, 10, 12), Element = C(23, 17, 20), Hover = C(36, 26, 31), Border = C(104, 97, 101), Accent = C(4, 0, 255), Text = C(250, 240, 245), Sub = C(150, 125, 136), Off = C(44, 32, 38) },
})

local UNLOADED = false
local oldNamecall   -- 提前声明，unloadAll 里要引用

--=============================================================
--  设置表
--=============================================================
local SilentAimSettings = {
    Enabled = true,
    ClassName = "Zombie Silent Aim",
    ToggleKey = "Tab",
    TeamCheck = false,
    VisibleCheck = false,
    TargetPart = "HumanoidRootPart",
    SilentAimMethod = "Raycast",
    FOVRadius = 400,
    FOVVisible = true,
    ShowSilentAimTarget = true,
    MouseHitPrediction = false,
    MouseHitPredictionAmount = 0.165,
    HitChance = 100,
    HeadshotChanceEnabled = false,
    HeadshotChance = 0,
    FixedFOV = true,
    TargetIndicatorRadius = 20,
    CrosshairLength = 30,
    CrosshairGap = 5,
    IndicatorRotationEnabled = false,
    IndicatorRotationSpeed = 1,
    IndicatorRainbowEnabled = false,
    IndicatorRainbowSpeed = 1,
    MaxDistance = 2000,
    MinDistance = 0,
    DistanceLimit = true,
    PriorityMode = "准星最近",
    TargetInfoStyle = "面板",
    ShowTargetName = true,
    ShowTargetHealth = true,
    ShowTargetDistance = true,
    ShowTargetCategory = false,
    ShowDamageNotifier = false,
    HighlightEnabled = true,
    HighlightRainbowEnabled = true,
    HighlightColor = Color3.fromRGB(255, 255, 0),
    IndependentPanelPosition = "200,200",
    IndependentPanelPinned = false,
    LeakAndHitMode = false,
    Wallbang = true,
    EnableNameTargeting = false,
    WhitelistedNames = {},
    BlacklistedNames = {},
    ShowTracer = false,
    Tracer_Y_Offset = 0,
    TracerColor = Color3.fromRGB(255, 255, 0),
    IndicatorColor = Color3.fromRGB(255, 0, 0),
    IndicatorStyle = "Circle",
    WhitelistPath = {},
    IndicatorBreathingEnabled = true,
    IndicatorBreathingSpeed = 1,
    IndicatorBreathingMin = 0.8,
    IndicatorBreathingMax = 1.2,
    ThreeLineCrosshairEnabled = true,
    ThreeLineCrosshairLength = 30,
    ThreeLineCrosshairGap = 5,
    InfAmmo = true,
    ACB = false,
    ESPIM = false,
    HitSound = "关闭",
}

local Config = {
    ESP_Players = false,
    ESP_Zombies = false,
    Chams_FillTransparency = 0.5,
    Chams_OutlineTransparency = 0.1,
    Hitbox_Enabled = false,
    Hitbox_Size = 15,
    Hitbox_Transparency = 0.5,
    Hitbox_Rainbow = false,
    Hitbox_Pulse = false,
    Hitbox_Glow = true,
    Hitbox_Color = Color3.fromRGB(255, 60, 60),
    InfAmmo = true,
    AC_Bypass = false,
    Speed = false,
}

getgenv().SilentAimSettings = SilentAimSettings

--=============================================================
--  服务与常用引用
--=============================================================
local Camera = workspace.CurrentCamera
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local Debris = game:GetService("Debris")
local CoreGui = game:GetService("CoreGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()

local GetPlayers = Players.GetPlayers
local WorldToViewportPoint = Camera.WorldToViewportPoint
local RenderStepped = RunService.RenderStepped
local GetMouseLocation = UserInputService.GetMouseLocation

local resume = coroutine.resume
local create = coroutine.create

local ValidTargetParts = { "Head", "HumanoidRootPart" }
local PredictionAmount = 0.165

local currentTargetPart = nil
local currentHighlight = nil
local currentRotationAngle = 0
local currentIndicatorHue = 0
local zombieList = {}
local targetMap = {}
local recentShots = {}
local pendingDamage = {}

local lockedTargetObject = nil

--=============================================================
--  Drawing 指示器
--=============================================================
local target_indicator_circle = Drawing.new("Circle")
target_indicator_circle.Visible = false
target_indicator_circle.ZIndex = 1000
target_indicator_circle.Thickness = 2
target_indicator_circle.Filled = false

local target_indicator_lines = {}
for i = 1, 5 do
    local line = Drawing.new("Line")
    line.Visible = false
    line.ZIndex = 1000
    line.Thickness = 2
    table.insert(target_indicator_lines, line)
end

local tracer_line = Drawing.new("Line")
tracer_line.Visible = false
tracer_line.ZIndex = 998
tracer_line.Color = SilentAimSettings.TracerColor
tracer_line.Thickness = 1
tracer_line.Transparency = 0.15

local overhead_info_texts = {
    Name = Drawing.new("Text"),
    Health = Drawing.new("Text"),
    Distance = Drawing.new("Text"),
    Category = Drawing.new("Text"),
}
for _, text in pairs(overhead_info_texts) do
    text.Visible = false
    text.ZIndex = 1001
    text.Font = Drawing.Fonts.Plex
    text.Size = 14
    text.Color = Color3.fromRGB(255, 255, 255)
    text.Center = true
    text.Outline = true
end

local panel_info_bg = Drawing.new("Square")
panel_info_bg.Visible = false
panel_info_bg.ZIndex = 1002
panel_info_bg.Color = Color3.fromRGB(0, 0, 0)
panel_info_bg.Thickness = 0
panel_info_bg.Filled = true
panel_info_bg.Transparency = 0.5

local panel_info_texts = {
    Name = Drawing.new("Text"),
    Health = Drawing.new("Text"),
    Distance = Drawing.new("Text"),
    Category = Drawing.new("Text"),
}
for _, text in pairs(panel_info_texts) do
    text.Visible = false
    text.ZIndex = 1003
    text.Font = Drawing.Fonts.Plex
    text.Size = 14
    text.Color = Color3.fromRGB(255, 255, 255)
    text.Center = false
    text.Outline = true
end

--=============================================================
--  FOV 圈
--=============================================================
local FOVCircleGui = Instance.new("ScreenGui", LocalPlayer:WaitForChild("PlayerGui"))
FOVCircleGui.Name = "FOVCircleGui"
FOVCircleGui.ResetOnSpawn = false
FOVCircleGui.IgnoreGuiInset = true
FOVCircleGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local FOVCircleFrame = Instance.new("Frame", FOVCircleGui)
FOVCircleFrame.Name = "FOVCircleFrame"
FOVCircleFrame.AnchorPoint = Vector2.new(0.5, 0.5)
FOVCircleFrame.Position = UDim2.fromScale(0.5, 0.5)
FOVCircleFrame.BackgroundTransparency = 1

local FOVStroke = Instance.new("UIStroke", FOVCircleFrame)
FOVStroke.Name = "FOVStroke"
FOVStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
FOVStroke.Thickness = 1
FOVStroke.Transparency = 0.5
FOVStroke.Color = Color3.fromRGB(54, 57, 241)

local FOVCorner = Instance.new("UICorner", FOVCircleFrame)
FOVCorner.Name = "FOVCorner"
FOVCorner.CornerRadius = UDim.new(1, 0)

--=============================================================
--  独立信息面板
--=============================================================
local IndependentPanelGui = Instance.new("ScreenGui", LocalPlayer:WaitForChild("PlayerGui"))
IndependentPanelGui.Name = "IndependentPanelGui"
IndependentPanelGui.ResetOnSpawn = false
IndependentPanelGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

local IndependentPanelFrame = Instance.new("Frame", IndependentPanelGui)
IndependentPanelFrame.Name = "PanelFrame"
IndependentPanelFrame.Size = UDim2.fromOffset(160, 100)
IndependentPanelFrame.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
IndependentPanelFrame.BackgroundTransparency = 0.3
IndependentPanelFrame.BorderSizePixel = 1
IndependentPanelFrame.BorderColor3 = Color3.new(1, 1, 1)
IndependentPanelFrame.Visible = false
IndependentPanelFrame.Active = true

local IPCorner = Instance.new("UICorner", IndependentPanelFrame)
IPCorner.CornerRadius = UDim.new(0, 4)

local IPListLayout = Instance.new("UIListLayout", IndependentPanelFrame)
IPListLayout.Padding = UDim.new(0, 5)
IPListLayout.SortOrder = Enum.SortOrder.LayoutOrder
IPListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
IPListLayout.VerticalAlignment = Enum.VerticalAlignment.Center

local independent_panel_texts = {}
for i, name in ipairs({ "Name", "Health", "Distance", "Category" }) do
    local label = Instance.new("TextLabel", IndependentPanelFrame)
    label.Name = name
    label.Size = UDim2.new(1, -10, 0, 15)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.SourceSans
    label.TextSize = 14
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.LayoutOrder = i
    independent_panel_texts[name] = label
end

IndependentPanelFrame.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 and IndependentPanelFrame.Draggable then
        IndependentPanelFrame.Position = UDim2.fromOffset(UserInputService:GetMouseLocation().X, UserInputService:GetMouseLocation().Y)
    end
end)
IndependentPanelFrame.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 and IndependentPanelFrame.Draggable then
        SilentAimSettings.IndependentPanelPosition = IndependentPanelFrame.Position.X.Offset .. "," .. IndependentPanelFrame.Position.Y.Offset
    end
end)

--=============================================================
--  音效 / 颜色
--=============================================================
local HitSounds = {
    ["bell"] = "rbxassetid://8679627751",
    ["metal"] = "rbxassetid://3125624765",
    ["click"] = "rbxassetid://17755696142",
    ["exp"] = "rbxassetid://10070796384",
}

local rainbowColor = Color3.fromHSV(0, 1, 1)
task.spawn(function()
    while task.wait() do
        if UNLOADED then break end
        local hue = (tick() % 6) / 6
        rainbowColor = Color3.fromHSV(hue, 1, 1)
    end
end)

local function playHitSound(soundId)
    local sound = Instance.new("Sound")
    sound.Parent = CoreGui
    sound.SoundId = soundId
    sound.Volume = 0.6
    sound:Play()
    Debris:AddItem(sound, sound.TimeLength + 0.2)
end

function CalculateChance(Percentage)
    Percentage = math.floor(Percentage)
    return math.random() <= Percentage / 100
end

pcall(function()
    local MainFileName = "ZombieSilentAim"
    if not isfolder(MainFileName) then makefolder(MainFileName) end
    local sub = string.format("%s/%s", MainFileName, tostring(game.PlaceId))
    if not isfolder(sub) then makefolder(sub) end
end)

--=============================================================
--  工具函数
--=============================================================
local function getPositionOnScreen(Vector)
    local Vec3, OnScreen = WorldToViewportPoint(Camera, Vector)
    return Vector2.new(Vec3.X, Vec3.Y), OnScreen
end

local function getDirection(Origin, Position)
    return (Position - Origin).Unit * 1000
end

local function isZombie(obj)
    return obj:IsA("Model") and obj:FindFirstChild("Humanoid") and obj.Humanoid.Health > 0 and obj:FindFirstChild("HumanoidRootPart")
end

local function isPlayerModel(model)
    if model == LocalPlayer.Character then return true end
    return Players:GetPlayerFromCharacter(model) ~= nil
end

function getTargetCategory(character)
    if not character then return "无" end
    if character:FindFirstChild("Humanoid") then
        return "僵尸"
    end
    return "未知"
end

local function collectZombies()
    local list = {}
    local entities = workspace:FindFirstChild("Entities")
    local infected = entities and entities:FindFirstChild("Infected")

    if infected then
        for _, v in ipairs(infected:GetChildren()) do
            if isZombie(v) then
                table.insert(list, v)
            end
        end
        return list
    end

    local root = entities or workspace
    for _, v in ipairs(root:GetDescendants()) do
        if v:IsA("Model") and isZombie(v) and not isPlayerModel(v) then
            table.insert(list, v)
        end
    end
    return list
end

local function updateZombies()
    if not workspace:FindFirstChild("Entities") and not workspace.Entities then
        -- 没有 Entities 时仍然尝试从 workspace 里找
    end
    zombieList = collectZombies()
end

local function isBlacklisted(name)
    local lowerName = name:lower()
    for _, blacklistedName in ipairs(SilentAimSettings.BlacklistedNames) do
        if blacklistedName:lower() == lowerName then
            return true
        end
    end
    return false
end

local function isPartVisible(part, customOrigin)
    if not part then return false end
    local localCharacter = LocalPlayer.Character
    if not localCharacter then return false end
    local origin = customOrigin or Camera.CFrame.Position
    local direction = part.Position - origin
    local raycastParams = RaycastParams.new()
    raycastParams.FilterType = Enum.RaycastFilterType.Exclude
    raycastParams.FilterDescendantsInstances = { localCharacter, part.Parent }
    local raycastResult = workspace:Raycast(origin, direction.Unit * direction.Magnitude, raycastParams)
    return not raycastResult
end

local function getZombieTarget()
    local LocalPlayerCharacter = LocalPlayer.Character
    if not LocalPlayerCharacter or not LocalPlayerCharacter:FindFirstChild("HumanoidRootPart") then return nil end
    local localRoot = LocalPlayerCharacter.HumanoidRootPart

    local AimPoint = SilentAimSettings.FixedFOV and (Camera.ViewportSize / 2) or GetMouseLocation(UserInputService)
    local candidates = {}

    local useLimit = SilentAimSettings.DistanceLimit
    local maxDist = useLimit and SilentAimSettings.MaxDistance or math.huge
    local minDist = useLimit and SilentAimSettings.MinDistance or 0

    for _, zombie in ipairs(zombieList) do
        if not isBlacklisted(zombie.Name) then
            local Humanoid = zombie and zombie:FindFirstChildOfClass("Humanoid")
            if zombie and Humanoid and Humanoid.Health > 0 then
                local partForChecks = zombie:FindFirstChild(SilentAimSettings.TargetPart) or zombie.PrimaryPart or zombie:FindFirstChild("HumanoidRootPart")
                if partForChecks then
                    if not (SilentAimSettings.VisibleCheck and not isPartVisible(partForChecks, LocalPlayerCharacter.Head.Position)) then
                        local physicalDist = (localRoot.Position - partForChecks.Position).Magnitude
                        if physicalDist <= maxDist and physicalDist >= minDist then
                            if SilentAimSettings.PriorityMode == "最近的人(无FOV)" then
                                table.insert(candidates, { character = zombie, fov = math.huge, dist = physicalDist, health = Humanoid.Health })
                            else
                                local ScreenPosition, OnScreen = getPositionOnScreen(partForChecks.Position)
                                if OnScreen then
                                    local fovDist = (AimPoint - ScreenPosition).Magnitude
                                    if fovDist <= SilentAimSettings.FOVRadius then
                                        table.insert(candidates, { character = zombie, fov = fovDist, dist = physicalDist, health = Humanoid.Health })
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    if #candidates == 0 then return nil end
    table.sort(candidates, function(a, b)
        if SilentAimSettings.PriorityMode == "最低血量" then
            return a.health < b.health
        elseif SilentAimSettings.PriorityMode == "距离最近" or SilentAimSettings.PriorityMode == "最近的人(无FOV)" then
            return a.dist < b.dist
        else
            return a.fov < b.fov
        end
    end)
    return candidates[1].character
end

function getPolygonPoints(center, radius, sides)
    local points = {}
    local rotationOffset = SilentAimSettings.IndicatorRotationEnabled and currentRotationAngle or 0
    for i = 1, sides do
        local angle = (i - 1) * (2 * math.pi / sides) - (math.pi / 2) + rotationOffset
        table.insert(points, Vector2.new(center.X + radius * math.cos(angle), center.Y + radius * math.sin(angle)))
    end
    return points
end

function hideAllVisuals()
    target_indicator_circle.Visible = false
    for _, line in ipairs(target_indicator_lines) do line.Visible = false end
    for _, text in pairs(overhead_info_texts) do text.Visible = false end
    panel_info_bg.Visible = false
    for _, text in pairs(panel_info_texts) do text.Visible = false end
    if IndependentPanelFrame then IndependentPanelFrame.Visible = false end
end

--=============================================================
--  ESP / Chams / Hitbox 基础设施
--=============================================================
local ESP_UI = Instance.new("ScreenGui")
ESP_UI.Name = "ESP_UI"
ESP_UI.ResetOnSpawn = false
ESP_UI.IgnoreGuiInset = true
ESP_UI.Parent = LocalPlayer:WaitForChild("PlayerGui")

local ZombieList = {}
local espObjects = {}
local chamsObjects = {}
local originalData = {}
local hitboxGlows = {}
local networkOwners = {}
local acActive = false

local function updateZombieList()
    local list = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Model") then
            local hum = obj:FindFirstChildOfClass("Humanoid")
            if hum and not isPlayerModel(obj) then
                list[obj] = true
            end
        end
    end
    ZombieList = list
end

local function applyChams(model, color, fillTrans, outlineTrans)
    local existing = chamsObjects[model]
    if existing and existing.Parent then
        existing.FillColor = color
        existing.OutlineColor = color
        existing.FillTransparency = fillTrans
        existing.OutlineTransparency = outlineTrans
        existing.Enabled = true
        return
    end

    local highlight = Instance.new("Highlight")
    highlight.Name = "Chams"
    highlight.Adornee = model
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.FillColor = color
    highlight.OutlineColor = color
    highlight.FillTransparency = fillTrans
    highlight.OutlineTransparency = outlineTrans
    highlight.Parent = model

    chamsObjects[model] = highlight
end

local function removeChams(model)
    local existing = chamsObjects[model]
    if existing then
        existing:Destroy()
        chamsObjects[model] = nil
    end
end

local function createESP(model, isPlayerTarget)
    if espObjects[model] then return end

    local hrp = model:FindFirstChild("HumanoidRootPart")
    local head = model:FindFirstChild("Head")
    local humanoid = model:FindFirstChildOfClass("Humanoid")
    if not hrp or not head or not humanoid then return end

    local objs = {}

    local box = Instance.new("Frame")
    box.BackgroundTransparency = 1
    box.BorderSizePixel = 1
    box.BorderColor3 = isPlayerTarget and Color3.fromRGB(0, 120, 255) or Color3.fromRGB(255, 40, 40)
    box.Visible = false
    box.Parent = ESP_UI
    objs.Box = box

    local nameLabel = Instance.new("TextLabel")
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = model.Name
    nameLabel.TextColor3 = isPlayerTarget and Color3.fromRGB(180, 215, 255) or Color3.fromRGB(255, 150, 150)
    nameLabel.TextStrokeTransparency = 0.3
    nameLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    nameLabel.TextScaled = false
    nameLabel.TextSize = 13
    nameLabel.Font = Enum.Font.GothamSemibold
    nameLabel.Visible = false
    nameLabel.Parent = ESP_UI
    objs.Name = nameLabel

    espObjects[model] = objs

    model.AncestryChanged:Connect(function(_, parent)
        if not parent then
            for _, o in pairs(objs) do
                if o then o:Destroy() end
            end
            espObjects[model] = nil
        end
    end)
end

local function removeESP(model)
    local objs = espObjects[model]
    if objs then
        for _, o in pairs(objs) do
            if o then o:Destroy() end
        end
        espObjects[model] = nil
    end
end

local function updateESP(model, objs, hrp, head, humanoid)
    if not objs then return end

    if not hrp or not head or not humanoid then
        if objs.Box then objs.Box.Visible = false end
        if objs.Name then objs.Name.Visible = false end
        return
    end

    local hrpPos = hrp.Position
    local rootVec, rootOn = Camera:WorldToViewportPoint(hrpPos)
    local headVec = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.8, 0))
    local feetVec = Camera:WorldToViewportPoint(hrpPos - Vector3.new(0, 3, 0))

    local visible = rootOn and rootVec.Z > 0 and headVec.Z > 0 and feetVec.Z > 0
    local viewport = Camera.ViewportSize

    if visible then
        local margin = 500
        if headVec.X < -margin or headVec.X > viewport.X + margin
            or headVec.Y < -margin or headVec.Y > viewport.Y + margin then
            visible = false
        end
    end

    if not visible then
        if objs.Box then objs.Box.Visible = false end
        if objs.Name then objs.Name.Visible = false end
        return
    end

    local topLeft = Vector2.new(math.min(headVec.X, feetVec.X), math.min(headVec.Y, feetVec.Y))
    local bottomRight = Vector2.new(math.max(headVec.X, feetVec.X), math.max(headVec.Y, feetVec.Y))
    local width = bottomRight.X - topLeft.X
    local height = bottomRight.Y - topLeft.Y
    local centerX = (topLeft.X + bottomRight.X) / 2

    if objs.Box then
        objs.Box.Visible = true
        objs.Box.Size = UDim2.fromOffset(width, height)
        objs.Box.Position = UDim2.fromOffset(topLeft.X, topLeft.Y)
    end

    if objs.Name then
        objs.Name.Visible = true
        local textWidth = math.max(60, width)
        objs.Name.Size = UDim2.fromOffset(textWidth, 16)
        objs.Name.Position = UDim2.fromOffset(centerX - (textWidth / 2), topLeft.Y - 18)
    end
end

local function getHitboxColor()
    if Config.Hitbox_Rainbow then
        return Color3.fromHSV((tick() / 2) % 1, 1, 1)
    end
    if Config.Hitbox_Pulse then
        local pulse = (math.sin(tick() * 3) + 1) / 2
        return Config.Hitbox_Color:Lerp(Color3.new(1, 1, 1), pulse * 0.5)
    end
    return Config.Hitbox_Color
end

local function applyHitbox(model, size, transparency)
    if not ZombieList[model] then return end
    if isPlayerModel(model) then return end

    local humanoid = model:FindFirstChildOfClass("Humanoid")
    if not humanoid then return end

    local head = model:FindFirstChild("Head")
    if not head then return end

    if not originalData[model] then
        originalData[model] = {
            Size = head.Size,
            Color = head.Color,
            Transparency = head.Transparency,
            CanCollide = head.CanCollide,
            Massless = head.Massless,
            Material = head.Material,
        }
    end

    local color = getHitboxColor()

    head.Size = Vector3.new(size, size, size)
    head.Transparency = transparency
    head.Color = color
    head.Material = Enum.Material.Neon
    head.CanCollide = false
    head.Massless = true

    if not networkOwners[model] then
        pcall(function() head:SetNetworkOwner(LocalPlayer) end)
        networkOwners[model] = true
    end

    if Config.Hitbox_Glow then
        local glow = hitboxGlows[model]
        if not glow or not glow.Parent then
            glow = Instance.new("Highlight")
            glow.Name = "HitboxGlow"
            glow.Adornee = model
            glow.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            glow.FillTransparency = 0.85
            glow.OutlineTransparency = 0
            glow.Parent = model
            hitboxGlows[model] = glow
        end
        glow.FillColor = color
        glow.OutlineColor = color
        glow.Enabled = true
    elseif hitboxGlows[model] then
        hitboxGlows[model]:Destroy()
        hitboxGlows[model] = nil
    end
end

local function restoreHitbox(model)
    if originalData[model] then
        local head = model:FindFirstChild("Head")
        if head then
            head.Size = originalData[model].Size
            head.Color = originalData[model].Color
            head.Transparency = originalData[model].Transparency
            head.CanCollide = originalData[model].CanCollide
            head.Massless = originalData[model].Massless
            head.Material = originalData[model].Material
        end
        originalData[model] = nil
    end
    if hitboxGlows[model] then
        hitboxGlows[model]:Destroy()
        hitboxGlows[model] = nil
    end
    networkOwners[model] = nil
end

local function restoreAllHitboxes()
    for model in pairs(originalData) do
        restoreHitbox(model)
    end
    for _, glow in pairs(hitboxGlows) do
        glow:Destroy()
    end
    hitboxGlows = {}
    networkOwners = {}
end

--=============================================================
--  无限子弹 / 反作弊
--=============================================================
local function setupAmmoHook()
    local success, module = pcall(function()
        return require(LocalPlayer.PlayerScripts.Client.Interact)
    end)
    if not success or not module then return end

    local originalUpdate = module.Update

    module.Update = function(self, ...)
        local args = { ... }
        if args[1] and args[1].Equipped then
            local weapon = args[3][args[1].Equipped]
            local weaponStats = args[1].WeaponModule.Stats
            if weaponStats and weapon then
                if weaponStats.Mag and Config.InfAmmo then weapon.Mag = weaponStats.Mag end
                if weaponStats.Pool and Config.InfAmmo then weapon.Pool = weaponStats.Pool end
            end
        end
        return originalUpdate(self, unpack(args))
    end
end

local function enableACBypass()
    if acActive then return end
    acActive = true

    pcall(function() LocalPlayer.Kick = function() end end)

    local mt = getrawmetatable(game)
    local oldNC = mt.__namecall
    local oldIdx = mt.__index
    local oldNewIdx = mt.__newindex

    setreadonly(mt, false)

    mt.__namecall = newcclosure(function(self, ...)
        local method = getnamecallmethod()
        if method == "FireServer" or method == "InvokeServer" then
            local args = { ... }
            if args[1] == "CheatKick" or args[1] == "Kick" or args[1] == "Ban" then
                return
            end
            for _, arg in ipairs(args) do
                if type(arg) == "string" then
                    local lower = arg:lower()
                    if lower:find("anticheat") or lower:find("detect")
                        or lower:find("ban") or lower:find("kick")
                        or lower:find("exploit") or lower:find("cheat")
                        or lower:find("hack") or lower:find("report") then
                        return
                    end
                end
            end
        end
        return oldNC(self, ...)
    end)

    mt.__index = newcclosure(function(self, key)
        if self:IsA("Humanoid") then
            if key == "WalkSpeed" and Config.Speed then
                return 16
            end
            if key == "JumpPower" then
                return 50
            end
            if key == "JumpHeight" then
                return 7.2
            end
            if key == "HipHeight" then
                return 2
            end
        end
        return oldIdx(self, key)
    end)

    mt.__newindex = newcclosure(function(self, key, value)
        if self:IsA("Humanoid") then
            if key == "WalkSpeed" and not Config.Speed then
                return oldNewIdx(self, key, 16)
            end
            if key == "JumpPower" and value > 50 then
                return oldNewIdx(self, key, 50)
            end
        end
        return oldNewIdx(self, key, value)
    end)

    setreadonly(mt, true)

    for _, obj in ipairs(game:GetDescendants()) do
        if obj:IsA("LocalScript") or obj:IsA("Script") then
            local n = obj.Name:lower()
            if n:find("anti") or n:find("detect") or n:find("guard")
                or n:find("security") or n:find("integrity") or n:find("verify") then
                pcall(function() obj.Disabled = true end)
            end
        end
    end
end

local function disableACBypass()
    acActive = false
end

task.spawn(function()
    task.wait(3)
    if not UNLOADED then setupAmmoHook() end
end)

--=============================================================
--  NEXTUI  窗口
--=============================================================
local Window = NextUI:CreateWindow({
    Title = "留下的人 | TWR",
    SubTitle = "By:Mjay  ·  v2.0-YXC",
    Size = Vector2.new(900, 600),
    TabWidth = 190,
    Collapsible = true,
    Theme = "Rose",
    Glass = true,
    ToggleKeys = { Enum.KeyCode.RightShift, Enum.KeyCode.Insert },
})

local Watermark = NextUI:CreateWatermark({ Title = "TWR · SilentAim" })
Watermark:AddPlayer()
Watermark:AddFPS()
Watermark:AddTime()

local KeyList = NextUI:CreateKeybindList({ Key = Enum.KeyCode.K, Visible = true })

Window:AddCategory("瞄准系统")
local TabMain = Window:AddTab({ Title = "主要", Icon = "mouse-pointer-click" })
local TabVisual = Window:AddTab({ Title = "视觉", Icon = "eye" })
local TabManage = Window:AddTab({ Title = "管理", Icon = "list-checks" })

Window:AddCategory("战斗辅助")
local TabHitbox = Window:AddTab({ Title = "范围", Icon = "box" })
local TabESP = Window:AddTab({ Title = "透视", Icon = "layers" })
local TabChar = Window:AddTab({ Title = "角色", Icon = "fingerprint" })
local TabFun = Window:AddTab({ Title = "娱乐", Icon = "star" })

Window:AddCategory("其他")
local TabUI = Window:AddTab({ Title = "UI 设置", Icon = "settings" })

--=============================================================
--  Tab 主要
--=============================================================
TabMain:AddImage({
    Image = "rbxassetid://114862678460165",
    Title = "留下的人 | TWR",
    Description = "点击复制联系邮箱  MJ4YsubDEVs@163.com",
    Height = 110,
    Badge = "v2.0",
    Callback = function()
        if setclipboard then
            setclipboard("MJ4YsubDEVs@163.com")
            NextUI:Success("已复制", "MJ4YsubDEVs@163.com")
        else
            NextUI:Warning("不支持", "执行器没有 setclipboard。")
        end
    end,
})

TabMain:AddParagraph({
    Title = "使用说明",
    Content = "右Shift / Insert 开关菜单，K 开关快捷键列表，Tab 开关子弹追踪。所有开关都写进了 NextUI 的 Flags，可以在「UI 设置 → 配置管理」里保存与读取。",
})

local SecMain = TabMain:AddSection({ Title = "主设置", Icon = "toggle-right" })

SecMain:AddToggle({
    Title = "启用子弹追踪",
    Description = "总开关，Tab 也可以切换",
    Flag = "aim_enabled",
    Default = SilentAimSettings.Enabled,
    Style = "Switch",
    Keybind = Enum.KeyCode.Tab,
    KeyMode = "Toggle",
    Callback = function(v) SilentAimSettings.Enabled = v end,
})
SecMain:AddToggle({
    Title = "墙壁检测",
    Description = "只锁定视线内的目标",
    Flag = "aim_visible",
    Default = SilentAimSettings.VisibleCheck,
    Bind = true,
    Callback = function(v) SilentAimSettings.VisibleCheck = v end,
})
SecMain:AddToggle({
    Title = "无视墙壁",
    Description = "射线直接穿墙打到目标身上",
    Flag = "aim_wallbang",
    Default = SilentAimSettings.Wallbang,
    Bind = true,
    Callback = function(v) SilentAimSettings.Wallbang = v end,
})
SecMain:AddToggle({
    Title = "漏打模式",
    Description = "瞄准目标身上任意可见部位",
    Flag = "aim_leak",
    Default = SilentAimSettings.LeakAndHitMode,
    Callback = function(v) SilentAimSettings.LeakAndHitMode = v end,
})
SecMain:AddSlider({
    Title = "命中率",
    Description = "每次开枪按这个概率触发追踪",
    Flag = "aim_hit_chance",
    Min = 0, Max = 100, Default = SilentAimSettings.HitChance, Suffix = "%",
    Callback = function(v) SilentAimSettings.HitChance = v end,
})
SecMain:AddDivider()
SecMain:AddToggle({
    Title = "无限子弹",
    Description = "保留弹匣与备弹",
    Flag = "aim_inf_ammo",
    Default = SilentAimSettings.InfAmmo,
    Style = "Switch",
    Callback = function(v) Config.InfAmmo = v; SilentAimSettings.InfAmmo = v end,
})
SecMain:AddToggle({
    Title = "能量饮料效果",
    Description = "每 20 秒自动续上 Drinked",
    Flag = "aim_auto_drink",
    Style = "Switch",
    Callback = function(v)
        _G.__AutoDrink = v
        if v then
            task.spawn(function()
                while _G.__AutoDrink and not UNLOADED do
                    local character = LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
                    local drinkedBoolean = character:FindFirstChild("Drinked")
                    if drinkedBoolean then drinkedBoolean.Value = true end
                    task.wait(20)
                end
            end)
        end
    end,
})
SecMain:AddButton({
    Title = "开启反作弊绕过",
    Description = "长按确认，只在极端场景使用",
    Badge = "危险",
    Hold = 2,
    Callback = function()
        if not acActive then
            Config.AC_Bypass = true
            SilentAimSettings.ACB = true
            enableACBypass()
            NextUI:Warning("已开启", "反作弊绕过已生效。")
        else
            NextUI:Info("已开启", "反作弊绕过本来就在运行。")
        end
    end,
})
SecMain:AddButton({
    Title = "关闭反作弊绕过",
    Callback = function()
        Config.AC_Bypass = false
        SilentAimSettings.ACB = false
        disableACBypass()
        NextUI:Success("已关闭", "反作弊绕过已停用。")
    end,
})

local SecTarget = TabMain:AddSection({ Title = "目标选择", Icon = "mouse-pointer-click", Badge = "NEW" })

SecTarget:AddDropdown({
    Title = "目标部位",
    Flag = "aim_part",
    Values = { "Head", "HumanoidRootPart", "Random" },
    Default = SilentAimSettings.TargetPart,
    Callback = function(v) SilentAimSettings.TargetPart = v end,
})
SecTarget:AddDropdown({
    Title = "优先模式",
    Flag = "aim_priority",
    Values = { "准星最近", "距离最近", "最低血量", "最近的人(无FOV)" },
    Default = SilentAimSettings.PriorityMode,
    Callback = function(v) SilentAimSettings.PriorityMode = v end,
})
SecTarget:AddSlider({
    Title = "最大距离",
    Description = "绿色开关决定是否启用距离限制",
    Flag = "aim_max_dist",
    Min = 10, Max = 2000, Default = 2000, Suffix = " studs",
    Toggle = true, ToggleFlag = "aim_dist_limit",
    ToggleCallback = function(state) SilentAimSettings.DistanceLimit = state end,
    Callback = function(v) SilentAimSettings.MaxDistance = v end,
})
SecTarget:AddNumberInput({
    Title = "最大距离（精确输入）",
    Description = "回车生效，和上面的滑条是同一个值",
    Flag = "aim_max_dist_exact",
    Min = 10, Max = 20000, Default = 2000, Increment = 50, Suffix = " studs",
    Callback = function(v) SilentAimSettings.MaxDistance = v end,
})
local DistRange = SecTarget:AddRangeSlider({
    Title = "距离区间",
    Description = "只锁定这个区间里的目标",
    Flag = "aim_dist_range",
    Min = 0, Max = 2000, Default = { 0, 2000 }, Increment = 10,
    Callback = function(a, b)
        local lo, hi = a, b
        if type(a) == "table" then
            lo, hi = a[1], a[2]
        end
        if type(lo) == "number" then SilentAimSettings.MinDistance = lo end
        if type(hi) == "number" then SilentAimSettings.MaxDistance = hi end
    end,
})

local SecMethod = TabMain:AddSection({ Title = "瞄准方法", Icon = "sliders-horizontal" })

SecMethod:AddToggle({
    Title = "预判 (Raycast)",
    Description = "按目标速度提前量修正落点",
    Flag = "aim_predict",
    Default = SilentAimSettings.MouseHitPrediction,
    Callback = function(v) SilentAimSettings.MouseHitPrediction = v end,
})
SecMethod:AddSlider({
    Title = "预判量",
    Flag = "aim_predict_amount",
    Min = 0, Max = 1, Default = SilentAimSettings.MouseHitPredictionAmount, Increment = 0.005, Suffix = " s",
    Callback = function(v)
        SilentAimSettings.MouseHitPredictionAmount = v
        PredictionAmount = v
    end,
})
SecMethod:AddToggle({
    Title = "启用爆头几率",
    Description = "按概率把落点换成头部",
    Flag = "aim_headshot_on",
    Default = SilentAimSettings.HeadshotChanceEnabled,
    Callback = function(v) SilentAimSettings.HeadshotChanceEnabled = v end,
})
SecMethod:AddSlider({
    Title = "爆头概率",
    Flag = "aim_headshot_chance",
    Min = 0, Max = 100, Default = SilentAimSettings.HeadshotChance, Suffix = "%",
    Callback = function(v) SilentAimSettings.HeadshotChance = v end,
})
SecMethod:AddButton({
    Title = "恢复默认方法",
    Description = "长按重置预判与爆头设置",
    Hold = true,
    Callback = function()
        SilentAimSettings.MouseHitPrediction = false
        SilentAimSettings.MouseHitPredictionAmount = 0.165
        SilentAimSettings.HeadshotChanceEnabled = false
        SilentAimSettings.HeadshotChance = 0
        PredictionAmount = 0.165
        NextUI:Success("已重置", "瞄准方法恢复默认值，重开菜单后滑条同步。")
    end,
})

--=============================================================
--  Tab 视觉（内嵌 Tabs）
--=============================================================
local SecVisual = TabVisual:AddSection({ Title = "瞄准视觉", Icon = "layers", Side = "Full" })
local VisualPages = SecVisual:AddTabs({ "指示器", "信息", "额外" })

local PageIndicator = VisualPages.Pages["指示器"]
local PageInfo = VisualPages.Pages["信息"]
local PageExtra = VisualPages.Pages["额外"]

-- 指示器
PageIndicator:AddToggle({
    Title = "显示 FOV 圈",
    Flag = "vis_fov",
    Default = SilentAimSettings.FOVVisible,
    Style = "Switch",
    Callback = function(v)
        SilentAimSettings.FOVVisible = v
        FOVCircleGui.Enabled = v
    end,
})
PageIndicator:AddColorPicker({
    Title = "FOV 圈颜色",
    Flag = "vis_fov_color",
    Default = Color3.fromRGB(54, 57, 241),
    Callback = function(c) FOVStroke.Color = c end,
})
PageIndicator:AddSlider({
    Title = "FOV 圈半径",
    Flag = "vis_fov_radius",
    Min = 10, Max = 1000, Default = SilentAimSettings.FOVRadius,
    Callback = function(v)
        SilentAimSettings.FOVRadius = v
        FOVCircleFrame.Size = UDim2.fromOffset(v * 2, v * 2)
    end,
})
PageIndicator:AddToggle({
    Title = "固定 FOV",
    Description = "FOV 圈固定在屏幕中心（移动端用）",
    Flag = "vis_fov_fixed",
    Default = SilentAimSettings.FixedFOV,
    Callback = function(v) SilentAimSettings.FixedFOV = v end,
})
PageIndicator:AddDivider()
PageIndicator:AddToggle({
    Title = "显示目标指示器",
    Flag = "vis_target",
    Default = SilentAimSettings.ShowSilentAimTarget,
    Style = "Switch",
    Callback = function(v) SilentAimSettings.ShowSilentAimTarget = v end,
})
PageIndicator:AddColorPicker({
    Title = "指示器颜色",
    Flag = "vis_target_color",
    Default = SilentAimSettings.IndicatorColor,
    Callback = function(c)
        SilentAimSettings.IndicatorColor = c
        target_indicator_circle.Color = c
        for _, line in ipairs(target_indicator_lines) do line.Color = c end
    end,
})
PageIndicator:AddDropdown({
    Title = "指示器样式",
    Flag = "vis_target_style",
    Values = { "Circle", "Triangle", "Pentagram", "十字准星", "三线准星" },
    Default = "Circle",
    Callback = function(v) SilentAimSettings.IndicatorStyle = v end,
})
PageIndicator:AddSlider({
    Title = "指示器大小",
    Flag = "vis_target_radius",
    Min = 5, Max = 50, Default = SilentAimSettings.TargetIndicatorRadius,
    Callback = function(v) SilentAimSettings.TargetIndicatorRadius = v end,
})
PageIndicator:AddSlider({
    Title = "十字准星长度",
    Flag = "vis_cross_len",
    Min = 5, Max = 100, Default = SilentAimSettings.CrosshairLength,
    Callback = function(v) SilentAimSettings.CrosshairLength = v end,
})
PageIndicator:AddSlider({
    Title = "十字准星间隙",
    Flag = "vis_cross_gap",
    Min = 0, Max = 50, Default = SilentAimSettings.CrosshairGap,
    Callback = function(v) SilentAimSettings.CrosshairGap = v end,
})
PageIndicator:AddToggle({
    Title = "指示器旋转",
    Flag = "vis_rotate",
    Default = SilentAimSettings.IndicatorRotationEnabled,
    Callback = function(v) SilentAimSettings.IndicatorRotationEnabled = v end,
})
PageIndicator:AddSlider({
    Title = "旋转速度",
    Flag = "vis_rotate_speed",
    Min = 0, Max = 10, Default = SilentAimSettings.IndicatorRotationSpeed, Increment = 0.1,
    Callback = function(v) SilentAimSettings.IndicatorRotationSpeed = v end,
})
PageIndicator:AddToggle({
    Title = "彩虹色",
    Flag = "vis_rainbow",
    Style = "Switch",
    Default = SilentAimSettings.IndicatorRainbowEnabled,
    Callback = function(v) SilentAimSettings.IndicatorRainbowEnabled = v end,
})
PageIndicator:AddSlider({
    Title = "颜色变换速度",
    Flag = "vis_rainbow_speed",
    Min = 0, Max = 10, Default = SilentAimSettings.IndicatorRainbowSpeed, Increment = 0.1,
    Callback = function(v) SilentAimSettings.IndicatorRainbowSpeed = v end,
})
PageIndicator:AddDivider()
PageIndicator:AddToggle({
    Title = "呼吸效果",
    Flag = "vis_breath",
    Style = "Switch",
    Default = SilentAimSettings.IndicatorBreathingEnabled,
    Callback = function(v) SilentAimSettings.IndicatorBreathingEnabled = v end,
})
PageIndicator:AddSlider({
    Title = "呼吸速度",
    Flag = "vis_breath_speed",
    Min = 0.1, Max = 5, Default = SilentAimSettings.IndicatorBreathingSpeed, Increment = 0.1,
    Callback = function(v) SilentAimSettings.IndicatorBreathingSpeed = v end,
})
PageIndicator:AddSlider({
    Title = "呼吸最小比例",
    Flag = "vis_breath_min",
    Min = 0.1, Max = 1, Default = SilentAimSettings.IndicatorBreathingMin, Increment = 0.05,
    Callback = function(v) SilentAimSettings.IndicatorBreathingMin = v end,
})
PageIndicator:AddSlider({
    Title = "呼吸最大比例",
    Flag = "vis_breath_max",
    Min = 1, Max = 3, Default = SilentAimSettings.IndicatorBreathingMax, Increment = 0.05,
    Callback = function(v) SilentAimSettings.IndicatorBreathingMax = v end,
})
PageIndicator:AddDivider()
PageIndicator:AddToggle({
    Title = "三线准星",
    Flag = "vis_three_on",
    Style = "Switch",
    Default = SilentAimSettings.ThreeLineCrosshairEnabled,
    Callback = function(v) SilentAimSettings.ThreeLineCrosshairEnabled = v end,
})
PageIndicator:AddSlider({
    Title = "三线准星长度",
    Flag = "vis_three_len",
    Min = 5, Max = 100, Default = SilentAimSettings.ThreeLineCrosshairLength,
    Callback = function(v) SilentAimSettings.ThreeLineCrosshairLength = v end,
})
PageIndicator:AddSlider({
    Title = "三线准星间隙",
    Flag = "vis_three_gap",
    Min = 0, Max = 50, Default = SilentAimSettings.ThreeLineCrosshairGap,
    Callback = function(v) SilentAimSettings.ThreeLineCrosshairGap = v end,
})

-- 信息
PageInfo:AddDropdown({
    Title = "信息显示样式",
    Flag = "info_style",
    Values = { "面板", "头顶", "独立面板" },
    Default = SilentAimSettings.TargetInfoStyle,
    Callback = function(v) SilentAimSettings.TargetInfoStyle = v end,
})
PageInfo:AddToggle({
    Title = "显示目标名字",
    Flag = "info_name",
    Default = SilentAimSettings.ShowTargetName,
    Callback = function(v) SilentAimSettings.ShowTargetName = v end,
})
PageInfo:AddToggle({
    Title = "显示目标血量",
    Flag = "info_health",
    Default = SilentAimSettings.ShowTargetHealth,
    Callback = function(v) SilentAimSettings.ShowTargetHealth = v end,
})
PageInfo:AddToggle({
    Title = "显示目标距离",
    Flag = "info_dist",
    Default = SilentAimSettings.ShowTargetDistance,
    Callback = function(v) SilentAimSettings.ShowTargetDistance = v end,
})
PageInfo:AddToggle({
    Title = "显示目标类别",
    Flag = "info_category",
    Default = SilentAimSettings.ShowTargetCategory,
    Callback = function(v) SilentAimSettings.ShowTargetCategory = v end,
})
PageInfo:AddDivider()
local MenuTargetLabel = PageInfo:AddLabel("当前目标: 无")
local MenuTargetHealth = PageInfo:AddProgress({ Title = "目标血量", Default = 0 })
PageInfo:AddButton({
    Title = "重置独立面板位置",
    Callback = function()
        SilentAimSettings.IndependentPanelPosition = "200,200"
        IndependentPanelFrame.Position = UDim2.fromOffset(200, 200)
        NextUI:Info("已重置", "独立面板回到 (200, 200)。")
    end,
})
PageInfo:AddToggle({
    Title = "固定独立面板",
    Description = "开启后不能拖动独立面板",
    Flag = "info_pin",
    Style = "Switch",
    Default = SilentAimSettings.IndependentPanelPinned,
    Callback = function(v)
        SilentAimSettings.IndependentPanelPinned = v
        IndependentPanelFrame.Draggable = not v
    end,
})

-- 额外
PageExtra:AddToggle({
    Title = "启用高亮",
    Description = "齿轮里有颜色选项",
    Flag = "extra_hl",
    Default = SilentAimSettings.HighlightEnabled,
    Style = "Switch",
    Options = {
        { Type = "ColorPicker", Title = "高亮颜色", Flag = "extra_hl_color", Default = SilentAimSettings.HighlightColor },
    },
})
PageExtra:AddToggle({
    Title = "高亮彩虹色",
    Flag = "extra_hl_rainbow",
    Default = SilentAimSettings.HighlightRainbowEnabled,
    Callback = function(v) SilentAimSettings.HighlightRainbowEnabled = v end,
})
PageExtra:AddToggle({
    Title = "显示伤害通知",
    Description = "命中后飘出伤害数字",
    Flag = "extra_damage",
    Style = "Switch",
    Default = SilentAimSettings.ShowDamageNotifier,
    Callback = function(v) SilentAimSettings.ShowDamageNotifier = v end,
})
PageExtra:AddDropdown({
    Title = "击中音效",
    Flag = "extra_sound",
    Values = { "关闭", "bell", "metal", "click", "exp" },
    Default = "关闭",
    Callback = function(v) SilentAimSettings.HitSound = v end,
})
PageExtra:AddToggle({
    Title = "显示追踪线",
    Flag = "extra_tracer",
    Default = SilentAimSettings.ShowTracer,
    Options = function(menu)
        menu:AddColorPicker({
            Title = "追踪线颜色", Flag = "extra_tracer_color", Default = SilentAimSettings.TracerColor,
            Callback = function(c, a)
                SilentAimSettings.TracerColor = c
                tracer_line.Color = c
                if a then tracer_line.Transparency = 1 - a end
            end,
        })
        menu:AddSlider({ Title = "线宽", Flag = "extra_tracer_width", Min = 1, Max = 5, Default = 1, Increment = 1 })
    end,
    Callback = function(v) SilentAimSettings.ShowTracer = v end,
})
PageExtra:AddNumberInput({
    Title = "追踪线 Y 轴偏移",
    Description = "负数下移，正数上移",
    Flag = "extra_tracer_y",
    Min = -10, Max = 10, Default = 0, Increment = 0.05, Suffix = " studs",
    Callback = function(v) SilentAimSettings.Tracer_Y_Offset = v end,
})
PageExtra:AddButton({
    Title = "一键关闭全部额外效果",
    Hold = true,
    Callback = function()
        SilentAimSettings.ShowTracer = false
        SilentAimSettings.ShowDamageNotifier = false
        SilentAimSettings.HighlightRainbowEnabled = false
        NextUI:Success("已关闭", "追踪线、伤害通知、彩虹高亮已关闭。")
    end,
})

--=============================================================
--  Tab 管理
--=============================================================
local ManualLockGroup = TabManage:AddSection({ Title = "手动锁定", Icon = "lock", Collapsible = true })

local ManualLockDrop
ManualLockDrop = ManualLockGroup:AddDropdown({
    Title = "锁定目标",
    Description = "先点下面的刷新列表",
    Flag = "manage_lock_target",
    Values = { "无" },
    Default = "无",
    Locked = true,
    LockedReason = "先刷新目标列表",
    Callback = function(selectedName)
        if selectedName == "无" or selectedName == nil then
            lockedTargetObject = nil
        else
            lockedTargetObject = targetMap[selectedName]
        end
    end,
})

local function resetLockDropdown()
    if ManualLockDrop and ManualLockDrop.Set then
        pcall(function() ManualLockDrop:Set("无") end)
    end
end

local function refreshTargets()
    targetMap = {}
    local names = { "无" }
    local used = {}
    updateZombies()
    for _, zombie in ipairs(zombieList) do
        if zombie and zombie.Name then
            local base = zombie.Name
            local key = base
            local n = 1
            while used[key] do
                n = n + 1
                key = base .. " (" .. n .. ")"
            end
            used[key] = true
            targetMap[key] = zombie
            table.insert(names, key)
        end
    end
    if ManualLockDrop and ManualLockDrop.Refresh then
        pcall(function() ManualLockDrop:Refresh(names) end)
    end
    resetLockDropdown()
    lockedTargetObject = nil
    if ManualLockDrop and ManualLockDrop.SetLocked then
        pcall(function() ManualLockDrop:SetLocked(false) end)
    end
    NextUI:Info("已刷新", string.format("共找到 %d 个目标。", #names - 1))
end

local RefreshBtn
RefreshBtn = ManualLockGroup:AddButton({
    Title = "刷新列表",
    Description = "重新扫描可锁定目标，扫描时按钮会转圈",
    Badge = "NEW",
    Callback = function()
        if RefreshBtn and RefreshBtn.SetLoading then
            pcall(function() RefreshBtn:SetLoading(true) end)
        end
        local ok, err = pcall(refreshTargets)
        if RefreshBtn and RefreshBtn.SetLoading then
            pcall(function() RefreshBtn:SetLoading(false) end)
        end
        if not ok then
            NextUI:Error("刷新失败", tostring(err))
        end
    end,
})
ManualLockGroup:AddButton({
    Title = "解除锁定",
    Callback = function()
        lockedTargetObject = nil
        resetLockDropdown()
    end,
})

local BlacklistGroup = TabManage:AddSection({ Title = "黑名单管理", Icon = "list-checks" })

local blacklistInput = ""
BlacklistGroup:AddTextbox({
    Title = "目标名称",
    Description = "精确匹配，区分大小写不敏感",
    Flag = "manage_bl_name",
    Placeholder = "输入要拉黑的精确名称",
    Callback = function(text, enter)
        blacklistInput = text or ""
        if enter and blacklistInput ~= "" then
            NextUI:Info("已记录", "点下面的按钮加入黑名单: " .. blacklistInput)
        end
    end,
})

local BlacklistMulti
BlacklistMulti = BlacklistGroup:AddMultiSelect({
    Title = "黑名单列表",
    Description = "选中后点删除",
    Flag = "manage_bl_list",
    Values = {},
    Default = {},
    Placeholder = "暂无可拉黑目标",
})

local function syncBlacklist()
    if BlacklistMulti and BlacklistMulti.Refresh then
        pcall(function() BlacklistMulti:Refresh(SilentAimSettings.BlacklistedNames) end)
    end
end

BlacklistGroup:AddButton({
    Title = "添加到黑名单",
    Callback = function()
        if blacklistInput == "" or blacklistInput == nil then
            NextUI:Warning("没有输入", "先在上面的输入框写目标名称。")
            return
        end
        if isBlacklisted(blacklistInput) then
            NextUI:Warning("已存在", blacklistInput .. " 已经在黑名单里了。")
            return
        end
        table.insert(SilentAimSettings.BlacklistedNames, blacklistInput)
        syncBlacklist()
        NextUI:Success("已添加", blacklistInput)
        blacklistInput = ""
    end,
})
BlacklistGroup:AddButton({
    Title = "删除选中项",
    Callback = function()
        local picked = F.manage_bl_list
        if NextUI.Options and NextUI.Options.manage_bl_list and NextUI.Options.manage_bl_list.Get then
            local ok, val = pcall(function() return NextUI.Options.manage_bl_list:Get() end)
            if ok and type(val) == "table" then picked = val end
        end
        if type(picked) ~= "table" or #picked == 0 then
            NextUI:Warning("没有选中", "先在上面的列表里选中要删除的名称。")
            return
        end
        for _, name in ipairs(picked) do
            for i = #SilentAimSettings.BlacklistedNames, 1, -1 do
                if SilentAimSettings.BlacklistedNames[i] == name then
                    table.remove(SilentAimSettings.BlacklistedNames, i)
                end
            end
        end
        syncBlacklist()
        NextUI:Success("已删除", string.format("移除了 %d 个名称。", #picked))
    end,
})
BlacklistGroup:AddButton({
    Title = "清空黑名单",
    Description = "长按确认",
    Hold = 1.5,
    Callback = function()
        SilentAimSettings.BlacklistedNames = {}
        syncBlacklist()
        resetLockDropdown()
        NextUI:Warning("已清空", "黑名单现在是空的。")
    end,
})

local StatusGroup = TabManage:AddSection({ Title = "脚本状态", Icon = "activity" })

local LoadProgress = StatusGroup:AddProgress({ Title = "加载进度", Default = 0 })
local StatusLabel = StatusGroup:AddLabel("状态: 初始化中")
local CountLabel = StatusGroup:AddLabel("目标数量: 0")
StatusGroup:AddParagraph({
    Title = "提示",
    Content = "如果「目标数量」一直是 0，说明这一局没有 Entities.Infected，脚本会自动改为扫描 workspace 里的僵尸模型。",
})
StatusGroup:AddButton({
    Title = "打开帮助窗口",
    Description = "独立的浮动说明窗",
    Callback = function()
        NextUI:AddWindow({
            Title = "帮助",
            Icon = "info",
            Width = 340,
            Height = 210,
            Content = {
                "右Shift / Insert  显示或隐藏菜单",
                "K  显示或隐藏快捷键列表",
                "Tab  开关子弹追踪",
                "视觉 → 信息 → 独立面板  可拖动",
                "UI 设置 → 配置管理  保存/读取配置",
            },
            DestroyOnClose = true,
        })
    end,
})

--=============================================================
--  Tab 范围
--=============================================================
local HitboxGroup = TabHitbox:AddSection({ Title = "范围设置", Icon = "box" })

HitboxGroup:AddToggle({
    Title = "启用范围",
    Description = "放大僵尸头部判定",
    Flag = "hb_enabled",
    Default = false,
    Style = "Switch",
    Callback = function(v)
        Config.Hitbox_Enabled = v
        if not v then restoreAllHitboxes() end
    end,
})
HitboxGroup:AddSlider({
    Title = "范围大小",
    Flag = "hb_size",
    Min = 10, Max = 60, Default = 15, Increment = 0.5, Suffix = " studs",
    Callback = function(v) Config.Hitbox_Size = v end,
})
HitboxGroup:AddSlider({
    Title = "透明度",
    Flag = "hb_transparency",
    Min = 0, Max = 1, Default = 0.5, Increment = 0.05,
    Callback = function(v) Config.Hitbox_Transparency = v end,
})
HitboxGroup:AddColorPicker({
    Title = "范围颜色",
    Flag = "hb_color",
    Default = Config.Hitbox_Color,
    Callback = function(c) Config.Hitbox_Color = c end,
})
HitboxGroup:AddToggle({
    Title = "彩虹色",
    Flag = "hb_rainbow",
    Default = false,
    Callback = function(v) Config.Hitbox_Rainbow = v end,
})
HitboxGroup:AddToggle({
    Title = "发光",
    Flag = "hb_glow",
    Style = "Switch",
    Default = true,
    Callback = function(v) Config.Hitbox_Glow = v end,
})
HitboxGroup:AddButton({
    Title = "还原所有范围",
    Description = "长按确认，立刻恢复原状",
    Hold = true,
    Callback = function()
        restoreAllHitboxes()
        Config.Hitbox_Enabled = false
        NextUI:Success("已还原", "所有被放大的部位都恢复了。")
    end,
})

--=============================================================
--  Tab 透视
--=============================================================
local ESPGroup = TabESP:AddSection({ Title = "透视设置", Icon = "eye" })

ESPGroup:AddToggle({
    Title = "透视僵尸",
    Description = "方框 + 名字 + 透视色",
    Flag = "esp_zombies",
    Default = false,
    Style = "Switch",
    Callback = function(v)
        Config.ESP_Zombies = v
        if not v then
            for model in pairs(espObjects) do removeESP(model) end
            for model in pairs(chamsObjects) do removeChams(model) end
        end
    end,
})
ESPGroup:AddToggle({
    Title = "透视玩家",
    Flag = "esp_players",
    Default = false,
    Style = "Switch",
    Callback = function(v)
        Config.ESP_Players = v
        if not v then
            for model in pairs(espObjects) do removeESP(model) end
            for model in pairs(chamsObjects) do removeChams(model) end
        end
    end,
})
ESPGroup:AddDivider()
ESPGroup:AddSlider({
    Title = "填充透明度",
    Flag = "esp_fill",
    Min = 0, Max = 1, Default = 0.5, Increment = 0.05,
    Callback = function(v) Config.Chams_FillTransparency = v end,
})
ESPGroup:AddSlider({
    Title = "轮廓透明度",
    Flag = "esp_outline",
    Min = 0, Max = 1, Default = 0.1, Increment = 0.05,
    Callback = function(v) Config.Chams_OutlineTransparency = v end,
})

local ItemGroup = TabESP:AddSection({ Title = "物品透视", Icon = "box" })

ItemGroup:AddToggle({
    Title = "透视子弹/药品",
    Description = "Medicine / Bandage / Ammo",
    Flag = "esp_med",
    Default = false,
    Callback = function(v)
        if _G.__MarkersConns then
            for _, c in ipairs(_G.__MarkersConns) do
                c:Disconnect()
            end
            _G.__MarkersConns = nil
        end
        local oldF = workspace:FindFirstChild("__MedBandFinderMarkers")
        if oldF then oldF:Destroy() end

        if not v then return end

        _G.__MarkersConns = {}

        local Workspace = workspace
        local Player = LocalPlayer

        local TargetNames = { "Medicine", "Bandage", "Ammo" }
        local MarkersFolderName = "__MedBandFinderMarkers"

        local ColorFor = {
            Medicine = Color3.fromRGB(0, 255, 120),
            Bandage = Color3.fromRGB(255, 120, 60),
            Ammo = Color3.fromRGB(255, 120, 60),
        }
        local DefaultColor = Color3.fromRGB(255, 255, 255)

        local BATCH_SIZE = 200
        local NEAR_DISTANCE = 200

        local oldFolder = Workspace:FindFirstChild(MarkersFolderName)
        if oldFolder then oldFolder:Destroy() end

        local markersFolder = Instance.new("Folder")
        markersFolder.Name = MarkersFolderName
        markersFolder.Parent = Workspace

        local activeMarks = {}

        local function isTarget(name)
            for _, t in ipairs(TargetNames) do
                if name == t then return t end
            end
            return nil
        end

        local function createLabel(instance, keyword, color)
            local gui = Instance.new("BillboardGui")
            gui.Name = "Label"
            gui.Adornee = instance
            gui.Size = UDim2.new(0, 200, 0, 40)
            gui.StudsOffset = Vector3.new(0, 2, 0)
            gui.AlwaysOnTop = true
            gui.Enabled = false
            gui.Parent = markersFolder

            local label = Instance.new("TextLabel")
            label.Size = UDim2.new(1, 0, 1, 0)
            label.BackgroundTransparency = 1
            label.Text = keyword
            label.TextColor3 = color
            label.TextStrokeColor3 = Color3.new(0, 0, 0)
            label.TextStrokeTransparency = 0
            label.Font = Enum.Font.SourceSansBold
            label.TextScaled = true
            label.Parent = gui

            return gui
        end

        local function createMark(instance, keyword)
            if activeMarks[instance] then return end
            local color = ColorFor[keyword] or DefaultColor

            local hl = Instance.new("Highlight")
            hl.Name = "Highlight"
            hl.Adornee = instance
            hl.FillColor = color
            hl.OutlineColor = color
            hl.FillTransparency = 0.7
            hl.OutlineTransparency = 0
            hl.Parent = markersFolder

            local gui = createLabel(instance, keyword, color)

            activeMarks[instance] = { highlight = hl, gui = gui, keyword = keyword }
        end

        local function destroyMark(instance)
            local m = activeMarks[instance]
            if not m then return end
            if m.highlight then m.highlight:Destroy() end
            if m.gui then m.gui:Destroy() end
            activeMarks[instance] = nil
        end

        local function process(instance)
            if instance and instance.Name then
                local keyword = isTarget(instance.Name)
                if keyword then
                    createMark(instance, keyword)
                end
            end
        end

        local allDescendants = Workspace:GetDescendants()
        local total = #allDescendants
        local index = 1

        local scanConn
        scanConn = RunService.Heartbeat:Connect(function()
            local count = 0
            while index <= total and count < BATCH_SIZE do
                process(allDescendants[index])
                index = index + 1
                count = count + 1
            end
            if index > total then
                scanConn:Disconnect()
            end
        end)
        table.insert(_G.__MarkersConns, scanConn)

        local pending = {}
        local PENDING_BATCH = 20

        local addedConn
        addedConn = Workspace.DescendantAdded:Connect(function(descendant)
            pending[#pending + 1] = descendant
        end)
        table.insert(_G.__MarkersConns, addedConn)

        local pendingConn
        pendingConn = RunService.Heartbeat:Connect(function()
            if #pending == 0 then return end
            local batch = pending
            pending = {}
            local limit = math.min(#batch, PENDING_BATCH)
            for i = 1, limit do
                process(batch[i])
            end
        end)
        table.insert(_G.__MarkersConns, pendingConn)

        local function getCameraPos()
            local char = Player and Player.Character
            if char and char:FindFirstChild("HumanoidRootPart") then
                return char.HumanoidRootPart.Position
            end
            local cam = workspace.CurrentCamera
            return cam and cam.CFrame.Position or Vector3.zero
        end

        local mainConn
        mainConn = RunService.Heartbeat:Connect(function()
            local origin = getCameraPos()
            for instance, m in pairs(activeMarks) do
                if not instance or not instance:IsDescendantOf(Workspace) then
                    destroyMark(instance)
                else
                    local dist = (instance:GetPivot().Position - origin).Magnitude
                    if m.gui then
                        m.gui.Enabled = (dist <= NEAR_DISTANCE)
                    end
                end
            end
        end)
        table.insert(_G.__MarkersConns, mainConn)
    end,
})

ItemGroup:AddToggle({
    Title = "透视地面物品",
    Description = "军械 / 医疗用品高亮 + 名字",
    Flag = "esp_items",
    Default = SilentAimSettings.ESPIM,
    Callback = function(v)
        SilentAimSettings.ESPIM = v

        local OUTLINE = Color3.fromRGB(180, 100, 255)
        local PURPLE = Color3.fromRGB(200, 130, 255)
        local TEXT_SIZE = 13
        local TAG_W, TAG_H = 150, 24
        local NAMED_ITEMS = {
            "Bandages", "Barbed Wire", "Body Armor", "Clap Bomb", "Frag",
            "Gas Mask", "Jack", "Medkit", "Molotov", "Nerve Gas",
        }

        local function getItems()
            local ig = workspace:FindFirstChild("Ignore")
            if ig and ig:FindFirstChild("Items") then
                return ig.Items
            end
            for _, d in ipairs(workspace:GetDescendants()) do
                if d.Name == "Items" then return d end
            end
            return nil
        end

        local Items = getItems()
        if not Items then
            if v then NextUI:Warning("没有找到", "这一局没有 Items 文件夹。") end
            return
        end

        local function isNamed(name)
            local low = string.lower(name)
            for _, key in ipairs(NAMED_ITEMS) do
                if string.find(low, string.lower(key), 1, true) then
                    return true
                end
            end
            return false
        end

        local function ancestorTagged(obj)
            local p = obj.Parent
            while p and p ~= Items do
                if p:FindFirstChild("__TAG__") then return true end
                p = p.Parent
            end
            return false
        end

        local function mark(obj)
            if not (obj:IsA("BasePart") or obj:IsA("Model")) then return end
            if not obj:FindFirstChild("__HL__") then
                local hl = Instance.new("Highlight")
                hl.Name = "__HL__"
                hl.Adornee = obj
                hl.FillColor = Color3.fromRGB(160, 80, 255)
                hl.FillTransparency = 1
                hl.OutlineColor = OUTLINE
                hl.OutlineTransparency = 0
                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                hl.Parent = obj
            end
            if not isNamed(obj.Name) then return end
            if obj:FindFirstChild("__TAG__") then return end
            if ancestorTagged(obj) then return end

            local adornee
            if obj:IsA("BasePart") then
                adornee = obj
            else
                adornee = obj.PrimaryPart
                if not adornee then
                    for _, d in ipairs(obj:GetDescendants()) do
                        if d:IsA("BasePart") then
                            adornee = d
                            break
                        end
                    end
                end
            end
            if not adornee then return end

            local offsetY
            if obj:IsA("BasePart") then
                offsetY = obj.Size.Y / 2 + 0.8
            else
                local _, size = obj:GetBoundingBox()
                offsetY = size.Y / 2 + 0.8
            end

            local bg = Instance.new("BillboardGui")
            bg.Name = "__TAG__"
            bg.Adornee = adornee
            bg.Size = UDim2.new(0, TAG_W, 0, TAG_H)
            bg.StudsOffset = Vector3.new(0, offsetY, 0)
            bg.AlwaysOnTop = true
            bg.Parent = obj

            local lab = Instance.new("TextLabel")
            lab.Name = "Label"
            lab.Size = UDim2.new(1, 0, 1, 0)
            lab.BackgroundTransparency = 1
            lab.Text = obj.Name
            lab.TextColor3 = PURPLE
            lab.TextStrokeColor3 = Color3.new(0, 0, 0)
            lab.TextStrokeTransparency = 0.5
            lab.Font = Enum.Font.SourceSansBold
            lab.TextScaled = false
            lab.TextSize = TEXT_SIZE
            lab.Parent = bg
        end

        local function clearAll()
            for _, obj in ipairs(Items:GetDescendants()) do
                if obj.Name == "__HL__" or obj.Name == "__TAG__" then
                    obj:Destroy()
                end
            end
        end

        if _G.__HL_Conn then
            _G.__HL_Conn:Disconnect()
            _G.__HL_Conn = nil
        end

        if v then
            clearAll()
            for _, obj in ipairs(Items:GetDescendants()) do
                mark(obj)
            end
            _G.__HL_Conn = Items.DescendantAdded:Connect(function(obj)
                if obj.Name == "__HL__" or obj.Name == "__TAG__" then return end
                mark(obj)
            end)
        else
            clearAll()
        end
    end,
})

--=============================================================
--  Tab 角色 / 娱乐
--=============================================================
local CharacterModGroup = TabChar:AddSection({ Title = "角色修改", Icon = "fingerprint" })

local originalCharacterData = {}
local transparencyLoopConnection = nil
local rainbowCharacter = false

local function restoreCharacterAppearance()
    for part, data in pairs(originalCharacterData) do
        if part and part.Parent then
            part.Material = data.material
            part.Color = data.color
            part.Transparency = data.transparency
        end
    end
    originalCharacterData = {}
end

local function transparencyLoop()
    if not LocalPlayer.Character then
        if next(originalCharacterData) then
            originalCharacterData = {}
        end
        return
    end
    for _, part in ipairs(LocalPlayer.Character:GetDescendants()) do
        if part:IsA("BasePart") then
            if not originalCharacterData[part] then
                originalCharacterData[part] = {
                    material = part.Material,
                    color = part.Color,
                    transparency = part.Transparency,
                }
            end
            part.Material = Enum.Material.ForceField
            if rainbowCharacter then
                part.Color = rainbowColor
            else
                part.Color = originalCharacterData[part].color
            end
        end
    end
end

CharacterModGroup:AddToggle({
    Title = "人物透明",
    Description = "ForceField 材质透视自己",
    Flag = "char_ghost",
    Default = false,
    Style = "Switch",
    Callback = function(v)
        if v then
            if transparencyLoopConnection then transparencyLoopConnection:Disconnect() end
            transparencyLoopConnection = RunService.Heartbeat:Connect(transparencyLoop)
        else
            if transparencyLoopConnection then
                transparencyLoopConnection:Disconnect()
                transparencyLoopConnection = nil
            end
            restoreCharacterAppearance()
        end
    end,
})
CharacterModGroup:AddToggle({
    Title = "人物变色",
    Description = "配合人物透明使用，循环彩虹色",
    Flag = "char_rainbow",
    Default = false,
    Style = "Switch",
    Callback = function(v)
        rainbowCharacter = v
        if not v and transparencyLoopConnection then
            restoreCharacterAppearance()
            task.wait()
            transparencyLoop()
        end
    end,
})
CharacterModGroup:AddButton({
    Title = "还原外观",
    Callback = function()
        rainbowCharacter = false
        if transparencyLoopConnection then
            transparencyLoopConnection:Disconnect()
            transparencyLoopConnection = nil
        end
        restoreCharacterAppearance()
        NextUI:Success("已还原", "角色外观恢复原样。")
    end,
})

local EntertainmentGroup = TabFun:AddSection({ Title = "娱乐", Icon = "star" })

local spinThread = nil
local spinEnabled = false
local spinSpeed = math.rad(10)

local function spinCharacter()
    while spinEnabled and not UNLOADED and task.wait() do
        local char = LocalPlayer.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        if hrp then
            hrp.CFrame = hrp.CFrame * CFrame.Angles(0, spinSpeed, 0)
        else
            break
        end
    end
    spinThread = nil
end

EntertainmentGroup:AddToggle({
    Title = "启用旋转",
    Flag = "fun_spin",
    Default = false,
    Callback = function(v)
        spinEnabled = v
        if spinEnabled and not spinThread then
            spinThread = coroutine.create(spinCharacter)
            coroutine.resume(spinThread)
        end
    end,
})
EntertainmentGroup:AddSlider({
    Title = "旋转速度",
    Flag = "fun_spin_speed",
    Min = 1, Max = 100, Default = 10,
    Callback = function(v) spinSpeed = math.rad(v) end,
})
EntertainmentGroup:AddParagraph({
    Title = "说明",
    Content = "旋转只改变本地 HumanoidRootPart 的朝向，别人看到的通常是原样，纯自娱自乐。",
})

--=============================================================
--  Tab UI 设置
--=============================================================
local LookGroup = TabUI:AddSection({ Title = "外观", Icon = "palette" })

LookGroup:AddDropdown({
    Title = "主题",
    Flag = "ui_theme",
    Values = NextUI.ThemeOrder,
    Default = "Phoenix",
    Callback = function(name) NextUI:SetTheme(name) end,
})
LookGroup:AddToggle({
    Title = "毛玻璃",
    Description = "在所有主题上都能用",
    Flag = "ui_glass",
    Style = "Switch",
    Default = false,
    Callback = function(v) NextUI:SetGlass(v) end,
})
LookGroup:AddToggle({
    Title = "毛玻璃模糊",
    Flag = "ui_glass_blur",
    Style = "Switch",
    Default = true,
    Callback = function(v) NextUI:SetGlassBlur(v) end,
})
LookGroup:AddToggle({
    Title = "水印",
    Description = "右上角的玩家 / FPS / 时间",
    Flag = "ui_watermark",
    Default = true,
    Callback = function(v) Watermark:SetVisible(v) end,
})
LookGroup:AddToggle({
    Title = "快捷键列表",
    Description = "左侧的键位面板，K 键开关",
    Flag = "ui_keylist",
    Default = true,
    Callback = function(v) KeyList:SetVisible(v) end,
})
LookGroup:AddToggle({
    Title = "流星背景",
    Flag = "ui_stars",
    Style = "Switch",
    Default = true,
    Callback = function(v) Window:SetStars(v) end,
})

local BindGroup = TabUI:AddSection({ Title = "快捷键", Icon = "keyboard" })

BindGroup:AddKeybind({
    Title = "菜单开关",
    Description = "显示或隐藏整个窗口",
    Flag = "ui_menu_key",
    Default = Enum.KeyCode.RightShift,
    MenuKey = true,
})
BindGroup:AddKeybind({
    Title = "刷新目标列表",
    Description = "按一次扫描一次",
    Flag = "ui_refresh_key",
    Mode = "Press",
    Default = Enum.KeyCode.V,
    Callback = function()
        local ok = pcall(refreshTargets)
        if not ok then NextUI:Error("失败", "刷新失败，重载脚本试试。") end
    end,
})
BindGroup:AddLabel("点一下键位框就能改键，按 Escape 清除。")

local ConfigGroup = TabUI:AddSection({ Title = "配置管理", Icon = "folder" })
ConfigGroup:AddConfigManager()

local DangerGroup = TabUI:AddSection({ Title = "危险区", Icon = "alert-triangle" })

DangerGroup:AddButton({
    Title = "重置全部设置",
    Description = "会再弹一次确认框",
    Callback = function()
        Window:Dialog({
            Title = "确定重置？",
            Content = "所有开关会回到初始状态，黑名单也会保留。",
            Buttons = {
                { Title = "重置", Primary = true, Callback = function()
                    SilentAimSettings.Enabled = true
                    SilentAimSettings.VisibleCheck = false
                    SilentAimSettings.Wallbang = true
                    SilentAimSettings.HitChance = 100
                    Config.Hitbox_Enabled = false
                    restoreAllHitboxes()
                    NextUI:Success("已重置", "运行中的功能已恢复默认。")
                end },
                { Title = "取消" },
            },
        })
    end,
})

local function unloadAll()
    if UNLOADED then return end
    UNLOADED = true

    pcall(function() if oldNamecall then oldNamecall:UnHook() end end)
    pcall(function() restoreAllHitboxes() end)
    pcall(function() restoreCharacterAppearance() end)
    pcall(function() if transparencyLoopConnection then transparencyLoopConnection:Disconnect() end end)

    pcall(function()
        for model in pairs(espObjects) do removeESP(model) end
        for model in pairs(chamsObjects) do removeChams(model) end
    end)

    pcall(function()
        if _G.__MarkersConns then
            for _, c in ipairs(_G.__MarkersConns) do c:Disconnect() end
            _G.__MarkersConns = nil
        end
        if _G.__HL_Conn then _G.__HL_Conn:Disconnect() _G.__HL_Conn = nil end
        local f = workspace:FindFirstChild("__MedBandFinderMarkers")
        if f then f:Destroy() end
    end)

    pcall(function()
        if currentHighlight then currentHighlight:Destroy() end
        FOVCircleGui:Destroy()
        IndependentPanelGui:Destroy()
        ESP_UI:Destroy()
    end)

    pcall(function() hideAllVisuals() end)

    pcall(function()
        target_indicator_circle:Remove()
        tracer_line:Remove()
        for _, line in ipairs(target_indicator_lines) do line:Remove() end
        for _, text in pairs(overhead_info_texts) do text:Remove() end
        for _, text in pairs(panel_info_texts) do text:Remove() end
        panel_info_bg:Remove()
    end)

    pcall(function() KeyList:Destroy() end)
    pcall(function() NextUI:Destroy() end)
end

DangerGroup:AddButton({
    Title = "卸载脚本",
    Description = "清理全部绘制与钩子后关闭窗口",
    Badge = "BETA",
    Callback = function()
        Window:Dialog({
            Title = "卸载脚本？",
            Content = "会移除绘制、钩子、范围修改与窗口本身。想再用需要重新执行脚本。",
            Buttons = {
                { Title = "卸载", Primary = true, Callback = unloadAll },
                { Title = "留下" },
            },
        })
    end,
})

--=============================================================
--  初始化同步
--=============================================================
FOVCircleGui.Enabled = SilentAimSettings.FOVVisible
FOVStroke.Color = Color3.fromRGB(54, 57, 241)
FOVCircleFrame.Size = UDim2.fromOffset(SilentAimSettings.FOVRadius * 2, SilentAimSettings.FOVRadius * 2)
IndependentPanelFrame.Draggable = not SilentAimSettings.IndependentPanelPinned

do
    local pos = string.split(SilentAimSettings.IndependentPanelPosition, ",")
    IndependentPanelFrame.Position = UDim2.fromOffset(tonumber(pos[1]) or 200, tonumber(pos[2]) or 200)
end

updateZombies()
updateZombieList()

--=============================================================
--  后台循环
--=============================================================
task.spawn(function()
    while not UNLOADED do
        task.wait(2)
        updateZombies()
    end
end)

task.spawn(function()
    while not UNLOADED do
        task.wait(6)
        updateZombieList()
    end
end)

-- 范围 / 透视 驱动
local hitboxClock = 0
local function driveWorld()
    if UNLOADED then return end

    -- 范围
    if Config.Hitbox_Enabled then
        for model in pairs(ZombieList) do
            if model.Parent then
                applyHitbox(model, Config.Hitbox_Size, Config.Hitbox_Transparency)
            end
        end
    end
    for model in pairs(originalData) do
        if not model.Parent then restoreHitbox(model) end
    end

    -- 透视
    local wantZombies = Config.ESP_Zombies
    local wantPlayers = Config.ESP_Players

    if wantZombies then
        for model in pairs(ZombieList) do
            if model.Parent then
                applyChams(model, Color3.fromRGB(255, 60, 60), Config.Chams_FillTransparency, Config.Chams_OutlineTransparency)
                createESP(model, false)
                local objs = espObjects[model]
                if objs then
                    updateESP(model, objs, model:FindFirstChild("HumanoidRootPart"), model:FindFirstChild("Head"), model:FindFirstChildOfClass("Humanoid"))
                    objs.Name.Text = model.Name
                end
            end
        end
    end

    if wantPlayers then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer then
                local char = plr.Character
                if char and char:FindFirstChild("HumanoidRootPart") then
                    applyChams(char, Color3.fromRGB(90, 160, 255), Config.Chams_FillTransparency, Config.Chams_OutlineTransparency)
                    createESP(char, true)
                    local objs = espObjects[char]
                    if objs then
                        updateESP(char, objs, char:FindFirstChild("HumanoidRootPart"), char:FindFirstChild("Head"), char:FindFirstChildOfClass("Humanoid"))
                        objs.Name.Text = plr.Name
                    end
                end
            end
        end
    end
end

RunService.Heartbeat:Connect(function(dt)
    if UNLOADED then return end
    hitboxClock = hitboxClock + dt
    if hitboxClock >= 0.1 then
        hitboxClock = 0
        local ok, err = pcall(driveWorld)
        if not ok then
            -- 静默，避免刷屏
        end
    end
end)

--=============================================================
--  主渲染循环
--=============================================================
local lastHealthValues = {}
local damageIndicators = {}
local DAMAGE_INDICATOR_FADE_TIME = 1

local lastTargetCharacter = nil
local lockedRandomPart = nil
local uiSyncClock = 0

local renderConn = RenderStepped:Connect(function(dt)
    if UNLOADED then return end

    if SilentAimSettings.IndicatorRotationEnabled then
        currentRotationAngle = (currentRotationAngle + (SilentAimSettings.IndicatorRotationSpeed / 50)) % (math.pi * 2)
    end
    if SilentAimSettings.IndicatorRainbowEnabled or SilentAimSettings.HighlightRainbowEnabled or rainbowCharacter then
        currentIndicatorHue = (currentIndicatorHue + (SilentAimSettings.IndicatorRainbowSpeed / 200)) % 1
    end

    local currentTime = tick()
    for i = #recentShots, 1, -1 do
        if currentTime - recentShots[i].time > 1 then
            table.remove(recentShots, i)
        end
    end

    local isEnabled = SilentAimSettings.Enabled
    currentTargetPart = nil
    local currentTargetCharacter = nil

    if isEnabled then
        if lockedTargetObject then
            if lockedTargetObject.Parent and not isBlacklisted(lockedTargetObject.Name) then
                currentTargetCharacter = lockedTargetObject
            else
                lockedTargetObject = nil
                resetLockDropdown()
            end
        else
            currentTargetCharacter = getZombieTarget()
        end
    end

    if currentTargetCharacter ~= lastTargetCharacter then
        lockedRandomPart = nil
    end
    lastTargetCharacter = currentTargetCharacter

    if currentTargetCharacter then
        local humanoid = currentTargetCharacter:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then
            if lockedTargetObject and lockedTargetObject == currentTargetCharacter then
                lockedTargetObject = nil
                resetLockDropdown()
            end
            currentTargetCharacter = nil
            currentTargetPart = nil
        else
            local baseTargetPart = nil
            if SilentAimSettings.LeakAndHitMode then
                for _, part in ipairs(currentTargetCharacter:GetDescendants()) do
                    if part:IsA("BasePart") and part.Parent == currentTargetCharacter then
                        if isPartVisible(part) then
                            baseTargetPart = part
                            break
                        end
                    end
                end
            else
                local targetPartName = SilentAimSettings.TargetPart
                if targetPartName == "Random" then
                    if not lockedRandomPart or not lockedRandomPart.Parent or lockedRandomPart.Parent ~= currentTargetCharacter then
                        lockedRandomPart = currentTargetCharacter[ValidTargetParts[math.random(1, #ValidTargetParts)]]
                    end
                    baseTargetPart = lockedRandomPart
                else
                    baseTargetPart = currentTargetCharacter:FindFirstChild(targetPartName) or currentTargetCharacter:FindFirstChild("HumanoidRootPart")
                end
            end

            if baseTargetPart then
                if SilentAimSettings.HeadshotChanceEnabled and CalculateChance(SilentAimSettings.HeadshotChance) then
                    local headPart = currentTargetCharacter:FindFirstChild("Head")
                    if headPart then
                        currentTargetPart = headPart
                    else
                        currentTargetPart = baseTargetPart
                    end
                else
                    currentTargetPart = baseTargetPart
                end
            else
                currentTargetPart = nil
            end
        end
    end

    if isEnabled and currentTargetPart then
        local humanoid = currentTargetPart.Parent:FindFirstChildOfClass("Humanoid")
        if humanoid then
            local currentHealth = humanoid.Health
            local lastHealth = lastHealthValues[humanoid]
            if lastHealth and currentHealth < lastHealth then
                local damage = math.floor(lastHealth - currentHealth)
                if damage > 0 then
                    if not pendingDamage[humanoid] then
                        pendingDamage[humanoid] = { damage = 0, lastUpdate = tick(), position = currentTargetPart.Position }
                    end
                    pendingDamage[humanoid].damage = pendingDamage[humanoid].damage + damage
                    pendingDamage[humanoid].lastUpdate = tick()
                    pendingDamage[humanoid].position = currentTargetPart.Position

                    local selectedSoundName = SilentAimSettings.HitSound
                    if selectedSoundName ~= "关闭" then
                        local soundId = HitSounds[selectedSoundName]
                        if soundId then
                            playHitSound(soundId)
                        end
                    end
                end
            end
            lastHealthValues[humanoid] = currentHealth
        end
    end

    local DAMAGE_ACCUMULATION_WINDOW = 0.15
    for humanoid, data in pairs(pendingDamage) do
        if currentTime - data.lastUpdate > DAMAGE_ACCUMULATION_WINDOW then
            if SilentAimSettings.ShowDamageNotifier and data.damage > 0 then
                local screenPos, onScreen = getPositionOnScreen(data.position)
                if onScreen then
                    local indicator = {}
                    indicator.Created = tick()
                    indicator.Position = screenPos
                    indicator.TextObject = Drawing.new("Text")
                    indicator.TextObject.Font = Drawing.Fonts.Monospace
                    indicator.TextObject.Text = string.format("-%d", data.damage)
                    indicator.TextObject.Color = Color3.fromRGB(255, 50, 50)
                    indicator.TextObject.Size = 20
                    indicator.TextObject.Center = true
                    indicator.TextObject.Outline = true
                    table.insert(damageIndicators, indicator)
                end
            end
            pendingDamage[humanoid] = nil
        end
    end

    for i = #damageIndicators, 1, -1 do
        local indicator = damageIndicators[i]
        local age = tick() - indicator.Created
        if age > DAMAGE_INDICATOR_FADE_TIME then
            indicator.TextObject:Remove()
            table.remove(damageIndicators, i)
        else
            local progress = age / DAMAGE_INDICATOR_FADE_TIME
            indicator.TextObject.Position = indicator.Position - Vector2.new(0, progress * 40)
            indicator.TextObject.Transparency = progress
            indicator.TextObject.Visible = true
        end
    end

    hideAllVisuals()

    if currentHighlight and (not currentTargetCharacter or not SilentAimSettings.HighlightEnabled) then
        currentHighlight:Destroy()
        currentHighlight = nil
    end

    if isEnabled and currentTargetCharacter and SilentAimSettings.HighlightEnabled then
        if not currentHighlight then
            currentHighlight = Instance.new("Highlight")
            currentHighlight.Parent = currentTargetCharacter
        end
        currentHighlight.Adornee = currentTargetCharacter
        currentHighlight.Enabled = true
        currentHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        if SilentAimSettings.HighlightRainbowEnabled then
            local rc = Color3.fromHSV(currentIndicatorHue, 1, 1)
            currentHighlight.FillColor = rc
            currentHighlight.OutlineColor = rc
            currentHighlight.FillTransparency = 0.5
            currentHighlight.OutlineTransparency = 0
        else
            currentHighlight.FillColor = F.extra_hl_color or SilentAimSettings.HighlightColor
            currentHighlight.OutlineColor = F.extra_hl_color or SilentAimSettings.HighlightColor
            currentHighlight.FillTransparency = 0.5
            currentHighlight.OutlineTransparency = 0
        end
    end

    if isEnabled and currentTargetPart then
        local RootToViewportPoint, IsOnScreen = getPositionOnScreen(currentTargetPart.Position)

        if IsOnScreen and SilentAimSettings.ShowSilentAimTarget then
            local indicatorRadius = SilentAimSettings.TargetIndicatorRadius
            local indicatorStyle = SilentAimSettings.IndicatorStyle
            local finalIndicatorColor
            local isTargetVisible = isPartVisible(currentTargetPart)
            if isTargetVisible then
                finalIndicatorColor = Color3.fromRGB(0, 255, 0)
                indicatorRadius = indicatorRadius * 0.6
            elseif SilentAimSettings.IndicatorRainbowEnabled then
                finalIndicatorColor = Color3.fromHSV(currentIndicatorHue, 1, 1)
            else
                finalIndicatorColor = SilentAimSettings.IndicatorColor
            end

            local breathingScale = 1
            if SilentAimSettings.IndicatorBreathingEnabled then
                breathingScale = SilentAimSettings.IndicatorBreathingMin
                    + (SilentAimSettings.IndicatorBreathingMax - SilentAimSettings.IndicatorBreathingMin)
                    * (math.sin(tick() * SilentAimSettings.IndicatorBreathingSpeed * math.pi * 2) * 0.5 + 0.5)
            end

            if indicatorStyle == "Circle" then
                target_indicator_circle.Visible = true
                target_indicator_circle.Color = finalIndicatorColor
                target_indicator_circle.Radius = indicatorRadius * breathingScale
                target_indicator_circle.Position = RootToViewportPoint
            elseif indicatorStyle == "Triangle" then
                local points = getPolygonPoints(RootToViewportPoint, indicatorRadius * breathingScale, 3)
                for i = 1, 3 do
                    local line = target_indicator_lines[i]
                    line.Visible = true
                    line.Color = finalIndicatorColor
                    line.From = points[i]
                    line.To = points[i % 3 + 1]
                end
            elseif indicatorStyle == "Pentagram" then
                local points = getPolygonPoints(RootToViewportPoint, indicatorRadius * breathingScale, 5)
                local pentagram_order = { 1, 3, 5, 2, 4 }
                for i = 1, 5 do
                    local line = target_indicator_lines[i]
                    line.Visible = true
                    line.Color = finalIndicatorColor
                    line.From = points[pentagram_order[i]]
                    line.To = points[pentagram_order[i % 5 + 1]]
                end
            elseif indicatorStyle == "十字准星" then
                local length = SilentAimSettings.CrosshairLength * breathingScale
                local gap = SilentAimSettings.CrosshairGap * breathingScale
                local center = RootToViewportPoint
                local rotation = SilentAimSettings.IndicatorRotationEnabled and currentRotationAngle or 0
                local cos, sin = math.cos(rotation), math.sin(rotation)

                local function rotate(v)
                    return Vector2.new(v.X * cos - v.Y * sin, v.X * sin + v.Y * cos)
                end

                local points = {
                    { From = rotate(Vector2.new(0, -length)) + center, To = rotate(Vector2.new(0, -gap)) + center },
                    { From = rotate(Vector2.new(0, length)) + center, To = rotate(Vector2.new(0, gap)) + center },
                    { From = rotate(Vector2.new(-length, 0)) + center, To = rotate(Vector2.new(-gap, 0)) + center },
                    { From = rotate(Vector2.new(length, 0)) + center, To = rotate(Vector2.new(gap, 0)) + center },
                }

                for i = 1, 4 do
                    target_indicator_lines[i].Visible = true
                    target_indicator_lines[i].Color = finalIndicatorColor
                    target_indicator_lines[i].From = points[i].From
                    target_indicator_lines[i].To = points[i].To
                end
            elseif indicatorStyle == "三线准星" and SilentAimSettings.ThreeLineCrosshairEnabled then
                local length = SilentAimSettings.ThreeLineCrosshairLength * breathingScale
                local gap = SilentAimSettings.ThreeLineCrosshairGap * breathingScale
                local center = RootToViewportPoint
                local rotation = SilentAimSettings.IndicatorRotationEnabled and currentRotationAngle or 0

                for i = 1, 3 do
                    local angle = rotation + (i - 1) * (math.pi * 2 / 3)
                    local dir = Vector2.new(math.cos(angle), math.sin(angle))
                    local start = center + dir * gap
                    local endPos = center + dir * length

                    target_indicator_lines[i].Visible = true
                    target_indicator_lines[i].Color = finalIndicatorColor
                    target_indicator_lines[i].From = start
                    target_indicator_lines[i].To = endPos
                end
            end
        end

        local showAnyInfo = SilentAimSettings.ShowTargetName or SilentAimSettings.ShowTargetHealth
            or SilentAimSettings.ShowTargetDistance or SilentAimSettings.ShowTargetCategory
        if showAnyInfo then
            local localRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            local humanoid = currentTargetCharacter:FindFirstChildOfClass("Humanoid")
            if humanoid and localRoot then
                local targetName = currentTargetCharacter.Name
                local health = math.floor(humanoid.Health)
                local maxHealth = humanoid.MaxHealth
                local dist = math.floor((localRoot.Position - currentTargetPart.Position).Magnitude)
                local category = getTargetCategory(currentTargetCharacter)
                local infoStyle = SilentAimSettings.TargetInfoStyle

                if infoStyle == "独立面板" then
                    IndependentPanelFrame.Visible = true
                    independent_panel_texts.Name.Visible = SilentAimSettings.ShowTargetName
                    independent_panel_texts.Health.Visible = SilentAimSettings.ShowTargetHealth
                    independent_panel_texts.Distance.Visible = SilentAimSettings.ShowTargetDistance
                    independent_panel_texts.Category.Visible = SilentAimSettings.ShowTargetCategory
                    if SilentAimSettings.ShowTargetName then independent_panel_texts.Name.Text = "目标: " .. targetName end
                    if SilentAimSettings.ShowTargetHealth then independent_panel_texts.Health.Text = string.format("血量: %d", health) end
                    if SilentAimSettings.ShowTargetDistance then independent_panel_texts.Distance.Text = string.format("距离: %dm", dist) end
                    if SilentAimSettings.ShowTargetCategory then independent_panel_texts.Category.Text = "类别: " .. category end
                elseif infoStyle == "面板" and IsOnScreen then
                    local indicatorRadius = SilentAimSettings.TargetIndicatorRadius
                    local linesDrawn = 0
                    local lineHeight = 15
                    local infoPos = RootToViewportPoint + Vector2.new(indicatorRadius + 5, -22)
                    if SilentAimSettings.ShowTargetName then
                        local textObj = panel_info_texts.Name
                        textObj.Text = targetName
                        textObj.Position = infoPos + Vector2.new(5, 5 + (linesDrawn * lineHeight))
                        textObj.Visible = true
                        linesDrawn = linesDrawn + 1
                    end
                    if SilentAimSettings.ShowTargetHealth then
                        local textObj = panel_info_texts.Health
                        textObj.Text = string.format("血量: %d", health)
                        textObj.Position = infoPos + Vector2.new(5, 5 + (linesDrawn * lineHeight))
                        textObj.Visible = true
                        linesDrawn = linesDrawn + 1
                    end
                    if SilentAimSettings.ShowTargetDistance then
                        local textObj = panel_info_texts.Distance
                        textObj.Text = string.format("距离: %dm", dist)
                        textObj.Position = infoPos + Vector2.new(5, 5 + (linesDrawn * lineHeight))
                        textObj.Visible = true
                        linesDrawn = linesDrawn + 1
                    end
                    if SilentAimSettings.ShowTargetCategory then
                        local textObj = panel_info_texts.Category
                        textObj.Text = "类别: " .. category
                        textObj.Position = infoPos + Vector2.new(5, 5 + (linesDrawn * lineHeight))
                        textObj.Visible = true
                        linesDrawn = linesDrawn + 1
                    end
                    if linesDrawn > 0 then
                        panel_info_bg.Position = infoPos
                        panel_info_bg.Size = Vector2.new(120, 10 + (linesDrawn * lineHeight))
                        panel_info_bg.Visible = true
                    end
                elseif infoStyle == "头顶" and IsOnScreen then
                    local indicatorRadius = SilentAimSettings.TargetIndicatorRadius
                    local linesDrawn = 0
                    local lineHeight = 15
                    local base_y = RootToViewportPoint.Y - indicatorRadius - 10
                    if SilentAimSettings.ShowTargetName then
                        local textObj = overhead_info_texts.Name
                        textObj.Text = string.format("[%s]", targetName)
                        textObj.Position = Vector2.new(RootToViewportPoint.X, base_y - (linesDrawn * lineHeight))
                        textObj.Visible = true
                        linesDrawn = linesDrawn + 1
                    end
                    if SilentAimSettings.ShowTargetHealth then
                        local textObj = overhead_info_texts.Health
                        textObj.Text = string.format("[%d]", health)
                        textObj.Position = Vector2.new(RootToViewportPoint.X, base_y - (linesDrawn * lineHeight))
                        textObj.Visible = true
                        linesDrawn = linesDrawn + 1
                    end
                    if SilentAimSettings.ShowTargetDistance then
                        local textObj = overhead_info_texts.Distance
                        textObj.Text = string.format("[%dm]", dist)
                        textObj.Position = Vector2.new(RootToViewportPoint.X, base_y - (linesDrawn * lineHeight))
                        textObj.Visible = true
                        linesDrawn = linesDrawn + 1
                    end
                    if SilentAimSettings.ShowTargetCategory then
                        local textObj = overhead_info_texts.Category
                        textObj.Text = string.format("[%s]", category)
                        textObj.Position = Vector2.new(RootToViewportPoint.X, base_y - (linesDrawn * lineHeight))
                        textObj.Visible = true
                        linesDrawn = linesDrawn + 1
                    end
                end

                -- 菜单内的实时状态（节流到 10Hz）
                uiSyncClock = uiSyncClock + dt
                if uiSyncClock >= 0.1 then
                    uiSyncClock = 0
                    pcall(function()
                        MenuTargetLabel:Set(string.format("当前目标: %s  (%dm)", targetName, dist))
                        local pct = 0
                        if maxHealth and maxHealth > 0 then
                            pct = math.clamp(health / maxHealth * 100, 0, 100)
                        end
                        MenuTargetHealth:Set(pct)
                    end)
                    pcall(function()
                        CountLabel:Set(string.format("目标数量: %d", #zombieList))
                    end)
                end
            end
        end
    elseif isEnabled then
        local infoStyle = SilentAimSettings.TargetInfoStyle
        if infoStyle == "独立面板" then
            IndependentPanelFrame.Visible = true
            independent_panel_texts.Name.Visible = true
            independent_panel_texts.Health.Visible = true
            independent_panel_texts.Distance.Visible = false
            independent_panel_texts.Category.Visible = false
            independent_panel_texts.Name.Text = "状态: 搜索僵尸中..."
            independent_panel_texts.Health.Text = "目标: 无"
        end

        uiSyncClock = uiSyncClock + dt
        if uiSyncClock >= 0.1 then
            uiSyncClock = 0
            pcall(function()
                MenuTargetLabel:Set("当前目标: 无")
                MenuTargetHealth:Set(0)
                CountLabel:Set(string.format("目标数量: %d", #zombieList))
            end)
        end
    end

    if SilentAimSettings.ShowTracer and isEnabled and currentTargetPart then
        local targetHead = currentTargetCharacter and currentTargetCharacter:FindFirstChild("Head")
        local tracerTargetPosition = (targetHead and targetHead.Position) or currentTargetPart.Position
        local y_offset = SilentAimSettings.Tracer_Y_Offset
        local finalTracerPosition = tracerTargetPosition - Vector3.new(0, y_offset, 0)
        local targetScreenPos, tracerOnScreen = getPositionOnScreen(finalTracerPosition)
        tracer_line.Visible = tracerOnScreen
        if tracerOnScreen then
            tracer_line.From = Camera.ViewportSize / 2
            tracer_line.To = targetScreenPos
            tracer_line.Color = SilentAimSettings.TracerColor
            tracer_line.Thickness = F.extra_tracer_width or 1
        end
    else
        tracer_line.Visible = false
    end

    if SilentAimSettings.FOVVisible then
        if SilentAimSettings.FixedFOV then
            FOVCircleFrame.Position = UDim2.fromScale(0.5, 0.5)
        else
            local mousePos = GetMouseLocation(UserInputService)
            FOVCircleFrame.Position = UDim2.fromOffset(mousePos.X, mousePos.Y)
        end
    end
end)

--=============================================================
--  Raycast 钩子
--=============================================================
oldNamecall = hookmetamethod(game, "__namecall", newcclosure(function(...)
    local Method = getnamecallmethod()
    local Arguments = { ... }
    local self = Arguments[1]
    if SilentAimSettings.Enabled and not checkcaller()
        and CalculateChance(SilentAimSettings.HitChance) and currentTargetPart then
        if Method == "Raycast" then
            local shotOrigin = Arguments[2]
            table.insert(recentShots, { origin = shotOrigin, time = tick() })

            local targetPos = currentTargetPart.Position
            if SilentAimSettings.MouseHitPrediction then
                local velocity = currentTargetPart.Velocity or Vector3.new(0, 0, 0)
                local predAmount = SilentAimSettings.MouseHitPredictionAmount or 0.165
                targetPos = targetPos + (velocity * predAmount)
            end

            if SilentAimSettings.Wallbang then
                local direction = getDirection(shotOrigin, targetPos)
                local wallbangParams = RaycastParams.new()
                wallbangParams.FilterType = Enum.RaycastFilterType.Include
                wallbangParams.FilterDescendantsInstances = { currentTargetPart.Parent }
                local newArgs = { self, shotOrigin, direction, wallbangParams }
                return oldNamecall(unpack(newArgs))
            end
            Arguments[3] = getDirection(Arguments[2], targetPos)
            return oldNamecall(unpack(Arguments))
        end
    end
    return oldNamecall(...)
end))

--=============================================================
--  完成通知
--=============================================================
LoadProgress:Set(100)
StatusLabel:Set("状态: 运行中")

local loadTime = os.clock() - startTime
NextUI:Notify({
    Type = "Success",
    Title = string.format("加载完成 · %.2f 秒", loadTime),
    Content = "右Shift / Insert 开菜单 · K 快捷键列表 · Tab 开火追踪",
    Duration = 8,
    Buttons = {
        { Text = "复制邮箱", Primary = true, Callback = function()
            if setclipboard then
                setclipboard("MJ4YsubDEVs@163.com")
                NextUI:Success("已复制", "MJ4YsubDEVs@163.com")
            end
        end },
        { Text = "知道了" },
    },
})

NextUI:Info("NextUI", "界面已切换到 NextUI，所有功能开关都保存在 Flags 里。", 6)