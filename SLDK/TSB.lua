(function(...)
    local Modules = {}
    if not game:IsLoaded() then
        game.Loaded:Wait()
    end
    local VirtualInputManager = game:GetService("VirtualInputManager")
    local UserInputService = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")
    local Lighting = game:GetService("Lighting")
    local Players = game:GetService("Players")
    local DataPing = game:GetService("Stats").Network.ServerStatsItem["Data Ping"]
    local LocalPlayer = Players.LocalPlayer
    local PlayerGui = LocalPlayer.PlayerGui
    local Mouse = LocalPlayer:GetMouse()
    -- UI library: ObsidianUltra, driven through a KittyWare-compatible adapter
    local Lib = (function()

        local Repos = {
            "https://raw.githubusercontent.com/joustingmatch/ObsidianUltra/main/",
            "https://raw.githubusercontent.com/InfinityControlR/ObsidianUltra/main/",
        }
        --local OriginalRepo = "https://raw.githubusercontent.com/0mam0ri/KittyWare/refs/heads/main/"

        local ActiveRepo = nil

        -- load a library file from the first repo that answers
        local function LoadLibrary(Path)
            for Index = 1, #Repos do
                if ActiveRepo == nil or ActiveRepo == Repos[Index] then
                    local Ok, Result = pcall(function()
                        local Source = game:HttpGet(Repos[Index] .. Path)
                        local Chunk = loadstring(Source)
                        if not Chunk then
                            return nil
                        end
                        return Chunk()
                    end)
                    if Ok and type(Result) == "table" then
                        ActiveRepo = Repos[Index]
                        return Result
                    end
                end
            end
            return nil
        end

        local Library = LoadLibrary("Library.lua")
        if not Library then
            -- ObsidianUltra unreachable: keep the script usable with the original library
            warn("[KittyWare] ObsidianUltra unavailable, falling back to the bundled UI library")
            return loadstring(game:HttpGet(OriginalRepo .. "lib.lua"))()
        end

        local ThemeManager = LoadLibrary("addons/ThemeManager.lua")
        local SaveManager = LoadLibrary("addons/SaveManager.lua")
        local UserInputService = game:GetService("UserInputService")

        -- ---------------------------------------------------------------- ids

        local UsedId = {}

        local function Sanitize(Name)
            Name = tostring(Name or ""):gsub("[^%w_]", "")
            if Name == "" then
                Name = "Element"
            end
            if Name:match("^%d") then
                Name = "E" .. Name
            end
            return Name
        end

        -- one unique string id per element (the library keys Options by it)
        local function MakeId(Spec, Kind)
            local Base = Sanitize(Spec and (Spec.pointer or Spec.name) or Kind)
            local Id, Index = Base, 1
            while UsedId[Id] do
                Index = Index + 1
                Id = Base .. "_" .. Index
            end
            UsedId[Id] = true
            return Id
        end

        -- ---------------------------------------------------------------- helpers

        -- resolved lazily: the library may replace its Options table after CreateWindow
        local function GetOptions()
            return Library.Options or {}
        end

        -- toggles live in a separate registry (Library.Toggles), not in Library.Options
        local function GetToggles()
            return Library.Toggles or {}
        end

        local function ReadValue(Id)
            local Option = GetOptions()[Id] or GetToggles()[Id]
            if not Option then
                return nil
            end
            return Option.Value
        end

        -- ObsidianUltra accepts either AddLabel(text) or AddLabel{Text=...}
        local function AddRowLabel(Groupbox, Text)
            local Ok, Label = pcall(function()
                return Groupbox:AddLabel({ Text = Text })
            end)
            if Ok and Label then
                return Label
            end
            return Groupbox:AddLabel(Text)
        end

        -- KittyWare keybinds expose `.current = { "KeyCode"|"UserInputType", "<name>" }`
        -- ObsidianUltra/Linoria stores a richer shape; flatten it to that pair.
        local function NormalizeBind(Value)
            if Value == nil or Value == false then
                return nil
            end
            if typeof(Value) == "EnumItem" then
                local EnumName = Value.EnumType and Value.EnumType.Name or "KeyCode"
                if EnumName == "UserInputType" then
                    -- KittyWare kept the raw input type name ("MouseButton2") in slot 2
                    return { "UserInputType", Value.Name }
                end
                return { "KeyCode", Value.Name }
            end
            if type(Value) == "string" then
                if Value == "None" or Value == "" then
                    return nil
                end
                local MouseDigit = Value:match("^MB(%d)$") or Value:match("^MouseButton(%d)$")
                if MouseDigit then
                    return { "UserInputType", "MouseButton" .. MouseDigit }
                end
                return { "KeyCode", Value }
            end
            if type(Value) == "table" then
                local Kind = Value.Type or Value[1] or Value.Kind
                local Key = Value.Key or Value.Value or Value[2] or Value.KeyName
                if Kind == nil and Key ~= nil then
                    Kind = "KeyCode"
                end
                if typeof(Key) == "EnumItem" then
                    Kind = Key.EnumType and Key.EnumType.Name or Kind
                    Key = Key.Name
                end
                if Kind == nil or Key == nil then
                    return nil
                end
                Kind, Key = tostring(Kind), tostring(Key)
                local MouseDigit = Key:match("^MB(%d)$")
                if MouseDigit then
                    return { "UserInputType", "MouseButton" .. MouseDigit }
                end
                if Kind == "MouseButton" then
                    local Digit = Key:match("^MouseButton(%d)$") or Key:match("^(%d+)$")
                    return { "UserInputType", "MouseButton" .. tostring(Digit or Key) }
                end
                if Kind == "UserInputType" then
                    local Digit = Key:match("^MouseButton(%d)$") or Key:match("^(%d+)$")
                    if Digit then
                        return { "UserInputType", "MouseButton" .. Digit }
                    end
                    return { "UserInputType", Key }
                end
                if Key == "None" then
                    return nil
                end
                return { "KeyCode", Key }
            end
            return nil
        end

        -- ---------------------------------------------------------------- elements

        local function WrapToggle(Element, Id)
            local Wrapper = { __element = Element, __id = Id }

            function Wrapper:set(Value)
                Value = Value and true or false
                if Element and Element.SetValue then
                    pcall(function()
                        Element:SetValue(Value)
                    end)
                    return
                end
                local Option = GetToggles()[Id] or GetOptions()[Id]
                if Option and Option.SetValue then
                    pcall(function()
                        Option:SetValue(Value)
                    end)
                end
            end

            function Wrapper:get()
                if Element and Element.Value ~= nil then
                    return Element.Value
                end
                return ReadValue(Id)
            end

            return Wrapper
        end

        local function WrapKeybind(Element, Id)
            return setmetatable({ __element = Element, __id = Id }, {
                __index = function(_, Key)
                    if Key == "current" then
                        return NormalizeBind(ReadValue(Id))
                    end
                    if Element then
                        return Element[Key]
                    end
                    return nil
                end,
            })
        end

        local function WrapElement(Element, Id)
            return setmetatable({ __element = Element, __id = Id }, {
                __index = function(_, Key)
                    if Element then
                        return Element[Key]
                    end
                    return nil
                end,
            })
        end

        -- ---------------------------------------------------------------- section

        local function WrapSection(Groupbox, Tab, Title)
            local Section = { __groupbox = Groupbox, __tab = Tab, __title = Title }

            function Section:toggle(Spec)
                Spec = Spec or {}
                local Id = MakeId(Spec, "Toggle")
                local Element = Groupbox:AddToggle(Id, {
                    Text = Spec.name or Title,
                    Default = Spec.def and true or false,
                    Tooltip = Spec.tooltip,
                    Callback = Spec.callback,
                })
                return WrapToggle(Element, Id)
            end

            function Section:slider(Spec)
                Spec = Spec or {}
                local Id = MakeId(Spec, "Slider")
                local Min = tonumber(Spec.min) or 0
                local Max = tonumber(Spec.max) or 100
                -- KittyWare `rounding` is a boolean; ObsidianUltra wants decimal places
                local Rounding = Spec.rounding and 0 or 2
                -- a saved config can hold a value outside the range the script now declares
                local Default = tonumber(Spec.def) or Min
                if Default < Min then
                    Default = Min
                elseif Default > Max then
                    Default = Max
                end
                local Element = Groupbox:AddSlider(Id, {
                    Text = Spec.name or Title,
                    Default = Default,
                    Min = Min,
                    Max = Max,
                    Rounding = Rounding,
                    Suffix = Spec.measurement,
                    Tooltip = Spec.tooltip,
                    Callback = Spec.callback,
                })
                return WrapElement(Element, Id)
            end

            function Section:dropdown(Spec)
                Spec = Spec or {}
                local Id = MakeId(Spec, "Dropdown")
                local Values = Spec.options or {}
                local Default = Spec.def
                if type(Default) ~= "string" and type(Default) ~= "number" then
                    Default = 1
                elseif type(Default) == "string" then
                    local Found = false
                    for _, Value in ipairs(Values) do
                        if Value == Default then
                            Found = true
                            break
                        end
                    end
                    if not Found then
                        Default = 1
                    end
                end
                local Element = Groupbox:AddDropdown(Id, {
                    Text = Spec.name or Title,
                    Values = Values,
                    Default = Default,
                    Tooltip = Spec.tooltip,
                    Callback = Spec.callback,
                })
                return WrapElement(Element, Id)
            end

            function Section:keybind(Spec)
                Spec = Spec or {}
                local Id = MakeId(Spec, "Keybind")
                local Default = Spec.def
                if typeof(Default) == "EnumItem" then
                    Default = Default.Name
                elseif type(Default) ~= "string" then
                    -- unbound (nil) or a value the library cannot display
                    Default = "None"
                end
                local Label = AddRowLabel(Groupbox, Spec.name or Title)
                local Element = Label:AddKeyPicker(Id, {
                    Text = Spec.name or Title,
                    Default = Default or "None",
                    Mode = "Press",
                    Tooltip = Spec.tooltip,
                    -- KittyWare fired `callback` on every press and `changeCallback` when the
                    -- user rebinds; ObsidianUltra splits those into Callback / ChangedCallback
                    Callback = Spec.callback,
                    ChangedCallback = Spec.changeCallback,
                })
                -- KittyWare used this row as the menu open/close bind; ObsidianUltra has a
                -- dedicated slot for exactly that (it must receive the KeyPicker option, not
                -- the Label the picker was attached to).
                if Spec.pointer == "GUI Keybind" or Spec.name == "GUI Keybind" then
                    local Option = GetOptions()[Id]
                    if Option then
                        Library.ToggleKeybind = Option
                    end
                end
                return WrapKeybind(Element, Id)
            end

            function Section:colorpicker(Spec)
                Spec = Spec or {}
                local Id = MakeId(Spec, "Color")
                local Default = Spec.def
                if typeof(Default) ~= "Color3" then
                    Default = Color3.new(1, 1, 1)
                end
                local Label = AddRowLabel(Groupbox, Spec.name or Title)
                local Element = Label:AddColorPicker(Id, {
                    Title = Spec.name or Title,
                    Default = Default,
                    Callback = Spec.callback,
                })
                return WrapElement(Element, Id)
            end

            function Section:button(Spec)
                Spec = Spec or {}
                return Groupbox:AddButton({
                    Text = Spec.name or "Button",
                    Tooltip = Spec.tooltip,
                    Func = Spec.callback or function() end,
                })
            end

            function Section:textbox(Spec)
                Spec = Spec or {}
                local Id = MakeId(Spec, "Textbox")
                local Element = Groupbox:AddInput(Id, {
                    Text = Spec.name or Title,
                    Default = tostring(Spec.def or ""),
                    Placeholder = Spec.placeholder or "",
                    Tooltip = Spec.tooltip,
                    ClearTextOnFocus = false,
                    Callback = Spec.callback,
                })
                return WrapElement(Element, Id)
            end

            -- KittyWare drew its own save/load/delete config list here; ObsidianUltra
            -- ships SaveManager (configs) and ThemeManager (themes) instead.
            function Section:configloader(Spec)
                Spec = Spec or {}
                local Folder = Spec.folder or "KittyWare"
                if ThemeManager then
                    pcall(function()
                        ThemeManager:SetLibrary(Library)
                        ThemeManager:SetFolder(Folder)
                        ThemeManager:ApplyToTab(Tab)
                    end)
                end
                if SaveManager then
                    pcall(function()
                        SaveManager:SetLibrary(Library)
                        SaveManager:IgnoreThemeSettings()
                        SaveManager:SetFolder(Folder)
                        SaveManager:BuildConfigSection(Tab)
                        SaveManager:LoadAutoloadConfig()
                    end)
                else
                    AddRowLabel(Groupbox, "Config manager unavailable (SaveManager failed to load).")
                end
            end

            return Section
        end

        -- ---------------------------------------------------------------- window / page

        local Compat = {}

        function Compat:new(Spec)
            Spec = Spec or {}
            local Footer = {}
            if Spec.discord and Spec.discord ~= "" then
                Footer = { { Text = "喵浪 TSB v.1.22", Copyable = true } }
            end

            local Window = Library:CreateWindow({
                Title = "猫喵喵浪浪 TSB",
                NotifySide = "Right",
                Footer = Footer,
                CopyableFooter = #Footer > 0,
                FuzzySearch = true,
                SearchValues = true,
                Minimizable = true,
                ShowCustomCursor = true,
                        Animations = {
                            ToggleWindow = true,
                            TabSwitch = true,
                            Dropdown = true,
                            SubTabUnderline = true,
                            SidebarSubTabs = true,
                        },
                TabTransitionTime = 0.22,
            })

            local Wrapper = { __window = Window }

            -- flag the original library exposed and the script reads
            Wrapper.isMobile = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or false

            -- the original exposed its ScreenGui; unload goes through destroy() instead
            Wrapper.screen = nil

            Wrapper.destroy = function()
                pcall(function()
                    Library:Unload()
                end)
            end

            -- KittyWare pushed the new menu key through this; ObsidianUltra keeps the
            -- binding on Library.ToggleKeybind (wired up in Section:keybind), so all
            -- that is left to do here is remember the value.
            Wrapper.setkey = function(Self, Key)
                Self.key = Key
            end

            function Wrapper:page(PageSpec)
                PageSpec = PageSpec or {}
                local Tab = Window:AddTab({
                    Name = tostring(PageSpec.name or "Tab"),
                })
                local Page = { __tab = Tab, __window = Window }

                function Page:section(SectionSpec)
                    SectionSpec = SectionSpec or {}
                    local Title = tostring(SectionSpec.name or "Section")
                    local Groupbox
                    if SectionSpec.side == "right" then
                        Groupbox = Tab:AddRightGroupbox(Title)
                    else
                        Groupbox = Tab:AddLeftGroupbox(Title)
                    end
                    return WrapSection(Groupbox, Tab, Title)
                end

                -- KittyWare pages had :openpage(); ObsidianUltra's Tab:Show() does the same
                function Page:openpage()
                    if Tab and Tab.Show then
                        pcall(function()
                            Tab:Show()
                        end)
                    end
                end

                return Page
            end

            return Wrapper
        end

        return Compat
    end)()
    local NotifyLib = ( function()
        local _uROeR = 300
        local _PQyah = 10
        local _k1jL7 = 44
        local GothamSemibold, _amv4w = Enum.Font.GothamSemibold, 14
        local Gotham, _QIqmW = Enum.Font.Gotham, 14
        local ScreenGui = Instance.new("ScreenGui")
        ScreenGui.Name = "KittyNotif"
        ScreenGui.ResetOnSpawn = false
        ScreenGui.DisplayOrder = 50
        ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        local _Gf2vI = pcall(function() ScreenGui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
        if not _Gf2vI or not ScreenGui.Parent then
            ScreenGui.Parent = PlayerGui
        end
        local Frame = Instance.new("Frame")
        Frame.Name = "Container"
        Frame.BackgroundTransparency = 1
        Frame.Position = UDim2.new(0, 20, 0.5, -20)
        Frame.Size = UDim2.new(0, _uROeR, 0.5, 0)
        Frame.Parent = ScreenGui
        local UIListLayout = Instance.new("UIListLayout")
        UIListLayout.Padding = UDim.new(0, 8)
        UIListLayout.SortOrder = Enum.SortOrder.LayoutOrder
        UIListLayout.Parent = Frame
        local _SJO8N = 0

        -- measure wrapped text height via TextService
        local function WrapText(text, font, size, width)
            local Str = tostring(text):gsub("<[^>]->", "")
            return game:GetService("TextService"):GetTextSize(Str, size, font, Vector2.new(width, math.huge)).Y
        end

        -- helper: make a styled TextLabel
        local function CreateTextLabel(parent, text, font, size, x, y, w, h, color)
            local Label, _uvqeC
            Label = Instance.new("TextLabel")
            Label.BackgroundTransparency = 1
            Label.RichText = true
            Label.TextWrapped = true
            Label.TextXAlignment = Enum.TextXAlignment.Left
            Label.TextYAlignment = Enum.TextYAlignment.Top
            Label.Font = font
            Label.TextSize = size
            Label.TextColor3 = color
            Label.Text = text
            Label.Position = UDim2.fromOffset(y, x)
            Label.Size = UDim2.fromOffset(w, h)
            Label.Parent = parent
            return Label
        end

        -- tween out every TextLabel/ImageLabel in a model
        local function FadeVisibleParts(char, duration)
            local _LyCZo = TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            for Index, Value in ipairs(char:GetDescendants()) do
                if Value:IsA("TextLabel") then
                    game:GetService("TweenService"):Create(Value, _LyCZo, {["TextTransparency"] = 1}):Play()
                elseif Value:IsA("ImageLabel") then
                    game:GetService("TweenService"):Create(Value, _LyCZo, {["ImageTransparency"] = 1, ["BackgroundTransparency"] = 1}):Play()
                elseif Value:IsA("UIStroke") then
                    game:GetService("TweenService"):Create(Value, _LyCZo, {["Transparency"] = 1}):Play()
                elseif Value:IsA("Frame") and Value.BackgroundTransparency < 1 then
                    game:GetService("TweenService"):Create(Value, _LyCZo, {["BackgroundTransparency"] = 1}):Play()
                end
            end
        end

        -- build one toast notification frame
        local function CreateNotification(toast)
            toast = type(toast) == "table" and toast or {}
            local Title = toast.Title
            local Description = toast.Description
            local Image = toast.Image
            if type(Image) ~= "string" or Image == "" then
                Image = nil
            end
            local Num = tonumber(toast.Duration) or (5)
            local _c6q3D = _PQyah + (Image and _k1jL7 + _PQyah or 0)
            local _JVDRS = _uROeR - _c6q3D - _PQyah
            local _p5Pf6 = Title and WrapText(Title, GothamSemibold, _amv4w, _JVDRS) or 0
            local _UBkUy = Description and WrapText(Description, Gotham, _QIqmW, _JVDRS) or 0
            local _vNrVo = (Title and Description) and (4) or 0
            local _a5nsQ = math.max(_PQyah + _p5Pf6 + _vNrVo + _UBkUy + _PQyah, Image and _k1jL7 + _PQyah * 2 or 0)
            _SJO8N = _SJO8N + 1
            local Frame2 = Instance.new("Frame")
            Frame2.BackgroundTransparency = 1
            Frame2.LayoutOrder = _SJO8N
            Frame2.Size = UDim2.fromOffset(_uROeR, _a5nsQ)
            Frame2.Parent = Frame
            local Frame3 = Instance.new("Frame")
            Frame3.BackgroundColor3 = Color3.fromRGB(26, 26, 28)
            Frame3.BorderSizePixel = 0
            Frame3.Size = UDim2.fromScale(1, 1)
            Frame3.Position = UDim2.fromOffset(-(_uROeR + 30), 0)
            Frame3.Parent = Frame2
            local UICorner = Instance.new("UICorner")
            UICorner.CornerRadius = UDim.new(0, 6)
            UICorner.Parent = Frame3
            local UIStroke = Instance.new("UIStroke")
            UIStroke.Color = Color3.fromRGB(60, 60, 64)
            UIStroke.Transparency = 0.3
            UIStroke.Parent = Frame3
            if Image then
                local Image2, UICorner2, _jNkxH
                Image2 = Instance.new("ImageLabel")
                Image2.BackgroundColor3 = Color3.fromRGB(40, 40, 44)
                Image2.BorderSizePixel = 0
                Image2.Image = Image
                Image2.ScaleType = Enum.ScaleType.Crop
                Image2.Size = UDim2.fromOffset(_k1jL7, _k1jL7)
                Image2.Position = UDim2.fromOffset(_PQyah, math.floor((_a5nsQ - _k1jL7) / 2))
                Image2.Parent = Frame3
                UICorner2 = Instance.new("UICorner")
                UICorner2.CornerRadius = UDim.new(0, 5)
                UICorner2.Parent = Image2
            end
            local _jIzaP = _PQyah
            if Title then
                CreateTextLabel(Frame3, Title, GothamSemibold, _amv4w, _jIzaP, _c6q3D, _JVDRS, _p5Pf6, Color3.fromRGB(255, 255, 255))
                _jIzaP = _jIzaP + (_p5Pf6 + _vNrVo)
            end
            if Description then
                CreateTextLabel(Frame3, Description, Gotham, _QIqmW, _jIzaP, _c6q3D, _JVDRS, _UBkUy, Color3.fromRGB(200, 200, 205))
            end
            game:GetService("TweenService"):Create(Frame3, TweenInfo.new(0.35, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),{
                ["Position"] = UDim2.fromOffset(0, 0)
            }
            ):Play()
            task.delay(Num, function()
                local _Mu6vO
                if not Frame2.Parent then
                    return
                end
                FadeVisibleParts(Frame2, 0.25)
                task.wait(0.25)
                game:GetService("TweenService"):Create(Frame2, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),{
                    ["Size"] = UDim2.fromOffset(_uROeR, 0)
                }
                ):Play()
                task.wait(0.2)
                Frame2:Destroy()
            end)
        end

        -- destroy the oldest toast
        local function DestroyNotification()
            ScreenGui:Destroy()
        end
        return {["Notify"] = CreateNotification, ["Destroy"] = DestroyNotification}
    end)()
    local _cpTDH = "1.1.0"
    local _DTbHC = "failed request"
    pcall( function()
        local HttpService = game:GetService("HttpService"):JSONDecode(game:HttpGet("https://raw.githubusercontent.com/0mam0ri/KittyWare/refs/heads/main/data.json"))
        if HttpService and HttpService.invite then
            _DTbHC = "discord.gg/" .. HttpService.invite
        end
    end)
    if makefolder and isfolder and not isfolder("KittyWare") then
        makefolder("KittyWare")
    end
    local MapRefs ={
        ["Map"] = workspace:FindFirstChild("Map") or workspace:WaitForChild("Map", 0.05) or Instance.new("Folder"),
        ["Live"] = workspace:FindFirstChild("Live") or workspace:WaitForChild("Live", 0.05) or Instance.new("Folder"),
        ["Thrown"] = workspace:FindFirstChild("Thrown") or workspace:WaitForChild("Thrown", 0.05) or Instance.new("Folder"),
        ["Terrain"] = workspace:FindFirstChild("Terrain") or workspace:WaitForChild("Terrain", 0.05) or workspace.Terrain,
        ["Cutscenes"] = workspace:FindFirstChild("Cutscenes") or workspace:WaitForChild("Cutscenes", 0.05) or Instance.new("Folder")
    }
    local CurrentCamera = workspace.CurrentCamera
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect( function()
        if workspace.CurrentCamera then
            CurrentCamera = workspace.CurrentCamera
        end
    end)
    local FallenPartsDestroyHeight = workspace.FallenPartsDestroyHeight
    local ColorCorrectionEffect
    local _LMfeK
    do
        local ColorCorrection, _F35TD, Name, _B2zB1
        ColorCorrection = Lighting:FindFirstChild("ColorCorrection")
        ColorCorrectionEffect = ColorCorrection or Instance.new("ColorCorrectionEffect", Lighting)
        _F35TD = ColorCorrection == nil
        Name = ColorCorrectionEffect.Name
        ColorCorrectionEffect.Name = "ColorCorrection"
        _LMfeK ={
            ["GlobalShadows"] = Lighting.GlobalShadows,
            ["ClockTime"] = Lighting.ClockTime,
            ["FieldOfView"] = CurrentCamera.FieldOfView,
            ["Saturation"] = ColorCorrectionEffect.Saturation,
            ["createdCC"] = _F35TD,
            ["originalCCName"] = Name
        }
    end
    local Tbl = {}
    local Tbl2 = {}
    local Tbl3 = {}
    local Tbl4 = {}
    local Tbl5 = {}
    local _sDkXo = setmetatable({}, {["__mode"] = "k"})
    local IsUnloaded = false
    local PropsSynced = false
    local _ElMhN
    local DefaultChar = {["HeadTransparency"] = 0, ["FaceTransparency"] = 0, ["AutoRotate"] = true, ["JumpPower"] = 50}
    local IsDashVelocity = false
    local Tbl6 = {}
    local EffectNames ={
        ["Garou"] ={
            ["WaterTrail"] = true,
            ["WaterTrailEnd"] = true,
            ["AirTrail"] = true,
            ["Trail1"] = true,
            ["Spinparticle"] = true,
            ["Spinparticle2"] = true,
            ["1"] = true,
            ["2"] = true,
            ["3"] = true,
            ["4"] = true,
            ["5"] = true,
            ["6"] = true,
            ["7"] = true,
            ["8"] = true,
            ["9"] = true,
            ["10"] = true,
            ["0"] = true,
            ["-1"] = true,
            ["-2"] = true,
            ["1"] = true,
            ["0"] = true,
            ["-1"] = true,
            ["2"] = true,
            ["1"] = true,
            ["0"] = true,
            ["3"] = true,
            ["2"] = true,
            ["1"] = true,
            ["0"] = true,
            ["4"] = true,
            ["3"] = true,
            ["5"] = true,
            ["6"] = true,
            ["7"] = true,
            ["8"] = true,
            ["7"] = true,
            ["Line"] = true,
            ["Real"] = true,
            ["Real2"] = true,
            ["ParticleEmitter"] = true,
            ["big"] = true,
            ["Big"] = true,
            ["Was"] = true,
            ["Blue"] = true,
            ["Hit"] = true,
            ["HitEffect"] = true,
            ["Splash"] = true,
            ["Impact"] = true,
            ["Flash"] = true,
            ["Sparks"] = true
        },
        ["Red Garou"] ={
            ["WaterTrail"] = true,
            ["WaterTrailEnd"] = true,
            ["AirTrail"] = true,
            ["Trail1"] = true,
            ["Spinparticle"] = true,
            ["Spinparticle2"] = true,
            ["Line"] = true,
            ["Real"] = true,
            ["ParticleEmitter"] = true,
            ["big"] = true,
            ["Big"] = true,
            ["Red"] = true,
            ["Splash"] = true,
            ["Impact"] = true,
            ["Flash"] = true,
            ["Sparks"] = true,
            ["Hit"] = true
        },
        ["Saitama"] ={
            ["AirTrail"] = true,
            ["Trail"] = true,
            ["ParticleEmitter"] = true,
            ["Shockwave"] = true,
            ["Punch"] = true,
            ["Hit"] = true,
            ["HitEffect"] = true,
            ["Impact"] = true,
            ["Flash"] = true,
            ["Wind"] = true,
            ["Sparks"] = true,
            ["Line"] = true,
            ["Dust"] = true,
            ["Crater"] = true
        },
        ["Genos"] ={
            ["Fire"] = true,
            ["Flame"] = true,
            ["Sparks"] = true,
            ["Spark"] = true,
            ["Ignition"] = true,
            ["Heat"] = true,
            ["Burst"] = true,
            ["Explosion"] = true,
            ["Smoke"] = true,
            ["Glow"] = true,
            ["Trail"] = true,
            ["ParticleEmitter"] = true,
            ["Beam"] = true,
            ["Hit"] = true,
            ["Impact"] = true,
            ["Thruster"] = true,
            ["Core"] = true,
            ["Jet"] = true,
            ["Energy"] = true,
            ["Burn"] = true
        },
        ["Sonic"] ={
            ["Trail"] = true,
            ["SonicTrail"] = true,
            ["Purple"] = true,
            ["Slash"] = true,
            ["Slice"] = true,
            ["Speed"] = true,
            ["Flash"] = true,
            ["Wind"] = true,
            ["ParticleEmitter"] = true,
            ["Hit"] = true,
            ["Impact"] = true,
            ["Sparks"] = true,
            ["Line"] = true,
            ["Spin"] = true,
            ["AirTrail"] = true
        },
        ["Metal Bat"] ={
            ["Trail"] = true,
            ["BatTrail"] = true,
            ["Swing"] = true,
            ["SwingTrail"] = true,
            ["Hit"] = true,
            ["Impact"] = true,
            ["Smash"] = true,
            ["Slam"] = true,
            ["Sparks"] = true,
            ["ParticleEmitter"] = true,
            ["RedTrail"] = true,
            ["Bash"] = true,
            ["Line"] = true,
            ["Flash"] = true
        },
        ["Samurai"] ={
            ["Trail"] = true,
            ["Slash"] = true,
            ["SlashTrail"] = true,
            ["SwordTrail"] = true,
            ["Slice"] = true,
            ["Cut"] = true,
            ["Blade"] = true,
            ["Hit"] = true,
            ["Impact"] = true,
            ["Flash"] = true,
            ["Sparks"] = true,
            ["ParticleEmitter"] = true,
            ["Line"] = true
        },
        ["Tatsumaki"] ={
            ["Esper"] = true,
            ["Psychic"] = true,
            ["Aura"] = true,
            ["Wave"] = true,
            ["Green"] = true,
            ["Glow"] = true,
            ["Trail"] = true,
            ["Beam"] = true,
            ["ParticleEmitter"] = true,
            ["Hit"] = true,
            ["Impact"] = true,
            ["Sparks"] = true,
            ["Pebble"] = true,
            ["Rock"] = true,
            ["Crush"] = true
        },
        ["Siryu"] ={
            ["Dragon"] = true,
            ["Fang"] = true,
            ["Void"] = true,
            ["Tiger"] = true,
            ["Purple"] = true,
            ["Trail"] = true,
            ["ParticleEmitter"] = true,
            ["Hit"] = true,
            ["Impact"] = true,
            ["Flash"] = true,
            ["Sparks"] = true,
            ["Spin"] = true,
            ["Kick"] = true,
            ["Wave"] = true
        }
    }
    local SmokeNames ={
        ["BodySmoke"] = true,
        ["BodySmokez"] = true,
        ["SmokeUpTwo"] = true,
        ["SmokeUp"] = true,
        ["UpSmoke"] = true,
        ["SmokeBack"] = true,
        ["GroundSmoke"] = true,
        ["UpSmoke2"] = true,
        ["SmokeOne"] = true,
        ["Push"] = true,
        ["SmokeDown"] = true,
        ["Dust"] = true,
        ["Smoke"] = true,
        ["Smoke3"] = true,
        ["SmokeyUp"] = true,
        ["Smokey"] = true
    }

    -- ========================================================================
    -- small shared helpers: sets, toasts, connections, keys
    -- ========================================================================

    -- turn a list of names into a hash set
    local function MakeSet(list)
        local Tbl7 = {}
        for Index, Value in ipairs(list) do
            Tbl7[Value] = true
        end
        return Tbl7
    end
    local GameData ={
        ["ignoreEnemy"] = MakeSet({"DoingEmote", "CancelEmote", "CancelEmote2", "BeingLaunched", "Freeze"}),
        ["ignoreLocal"] = MakeSet({"Counter", "HunterCounter", "DoingEmote", "CancelEmote", "CancelEmote2", "BeingLaunched", "Ragdoll", "Freeze", "BarrageBind"}),
        ["ignoreM1"] = MakeSet({"Counter", "AbsoluteImmortal", "AtomicCounter", "HunterCounter", "UpFrames", "Ragdoll", "ForceField", "CanBringUp"}),
        ["interruptMoves"] = MakeSet({
            "Shove", "Normal Punch", "Uppercut", "Flowing Water", "Lethal Whirlwind Stream", "Hunter's Grasp",
            "Doom Dive", "Crowd Buster", "Hammer Heel", "Binding Cloth", "Jet Dive", "Blitz Shot", "Ignition Burst",
            "Flash Strike", "Scatter", "Explosive Shuriken", "Homerun", "Beatdown", "Four Ball", "Quick Slice",
            "Atmos Cleave", "Pinpoint Cut", "Crushing Pull", "Windstorm Fury", "Stone Coffin", "Expulsive Push",
            "GoPush", "Vanishing Kick", "Whirlwind Drop", "Head First", "Weboom", "Plasma Cannon", "Trinity Tear",
            "Twin Burst",
            "TornadoBind"
        }
        ),
        ["barrageMoves"] = MakeSet({"Consecutive Punches", "Machine Gun Blows", "Bullet Barrage"}),
        ["cape"] = MakeSet({
            "Custom Cape", "Guild Cape", "Slinky", "Ruler Cape", "Webbed Cape", "Warden Cape", "Desert Cape",
            "Divine Wheel", "Spiky Cape", "Fur Cape", "Blood Scarf", "Torn Headband", "Headband", "Bandage Wrap",
            "Waist Sash", "Leg Iron", "Leg Iron", "Worn Cape", "Tattered Cape", "Torn Cape", "White Cape",
            "Conqueror Cape", "Jagged Cape", "Royal Cape", "White Scarf", "Short Sash", "Red Gloves",
            "SpiralHolder", "Long Sash", "Bandages",
            "Purple Scarf"
        }
        ),
        ["aura"] = MakeSet({
            "Gold Aura", "Midnight Aura", "Shadow Aura", "Burning Aura", "Crimson Aura", "Graceful Aura",
            "Glitch Aura", "Colorful Aura", "Error Aura", "Stench Aura", "Dark Aura", "Lighting Aura",
            "Ki Aura"
        }
        ),
        ["ultbarPending"] = false,
        ["boostUntil"] = 0,
        ["serverNoDash"] = workspace:GetAttribute("NoDashCooldown"),
        ["serverEffect"] = workspace:GetAttribute("EffectAffects"),
        ["spoofingDash"] = false
    }
    local TechToFighter ={
        ["Bald"] = "Saitama",
        ["Hunter"] = "Garou",
        ["Monster"] = "Red Garou",
        ["Cyborg"] = "Genos",
        ["Ninja"] = "Sonic",
        ["Batter"] = "Metal Bat",
        ["Blade"] = "Samurai",
        ["Esper"] = "Tatsumaki",
        ["Purple"] = "Siryu",
        ["Tech"] = "Emperor",
        ["KJ"] = "KJ",
        ["Zombie"] = "Zombieman"
    }
    local FeatureConns ={
        ["headless"] = false,
        ["stretch"] = false,
        ["lockon"] = false,
        ["antifling"] = false,
        ["getping"] = false,
        ["hitbox"] = false,
        ["korblox"] = false
    }
    local MagnetPull = {["conn"] = nil, ["startTime"] = 0, ["duration"] = 0.5, ["strength"] = 50, ["smoothness"] = 0.65, ["targetOverride"] = nil}
    local _r6zpd
    local Character2 = ""
    local IsBlocking = false
    local DashRecentlyUsed, ReleaseBlock, HoldBlock
    local Character
    local Humanoid
    local RootPart
    local Communicate, GetCommunicate, ApplyPartVisuals
    local Animator
    local Head
    local Face
    local IsDashing
    local SAutoUnequip = LocalPlayer:GetAttribute("S_AutoUnequip")
    local Tbl7 = {}
    local _i3Z2l
    local Space = Enum.KeyCode.Space
    local Q = Enum.KeyCode.Q
    local W = Enum.KeyCode.W
    local S = Enum.KeyCode.S
    local D = Enum.KeyCode.D
    local A = Enum.KeyCode.A
    local AnimIds ={
        ["frontDash"] = "10479335397",
        ["rsideDash"] = "10480793962",
        ["lsideDash"] = "10480796021",
        ["uppercut"] = "10503381238",
        ["euppercut"] = "13379003796",
        ["backDash"] = "10491993682"
    }
    local KeyMaps ={
        ["holdM1"] = {["Goal"] = "LeftClick"},
        ["releaseM1"] = {["Goal"] = "LeftClickRelease"},
        ["backDash"] = {["Dash"] = Enum.KeyCode.S, ["Key"] = Enum.KeyCode.Q, ["Goal"] = "KeyPress"},
        ["frontDash"] = {["Dash"] = Enum.KeyCode.W, ["Key"] = Enum.KeyCode.Q, ["Goal"] = "KeyPress"},
        ["holdBlock"] = {["Goal"] = "KeyPress", ["Key"] = Enum.KeyCode.F},
        ["releaseBlock"] = {["Goal"] = "KeyRelease", ["Key"] = Enum.KeyCode.F}
    }
    local Distances = {["FarDash"] = 28, ["NearDash"] = 22, ["Barrage"] = 18, ["MovingM1"] = 15, ["M1"] = 9}
    local Config ={
        ["Autoblock"] ={
            ["Enabled"] = false,
            ["DashPredict"] = false,
            ["AutoM1"] = false,
            ["AutoCounter"] = false,
            ["RotateChar"] = true,
            ["RotateCam"] = false,
            ["CharEasing"] = 0,
            ["CamEasing"] = 0,
            ["FOV"] = 360
        },
        ["AutoTech"] ={
            ["Enabled"] = false,
            ["Tech"] = "",
            ["Method"] = "Perform Always",
            ["PerformOnce"] = false,
            ["Loopv2"] = {["Precision"] = 0.25, ["SecondFlick"] = 0.04, ["Jump"] = true, ["FirstFlickAngle"] = 0, ["RotateCam"] = false},
            ["Customdash"] ={
                ["StartFlickAngle"] = 0,
                ["SecondFlickAngle"] = 0,
                ["SecondFlickDelay"] = 0,
                ["ThirdFlickAngle"] = 0,
                ["ThirdFlickDelay"] = 0,
                ["Jump"] = true,
                ["RotateCam"] = false,
                ["LockOn"] = false,
                ["LockOnAfter"] = "",
                ["LockOnPrecision"] = 1,
                ["LockOnDelay"] = 0
            },
            ["Customdashv2"] ={
                ["StartFlickAngle"] = 0,
                ["SecondFlickAngle"] = 0,
                ["SecondFlickDelay"] = 0,
                ["SecondFlickDuration"] = 0,
                ["ThirdFlickAngle"] = 0,
                ["ThirdFlickDelay"] = 0,
                ["ThirdFlickDuration"] = 0,
                ["Jump"] = true,
                ["RotateCam"] = false,
                ["LockOn"] = false,
                ["LockOnAfter"] = "",
                ["LockOnPrecision"] = 1,
                ["LockOnDelay"] = 0
            },
            ["LockonPrecision"] = 1,
            ["SupaMethod"] = "RenderStepped",
            ["LoopDashLooksUp"] = false,
            ["TargetPart"] = "HumanoidRootPart"
        },
        ["AutoLethal"] ={
            ["Enabled"] = false,
            ["HitAnim"] = "12296113986",
            ["FirstFlickAngle"] = 0,
            ["SecondFlick"] = 0.04,
            ["Precision"] = 0.35,
            ["Jump"] = true,
            ["RotateCam"] = false,
            ["Highlight"] = true,
            ["HighlightColor"] = Color3.fromRGB(255, 60, 60)
        },
        ["Misc"] ={
            ["FriendCheck"] = false,
            ["NoDashEndLag"] = false,
            ["StretchEnabled"] = false,
            ["StretchValue"] = 1,
            ["LockOnEnabled"] = false,
            ["LockOnPrecision"] = 1,
            ["TDSEnabled"] = false,
            ["Magnet"] ={
                ["Enabled"] = false,
                ["Keybind"] = nil,
                ["TechTrigger"] = "Disabled",
                ["TechDelay"] = 0,
                ["Duration"] = 0.5,
                ["Height"] = 2,
                ["Strength"] = 50,
                ["Smoothness"] = 0.65,
                ["MaxDistance"] = 100,
                ["DashCancel"] = true
            }
        },
        ["PingSpoof"] = {["Enabled"] = false, ["Ping"] = 30, ["Jitter"] = 3, ["Interval"] = 1},
        ["DeviceSpoof"] = {["Enabled"] = false, ["Device"] = "Console", ["Icon"] = "", ["TapClicks"] = false},
        ["Visuals"] ={
            ["NoSmoke"] = false,
            ["NoRings"] = false,
            ["NoNewLight"] = false,
            ["NoCapes"] = false,
            ["NoShadows"] = false,
            ["NoAuras"] = false,
            ["NoGarouC"] = false,
            ["Headless"] = false,
            ["FOV"] = 70,
            ["Korblox"] = false,
            ["MotionBlur"] = {["Enabled"] = false, ["Intensity"] = 10},
            ["SelfChams"] = {["Enabled"] = false, ["Color"] = Color3.fromRGB(142, 187, 255), ["Material"] = "ForceField", ["FillTransparency"] = 0.5, ["OutlineTransparency"] = 0},
            ["Atmosphere"] = {["Enabled"] = false, ["Color"] = Color3.fromRGB(142, 187, 255), ["Decay"] = Color3.fromRGB(92, 60, 13), ["Density"] = 0.35, ["Haze"] = 0, ["Glare"] = 0},
            ["Sky"] = {["Enabled"] = false, ["Preset"] = "Night", ["Stars"] = 3000, ["SkyboxId"] = ""},
            ["EffectsColor"] = {["Enabled"] = false, ["Color"] = Color3.fromRGB(142, 187, 255)},
            ["CustomUltbar"] = {["UltbarText"] = {["Enabled"] = false, ["Text"] = "KITTYWARE"}, ["UltbarColor"] = {["Enabled"] = false, ["Color"] = Color3.fromRGB(142, 187, 255)}},
            ["ESP"] ={
                ["Enabled"] = false,
                ["Boxes"] = false,
                ["BoxColor"] = Color3.fromRGB(142, 187, 255),
                ["BoxUseESPColor"] = true,
                ["BoxThickness"] = 1,
                ["BoxFilled"] = false,
                ["DeathCounterColor"] = Color3.new(0.455, 0.137, 0.141),
                ["NeutralColor"] = Color3.new(0.365, 0.565, 1),
                ["FriendColor"] = Color3.new(0.588, 1, 0.275),
                ["EnemyColor"] = Color3.new(0.635, 0.4, 0.114),
                ["UltColor"] = Color3.new(0.635, 0.576, 0.114),
                ["SaitamaUltColor"] = Color3.new(0.98, 1, 0.678),
                ["NoBillboards"] = false,
                ["Highlight"] = true,
                ["OutlineTransparency"] = 0.7,
                ["DeathCounterESP"] = false,
                ["SaitamaUltESP"] = false
            }
        },
        ["Macro"] ={
            ["m1ResetEnabled"] = false,
            ["EmoteDash"] = {["Enabled"] = false, ["Delay"] = 0.05, ["Type"] = "Straight"},
            ["BackDashCancel1"] = {["Enabled"] = false},
            ["BackDashCancel2"] = {["Enabled"] = false},
            ["BackDashCancel3"] = {["Enabled"] = false},
            ["BackDashCancel4"] = {["Enabled"] = false},
            ["TechHelper"] = {["Enabled"] = false, ["Tech"] = ""},
            ["ExtraTechHelper"] = {["Enabled"] = false, ["Tech"] = "Instant Lethal Shift Lock"}
        },
        ["Rage"] ={
            ["NoStun"] = false,
            ["NoSlow"] = false,
            ["NoFatigue"] = false,
            ["AlwaysJump"] = false,
            ["NoSideDashCooldown"] = false,
            ["Fling"] = {["Target"] = "", ["LoopFling"] = false},
            ["CustomFrontDash"] = {["Enabled"] = false, ["OnlyOnKeybind"] = false, ["Distance"] = 1},
            ["CustomSideDash"] = {["Enabled"] = false, ["OnlyOnKeybind"] = false, ["Distance"] = 1, ["Side"] = "", ["RemoveInertia"] = false, ["RMIDelay"] = 0.07, ["Jump"] = false}
        },
        ["Notifications"] = {["GlobalEnabled"] = true, ["UltEnabled"] = true, ["DeathCounterEnabled"] = true, ["AutoTechEnabled"] = true, ["FlingEnabled"] = true}
    }
    local NotifMap = {["Ult"] = "UltEnabled", ["Death Counter"] = "DeathCounterEnabled", ["Auto Tech"] = "AutoTechEnabled", ["Fling"] = "FlingEnabled"}

    -- queue one toast (text, colour, duration) and show it
    local function ShowNotification(toast)
        local _wjnQ4, Title, Description, Image, _k7GNj, _CTwSL
        _wjnQ4 = NotifMap[toast.Source]
        if not Config.Notifications.GlobalEnabled or (_wjnQ4 and not Config.Notifications[_wjnQ4]) then
            return
        end
        Title = toast.Title
        Description = toast.Description
        Image = toast.Image
        _k7GNj = toast.Duration or (5)
        NotifyLib.Notify({["Title"] = Title, ["Description"] = Description, ["Image"] = Image, ["Duration"] = _k7GNj})
    end

    -- cancel a scheduled task thread
    local function CancelTask(thread)
        if thread then
            task.cancel(thread)
            thread = nil
        end
    end

    -- disconnect one connection
    local function DisconnectConn(conn)
        if conn then
            conn:Disconnect()
            Tbl4[conn] = nil
            conn = nil
        end
    end

    -- Connect() wrapper that respects the global kill switch
    local function SafeConnect(signal, callback)
        local _wk3L5 = signal:Connect(function(...) if IsUnloaded then return end; return callback(...) end)
        Tbl4[_wk3L5] = true
        return _wk3L5
    end

    -- disconnect a list of connections
    local function DisconnectAll(list)
        if list then
            for Index, Value in ipairs(list) do
                DisconnectConn(Value)
            end
            table.clear(list)
        end
    end

    -- connect a signal and remember the handle in a list
    local function ConnectTracked(list, signals, key, callback)
        local _xVJJ6 = SafeConnect(signals[key], callback)
        if list then
            table.insert(list, _xVJJ6)
        end
        return _xVJJ6
    end

    -- remember obj[prop] the first time, then return it
    local function OriginalValue(obj, prop)
        local _fWiSA, _G6iEM
        _fWiSA = _sDkXo[obj]
        if not _fWiSA then
            _fWiSA = {}
            _sDkXo[obj] = _fWiSA
        end
        if _fWiSA[prop] == nil then
            _fWiSA[prop] = {["value"] = obj[prop]}
        end
        return _fWiSA[prop].value
    end

    -- SetProperty(obj, prop, value); remembers the original first
    local function SetProperty(obj, prop, value)
        OriginalValue(obj, prop)
        obj[prop] = value
    end

    -- flush delayed property writes, then clear the queue
    local function ApplyQueuedProps()
        for Index, Value in pairs(_sDkXo) do
            for Index2, Value2 in pairs(Value) do
                pcall(function() Index[Index2] = Value2.value end)
            end
        end
        table.clear(_sDkXo)
    end

    -- task.wait(delay + a few ms of jitter)
    local function WaitShort(delay)
        local Rnd = math.random(2, 6) / 1000
        task.wait((delay or 0) + Rnd)
    end

    -- hold a key down through VirtualInputManager
    local function PressKey(key)
        VirtualInputManager:SendKeyEvent(true, key, false, game)
    end

    -- release a key
    local function ReleaseKey(key)
        VirtualInputManager:SendKeyEvent(false, key, false, game)
    end

    -- press, wait, release
    local function TapKey(key)
        PressKey(key)
        WaitShort()
        ReleaseKey(key)
    end

    -- press + release with a 10 ms hold
    local function TapKeyQuick(key)
        local _olb0C
        PressKey(key)
        WaitShort(0.01)
        ReleaseKey(key)
        if not SAutoUnequip then
            local ViewportSize, _lcPtH, _JyzKr, _bgVgX
            WaitShort()
            ViewportSize = CurrentCamera.ViewportSize
            _lcPtH, _JyzKr = math.floor(ViewportSize.X / 2), math.floor(ViewportSize.Y / 2)
            VirtualInputManager:SendMouseButtonEvent(_lcPtH, _JyzKr, 0, true, game, 0)
            WaitShort()
            VirtualInputManager:SendMouseButtonEvent(_lcPtH, _JyzKr, 0, false, game, 0)
        end
    end

    -- true when the MagicHealth cooldown bar still has fill
    local function HasBarFill()
        local Bar, MagicHealth, Cdholder, Forward, Template, Fill, _hSgF1
        Bar = PlayerGui:FindFirstChild("Bar")
        MagicHealth = Bar and Bar:FindFirstChild("MagicHealth")
        Cdholder = MagicHealth and MagicHealth:FindFirstChild("cdholder")
        Forward = Cdholder and Cdholder:FindFirstChild("forward", true)
        Template = Forward and Forward:FindFirstChild("template")
        Fill = Template and Template:FindFirstChild("Fill")
        return Fill ~= nil and Fill.Size.Y.Scale > 0.01
    end
    GameData.frontDashAt = 0

    -- ========================================================================
    -- character state probes, keys and friend state
    -- ========================================================================

    -- write the fake NoDashCooldown / EffectAffects attributes
    local function SpoofDashAttributes(fake)
        local _iJgJ4
        if workspace:GetAttribute("NoDashCooldown") == (((fake) and {true} or {GameData.serverNoDash})[1]) and
            workspace:GetAttribute("EffectAffects") == (((fake) and {1} or {GameData.serverEffect})[1]) then
            return
        end
        GameData.spoofingDash = true
        workspace:SetAttribute("NoDashCooldown", ((fake) and {true} or {GameData.serverNoDash})[1])
        workspace:SetAttribute("EffectAffects", ((fake) and {1} or {GameData.serverEffect})[1])
        GameData.spoofingDash = false
    end
    SafeConnect(workspace:GetAttributeChangedSignal("NoDashCooldown"), function()
        if not GameData.spoofingDash then
            GameData.serverNoDash = workspace:GetAttribute("NoDashCooldown")
        end
    end)
    SafeConnect(workspace:GetAttributeChangedSignal("EffectAffects"), function()
        if not GameData.spoofingDash then
            GameData.serverEffect = workspace:GetAttribute("EffectAffects")
        end
    end)

    -- true while the dash-reset attribute is still up
    local function HasDashReset()
        if Character and Character:FindFirstChild("DashReset3rd") then
            return true
        end
        if not GameData.serverNoDash then
            return false
        end
        return GameData.serverEffect == 1 or workspace:GetAttribute("VIPServerOwner") == LocalPlayer.Name
    end

    -- cooldown + attribute gate for the dash
    local function CanDash()
        if HasDashReset() then
            return true
        end
        return not DashRecentlyUsed or (tick() - GameData.frontDashAt >= 0.5 and not HasBarFill())
    end

    -- the dash itself: direction, velocity, camera
    local function FrontDash()
        local _AOY0t, _rTfy7
        if not CanDash() then
            return
        end
        _AOY0t = GetCommunicate()
        if not _AOY0t then
            return
        end
        _AOY0t:FireServer(KeyMaps.frontDash)
        GameData.frontDashAt = tick()
        if not HasDashReset() then
            DashRecentlyUsed = true
            task.delay(5, function() DashRecentlyUsed = false end)
        end
        return true
    end

    -- stop the one animation id the script injected
    local function StopAnimationById(animId)
        if not Animator then
            return
        end
        for Index, Value in ipairs(Animator:GetPlayingAnimationTracks()) do
            if Value.Animation and Value.Animation.AnimationId == "rbxassetid://" .. tostring(animId) then
                Value:Stop()
            end
        end
    end

    -- is this animation id playing on this Humanoid
    local function IsPlayingAnim(animId, humanoid)
        local _M_J_a, Str, _QoAYy
        if not humanoid then
            _M_J_a = Animator
        else
            _M_J_a = humanoid:FindFirstChildOfClass("Animator") or humanoid:FindFirstChild("Animator")
        end
        if not _M_J_a then
            return false
        end
        Str = tostring(animId)
        for Index, Value in ipairs(_M_J_a:GetPlayingAnimationTracks()) do
            local Animation = Value.Animation
            if Animation and Animation.AnimationId and string.find(Animation.AnimationId, Str, 1, true) then
                return true
            end
        end
        return false
    end

    -- IsFriendsWithAsync result, cached per player
    local function IsFriend(player, checkConfig)
        if not player or not player.Name then
            return false
        end
        if Tbl6[player.Name] == "Friend" then
            if checkConfig then
                if Config.Misc.FriendCheck then
                    return true
                else
                    return false
                end
            else
                return true
            end
        else
            return false
        end
    end

    -- cache Tbl6[player] = 'Friend' / 'Neutral'
    local function MarkFriendState(player)
        if not Tbl6[player.Name] then
            Tbl6[player.Name] = "Neutral"
        end
        local Ok, Result = pcall(function() return player:IsFriendsWithAsync(LocalPlayer.UserId) end)
        if Ok and Result then
            Tbl6[player.Name] = "Friend"
        end
    end

    -- ========================================================================
    -- camera: raw CFrame, angle, smooth rotation
    -- ========================================================================

    -- write Camera.CFrame (optionally with a look direction)
    local function SetCameraCFrame(pos, yaw, pitch)
        CurrentCamera.CFrame = CFrame.new(pos) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(pitch, 0, 0)
    end

    -- aim the camera by angle or position, optionally smoothed
    local function SetCameraAngle(angle, pos, instant, rotate, precision, smooth)
        if (not instant and not rotate) and not angle then
            instant = true
        end
        local _g97xt = instant or rotate
        local _FG_MQ = not instant or rotate
        if _g97xt and not (RootPart and Humanoid) then
            return
        end
        smooth = smooth or (1)
        local CFrame2 = CurrentCamera.CFrame
        local Position = CFrame2.Position
        local _slybh = Position
        if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
            _slybh = _slybh - CFrame2.RightVector * 1.75
        end
        local _hBoOZ = math.asin(CFrame2.LookVector.Y)
        local _GZBmd
        local CFrame3
        if pos then
            local _UN0va
            if _g97xt then
                _UN0va = (pos - RootPart.Position).Unit
                CFrame3 = math.atan2(-RootPart.CFrame.LookVector.X, -RootPart.CFrame.LookVector.Z)
            else
                _UN0va = (pos - _slybh).Unit
                CFrame3 = math.atan2(-CFrame2.LookVector.X, -CFrame2.LookVector.Z)
            end
            _GZBmd = math.atan2(-_UN0va.X, -_UN0va.Z)
        else
            local CFrame4 = _g97xt and RootPart.CFrame.LookVector or CFrame2.LookVector
            CFrame3 = math.atan2(-CFrame4.X, -CFrame4.Z)
            _GZBmd = CFrame3 + math.rad(angle)
        end
        local _Sb40N = math.atan2(math.sin(_GZBmd - CFrame3), math.cos(_GZBmd - CFrame3))
        local _Hg8uG = CFrame3 + _Sb40N * smooth
        if _g97xt then
            Humanoid.AutoRotate = false
            RootPart.CFrame = CFrame.new(RootPart.Position) * CFrame.Angles(0, _Hg8uG, 0)
            if not _FG_MQ then
                return
            end
        end
        SetCameraCFrame(Position, _Hg8uG, _hBoOZ)
    end

    -- smoothly rotate the camera towards a target
    local function SmoothRotateCamera(angle, duration, needsChar)
        local _IzF4d, Tick, _GcDR2, LookVector, _hc1gT, _CzaER, _HJQMv, _aqk8FSHV
        if needsChar and not (RootPart and Humanoid) then
            return
        end
        duration = math.max(tonumber(duration) or 0, 0.004166666666666667)
        _IzF4d = math.rad(angle)
        Tick = tick()
        _GcDR2 = needsChar and RootPart.CFrame or CurrentCamera.CFrame
        LookVector = _GcDR2.LookVector
        _hc1gT = math.atan2(-LookVector.X, -LookVector.Z)
        _CzaER = _hc1gT + _IzF4d
        _HJQMv = "KittyWareSmoothRotateCamera" .. tostring(tick())
        Tbl5[_HJQMv] = true
        RunService:BindToRenderStep(_HJQMv, Enum.RenderPriority.Camera.Value + 1, function()
            local Tick2, _N6sTT, _SsaC7, CFrame2, Position, LookVector2, _y43bf, _j5e1y, _ZRRaY
            Tick2 = tick() - Tick
            _N6sTT = math.clamp(Tick2 / duration, 0, 1)
            _SsaC7 = _N6sTT * _N6sTT * (1 * _N6sTT)
            CFrame2 = CurrentCamera.CFrame
            Position = CFrame2.Position
            LookVector2 = CFrame2.LookVector
            _y43bf = math.asin(LookVector2.Y)
            _j5e1y = _hc1gT + (_CzaER - _hc1gT) * _SsaC7
            if needsChar then
                Humanoid.AutoRotate = false
                RootPart.CFrame = CFrame.new(RootPart.Position) * CFrame.Angles(0, _j5e1y, 0)
            else
                SetCameraCFrame(Position, _j5e1y, _y43bf)
            end
            if _N6sTT >= 1 then
                RunService:UnbindFromRenderStep(_HJQMv)
                Tbl5[_HJQMv] = nil
            end
        end)
    end

    -- smoothly rotate the camera towards a position
    local function SmoothRotateCameraToPos(pos, duration)
        local Tick, CFrame2, _FEYxn, Rnd, _snFqFw3I
        if not CurrentCamera or not pos then
            return
        end
        duration = duration or 0
        if duration <= 0 then
            duration = 0.08
        end
        Tick = tick()
        CFrame2 = CurrentCamera.CFrame.LookVector
        _FEYxn = math.atan2(-CFrame2.X, -CFrame2.Z)
        Rnd = "KittyWareSmoothRotateCamToPos" .. tostring(tick()) .. tostring(math.random(1000, 9999))
        Tbl5[Rnd] = true
        RunService:BindToRenderStep(Rnd, Enum.RenderPriority.Camera.Value + 1, function()
            local Tick2, _QW2yY, _lLgcC, CFrame3, Position, _wgbDhbsh, _BFfk8, _WScTox, _HTriEnK, _MlaAOylK, _hyiVz, _jNkcGR_
            Tick2 = tick() - Tick
            _QW2yY = math.clamp(Tick2 / duration, 0, 1)
            _lLgcC = _QW2yY * _QW2yY * (1 * _QW2yY)
            CFrame3 = CurrentCamera.CFrame
            Position = CFrame3.Position
            _wgbDhbsh = Position
            if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
                _wgbDhbsh = _wgbDhbsh - CFrame3.RightVector * 1.75
            end
            _BFfk8 = (pos - _wgbDhbsh).Unit
            _WScTox = math.atan2(-_BFfk8.X, -_BFfk8.Z)
            _HTriEnK = math.atan2(math.sin(_WScTox - _FEYxn), math.cos(_WScTox - _FEYxn))
            _MlaAOylK = _FEYxn + _HTriEnK * _lLgcC
            _hyiVz = math.asin(CFrame3.LookVector.Y)
            SetCameraCFrame(Position, _MlaAOylK, _hyiVz)
            if _QW2yY >= 1 then
                RunService:UnbindFromRenderStep(Rnd)
                Tbl5[Rnd] = nil
            end
        end)
    end

    -- ========================================================================
    -- misc utilities: sorting, thumbnails, ping, angles
    -- ========================================================================

    -- sort the tracked target list by distance
    local function SortByDistance(list)
        for Index = #Tbl7, 2, -1 do
            local _WpiGcsmp = Tbl7[Index]
            local _DDdVL = Tbl7[Index - 1]
            if _DDdVL.time <= list and _WpiGcsmp.time >= list then
                local _wKUwjg = (list - _DDdVL.time) / (_WpiGcsmp.time - _DDdVL.time)
                return _DDdVL.cf:Lerp(_WpiGcsmp.cf, _wKUwjg)
            end
        end
        return Tbl7[1] and Tbl7[1].cf
    end

    -- fetch a player's headshot thumbnail
    local function GetAvatarThumbnail(player)
        local Ok, Result = pcall( function()
            return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size420x420)
        end)
        return Ok and Result or ""
    end

    -- Color3 -> #rrggbb string
    local function ColorToHex(color)
        local _HGlcK, _U8Kks, _R2Swf, _U8KFA7
        _HGlcK = math.floor(color.R * 255)
        _U8Kks = math.floor(color.G * 255)
        _R2Swf = math.floor(color.B * 255)
        return string.format("#%02X%02X%02X", _HGlcK, _U8Kks, _R2Swf)
    end

    -- true when the model has none of the blocking state children
    local function IsActionable(char, ignoreList)
        if not char or not ignoreList then
            return false
        end
        for Index, Value in ipairs(char:GetChildren()) do
            if ignoreList[Value.Name] or table.find(ignoreList, Value.Name) then
                return false
            end
        end
        return true
    end

    -- put the character on top of a part and fling it
    local function TeleportAndFling(part, offset, angles)
        local _VSVPy
        if not (Character and Character.PrimaryPart and RootPart) then
            return
        end
        RootPart.CFrame = CFrame.new(part.Position) * offset * angles
        Character:SetPrimaryPartCFrame(CFrame.new(part.Position) * offset * angles)
        RootPart.Velocity = Vector3.new(9e7, 9e7 * 10, 9e7)
        RootPart.RotVelocity = Vector3.new(9e8, 9e8, 9e8)
    end

    -- apply the BodyVelocity used by dashes
    local function ApplyDashVelocity(char)
        local RootPart2 = char and char:FindFirstChild("HumanoidRootPart")
        local Humanoid2 = char and char:FindFirstChild("Humanoid")
        if not (RootPart2 and Humanoid2 and RootPart and Character) then
            return
        end
        IsDashVelocity = true
        local BodyVelocity = Instance.new("BodyVelocity")
        BodyVelocity.Parent = RootPart
        BodyVelocity.Velocity = Vector3.new(0, 0, 0)
        BodyVelocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)
        local Tick = tick()
        local _DDwwd = 0
        local _avN9S = 0
        local CFrame2 = RootPart.CFrame
        OriginalValue(RootPart, "CFrame")
        for Index, Value in pairs(Character:GetChildren()) do
            if Value:IsA("BasePart") then
                OriginalValue(Value, "Velocity")
                OriginalValue(Value, "RotVelocity")
            end
        end
        workspace.FallenPartsDestroyHeight = 0 / 0
        repeat
            local _GdUbO
            _avN9S = _avN9S + 1
            if _avN9S > 1 then
                _avN9S = 0
            end
            if RootPart2.Velocity.Magnitude < 50 then
                _DDwwd = _DDwwd + 100
                if _avN9S == 1 then
                    TeleportAndFling(RootPart2, CFrame.new(0, 1.5, 0) + Humanoid2.MoveDirection * RootPart2.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(_DDwwd), 0, 0))
                    TeleportAndFling(RootPart2, CFrame.new(0, 1.5, 0) + Humanoid2.MoveDirection, CFrame.Angles(math.rad(_DDwwd), 0, 0))
                else
                    TeleportAndFling(RootPart2, CFrame.new(0, -1.5, 0) + Humanoid2.MoveDirection * RootPart2.Velocity.Magnitude / 1.25, CFrame.Angles(math.rad(_DDwwd), 0, 0))
                    TeleportAndFling(RootPart2, CFrame.new(0, -1.5, 0) + Humanoid2.MoveDirection, CFrame.Angles(math.rad(_DDwwd), 0, 0))
                end
            else
                if _avN9S == 1 then
                    TeleportAndFling(RootPart2, CFrame.new(0, 1.5, Humanoid2.WalkSpeed), CFrame.Angles(math.rad(90), 0, 0))
                    TeleportAndFling(RootPart2, CFrame.new(0, -1.5, 0), CFrame.Angles(math.rad(90), 0, 0))
                else
                    TeleportAndFling(RootPart2, CFrame.new(0, -1.5, -Humanoid2.WalkSpeed), CFrame.Angles(0, 0, 0))
                    TeleportAndFling(RootPart2, CFrame.new(0, -1.5, 0), CFrame.Angles(0, 0, 0))
                end
            end
            task.wait()
        until IsUnloaded or Tick + 3 < tick()
        BodyVelocity:Destroy()
        local Tick2 = tick() + 3
        repeat
            local _jdOQV
            RootPart.CFrame = CFrame2 * CFrame.new(0, 0.5, 0)
            Character:SetPrimaryPartCFrame(CFrame2 * CFrame.new(0, 0.5, 0))
            for Index, Value in pairs(Character:GetChildren()) do
                if Value:IsA("BasePart") then
                    OriginalValue(Value, "Velocity")
                    OriginalValue(Value, "RotVelocity")
                    Value.Velocity, Value.RotVelocity = Vector3.new(), Vector3.new()
                end
            end
            task.wait()
        until (RootPart.Position - CFrame2.Position).Magnitude < 25 or tick() > Tick2 or not Character.Parent
        workspace.FallenPartsDestroyHeight = FallenPartsDestroyHeight
        if not IsUnloaded then
            for Index, Value in pairs(Character:GetChildren()) do
                local _Epdkj = _sDkXo[Value]
                if _Epdkj then
                    _Epdkj.CFrame, _Epdkj.Velocity, _Epdkj.RotVelocity = nil, nil, nil
                end
            end
        end
        IsDashVelocity = false
    end

    -- multiply horizontal velocity, extend GameData.boostUntil
    local function ApplySpeedBoost(delay, factor)
        local _cJ2_o
        task.wait(factor)
        if not (RootPart and Humanoid) then
            return
        end
        if IsPlayingAnim(AnimIds.backDash, Humanoid) then
            return
        end
        GameData.boostUntil = tick() + 1
        RootPart.AssemblyLinearVelocity = Vector3.new(RootPart.AssemblyLinearVelocity.X * delay, RootPart.AssemblyLinearVelocity.Y, RootPart.AssemblyLinearVelocity.Z * delay)
    end

    -- target is above us and horizontally stacked
    local function IsBelowTarget(part)
        local Position, Position2, Vec3, _dc_DC
        if not (RootPart and part) then
            return false
        end
        Position = RootPart.Position
        Position2 = part.Position
        Vec3 = (Vector3.new(Position.X, 0, Position.Z) - Vector3.new(Position2.X, 0, Position2.Z)).Magnitude
        if Vec3 <= 0.2 and Position.Y < Position2.Y then
            return true
        end
        return false
    end

    -- current ping from Stats.Network
    local function GetPing(unit)
        unit = unit or 1
        return DataPing:GetValue() / unit
    end

    -- split ping into the two spoofed halves
    local function GetPingSplit(target)
        local Ping = target + (GetPing() - 50) * -0
        return {Ping, target - Ping}
    end

    -- flat angle in degrees from the look vector to a part
    local function GetAngleTo(part)
        local CFrame2, _RLuEg, _OyOHrn, _NkzCSxA, _sxJBdGwo, _Ow03q
        if not RootPart or not part then
            return ({})[1]
        end
        CFrame2 = RootPart.CFrame.LookVector
        CFrame2 = Vector3.new(CFrame2.X, 0, CFrame2.Z).Unit
        _RLuEg = part.Position - RootPart.Position
        _RLuEg = Vector3.new(_RLuEg.X, 0, _RLuEg.Z)
        if _RLuEg.Magnitude == 0 then
            return 0
        end
        _RLuEg = _RLuEg.Unit
        _OyOHrn = CFrame2:Dot(_RLuEg)
        _OyOHrn = math.clamp(_OyOHrn, -1, 1)
        _NkzCSxA = math.acos(_OyOHrn)
        _sxJBdGwo = math.deg(_NkzCSxA)
        return _sxJBdGwo
    end

    -- angle to the target <= half the current ping
    local function IsInPingCone(part, ping)
        local _wc389xzH, _nNJV4, _ryeRe
        if not ping or ping >= 350 then
            return true
        end
        _wc389xzH = GetAngleTo(part)
        if _wc389xzH == nil then
            return false
        end
        _nNJV4 = ping / 2
        return _wc389xzH <= _nNJV4
    end

    -- ========================================================================
    -- ESP, visual passes and GUI reading
    -- ========================================================================

    -- pick the ESP colour (counter / ulted / default)
    local function GetESPColor(player, char)
        if char:FindFirstChild("Counter") then
            return Config.Visuals.ESP.DeathCounterColor
        elseif char:GetAttribute("Ulted") then
            if char:GetAttribute("Character") == "Bald" then
                return Config.Visuals.ESP.SaitamaUltColor
            end
            return Config.Visuals.ESP.UltColor
        elseif IsFriend(player, false) then
            return Config.Visuals.ESP.FriendColor
        elseif player and Tbl6[player.Name] == "Enemy" then
            return Config.Visuals.ESP.EnemyColor
        end
        return Config.Visuals.ESP.NeutralColor
    end

    -- read a value out of a PlayerGui bar
    local function ReadGuiBar(wait)
        local Hotbar, Backpack, _wYKZ7
        if not PlayerGui then
            return ({})[1]
        end
        Hotbar = PlayerGui:FindFirstChild("Hotbar") or (not wait and PlayerGui.WaitForChild and PlayerGui:WaitForChild("Hotbar", 0.05))
        if not Hotbar then
            return ({})[1]
        end
        Backpack = Hotbar:FindFirstChild("Backpack") or (not wait and Hotbar.WaitForChild and Hotbar:WaitForChild("Backpack", 0.05))
        if not Backpack then
            return ({})[1]
        end
        return Backpack:FindFirstChild("Hotbar") or (not wait and Backpack.WaitForChild and Backpack:WaitForChild("Hotbar", 0.05))
    end

    -- read the Bar/MagicHealth GUI: hp, cooldown, state sync
    local function ReadMagicHealthBar()
        local Bar, MagicHealth, Health, Label, Cdholder, _Iu8_u, _H71NM
        Bar = PlayerGui:FindFirstChild("Bar") or (PlayerGui.WaitForChild and PlayerGui:WaitForChild("Bar", 0.05))
        if not Bar then
            return
        end
        MagicHealth = Bar:FindFirstChild("MagicHealth") or (Bar.WaitForChild and Bar:WaitForChild("MagicHealth", 0.05))
        if not MagicHealth then
            return
        end
        Health = MagicHealth:WaitForChild("Health", 0.05):WaitForChild("Bar", 0.05):WaitForChild("Bar", 0.05)
        Label = MagicHealth:WaitForChild("TextLabel", 0.05)
        Cdholder = MagicHealth:WaitForChild("cdholder", 0.05)
        _Iu8_u = ReadGuiBar()
        DisconnectAll(Tbl)
        SafeConnect(Cdholder.ChildAdded, function(char)
            if char.Name == "forward" or char.Name == "side" or char.Name == "evasive" or char.Name == "burst" then
                local Template = char:WaitForChild("template", 0.05):WaitForChild("Fill", 0.05)
                if Config.Visuals.CustomUltbar.UltbarColor.Enabled then
                    SetProperty(Template, "BackgroundColor3", Config.Visuals.CustomUltbar.UltbarColor.Color)
                else
                    SetProperty(Template, "BackgroundColor3", Color3.fromRGB(255, 78, 78))
                end
            end
        end)
        if _Iu8_u then
            for Index = 1, 4 do
                local Child = _Iu8_u:FindFirstChild(tostring(Index)) or (_Iu8_u.WaitForChild and _Iu8_u:WaitForChild(tostring(Index), 0.1))
                local Base = Child and (Child:FindFirstChild("Base") or (Child.WaitForChild and Child:WaitForChild("Base", 0.1)))
                if Base then
                    local _zfcIs = SafeConnect(Base.ChildAdded, function(obj)
                        if obj.Name == "Cooldown" then
                            if Config.Visuals.CustomUltbar.UltbarColor.Enabled then
                                SetProperty(obj, "BackgroundColor3", Config.Visuals.CustomUltbar.UltbarColor.Color)
                            else
                                SetProperty(obj, "BackgroundColor3", Color3.fromRGB(255, 87, 87))
                            end
                        end
                    end)
                    table.insert(Tbl, _zfcIs)
                end
            end
        end
        if Config.Visuals.CustomUltbar.UltbarText.Enabled then
            SetProperty(Label, "Text", Config.Visuals.CustomUltbar.UltbarText.Text)
        else
            SetProperty(Label, "Text", Character:GetAttribute("UltimateName") or "Other")
        end
        if Config.Visuals.CustomUltbar.UltbarColor.Enabled then
            SetProperty(Health, "ImageColor3", Config.Visuals.CustomUltbar.UltbarColor.Color)
        else
            SetProperty(Health, "ImageColor3", Color3.fromRGB(255, 87, 87))
        end
    end
    local NotifState = {["entries"] = {}, ["gui"] = nil, ["conn"] = nil}

    -- lazily create and return the notification ScreenGui
    NotifState.getGui = function()
        local ScreenGui, _KFdXC, _KFGqw
        if NotifState.gui and NotifState.gui.Parent then
            return NotifState.gui
        end
        ScreenGui = Instance.new("ScreenGui")
        ScreenGui.Name = "KittyBoxes"
        ScreenGui.ResetOnSpawn = false
        ScreenGui.IgnoreGuiInset = true
        ScreenGui.DisplayOrder = 10
        _KFdXC = pcall(function() ScreenGui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
        if not _KFdXC or not ScreenGui.Parent then
            ScreenGui.Parent = PlayerGui
        end
        NotifState.gui = ScreenGui
        return ScreenGui
    end

    -- current stack bounds (top / bottom / spacing)
    NotifState.bounds = function(char, _grRPL, part)
        local CFrame2, _tdlrX, _MmEEE, _vo9Ju, _Gff8H, _ZiWeV, _N2pSt, Abs, X, Y, X2, _lSzXe, Flag7, _ACJXw
        CFrame2 = part.CFrame
        _tdlrX, _MmEEE, _vo9Ju = math.huge, math.huge, math.huge
        _Gff8H, _ZiWeV, _N2pSt = -math.huge, -math.huge, -math.huge
        Abs = math.abs
        for Index, Value in ipairs(char:GetChildren()) do
            if Value:IsA("BasePart") and Value.Name ~= "HumanoidRootPart" then
                local _l7EqW, _yNOi1, _jNIPf, _wlYra, _J486h, _WOna7, _Hx9En, _UW76pP, _hcT9D, _W8a5x
                _l7EqW, _yNOi1 = CFrame2:ToObjectSpace(Value.CFrame), Value.Size / 2
                _jNIPf, _wlYra, _J486h, _WOna7 = _l7EqW.XVector, _l7EqW.YVector, _l7EqW.ZVector, _l7EqW.Position
                _Hx9En = Abs(_jNIPf.X) * _yNOi1.X + Abs(_wlYra.X) * _yNOi1.Y + Abs(_J486h.X) * _yNOi1.Z
                _UW76pP = Abs(_jNIPf.Y) * _yNOi1.X + Abs(_wlYra.Y) * _yNOi1.Y + Abs(_J486h.Y) * _yNOi1.Z
                _hcT9D = Abs(_jNIPf.Z) * _yNOi1.X + Abs(_wlYra.Z) * _yNOi1.Y + Abs(_J486h.Z) * _yNOi1.Z
                if _WOna7.X - _Hx9En < _tdlrX then
                    _tdlrX = _WOna7.X - _Hx9En
                end
                if _WOna7.Y - _UW76pP < _MmEEE then
                    _MmEEE = _WOna7.Y - _UW76pP
                end
                if _WOna7.Z - _hcT9D < _vo9Ju then
                    _vo9Ju = _WOna7.Z - _hcT9D
                end
                if _WOna7.X + _Hx9En > _Gff8H then
                    _Gff8H = _WOna7.X + _Hx9En
                end
                if _WOna7.Y + _UW76pP > _ZiWeV then
                    _ZiWeV = _WOna7.Y + _UW76pP
                end
                if _WOna7.Z + _hcT9D > _N2pSt then
                    _N2pSt = _WOna7.Z + _hcT9D
                end
            end
        end
        if _tdlrX == math.huge then
            return ({})[1]
        end
        X, Y, X2, _lSzXe = math.huge, math.huge, -math.huge, -math.huge
        Flag7 = false
        for Index = 0, 7 do
            local Vec3 = Vector3.new(Index % 2 == 0 and _tdlrX or _Gff8H, Index % 4 < 2 and _MmEEE or _ZiWeV, Index < 4 and _vo9Ju or _N2pSt)
            local _rR9ON = _grRPL:WorldToViewportPoint(CFrame2:PointToWorldSpace(Vec3))
            if _rR9ON.Z > 0 then
                local _nxW4Y
                Flag7 = true
                if _rR9ON.X < X then
                    X = _rR9ON.X
                end
                if _rR9ON.Y < Y then
                    Y = _rR9ON.Y
                end
                if _rR9ON.X > X2 then
                    X2 = _rR9ON.X
                end
                if _rR9ON.Y > _lSzXe then
                    _lSzXe = _rR9ON.Y
                end
            end
        end
        if not Flag7 then
            return ({})[1]
        end
        return math.floor(X + 0.5), math.floor(Y + 0.5), math.floor(X2 - X + 0.5), math.floor(_lSzXe - Y + 0.5)
    end

    -- geometry for the progress ring
    NotifState.ringLines = function(_e_Ig9KYc, _tauTR7j)
        local Tbl8 = {}
        for Index = 1, 4 do
            local Frame, _BIr7S
            Frame = Instance.new("Frame")
            Frame.BorderSizePixel = 0
            Frame.BackgroundColor3 = _tauTR7j
            Frame.Parent = _e_Ig9KYc
            Tbl8[Index] = Frame
        end
        return Tbl8
    end

    -- position the ring around one entry
    NotifState.placeRing = function(_VjNkx, amount, _vEWQk, amount2, amount3)
        local _OCJ8I
        _VjNkx[1].Position = UDim2.fromOffset(amount, amount)
        _VjNkx[1].Size = UDim2.fromOffset(amount2 - 2 * amount, _vEWQk)
        _VjNkx[2].Position = UDim2.fromOffset(amount, amount3 - amount - _vEWQk)
        _VjNkx[2].Size = UDim2.fromOffset(amount2 - 2 * amount, _vEWQk)
        _VjNkx[3].Position = UDim2.fromOffset(amount, amount + _vEWQk)
        _VjNkx[3].Size = UDim2.fromOffset(_vEWQk, amount3 - 2 * amount - 2 * _vEWQk)
        _VjNkx[4].Position = UDim2.fromOffset(amount2 - amount - _vEWQk, amount + _vEWQk)
        _VjNkx[4].Size = UDim2.fromOffset(_vEWQk, amount3 - 2 * amount - 2 * _vEWQk)
    end

    -- re-flow every visible toast
    NotifState.layout = function(_k5FsR, amount, amount2, amount3, amount4)
        local _S4W_p, Thick, _Uv6OJ, _JbQNn, _u3vkF, _vk8n6d8
        _S4W_p = amount .. "|" .. amount2 .. "|" .. amount3 .. "|" .. amount4 .. "|" .. _k5FsR.thick
        if _k5FsR.key == _S4W_p then
            return
        end
        _k5FsR.key = _S4W_p
        Thick = _k5FsR.thick
        _Uv6OJ = Thick + 2
        _JbQNn, _u3vkF = amount3 + 2 * _Uv6OJ, amount4 + 2 * _Uv6OJ
        _k5FsR.root.Position = UDim2.fromOffset(amount - _Uv6OJ, amount2 - _Uv6OJ)
        _k5FsR.root.Size = UDim2.fromOffset(_JbQNn, _u3vkF)
        NotifState.placeRing(_k5FsR.outer, 0, 1, _JbQNn, _u3vkF)
        NotifState.placeRing(_k5FsR.main, 1, Thick, _JbQNn, _u3vkF)
        NotifState.placeRing(_k5FsR.inner, 1 + Thick, 1, _JbQNn, _u3vkF)
        _k5FsR.fill.Position = UDim2.fromOffset(_Uv6OJ, _Uv6OJ)
        _k5FsR.fill.Size = UDim2.fromOffset(amount3, amount4)
    end

    -- animation step for one toast (in / out / fade)
    NotifState.step = function()
        local CurrentCamera2, CFrame2, ViewportSize, _W2grW, _fFgSi, _r8u4_
        CurrentCamera2 = workspace.CurrentCamera
        if not CurrentCamera2 then
            return
        end
        CFrame2 = CurrentCamera2.CFrame.Position
        ViewportSize = CurrentCamera2.ViewportSize
        _W2grW, _fFgSi = ViewportSize.X + 80, ViewportSize.Y + 80
        for Index, Value in pairs(NotifState.entries) do
            local Parent = Index.Parent and Index:FindFirstChild("HumanoidRootPart")
            local Humanoid2 = Parent and Index:FindFirstChildOfClass("Humanoid")
            if not Parent then
                pcall(function() Value.root:Destroy() end)
                NotifState.entries[Index] = nil
            elseif (Humanoid2 and Humanoid2.Health <= 0) then
                Value.root.Visible = false
            else
                local Position, _nCT0H, _CNQM7, _NTnVq, _IbjxSQ4H
                Position = Parent.Position
                _nCT0H = Position.X - CFrame2.X
                _CNQM7 = Position.Y - CFrame2.Y
                _NTnVq = Position.Z - CFrame2.Z
                if (_nCT0H * _nCT0H + _CNQM7 * _CNQM7 + _NTnVq * _NTnVq) > 40000 then
                    Value.root.Visible = false
                else
                    local _AlG7u = CurrentCamera2:WorldToViewportPoint(Position)
                    if _AlG7u.Z <= 0 or _AlG7u.X < -80 or _AlG7u.X > _W2grW or _AlG7u.Y < -80 or _AlG7u.Y > _fFgSi then
                        Value.root.Visible = false
                    else
                        local _LITSi, _aOgvw, _lrX3d, _Yy8tF = NotifState.bounds(Index, CurrentCamera2, Parent)
                        if _LITSi and _lrX3d >= 4 and _Yy8tF >= 4 then
                            NotifState.layout(Value, _LITSi, _aOgvw, _lrX3d, _Yy8tF)
                            Value.root.Visible = true
                        else
                            Value.root.Visible = false
                        end
                    end
                end
            end
        end
    end

    -- set a toast's text / colour / duration
    NotifState.set = function(_jHiIm, _yPInB)
        local Entry, _NCpOy
        Entry = NotifState.entries[_jHiIm]
        if not Entry then
            local Frame, Frame2, Color, _eeP_5M
            Frame = Instance.new("Frame")
            Frame.BackgroundTransparency = 1
            Frame.BorderSizePixel = 0
            Frame.Visible = false
            Frame2 = Instance.new("Frame")
            Frame2.BorderSizePixel = 0
            Frame2.Parent = Frame
            Color = Color3.new(0, 0, 0)
            Entry ={
                ["root"] = Frame,
                ["fill"] = Frame2,
                ["outer"] = NotifState.ringLines(Frame, Color),
                ["main"] = NotifState.ringLines(Frame, _yPInB),
                ["inner"] = NotifState.ringLines(Frame, Color)
            }
            Frame.Parent = NotifState.getGui()
            NotifState.entries[_jHiIm] = Entry
        end
        Entry.thick = math.clamp(math.floor((Config.Visuals.ESP.BoxThickness or (1)) + 0.5), 1, 6)
        Entry.key = nil
        for Index, Value in ipairs(Entry.main) do
            Value.BackgroundColor3 = _yPInB
        end
        Entry.fill.BackgroundColor3 = _yPInB
        Entry.fill.BackgroundTransparency = Config.Visuals.ESP.BoxFilled and (0.85) or (1)
        if not NotifState.conn then
            NotifState.conn = SafeConnect(RunService.RenderStepped, NotifState.step)
        end
    end

    -- remove one toast by id
    NotifState.remove = function(_ORjSI)
        local Entry = NotifState.entries[_ORjSI]
        if Entry then
            Entry.root:Destroy()
            NotifState.entries[_ORjSI] = nil
        end
        if NotifState.conn and not next(NotifState.entries) then
            DisconnectConn(NotifState.conn)
            NotifState.conn = nil
        end
    end

    -- tear the whole notifier down
    NotifState.destroy = function()
        for Index in pairs(NotifState.entries) do
            NotifState.remove(Index)
        end
        if NotifState.gui then
            NotifState.gui:Destroy()
            NotifState.gui = nil
        end
    end

    -- create/update highlight + nameplate for one player
    local function ApplyESP(player, char, force)
        if (Config.Visuals.ESP.Enabled) or ((Config.Visuals.ESP.DeathCounterESP or Config.Visuals.ESP.SaitamaUltESP) and force) then
            local Head2 = char:FindFirstChild("Head")
            local ESP = char:FindFirstChild("ESP")
            local _hWeW72s = GetESPColor(player, char)
            local Highlight = char:FindFirstChild("Highlight")
            if Highlight then
                task.defer(Highlight.Destroy, Highlight)
            end
            if Config.Visuals.ESP.Highlight ~= false then
                local _vQCq3
                if not ESP then
                    ESP = Instance.new("Highlight")
                end
                ESP.Name = "ESP"
                ESP.FillTransparency = Config.Visuals.ESP.OutlineTransparency
                ESP.FillColor = _hWeW72s
                ESP.OutlineTransparency = 1
                ESP.Parent = char
            elseif ESP then
                ESP:Destroy()
            end
            local KittyBoxESP = char:FindFirstChild("KittyBoxESP")
            if KittyBoxESP then
                KittyBoxESP:Destroy()
            end
            if Config.Visuals.ESP.Boxes then
                NotifState.set(char, Config.Visuals.ESP.BoxUseESPColor and _hWeW72s or Config.Visuals.ESP.BoxColor)
            else
                NotifState.remove(char)
            end
            if not Head2 or Config.Visuals.ESP.NoBillboards then
                return
            end
            local CheatGui = Head2:FindFirstChild("CheatGui") or Instance.new("BillboardGui", Head2)
            local Label = CheatGui:FindFirstChild("TextLabel") or Instance.new("TextLabel", CheatGui)
            CheatGui.Name = "CheatGui"
            CheatGui.Size = UDim2.fromScale(10, 2)
            CheatGui.StudsOffset = Vector3.new(0, 4, 0)
            Label.Size = UDim2.fromScale(1, 1)
            Label.TextScaled = true
            Label.Font = Enum.Font.RobotoMono
            Label.TextColor3 = _hWeW72s
            Label.BackgroundTransparency = 1
            local Character3 = TechToFighter[char:GetAttribute("Character")] or "Other"
            local Ultimate = (player and player:GetAttribute("Ultimate")) or 0
            Label.Text = Character3 .. " " .. math.floor(Ultimate) .. "% Ult \n" .. (player and player.Name or char.Name)
        end
    end

    -- delete ESP highlight / billboard for one character
    local function RemoveESP(char, player, keepModel)
        local ESP, Head2, KittyBoxESP, _wlyg6
        ESP = char:FindFirstChild("ESP")
        Head2 = char:FindFirstChild("Head")
        KittyBoxESP = char:FindFirstChild("KittyBoxESP")
        if ESP and not keepModel then
            ESP:Destroy()
        end
        if KittyBoxESP and not keepModel then
            KittyBoxESP:Destroy()
        end
        if not keepModel then
            NotifState.remove(char)
        end
        if Head2 then
            local CheatGui = Head2:FindFirstChild("CheatGui")
            if CheatGui then
                CheatGui:Destroy()
            end
        end
    end

    -- iterate other players' characters
    local function ForEachPlayerCharacter(removeESP, keepModel)
        for Index, Value in pairs(Players:GetChildren()) do
            if Value ~= LocalPlayer then
                local Character3 = Value.Character
                if Character3 then
                    if removeESP then
                        RemoveESP(Character3, Value, keepModel)
                    else
                        ApplyESP(Value, Character3)
                    end
                end
            end
        end
    end

    -- re-apply ESP for every player in the server
    local function RefreshPlayerESP()
        for Index, Value in ipairs(Players:GetPlayers()) do
            local _gBstv = Value ~= LocalPlayer and Value.Character
            if _gBstv then
                RemoveESP(_gBstv, Value, false)
                local Counter = _gBstv:FindFirstChild("Counter") ~= nil or (_gBstv:GetAttribute("Ulted") and _gBstv:GetAttribute("Character") == "Bald")
                ApplyESP(Value, _gBstv, Counter)
            end
        end
    end
    local PropBackup ={
        ["saved"] = {},
        ["removed"] = {},
        ["conns"] = {},
        ["heart"] = nil,
        ["quality"] = nil,
        ["gen"] = 0,
        ["roots"] = nil,
        ["rootIndex"] = 0,
        ["list"] = nil,
        ["listIndex"] = 0,
        ["queue"] = {},
        ["qHead"] = 1,
        ["qTail"] = 0,
        ["budget"] = 0.002
    }
    local _TSIcS ={
        [Enum.Material.Neon] = true,
        [Enum.Material.Glass] = true,
        [Enum.Material.ForceField] = true,
        [Enum.Material.Air] = true,
        [Enum.Material.Water] = true
    }

    -- write a property through the backup layer
    PropBackup.setProp = function(_IYC_m, _xJZN7, _qkxCW)
        _IYC_m[_xJZN7] = _qkxCW
    end

    -- remember the original value of one property
    PropBackup.save = function(_B3mei, _MQ6GX)
        local Saved = PropBackup.saved[_B3mei]
        if not Saved then
            Saved = {}
            PropBackup.saved[_B3mei] = Saved
        end
        if Saved[_MQ6GX] == nil then
            Saved[_MQ6GX] = _B3mei[_MQ6GX]
        end
    end

    -- should this instance/property be tracked
    PropBackup.interesting = function(inst)
        return inst:IsA("BasePart") or inst:IsA("SurfaceAppearance") or inst:IsA("Decal") or inst:IsA("SpecialMesh")
    end

    -- queue every part of a character for editing
    PropBackup.onCharacter = function(char)
        local Model, _lPwb_
        if char:IsA("Accessory") or char:FindFirstAncestorOfClass("Accessory") then
            return true
        end
        Model = char:FindFirstAncestorWhichIsA("Model")
        while Model do
            if Model:FindFirstChildOfClass("Humanoid") then
                return true
            end
            Model = Model:FindFirstAncestorWhichIsA("Model")
        end
        return false
    end

    -- re-scan every character
    PropBackup.fixCharacters = function()
        for Index, Value in pairs(PropBackup.saved) do
            if Index.Parent and PropBackup.onCharacter(Index) then
                for Index2, Value2 in pairs(Value) do
                    pcall(PropBackup.setProp, Index, Index2, Value2)
                end
                PropBackup.saved[Index] = nil
            end
        end
        for Index, Value in pairs(PropBackup.removed) do
            if Value and Value.Parent and PropBackup.onCharacter(Value) then
                pcall(PropBackup.setProp, Index, "Parent", Value)
                PropBackup.removed[Index] = nil
            end
        end
    end

    -- flatten a model hierarchy into a list
    PropBackup.flatten = function(part)
        if PropBackup.onCharacter(part) then
            return
        end
        if part:IsA("BasePart") then
            if part.Material ~= Enum.Material.SmoothPlastic and not _TSIcS[part.Material] then
                PropBackup.save(part, "Material")
                part.Material = Enum.Material.SmoothPlastic
            end
            if part:IsA("MeshPart") and part.TextureID ~= "" then
                PropBackup.save(part, "TextureID")
                part.TextureID = ""
            end
        elseif part:IsA("SurfaceAppearance") then
            if PropBackup.removed[part] == nil then
                PropBackup.removed[part] = part.Parent
                part.Parent = nil
            end
        elseif part:IsA("Decal") then
            if part.Transparency < 1 then
                PropBackup.save(part, "Transparency")
                part.Transparency = 1
            end
        elseif part:IsA("SpecialMesh") and part.TextureId ~= "" then
            PropBackup.save(part, "TextureId")
            part.TextureId = ""
        end
    end

    -- the roots the current pass should walk
    PropBackup.scopeRoots = function()
        local Tbl8 = {}
        for Index, Value in ipairs(workspace:GetChildren()) do
            if Value ~= MapRefs.Live and Value ~= MapRefs.Thrown and Value ~= MapRefs.Terrain and Value ~= workspace.CurrentCamera then
                Tbl8[#Tbl8 + 1] = Value
            end
        end
        return Tbl8
    end

    -- push one instance + prop/value into the queue
    PropBackup.enqueue = function(_Z0uRz)
        if PropBackup.interesting(_Z0uRz) then
            PropBackup.qTail = PropBackup.qTail + 1
            PropBackup.queue[PropBackup.qTail] = _Z0uRz
        end
    end

    -- start the background apply/restore loop
    PropBackup.watch = function(_kfJlg)
        PropBackup.conns[#PropBackup.conns + 1] = SafeConnect(_kfJlg.DescendantAdded, PropBackup.enqueue)
    end

    -- next queued instance to process
    PropBackup.nextObject = function()
        if PropBackup.qHead <= PropBackup.qTail then
            local Queue = PropBackup.queue[PropBackup.qHead]
            PropBackup.queue[PropBackup.qHead] = nil
            PropBackup.qHead = PropBackup.qHead + 1
            return Queue
        end
        PropBackup.qHead, PropBackup.qTail = 1, 0
        while PropBackup.roots do
            local List = PropBackup.list
            if List then
                local _x1tX9 = PropBackup.listIndex + 1
                local _NS7mW = List[_x1tX9]
                if _NS7mW then
                    PropBackup.listIndex = _x1tX9
                    return _NS7mW
                end
                PropBackup.list = nil
            end
            local _i5la_lk3 = PropBackup.roots[PropBackup.rootIndex + 1]
            if not _i5la_lk3 then
                return ({})[1]
            end
            PropBackup.rootIndex = PropBackup.rootIndex + 1
            if _i5la_lk3.Parent then
                PropBackup.list, PropBackup.listIndex = _i5la_lk3:GetDescendants(), 0
                return _i5la_lk3
            end
        end
        return ({})[1]
    end

    -- one background step of the apply/restore loop
    PropBackup.step = function()
        local Clock = os.clock()
        repeat
            for Index = 1, 20 do
                local _ZmEzc = PropBackup.nextObject()
                if not _ZmEzc then
                    return
                end
                if _ZmEzc.Parent then
                    pcall(PropBackup.flatten, _ZmEzc)
                end
            end
        until os.clock() - Clock > PropBackup.budget
    end

    -- stop the loop and drop its connections
    PropBackup.disconnect = function()
        for Index, Value in ipairs(PropBackup.conns) do
            DisconnectConn(Value)
        end
        table.clear(PropBackup.conns)
        if PropBackup.heart then
            DisconnectConn(PropBackup.heart)
            PropBackup.heart = nil
        end
    end

    -- apply every queued write
    PropBackup.apply = function()
        PropBackup.gen = PropBackup.gen + 1
        PropBackup.disconnect()
        PropBackup.fixCharacters()
        PropBackup.roots, PropBackup.rootIndex, PropBackup.list, PropBackup.listIndex = PropBackup.scopeRoots(), 0, nil, 0
        table.clear(PropBackup.queue)
        PropBackup.qHead, PropBackup.qTail = 1, 0
        for Index, Value in ipairs(PropBackup.roots) do
            PropBackup.watch(Value)
        end
        PropBackup.conns[#PropBackup.conns + 1] = SafeConnect(workspace.ChildAdded, function(_GRGnxhd8)
            if _GRGnxhd8 ~= MapRefs.Live and _GRGnxhd8 ~= MapRefs.Thrown and _GRGnxhd8 ~= MapRefs.Terrain and _GRGnxhd8 ~= workspace.CurrentCamera then
                PropBackup.roots[#PropBackup.roots + 1] = _GRGnxhd8
                PropBackup.watch(_GRGnxhd8)
            end
        end)
        PropBackup.heart = SafeConnect(RunService.Heartbeat, PropBackup.step)
        pcall( function()
            local _FHm8agO = settings().Rendering
            if PropBackup.quality == nil then
                PropBackup.quality = _FHm8agO.QualityLevel
            end
            _FHm8agO.QualityLevel = Enum.QualityLevel.Level01
        end)
    end

    -- restore every saved original
    PropBackup.restore = function(_kT4OdR7V)
        PropBackup.gen = PropBackup.gen + 1
        local Gen = PropBackup.gen
        PropBackup.disconnect()
        PropBackup.roots, PropBackup.list = nil, nil
        table.clear(PropBackup.queue)
        PropBackup.qHead, PropBackup.qTail = 1, 0

        -- return a per-iteration hook that yields once the budget is spent
        local function MakeBudgetTicker()
            local Clock, Clock2 = os.clock(), 0

            -- ++counter; yield every 25 iterations past the time budget
            local function BudgetTick()
                Clock2 = Clock2 + 1
                if not _kT4OdR7V and Clock2 % 25 == 0 and os.clock() - Clock > PropBackup.budget then
                    RunService.Heartbeat:Wait()
                    if PropBackup.gen ~= Gen then
                        return false
                    end
                    Clock = os.clock()
                end
                return true
            end
            for Index, Value in next, PropBackup.saved do
                PropBackup.saved[Index] = nil
                if Index.Parent then
                    for Index2, Value2 in pairs(Value) do
                        pcall(PropBackup.setProp, Index, Index2, Value2)
                    end
                end
                if not BudgetTick() then
                    return
                end
            end
            for Index, Value in next, PropBackup.removed do
                PropBackup.removed[Index] = nil
                if Value and Value.Parent then
                    pcall(PropBackup.setProp, Index, "Parent", Value)
                end
                if not BudgetTick() then
                    return
                end
            end
            if PropBackup.quality ~= nil then
                pcall(function() settings().Rendering.QualityLevel = PropBackup.quality end)
                PropBackup.quality = nil
            end
        end
        if _kT4OdR7V then
            MakeBudgetTicker()
        else
            task.spawn(MakeBudgetTicker)
        end
    end

    -- apply or restore the saved part properties
    local function SyncPropBackup(state, apply)
        if apply then
            PropBackup.apply()
        elseif state == false then
            PropBackup.restore()
        end
    end
    local SelfChamsState = {["highlight"] = nil, ["headMask"] = nil, ["mats"] = {}}

    -- put every saved material / colour back
    local function RestoreSelfChams()
        for Index, Value in pairs(SelfChamsState.mats) do
            if Index and Index.Parent then
                pcall(function() Index.Material = Value[1]; Index.Color = Value[2]; Index.CustomPhysicalProperties = Value[3] end)
            end
        end
        table.clear(SelfChamsState.mats)
    end

    -- highlight your own character (Self Chams)
    local function ApplySelfChams()
        local _gmYrb = Character or LocalPlayer.Character
        if not (Config.Visuals.SelfChams.Enabled and _gmYrb and _gmYrb.Parent) then
            if SelfChamsState.highlight then
                pcall(function() SelfChamsState.highlight:Destroy() end)
                SelfChamsState.highlight = nil
            end
            if SelfChamsState.headMask then
                pcall(function() SelfChamsState.headMask:Destroy() end)
                SelfChamsState.headMask = nil
            end
            RestoreSelfChams()
            return
        end
        local Color = Config.Visuals.SelfChams.Color
        if not (SelfChamsState.highlight and SelfChamsState.highlight.Parent == _gmYrb) then
            if SelfChamsState.highlight then
                pcall(function() SelfChamsState.highlight:Destroy() end)
            end
            local KittySelfChams = _gmYrb:FindFirstChild("KittySelfChams")
            if KittySelfChams and KittySelfChams:IsA("Highlight") then
                SelfChamsState.highlight = KittySelfChams
            else
                SelfChamsState.highlight = Instance.new("Highlight")
                SelfChamsState.highlight.Name = "KittySelfChams"
                SelfChamsState.highlight.Adornee = _gmYrb
                SelfChamsState.highlight.Parent = _gmYrb
            end
        end
        SelfChamsState.highlight.FillColor = Color
        SelfChamsState.highlight.OutlineColor = Color
        SelfChamsState.highlight.FillTransparency = Config.Visuals.SelfChams.FillTransparency
        SelfChamsState.highlight.OutlineTransparency = Config.Visuals.SelfChams.OutlineTransparency
        SelfChamsState.highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        local Head2 = Head or _gmYrb:FindFirstChild("Head")
        if Config.Visuals.Headless and Head2 and Head2.Parent == _gmYrb then
            if not (SelfChamsState.headMask and SelfChamsState.headMask.Parent == Head2) then
                if SelfChamsState.headMask then
                    pcall(function() SelfChamsState.headMask:Destroy() end)
                end
                local KittySelfChamsHeadMask = Head2:FindFirstChild("KittySelfChamsHeadMask")
                if KittySelfChamsHeadMask and KittySelfChamsHeadMask:IsA("Highlight") then
                    SelfChamsState.headMask = KittySelfChamsHeadMask
                else
                    SelfChamsState.headMask = Instance.new("Highlight")
                    SelfChamsState.headMask.Name = "KittySelfChamsHeadMask"
                    SelfChamsState.headMask.Adornee = Head2
                    SelfChamsState.headMask.Parent = Head2
                end
            end
            SelfChamsState.headMask.FillTransparency = 1
            SelfChamsState.headMask.OutlineTransparency = 1
            SelfChamsState.headMask.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        else
            if SelfChamsState.headMask then
                pcall(function() SelfChamsState.headMask:Destroy() end)
                SelfChamsState.headMask = nil
            end
        end
        local Material = Config.Visuals.SelfChams.Material
        if Material and Material ~= "None" then
            local _lsTQT = Enum.Material[Material] or Enum.Material.ForceField
            for Index, Value in ipairs(_gmYrb:GetDescendants()) do
                if Value:IsA("BasePart") and Value.Name ~= "HumanoidRootPart" and not Value:FindFirstAncestorWhichIsA("Tool") then
                    if not SelfChamsState.mats[Value] then
                        SelfChamsState.mats[Value] = {Value.Material, Value.Color, Value.CustomPhysicalProperties}
                        Value.CustomPhysicalProperties = Value.CurrentPhysicalProperties
                    end
                    if Value.Material ~= _lsTQT then
                        Value.Material = _lsTQT
                    end
                    Value.Color = Color
                end
            end
        else
            RestoreSelfChams()
        end
    end

    -- swap the Right Leg CharacterMesh (Korblox leg)
    local function ApplyKorblox(on)
        local _oQwzM = Character or LocalPlayer.Character
        if not _oQwzM then
            return
        end
        local RightLeg = _oQwzM:FindFirstChild("Right Leg")
        local Humanoid2 = _oQwzM:FindFirstChildOfClass("Humanoid")
        if not RightLeg then
            return
        end
        if on then
            for Index, Value in ipairs(_oQwzM:GetChildren()) do
                if Value:IsA("CharacterMesh") and (Value.Name == "KittyKorbloxCM" or Value.BodyPart == Enum.BodyPart.RightLeg) then
                    pcall(function() Value:Destroy() end)
                end
            end
            if Humanoid2 then
                pcall( function()
                    local _Hkgtd = Humanoid2:GetAppliedDescription()
                    if _Hkgtd then
                        _Hkgtd.RightLeg = 139607718
                        Humanoid2:ApplyDescription(_Hkgtd)
                    end
                end)
            end
            local Flag7 = false
            pcall( function()
                local _dyqF1 = game:GetObjects("rbxassetid://139607718")
                if _dyqF1 and #_dyqF1 > 0 then
                    for Index, Value in ipairs(_dyqF1) do
                        if Value:IsA("CharacterMesh") and Value.BodyPart == Enum.BodyPart.RightLeg then
                            Value.Name = "KittyKorbloxCM"
                            Value.Parent = _oQwzM
                            Flag7 = true
                        else
                            for Index2, Value2 in ipairs(Value:GetDescendants()) do
                                if Value2:IsA("CharacterMesh") and Value2.BodyPart == Enum.BodyPart.RightLeg then
                                    Value2.Name = "KittyKorbloxCM"
                                    Value2.Parent = _oQwzM
                                    Flag7 = true
                                end
                            end
                        end
                    end
                end
            end)
            if RightLeg then
                if not Flag7 then
                    local CharacterMesh = Instance.new("CharacterMesh")
                    CharacterMesh.Name = "KittyKorbloxCM"
                    CharacterMesh.MeshId = 101851696
                    CharacterMesh.OverlayTextureId = 101851254
                    CharacterMesh.BaseTextureId = 101851254
                    CharacterMesh.BodyPart = Enum.BodyPart.RightLeg
                    CharacterMesh.Parent = _oQwzM
                end
                local KittyKorbloxSM = RightLeg:FindFirstChild("KittyKorbloxSM") or Instance.new("SpecialMesh")
                KittyKorbloxSM.Name = "KittyKorbloxSM"
                KittyKorbloxSM.MeshType = Enum.MeshType.FileMesh
                KittyKorbloxSM.MeshId = "rbxassetid://101851696"
                KittyKorbloxSM.TextureId = "rbxassetid://101851254"
                KittyKorbloxSM.Scale = Vector3.new(1, 1, 1)
                KittyKorbloxSM.Offset = Vector3.new(0, 0, 0)
                KittyKorbloxSM.Parent = RightLeg
                SetProperty(RightLeg, "Transparency", 0)
                local Color = Color3.fromRGB(27, 42, 53)
                SetProperty(RightLeg, "Color", Color)
                local BodyColors = _oQwzM:FindFirstChildOfClass("BodyColors")
                if BodyColors then
                    SetProperty(BodyColors, "RightLegColor3", Color)
                end
                DisconnectConn(FeatureConns.korblox)
                FeatureConns.korblox = SafeConnect(RightLeg:GetPropertyChangedSignal("Color"), function()
                    if Config.Visuals.Korblox and RightLeg.Color ~= Color then
                        RightLeg.Color = Color
                    end
                end)
            end
        else
            DisconnectConn(FeatureConns.korblox)
            FeatureConns.korblox = nil
            if RightLeg then
                RightLeg.Color = OriginalValue(RightLeg, "Color")
            end
            local BodyColors = _oQwzM:FindFirstChildOfClass("BodyColors")
            if BodyColors then
                BodyColors.RightLegColor3 = OriginalValue(BodyColors, "RightLegColor3")
            end
            for Index, Value in ipairs(_oQwzM:GetChildren()) do
                if Value:IsA("CharacterMesh") and (Value.Name == "KittyKorbloxCM" or Value.BodyPart == Enum.BodyPart.RightLeg) then
                    pcall(function() Value:Destroy() end)
                end
            end
            if RightLeg then
                local KittyKorbloxSM = RightLeg:FindFirstChild("KittyKorbloxSM")
                if KittyKorbloxSM then
                    pcall(function() KittyKorbloxSM:Destroy() end)
                end
                RightLeg.Transparency = 0
            end
            if Humanoid2 then
                pcall(function() local _sVij5Y = Humanoid2:GetAppliedDescription(); if _sVij5Y then _sVij5Y.RightLeg = 0; Humanoid2:ApplyDescription(_sVij5Y) end end)
            end
        end
    end
    local Color ={
        ["exists"] = false,
        ["Density"] = 0.3,
        ["Offset"] = 0,
        ["Color"] = Color3.fromRGB(199, 170, 107),
        ["Decay"] = Color3.fromRGB(92, 60, 13),
        ["Glare"] = 0,
        ["Haze"] = 0
    }
    local BlurState = {["blur"] = nil, ["conn"] = nil, ["lastCFrame"] = nil, ["currentBlur"] = 0}

    -- find or create the BlurEffect
    BlurState.getBlur = function()
        if BlurState.blur and BlurState.blur.Parent then
            return BlurState.blur
        end
        local KittyMotionBlur = Lighting:FindFirstChild("KittyMotionBlur")
        if not KittyMotionBlur or not KittyMotionBlur:IsA("BlurEffect") then
            KittyMotionBlur = Instance.new("BlurEffect")
            KittyMotionBlur.Name = "KittyMotionBlur"
        end
        KittyMotionBlur.Size = 0
        KittyMotionBlur.Parent = Lighting
        BlurState.blur = KittyMotionBlur
        return KittyMotionBlur
    end

    -- ease the blur size towards the target
    BlurState.step = function(amount)
        local CurrentCamera2 = workspace.CurrentCamera
        if not CurrentCamera2 then
            return
        end
        local CFrame2 = CurrentCamera2.CFrame
        if not BlurState.lastCFrame then
            BlurState.lastCFrame = CFrame2
            return
        end
        local LastCFrame = BlurState.lastCFrame
        local _bBxok = math.clamp(LastCFrame.LookVector:Dot(CFrame2.LookVector), -1, 1)
        local _GnS5ed = math.acos(_bBxok)
        local _payrV = amount > 0 and (_GnS5ed / amount) or 0
        local Dist = (CFrame2.Position - LastCFrame.Position).Magnitude
        local _Pg_L4 = amount > 0 and (Dist / amount) or 0
        local MotionBlur = (Config.Visuals.MotionBlur and Config.Visuals.MotionBlur.Intensity) or (10)
        local _dI0r0 = math.clamp(MotionBlur, 1, 30)
        local _oYy6S = _payrV * 1.5 * (MotionBlur / 10)
        local _PwdCh = math.max(0, (_Pg_L4 - 20) * 0.04)
        local _uIuIE = math.clamp(_oYy6S + _PwdCh, 0, _dI0r0)
        local _xPd4k = math.clamp(amount * 15, 0, 1)
        BlurState.currentBlur = BlurState.currentBlur + (_uIuIE - BlurState.currentBlur) * _xPd4k
        if BlurState.currentBlur < 0.05 then
            BlurState.currentBlur = 0
        end
        local _csYCH = BlurState.getBlur()
        _csYCH.Size = BlurState.currentBlur
        BlurState.lastCFrame = CFrame2
    end

    -- set the target blur size
    BlurState.set = function(_D3QP_)
        DisconnectConn(BlurState.conn)
        BlurState.conn = nil
        BlurState.lastCFrame = nil
        BlurState.currentBlur = 0
        if _D3QP_ then
            local _OB36N = BlurState.getBlur()
            _OB36N.Size = 0
            BlurState.conn = SafeConnect(RunService.RenderStepped, BlurState.step)
        else
            if BlurState.blur then
                pcall(function() BlurState.blur:Destroy() end)
                BlurState.blur = nil
            end
            local KittyMotionBlur = Lighting:FindFirstChild("KittyMotionBlur")
            if KittyMotionBlur then
                pcall(function() KittyMotionBlur:Destroy() end)
            end
        end
    end

    -- create or restore the Atmosphere instance (sky/ambience)
    local function SetAtmosphere(on)
        local Atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
        if on then
            if not Atmosphere then
                Atmosphere = Instance.new("Atmosphere")
                Atmosphere.Name = "KittyAtmosphere"
                Atmosphere.Parent = Lighting
            elseif not Color.exists then
                Color.exists = true
                Color.Density = Atmosphere.Density
                Color.Offset = Atmosphere.Offset
                Color.Color = Atmosphere.Color
                Color.Decay = Atmosphere.Decay
                Color.Glare = Atmosphere.Glare
                Color.Haze = Atmosphere.Haze
            end
            Atmosphere.Density = Config.Visuals.Atmosphere.Density
            Atmosphere.Color = Config.Visuals.Atmosphere.Color
            Atmosphere.Decay = Config.Visuals.Atmosphere.Decay
            Atmosphere.Glare = Config.Visuals.Atmosphere.Glare
            Atmosphere.Haze = Config.Visuals.Atmosphere.Haze
        else
            if Atmosphere then
                if Color.exists then
                    Atmosphere.Density = Color.Density
                    Atmosphere.Offset = Color.Offset
                    Atmosphere.Color = Color.Color
                    Atmosphere.Decay = Color.Decay
                    Atmosphere.Glare = Color.Glare
                    Atmosphere.Haze = Color.Haze
                elseif Atmosphere.Name == "KittyAtmosphere" then
                    pcall(function() Atmosphere:Destroy() end)
                end
            end
        end
    end
    local PartCache = {["touched"] = {}, ["created"] = {}}
    PartCache.presets ={
        ["Clear Day"] ={
            ["clock"] = 13,
            ["bright"] = 3,
            ["amb"] = Color3.fromRGB(110, 110, 110),
            ["out"] = Color3.fromRGB(128, 128, 128),
            ["atmos"] = {0.25, Color3.fromRGB(199, 199, 199), Color3.fromRGB(106, 112, 125), 0, 0},
            ["stars"] = 3000
        },
        ["Sunrise"] ={
            ["clock"] = 6.4,
            ["bright"] = 2,
            ["amb"] = Color3.fromRGB(110, 90, 80),
            ["out"] = Color3.fromRGB(150, 120, 100),
            ["atmos"] = {0.35, Color3.fromRGB(255, 190, 150), Color3.fromRGB(255, 130, 90), 0.4, 1.2},
            ["stars"] = 1000,
            ["tint"] = Color3.fromRGB(255, 245, 235)
        },
        ["Sunset"] ={
            ["clock"] = 17.8,
            ["bright"] = 2,
            ["amb"] = Color3.fromRGB(120, 85, 70),
            ["out"] = Color3.fromRGB(160, 110, 90),
            ["atmos"] = {0.35, Color3.fromRGB(255, 170, 120), Color3.fromRGB(200, 90, 60), 0.6, 1.6},
            ["stars"] = 1000,
            ["tint"] = Color3.fromRGB(255, 240, 225)
        },
        ["Night"] ={
            ["clock"] = 0,
            ["bright"] = 1,
            ["amb"] = Color3.fromRGB(40, 45, 70),
            ["out"] = Color3.fromRGB(60, 65, 100),
            ["atmos"] = {0.25, Color3.fromRGB(70, 80, 130), Color3.fromRGB(20, 25, 50), 0, 0.5},
            ["stars"] = 5000
        },
        ["Purple Night"] ={
            ["clock"] = 23,
            ["bright"] = 1,
            ["amb"] = Color3.fromRGB(70, 50, 110),
            ["out"] = Color3.fromRGB(100, 70, 150),
            ["atmos"] = {0.3, Color3.fromRGB(150, 110, 255), Color3.fromRGB(60, 30, 120), 0.3, 0.8},
            ["stars"] = 4000,
            ["tint"] = Color3.fromRGB(240, 225, 255)
        },
        ["Blood Moon"] ={
            ["clock"] = 0.5,
            ["bright"] = 1,
            ["amb"] = Color3.fromRGB(90, 30, 30),
            ["out"] = Color3.fromRGB(130, 40, 40),
            ["atmos"] = {0.35, Color3.fromRGB(180, 40, 40), Color3.fromRGB(90, 10, 10), 0.2, 1},
            ["stars"] = 1500,
            ["tint"] = Color3.fromRGB(255, 200, 200)
        },
        ["Aurora"] ={
            ["clock"] = 22,
            ["bright"] = 1.2,
            ["amb"] = Color3.fromRGB(40, 80, 80),
            ["out"] = Color3.fromRGB(60, 120, 110),
            ["atmos"] = {0.3, Color3.fromRGB(90, 255, 200), Color3.fromRGB(40, 90, 160), 0.4, 0.8},
            ["stars"] = 5000,
            ["tint"] = Color3.fromRGB(225, 255, 245)
        },
        ["Foggy"] ={
            ["clock"] = 9,
            ["bright"] = 1.5,
            ["amb"] = Color3.fromRGB(120, 120, 125),
            ["out"] = Color3.fromRGB(140, 140, 145),
            ["atmos"] = {0.6, Color3.fromRGB(200, 200, 205), Color3.fromRGB(160, 160, 170), 0, 3},
            ["stars"] = 0
        }
    }
    PartCache.order = {"Clear Day", "Sunrise", "Sunset", "Night", "Purple Night", "Blood Moon", "Aurora", "Foggy", "Custom Skybox"}
    PartCache.locking = false

    -- remember and overwrite a part's look
    PartCache.set = function(_QFgvu, _XcSkn, _C23ux)
        if not _QFgvu then
            return
        end
        local Touched = PartCache.touched[_QFgvu]
        if not Touched then
            Touched = {}
            PartCache.touched[_QFgvu] = Touched
        end
        if Touched[_XcSkn] == nil then
            pcall(function() Touched[_XcSkn] = _QFgvu[_XcSkn] end)
        end
        pcall(function() _QFgvu[_XcSkn] = _C23ux end)
    end

    -- put the cached look back
    PartCache.restore = function()
        for Index, Value in pairs(PartCache.touched) do
            for Index2, Value2 in pairs(Value) do
                pcall(function() Index[Index2] = Value2 end)
            end
        end
        table.clear(PartCache.touched)
        for Index, Value in ipairs(PartCache.created) do
            pcall(function() Value:Destroy() end)
        end
        table.clear(PartCache.created)
    end

    -- find or create a child of the tracked part
    PartCache.child = function(_llFKk, _Ex8dl)
        local Child = Lighting:FindFirstChild(_Ex8dl) or Lighting:FindFirstChildOfClass(_llFKk)
        if not Child then
            Child = Instance.new(_llFKk)
            Child.Name = _Ex8dl
            Child.Parent = Lighting
            table.insert(PartCache.created, Child)
        end
        return Child
    end

    -- re-apply every cached part
    PartCache.apply = function(_Swcu8)
        if not _Swcu8 then
            PartCache.restore()
        end
        local Sky = Config.Visuals.Sky
        if not Sky.Enabled then
            return
        end
        local _EsoH2 = PartCache.child("Sky", "KittySky")
        PartCache.set(_EsoH2, "StarCount", Sky.Stars)
        PartCache.set(_EsoH2, "CelestialBodiesShown", true)
        local Preset = PartCache.presets[Sky.Preset]
        if Preset then
            PartCache.set(Lighting, "ClockTime", Preset.clock)
            PartCache.set(Lighting, "Brightness", Preset.bright)
            PartCache.set(Lighting, "Ambient", Preset.amb)
            PartCache.set(Lighting, "OutdoorAmbient", Preset.out)
            local _enyA4 = PartCache.child("Atmosphere", "KittySkyAtmosphere")
            PartCache.set(_enyA4, "Density", Preset.atmos[1])
            PartCache.set(_enyA4, "Color", Preset.atmos[2])
            PartCache.set(_enyA4, "Decay", Preset.atmos[3])
            PartCache.set(_enyA4, "Glare", Preset.atmos[4])
            PartCache.set(_enyA4, "Haze", Preset.atmos[5])
            if not ColorCorrectionEffect or not ColorCorrectionEffect.Parent then
                ColorCorrectionEffect = Lighting:FindFirstChild("ColorCorrection") or Instance.new("ColorCorrectionEffect", Lighting)
            end
            PartCache.set(ColorCorrectionEffect, "TintColor", Preset.tint or Color3.new(1, 1, 1))
        elseif Sky.Preset == "Custom Skybox" then
            local Str = tostring(Sky.SkyboxId):match("%d+")
            if Str then
                for Index, Value in ipairs({"SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp"}) do
                    PartCache.set(_EsoH2, Value, "rbxassetid://" .. Str)
                end
            end
        end
    end
    local Tbl8 = {}

    -- the Instance behind a stored part
    Tbl8.part = function(obj)
        local TargetPart = Config.AutoTech.TargetPart
        local _P6Wmd = obj and obj.Parent
        if _P6Wmd and (TargetPart == "Head" or TargetPart == "Torso") then
            local UpperTorso = _P6Wmd:FindFirstChild(TargetPart) or (TargetPart == "Torso" and _P6Wmd:FindFirstChild("UpperTorso"))
            if UpperTorso then
                return UpperTorso
            end
        end
        return obj
    end

    -- the Position behind a stored part
    Tbl8.pos = function(part)
        local _wKtC5 = Tbl8.part(part)
        return _wKtC5 and _wKtC5.Position or Vector3.zero
    end

    -- ========================================================================
    -- timing helpers and the auto-tech dash variants
    -- ========================================================================

    -- run a callback every frame for N seconds (Heartbeat / RenderStepped)
    local function StepFor(service, duration, char, humanoid, callback)
        local _pIlr_
        _pIlr_ = RunService[service]:Connect( function()
            if not char or char:FindFirstChild("BeingLaunched") or not char:FindFirstChild("Ragdoll") or humanoid.Health <= 0 or Humanoid.Health <= 0 or
                not IsPlayingAnim(AnimIds.frontDash) then
                IsDashing = false
                DisconnectConn(_pIlr_)
                return
            end
            callback()
        end)
        task.wait(duration)
        DisconnectConn(_pIlr_)
        IsDashing = false
    end

    -- wait out the dash before the next flick
    local function FrontDashWait(extra)
        IsDashing = true
        FrontDash()
        task.wait(GetPing(1000) + 0.05 + (extra or 0))
    end

    -- loop dash: heartbeat camera lock with optional look-up
    local function LoopDash(char, part, humanoid)
        local Vec3
        FrontDashWait()
        SetCameraAngle(90, nil, true)
        SmoothRotateCamera(270, 0.3, true)
        task.wait(0.3)
        StepFor("Heartbeat", 0.4, char, humanoid, function()
            if Vec3 or IsBelowTarget(Tbl8.part(part)) then
                if not Vec3 then
                    if Config.AutoTech.LoopDashLooksUp then
                        Vec3 = CFrame.lookAt(RootPart.Position, Vector3.new(RootPart.Position.X + 1.5, RootPart.Position.Y + 1.5, RootPart.Position.Z))
                    else
                        Vec3 = RootPart.CFrame
                    end
                end
                Character:PivotTo(Vec3)
            else
                SetCameraAngle(nil, Tbl8.pos(part), true)
            end
        end)
    end

    -- two camera flicks + jump, then lock on
    local function CustomDash(char, part, humanoid)
        if not (RootPart and Humanoid) then
            return
        end
        local _YFRRM = {nil, false, Config.AutoTech.Customdash.RotateCam}
        local _vAazx = {nil, Tbl8.pos(part), false, _YFRRM[3], Config.AutoTech.Customdash.LockOnPrecision}
        if Config.AutoTech.Customdash.Jump then
            RootPart.AssemblyLinearVelocity = Vector3.new(RootPart.AssemblyLinearVelocity.X, 50, RootPart.AssemblyLinearVelocity.Z)
        end
        IsDashing = true
        SetCameraAngle(Config.AutoTech.Customdash.StartFlickAngle, unpack(_YFRRM))
        FrontDashWait(Config.AutoTech.Customdash.SecondFlickDelay)
        SetCameraAngle(Config.AutoTech.Customdash.SecondFlickAngle, unpack(_YFRRM))
        if Config.AutoTech.Customdash.LockOn and Config.AutoTech.Customdash.LockOnAfter == "Second Flick" then
            task.wait(Config.AutoTech.Customdash.LockOnDelay)
            StepFor("Heartbeat", 0.4, char, humanoid, function() SetCameraAngle(unpack(_vAazx)) end)
        else
            task.wait(Config.AutoTech.Customdash.ThirdFlickDelay)
            SetCameraAngle(Config.AutoTech.Customdash.ThirdFlickAngle, unpack(_YFRRM))
            if Config.AutoTech.Customdash.LockOn and Config.AutoTech.Customdash.LockOnAfter == "Third Flick" then
                task.wait(Config.AutoTech.Customdash.LockOnDelay)
                StepFor("Heartbeat", 0.4, char, humanoid, function() SetCameraAngle(unpack(_vAazx)) end)
            end
        end
        IsDashing = false
        Humanoid.AutoRotate = DefaultChar.AutoRotate
    end

    -- same as CustomDash, smoothed with easing
    local function CustomDashV2(char, part, humanoid)
        if not (RootPart and Humanoid) then
            return
        end
        local _uw8yF = {nil, Tbl8.pos(part), false, Config.AutoTech.Customdashv2.RotateCam, Config.AutoTech.Customdashv2.LockOnPrecision}
        if Config.AutoTech.Customdashv2.Jump then
            RootPart.AssemblyLinearVelocity = Vector3.new(RootPart.AssemblyLinearVelocity.X, 50, RootPart.AssemblyLinearVelocity.Z)
        end
        IsDashing = true
        SetCameraAngle(Config.AutoTech.Customdashv2.StartFlickAngle, nil, true, Config.AutoTech.Customdashv2.RotateCam)
        FrontDashWait(Config.AutoTech.Customdashv2.SecondFlickDelay)
        SmoothRotateCamera(Config.AutoTech.Customdashv2.SecondFlickAngle, Config.AutoTech.Customdashv2.SecondFlickDuration, not Config.AutoTech.Customdashv2.RotateCam)
        if Config.AutoTech.Customdashv2.LockOn and Config.AutoTech.Customdashv2.LockOnAfter == "Second Flick" then
            task.wait(Config.AutoTech.Customdashv2.LockOnDelay)
            StepFor("Heartbeat", 0.4, char, humanoid, function() SetCameraAngle(unpack(_uw8yF)) end)
        else
            task.wait(Config.AutoTech.Customdashv2.ThirdFlickDelay)
            SmoothRotateCamera(Config.AutoTech.Customdashv2.ThirdFlickAngle, Config.AutoTech.Customdashv2.ThirdFlickDuration, not Config.AutoTech.Customdashv2.RotateCam)
            if Config.AutoTech.Customdashv2.LockOn and Config.AutoTech.Customdashv2.LockOnAfter == "Third Flick" then
                task.wait(Config.AutoTech.Customdashv2.LockOnDelay)
                StepFor("Heartbeat", 0.4, char, humanoid, function() SetCameraAngle(unpack(_uw8yF)) end)
            end
        end
        if not IsUnloaded then
            IsDashing = false
            Humanoid.AutoRotate = DefaultChar.AutoRotate
        end
    end

    -- loop dash v2 with easing and configurable flicks
    local function LoopDashV2(char, part, humanoid)
        if Config.AutoTech.Loopv2.Jump then
            RootPart.AssemblyLinearVelocity = Vector3.new(RootPart.AssemblyLinearVelocity.X, 50, RootPart.AssemblyLinearVelocity.Z)
        end
        IsDashing = true
        SetCameraAngle(Config.AutoTech.Loopv2.FirstFlickAngle, nil, true, Config.AutoTech.Loopv2.RotateCam)
        FrontDashWait(Config.AutoTech.Loopv2.SecondFlick)
        StepFor("Heartbeat", 0.4, char, humanoid, function()
            SetCameraAngle(nil, Tbl8.pos(part), true, Config.AutoTech.Loopv2.RotateCam, nil, Config.AutoTech.Loopv2.Precision)
        end)
        IsDashing = false
        Humanoid.AutoRotate = DefaultChar.AutoRotate
    end

    -- camera step that keeps looking at the target
    local function LockOnCamera(char, part, humanoid)
        FrontDashWait()
        StepFor("Heartbeat", 0.7, char, humanoid, function() SetCameraAngle(nil, Tbl8.pos(part), true, false, Config.AutoTech.LockonPrecision) end)
    end

    -- same, aimed at target position + (0,-3,-2)
    local function LockOnCameraOffset(char, part, humanoid)
        FrontDashWait()
        StepFor("Heartbeat", 0.4, char, humanoid, function()
            local _HXyed = Tbl8.pos(part)
            local Vec3 = _HXyed - Vector3.new(0, 3, 2)
            local CFrame2 = CFrame.new(Vec3, _HXyed)
            Character:PivotTo(CFrame2)
        end)
    end

    -- PivotTo the target's local space every heartbeat
    local function SupaMethod(char, part, humanoid)
        FrontDashWait()
        local _xE61o = part.CFrame:PointToObjectSpace(RootPart.Position)
        StepFor(Config.AutoTech.SupaMethod, 0.3, char, humanoid, function()
            local _U_fen = Tbl8.pos(part)
            local _bvQMW = part.CFrame:PointToWorldSpace(_xE61o)
            Character:PivotTo(CFrame.lookAt(_bvQMW, Vector3.new(_U_fen.X, _bvQMW.Y + 1.5, _U_fen.Z), Vector3.new(0, 1, 0)))
        end)
    end
    local AutoLethalModule = {["busy"] = false, ["armedUntil"] = 0, ["highlight"] = nil}

    -- pick the current lethal target
    AutoLethalModule.getTarget = function(_R3eS1)
        local _Ia0J6, _TTP74 = nil, _R3eS1
        for Index, Value in ipairs(MapRefs.Live:GetChildren()) do
            if Value ~= Character and Value:IsA("Model") and not IsFriend(Players:GetPlayerFromCharacter(Value), true) then
                local RootPart2 = Value:FindFirstChild("HumanoidRootPart")
                local Humanoid2 = Value:FindFirstChildOfClass("Humanoid")
                if RootPart2 and Humanoid2 and Humanoid2.Health > 0 then
                    local Dist = (RootPart2.Position - RootPart.Position).Magnitude
                    if Dist < _TTP74 then
                        _Ia0J6, _TTP74 = Value, Dist
                    end
                end
            end
        end
        return _Ia0J6
    end

    -- highlight / unhighlight the lethal target
    AutoLethalModule.setHighlight = function(_xccyh)
        if AutoLethalModule.highlight then
            AutoLethalModule.highlight:Destroy()
            AutoLethalModule.highlight = nil
        end
        if not (_xccyh and Config.AutoLethal.Highlight) then
            return
        end
        local Highlight = Instance.new("Highlight")
        Highlight.Name = "KWLethalTarget"
        Highlight.FillColor = Config.AutoLethal.HighlightColor
        Highlight.OutlineColor = Config.AutoLethal.HighlightColor
        Highlight.FillTransparency = 0.5
        Highlight.OutlineTransparency = 0
        Highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        Highlight.Adornee = _xccyh
        Highlight.Parent = _xccyh
        AutoLethalModule.highlight = Highlight
    end

    -- ========================================================================
    -- lethal jump / magnet
    -- ========================================================================

    -- push the character upward for the lethal jump
    local function LethalJumpBoost(part)
        if not part then
            return
        end
        local AssemblyLinearVelocity = part.AssemblyLinearVelocity
        part.AssemblyLinearVelocity = Vector3.new(AssemblyLinearVelocity.X, 50, AssemblyLinearVelocity.Z)
    end

    -- the jump half of the lethal move
    AutoLethalModule.jump = function()
        local _Ysjrtm4e = RootPart
        if not _Ysjrtm4e then
            return
        end
        LethalJumpBoost(_Ysjrtm4e)
        local _TSqan2N = 0
        local _ijM4VXTw
        _ijM4VXTw = RunService.Heartbeat:Connect( function()
            _TSqan2N = _TSqan2N + 1
            if _TSqan2N > 3 or not _Ysjrtm4e.Parent then
                _ijM4VXTw:Disconnect()
                return
            end
            if _Ysjrtm4e.AssemblyLinearVelocity.Y < 35 then
                LethalJumpBoost(_Ysjrtm4e)
            end
        end)
    end

    -- main loop of the auto lethal feature
    AutoLethalModule.run = function(char)
        local AutoLethal = Config.AutoLethal
        local RootPart2 = char:FindFirstChild("HumanoidRootPart")
        local Humanoid2 = char:FindFirstChildOfClass("Humanoid")
        if not (RootPart2 and Humanoid2) then
            return
        end
        AutoLethalModule.setHighlight(char)
        local Tick = tick()
        repeat
            RunService.Heartbeat:Wait()
        until not (Character and Character:FindFirstChildOfClass("ForceField")) or tick() - Tick >= 2.5
        task.wait(0.1)
        if not Humanoid or Humanoid.Health <= 0 or Humanoid2.Health <= 0 then
            return
        end
        if AutoLethal.Jump then
            AutoLethalModule.jump()
        end
        IsDashing = true
        SetCameraAngle(AutoLethal.FirstFlickAngle, nil, true, AutoLethal.RotateCam)
        local _wJtcAH = GetCommunicate()
        if _wJtcAH then
            _wJtcAH:FireServer(KeyMaps.frontDash)
        end
        GameData.frontDashAt = tick()
        DashRecentlyUsed = true
        task.delay(5, function() DashRecentlyUsed = false end)
        task.wait(GetPing(1000) + 0.05 + AutoLethal.SecondFlick)
        local Tick2 = tick()
        local _Gjjw242g
        _Gjjw242g = RunService.Heartbeat:Connect( function()
            local Tick3 = tick() - Tick2
            if Tick3 > 0.4 or (Tick3 > 0.2 and not IsPlayingAnim(AnimIds.frontDash)) or not RootPart2.Parent or Humanoid2.Health <= 0 or
                Humanoid.Health <= 0 then
                _Gjjw242g:Disconnect()
                return
            end
            SetCameraAngle(nil, Tbl8.pos(RootPart2), true, AutoLethal.RotateCam, AutoLethal.Precision)
        end)
        task.wait(0.4)
        if _Gjjw242g.Connected then
            _Gjjw242g:Disconnect()
        end
    end

    -- start the move on a tech / animation trigger
    AutoLethalModule.trigger = function(_chbg2)
        if AutoLethalModule.busy then
            return
        end
        AutoLethalModule.busy = true
        local Ok, Result = pcall(AutoLethalModule.run, _chbg2)
        if not Ok then
            warn("[KittyWare] Auto Lethal error: " .. tostring(Result))
        end
        IsDashing = false
        if Humanoid then
            Humanoid.AutoRotate = DefaultChar.AutoRotate
        end
        AutoLethalModule.setHighlight(nil)
        task.wait(0.3)
        AutoLethalModule.busy = false
    end

    -- animation-played handler
    AutoLethalModule.onAnim = function(_Inde5)
        if IsUnloaded then
            return
        end
        local AutoLethal = Config.AutoLethal
        local Animation = _Inde5.Animation and _Inde5.Animation.AnimationId:match("%d+")
        if Animation ~= AutoLethal.HitAnim or AutoLethalModule.busy then
            return
        end
        if not (AutoLethal.Enabled or tick() < AutoLethalModule.armedUntil) then
            return
        end
        AutoLethalModule.armedUntil = 0
        local _RdJuE = AutoLethalModule.getTarget(20)
        if _RdJuE then
            task.spawn(AutoLethalModule.trigger, _RdJuE)
        end
    end

    -- time spent in the current attempt
    AutoLethalModule.elapsed = function()
        if not Animator then
            return ({})[1]
        end
        for Index, Value in ipairs(Animator:GetPlayingAnimationTracks()) do
            local Animation = Value.Animation and Value.Animation.AnimationId:match("%d+")
            if Animation == Config.AutoLethal.HitAnim then
                return Value.TimePosition
            end
        end
        return ({})[1]
    end

    -- run the move once, right now
    AutoLethalModule.fire = function()
        AutoLethalModule.armedUntil = tick() + 3
        TapKeyQuick(Enum.KeyCode.Two)
    end
    local Tbl9 = {}

    -- set Head / Face transparency (headless)
    Tbl9.set = function(value)
        local Head2 = Character and Character:FindFirstChild("Head")
        if not Head2 then
            return
        end
        if Head2.Transparency ~= value then
            SetProperty(Head2, "Transparency", value)
        end
        local Face2 = Head2:FindFirstChild("face")
        if Face2 and Face2.Transparency ~= value then
            SetProperty(Face2, "Transparency", value)
        end
    end

    -- connect the headless RenderStepped loop
    Tbl9.start = function()
        if FeatureConns.headless then
            return
        end
        FeatureConns.headless = SafeConnect(RunService.RenderStepped, function() Tbl9.set(1) end)
    end

    -- disconnect the headless loop
    Tbl9.stop = function()
        if FeatureConns.headless then
            DisconnectConn(FeatureConns.headless)
            FeatureConns.headless = nil
        end
    end
    local OnTechUsed

    -- ========================================================================
    -- target selection and lifetime bookkeeping
    -- ========================================================================

    -- (bestChar, bestDist) -> nearest valid enemy
    local function PickNearestTarget(char, maxDist, bestChar, bestDist)
        if not (char and char:IsA("Model") and char ~= Character and char.Parent) then
            return bestChar, bestDist
        end
        local RootPart2 = char:FindFirstChild("HumanoidRootPart")
        local Humanoid2 = char:FindFirstChildOfClass("Humanoid")
        if not (RootPart2 and Humanoid2 and Humanoid2.Health > 0) then
            return bestChar, bestDist
        end
        local Player = Players:GetPlayerFromCharacter(char)
        if Player and Config.Misc.FriendCheck and IsFriend(Player, false) then
            return bestChar, bestDist
        end
        local Dist = (maxDist - RootPart2.Position).Magnitude
        if Dist < bestDist then
            return char, Dist
        end
        return bestChar, bestDist
    end

    -- parse the LastM1Hitted attribute into a list
    local function ParseHittedList(count)
        count = count or (16)
        if not (Character and RootPart) then
            return ({})[1]
        end
        local Position = RootPart.Position
        local LastM1Hitted = Character:GetAttribute("LastM1Hitted")
        local _x0LUh = type(LastM1Hitted) == "string" and LastM1Hitted:match("^(.-);;")
        local _aSpa5 = nil
        local _jQ5QH = count
        local _sG1wu = {MapRefs.Live, workspace, MapRefs.Map}
        for Index, Value in ipairs(workspace:GetChildren()) do
            if (Value:IsA("Folder") or Value:IsA("Model")) and Value ~= Character and Value ~= MapRefs.Live and Value ~= MapRefs.Map then
                local LowerName = Value.Name:lower()
                if LowerName:find("dummy") or LowerName:find("npc") or LowerName:find("bot") or LowerName:find("live") or LowerName:find("character") then
                    table.insert(_sG1wu, Value)
                end
            end
        end
        if _x0LUh then
            for Index, Value in ipairs(_sG1wu) do
                if Value then
                    for Index2, Value2 in ipairs(Value:GetChildren()) do
                        if Value2.Name == _x0LUh then
                            _aSpa5, _jQ5QH = PickNearestTarget(Value2, Position, _aSpa5, _jQ5QH)
                        end
                    end
                end
            end
            if _aSpa5 then
                return _aSpa5
            end
        end
        for Index, Value in ipairs(_sG1wu) do
            if Value then
                for Index2, Value2 in ipairs(Value:GetChildren()) do
                    _aSpa5, _jQ5QH = PickNearestTarget(Value2, Position, _aSpa5, _jQ5QH)
                end
            end
        end
        for Index, Value in ipairs(Players:GetPlayers()) do
            if Value ~= LocalPlayer and Value.Character then
                _aSpa5, _jQ5QH = PickNearestTarget(Value.Character, Position, _aSpa5, _jQ5QH)
            end
        end
        return _aSpa5
    end

    -- run the registered cleanup callback
    local function RunCleanup()
        if ReleaseBlock then
            pcall(ReleaseBlock)
        end
        IsBlocking = false
        IsDashing = false
        DashRecentlyUsed = false
        MagnetPull.stop()
        table.clear(Tbl7)
        if SelfChamsState.highlight then
            pcall(function() SelfChamsState.highlight:Destroy() end)
            SelfChamsState.highlight = nil
        end
        if SelfChamsState.headMask then
            pcall(function() SelfChamsState.headMask:Destroy() end)
            SelfChamsState.headMask = nil
        end
        table.clear(SelfChamsState.mats)
        if AutoLethalModule and AutoLethalModule.setHighlight then
            AutoLethalModule.setHighlight(nil)
            AutoLethalModule.busy = false
        end
        if Config.Visuals.Sky.Enabled then
            task.spawn(function() PartCache.apply(true); task.wait(0.25); if Config.Visuals.Sky.Enabled then PartCache.apply(true) end end)
        end
        if Config.Visuals.Atmosphere.Enabled then
            task.spawn(function() SetAtmosphere(true); task.wait(0.25); if Config.Visuals.Atmosphere.Enabled then SetAtmosphere(true) end end)
        end
    end

    -- ========================================================================
    -- local character binding
    -- ========================================================================

    -- bind LocalPlayer.Character and reset per-life state
    local function BindLocalCharacter(char)
        if not char then
            return
        end
        Character = char
        IsBlocking = false
        IsDashing = false
        DashRecentlyUsed = false
        MagnetPull.stop()
        table.clear(Tbl7)
        if SelfChamsState.highlight then
            pcall(function() SelfChamsState.highlight:Destroy() end)
            SelfChamsState.highlight = nil
        end
        if SelfChamsState.headMask then
            pcall(function() SelfChamsState.headMask:Destroy() end)
            SelfChamsState.headMask = nil
        end
        table.clear(SelfChamsState.mats)
        Humanoid = char:WaitForChild("Humanoid", 3) or char:FindFirstChildOfClass("Humanoid")
        RootPart = char:WaitForChild("HumanoidRootPart", 3) or (Humanoid and Humanoid.RootPart)
        Head = char:WaitForChild("Head", 3) or char:FindFirstChild("Head")
        Communicate = char:FindFirstChild("Communicate") or char:WaitForChild("Communicate", 1.5)
        if Humanoid then
            Animator = Humanoid:FindFirstChildOfClass("Animator") or Humanoid:WaitForChild("Animator", 1.5)
            if not Animator and Humanoid.Parent then
                pcall(function() Animator = Instance.new("Animator"); Animator.Parent = Humanoid end)
            end
        end
        Face = Head and (Head:FindFirstChild("face") or Head:WaitForChild("face", 0.5))
        Character2 = TechToFighter[char:GetAttribute("Character")] or "Other"
        SafeConnect(char:GetAttributeChangedSignal("Character"), function() Character2 = TechToFighter[char:GetAttribute("Character")] or "Other" end)
        pcall(function() SetProperty(workspace.CurrentCamera, "FieldOfView", Config.Visuals.FOV) end)
        DefaultChar ={
            ["HeadTransparency"] = Head and Head.Transparency or 0,
            ["FaceTransparency"] = Face and Face.Transparency or 0,
            ["AutoRotate"] = Humanoid and Humanoid.AutoRotate or true,
            ["JumpPower"] = Humanoid and Humanoid.JumpPower or (50)
        }
        _ElMhN = nil
        pcall(function() if Humanoid then _ElMhN = Humanoid:GetAppliedDescription() end end)
        if Animator then
            SafeConnect(Animator.AnimationPlayed, AutoLethalModule.onAnim)
            SafeConnect(Animator.AnimationPlayed, function(_KUomvn)
                local Animation = _KUomvn.Animation
                if Animation and (Animation.AnimationId:find(AnimIds.uppercut) or Animation.AnimationId:find(AnimIds.euppercut)) then
                    if not Config.AutoTech.Enabled then
                        return
                    end
                    if not (Character and RootPart and Humanoid and Humanoid.Health > 0) then
                        return
                    end
                    local HittedList = ParseHittedList(16)
                    if not HittedList or HittedList == Character then
                        return
                    end
                    local Player = Players:GetPlayerFromCharacter(HittedList)
                    local RootPart2 = HittedList:FindFirstChild("HumanoidRootPart")
                    local Humanoid2 = HittedList:FindFirstChildOfClass("Humanoid")
                    if not RootPart2 or not Humanoid2 or Humanoid2.Health <= 0 then
                        return
                    end
                    if Player and Config.Misc.FriendCheck and IsFriend(Player, false) then
                        return
                    end
                    local LowerName = (Player == nil) or (HittedList.Name:lower():find("dummy") ~= nil) or (HittedList.Name:lower():find("npc") ~= nil)
                    local _FOk6nm_ = Player and IsFriend(Player, false)
                    local Health = Humanoid2.Health
                    local Y = RootPart2.Position.Y
                    local LastM1Hitted = Character:GetAttribute("LastM1Hitted")
                    local _B58iB = (Character2 == "Metal Bat" or Character2 == "Batter") and (0.54) or (0.38)
                    task.wait(math.max(0.05, _B58iB - GetPing(1000)))
                    if not (HittedList.Parent and Humanoid2.Health > 0 and RootPart2.Parent and Humanoid and Humanoid.Health > 0 and RootPart) then
                        return
                    end
                    local Flag7 = false
                    local Tick = tick() + 0.22
                    while tick() < Tick and HittedList.Parent and Humanoid2.Health > 0 and RootPart2.Parent do
                        local Blocking = (HittedList:GetAttribute("Blocking") == true) or (HittedList:FindFirstChild("Blocking") ~= nil) or
                            (HittedList:FindFirstChild("Block") ~= nil) or (HittedList:FindFirstChild("BlockShield") ~= nil)
                        if Blocking and not LowerName then
                            return
                        end
                        local LastM1Hitted2 = Character:GetAttribute("LastM1Hitted")
                        local _mPuo1 = Humanoid2.Health < Health
                        local _bVOE_ = (RootPart2.AssemblyLinearVelocity.Y > 6) or (RootPart2.Position.Y > Y + 0.6) or
                            (HittedList:FindFirstChild("BeingLaunched") ~= nil) or (HittedList:GetAttribute("BeingLaunched") ~= nil) or
                            (HittedList:FindFirstChild("Ragdoll") ~= nil) or (HittedList:GetAttribute("Ragdoll") ~= nil) or
                            (HittedList:FindFirstChild("KnockedDown") ~= nil)
                        local _bbTCA = (LastM1Hitted2 ~= LastM1Hitted)
                        local _G18fC = (LowerName or (_FOk6nm_ and not Config.Misc.FriendCheck)) and (RootPart.Position - RootPart2.Position).Magnitude <= 12
                        if _mPuo1 or _bVOE_ or _bbTCA or _G18fC then
                            Flag7 = true
                            break
                        end
                        RunService.Heartbeat:Wait()
                    end
                    if not Flag7 and (LowerName or (_FOk6nm_ and not Config.Misc.FriendCheck)) then
                        local Dist = (RootPart.Position - RootPart2.Position).Magnitude
                        if Dist <= 13 then
                            Flag7 = true
                        end
                    end
                    if not Flag7 then
                        return
                    end
                    local Dist = (RootPart.Position - RootPart2.Position).Magnitude
                    if Dist > 15 then
                        return
                    end
                    if CanDash() and (Config.AutoTech.Method == "Perform Always" or (Config.AutoTech.Method == "Perform Once" and Config.AutoTech.PerformOnce)) then
                        local Tech = Config.AutoTech.Tech
                        if Tech ~= "" and Config.AutoTech.Method == "Perform Once" then
                            CancelTask(_i3Z2l)
                            Config.AutoTech.PerformOnce = false
                        end
                        if OnTechUsed then
                            OnTechUsed(Tech, RootPart2)
                        end
                        local Ok, Result = pcall( function()
                            if Tech == "Supa" then
                                SupaMethod(HittedList, RootPart2, Humanoid2)
                            elseif Tech == "Lock On Dash" then
                                LockOnCamera(HittedList, RootPart2, Humanoid2)
                            elseif Tech == "Loop Dash" then
                                LoopDash(HittedList, RootPart2, Humanoid2)
                            elseif Tech == "Kiba" then
                                LockOnCameraOffset(HittedList, RootPart2, Humanoid2)
                            elseif Tech == "Loop Dash v2" then
                                LoopDashV2(HittedList, RootPart2, Humanoid2)
                            elseif Tech == "Custom Dash" then
                                CustomDash(HittedList, RootPart2, Humanoid2)
                            elseif Tech == "Custom Dash v2" then
                                CustomDashV2(HittedList, RootPart2, Humanoid2)
                            end
                        end)
                        if not Ok then
                            warn("[KittyWare] auto tech: " .. tostring(Result))
                            IsDashing = false
                        end
                    end
                end
            end)
        end
        if Humanoid then
            SafeConnect(Humanoid:GetPropertyChangedSignal("JumpPower"), function()
                if (Config.Rage.NoFatigue and not Character:FindFirstChild("NoJump") and IsActionable(Character, GameData.ignoreLocal)) or
                    Config.Rage.AlwaysJump then
                    SetProperty(Humanoid, "JumpPower", 50)
                end
            end)
            SafeConnect(Humanoid:GetPropertyChangedSignal("AutoRotate"), function() if IsDashing then Humanoid.AutoRotate = false end end)
            SafeConnect(Humanoid.Died, RunCleanup)
        end
        task.spawn(function() local Ok, Result = pcall(ReadMagicHealthBar); if not Ok then warn("[KittyWare] setupGui: " .. tostring(Result)) end end)
        if Config.Visuals.Headless then
            Tbl9.set(1)
            Tbl9.start()
        end
        if Config.Visuals.Korblox then
            task.defer(function() ApplyKorblox(true) end)
        end
        if Config.Visuals.SelfChams.Enabled then
            task.spawn( function()
                ApplySelfChams()
                task.wait(0.2)
                if Config.Visuals.SelfChams.Enabled and Character == char then
                    ApplySelfChams()
                end
                task.wait(0.5)
                if Config.Visuals.SelfChams.Enabled and Character == char then
                    ApplySelfChams()
                end
            end)
        end
        SafeConnect(char.DescendantAdded, function(inst) if Config.Visuals.SelfChams.Enabled and inst:IsA("BasePart") then task.defer(ApplySelfChams) end end)
        if Config.Rage.NoSideDashCooldown and Character then
            Character:SetAttribute("CustomSideDashCooldown", 0)
            SpoofDashAttributes(true)
        end
        if Config.Visuals.Sky.Enabled then
            task.spawn(function() PartCache.apply(true); task.wait(0.3); if Config.Visuals.Sky.Enabled and Character == char then PartCache.apply(true) end end)
        end
        if Config.Visuals.Atmosphere.Enabled then
            task.spawn( function()
                SetAtmosphere(true)
                task.wait(0.3)
                if Config.Visuals.Atmosphere.Enabled and Character == char then
                    SetAtmosphere(true)
                end
            end)
        end
        if ApplyPartVisuals then
            SafeConnect(char.DescendantAdded, ApplyPartVisuals)
            if Config.Visuals.EffectsColor.Enabled then
                for Index, Value in ipairs(char:GetDescendants()) do
                    ApplyPartVisuals(Value)
                end
            end
        end
    end

    -- ========================================================================
    -- auto block / auto counter flow
    -- ========================================================================

    -- has Prey's Peril / Split Second Counter equipped
    local function HasCounterTool()
        local Backpack = LocalPlayer:FindFirstChild("Backpack")
        local _Jyojy = Character or LocalPlayer.Character
        return (Backpack and (Backpack:FindFirstChild("Prey's Peril") or Backpack:FindFirstChild("Split Second Counter"))) or
            (_Jyojy and (_Jyojy:FindFirstChild("Prey's Peril") or _Jyojy:FindFirstChild("Split Second Counter")))
    end

    -- the character's Communicate remote (cached)
    GetCommunicate = function()
        if Communicate and Communicate.Parent then
            return Communicate
        end
        if Character then
            Communicate = Character:FindFirstChild("Communicate") or Character:WaitForChild("Communicate", 2)
        end
        return Communicate
    end

    -- heartbeat loop easing the character to face a part
    local function RotateCharToward(part, humanoid, easing)
        easing = easing or 0
        if not (part and humanoid and RootPart and Humanoid) then
            return
        end
        if IsDashing or humanoid.Health <= 0 or Humanoid.Health <= 0 then
            return
        end
        local _EeYgo
        _EeYgo = RunService.Heartbeat:Connect( function(dt)
            if not (part and part.Parent and RootPart and RootPart.Parent and humanoid.Health > 0 and Humanoid.Health > 0) then
                DisconnectConn(_EeYgo)
            elseif IsActionable(RootPart.Parent, GameData.ignoreLocal) then
                Humanoid.AutoRotate = false
                local CFrame2 = RootPart.CFrame
                local Vec3 = Vector3.new(part.Position.X, CFrame2.Position.Y, part.Position.Z)
                local CFrame3 = CFrame.new(CFrame2.Position, Vec3)
                if easing <= 0 then
                    RootPart.CFrame = CFrame3
                else
                    local _V7wTG = math.clamp(dt / easing, 0, 1)
                    RootPart.CFrame = CFrame2:Lerp(CFrame3, _V7wTG)
                end
            end
        end)
        table.insert(Tbl, _EeYgo)
        return _EeYgo
    end

    -- fire holdBlock once, AutoRotate = false
    HoldBlock = function()
        local _qWheU = GetCommunicate()
        if not IsBlocking then
            IsBlocking = true
            if Humanoid then
                Humanoid.AutoRotate = false
            end
            if _qWheU then
                _qWheU:FireServer(KeyMaps.holdBlock)
            end
        end
    end

    -- fire releaseBlock once, restore AutoRotate
    ReleaseBlock = function()
        local _vzWfF = GetCommunicate()
        if IsBlocking then
            IsBlocking = false
            if _vzWfF then
                _vzWfF:FireServer(KeyMaps.releaseBlock)
            end
            if Humanoid and not IsDashing then
                Humanoid.AutoRotate = true
            end
        end
    end

    -- hold block, rotate char/camera, wait, release
    local function BlockWithRotation(duration, part, humanoid)
        if Character and Character:FindFirstChild("Counter") then
            return
        end
        duration = duration or (0.25)
        HoldBlock()
        local _MvkDk
        if Config.Autoblock.RotateChar and part and humanoid then
            _MvkDk = RotateCharToward(part, humanoid, Config.Autoblock.CharEasing)
        end
        if Config.Autoblock.RotateCam and part then
            SmoothRotateCameraToPos(part.Position, Config.Autoblock.CamEasing)
        end
        task.wait(duration)
        DisconnectConn(_MvkDk)
        ReleaseBlock()
    end

    -- fire LeftClick + release so the device spoof sticks
    local function SyncSpoofedDevice()
        local _lJc6o = GetCommunicate()
        if not _lJc6o then
            return
        end
        local TouchEnabled = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
        local _HI5FC
        if Config.DeviceSpoof.Enabled then
            _HI5FC = (Config.DeviceSpoof.Device == "Mobile" or Config.DeviceSpoof.Device == "Console")
        else
            _HI5FC = TouchEnabled
        end
        WaitShort()
        _lJc6o:FireServer({["Goal"] = "LeftClick", ["Mobile"] = _HI5FC or ({})[1]})
        WaitShort()
        _lJc6o:FireServer({["Goal"] = "LeftClickRelease", ["Mobile"] = _HI5FC or ({})[1]})
        WaitShort()
    end

    -- tap Space so the server sees the jump
    local function TapJump()
        PressKey(Space)
        WaitShort(0.01)
        SyncSpoofedDevice()
        ReleaseKey(Space)
    end

    -- rotate towards the attacker and hold the block key
    local function DoBlock(part, humanoid, extra)
        if part.Parent and IsActionable(part.Parent, GameData.ignoreM1) and not (Character and Character:FindFirstChild("CanBringUp")) then
            local _hIWSw
            if Config.Autoblock.RotateChar and part and humanoid then
                _hIWSw = RotateCharToward(part, humanoid, Config.Autoblock.CharEasing)
            end
            if Config.Autoblock.RotateCam and part then
                SmoothRotateCameraToPos(part.Position, Config.Autoblock.CamEasing)
            end
            SyncSpoofedDevice()
            task.wait(0.1)
            DisconnectConn(_hIWSw)
        end
    end

    -- velocity dot test: is the target closing in
    local function IsMovingTowardMe(part)
        if not part or not RootPart then
            return false
        end
        local AssemblyLinearVelocity = part.AssemblyLinearVelocity
        if AssemblyLinearVelocity.Magnitude >= 0.5 then
            local _X1IU7 = (RootPart.Position - part.Position).Unit
            local Unit = AssemblyLinearVelocity.Unit
            local _xpLOYaB = Unit:Dot(_X1IU7)
            if _xpLOYaB > 0.1 then
                return true
            end
        end
        local CFrame2 = part.CFrame.LookVector
        local _LIRPH = (RootPart.Position - part.Position).Unit
        if CFrame2:Dot(_LIRPH) > 0.15 then
            return true
        end
        return false
    end

    -- distance gate -> BlockWithRotation / DoBlock
    local function OnM1Detected(part, humanoid, alreadyBlocking)
        if not RootPart or not part then
            return
        end
        local Position = RootPart.Position
        local Position2 = part.Position
        local Dist = (Position - Position2).Magnitude
        BlockWithRotation(GetPingSplit(0.25)[1], part, humanoid)
        if ((not Config.Autoblock.AutoM1) or ((Dist > Distances.M1) and not (Dist <= Distances.MovingM1 and IsMovingTowardMe(part)))) and
            not alreadyBlocking then
            return
        end
        DoBlock(part, humanoid)
    end

    -- barrage handler: block ramp + release
    local function OnBarrageDetected(part, humanoid, char, extra)
        if not (part and humanoid and RootPart) then
            return
        end
        local _MdDiN = RotateCharToward(part, humanoid, Config.Autoblock.CharEasing)
        local _tZaOi
        local Tick = tick()
        _tZaOi = RunService.Heartbeat:Connect( function()
            HoldBlock()
            local Tick2 = tick() - Tick
            local _L0Fy6 = math.clamp(Tick2 / 0.1, 0, 1)
            if (char and char:FindFirstChild("NoBlock")) or (RootPart.Position - part.Position).Magnitude >= (Distances.Barrage + 5) then
                DisconnectConn(_MdDiN)
                DisconnectConn(_tZaOi)
                ReleaseBlock()
                if Config.Autoblock.AutoM1 and (RootPart.Position - part.Position).Magnitude <= Distances.M1 then
                    DoBlock(part, humanoid)
                end
                return
            end
            if _L0Fy6 >= 1 and not (char and char:FindFirstChild("Slowed")) then
                DisconnectConn(_MdDiN)
                DisconnectConn(_tZaOi)
                ReleaseBlock()
            end
        end)
    end

    -- counter tool ready (not on cooldown)
    local function CanCounter(char, humanoid, skip)
        local _uWPWO = HasCounterTool()
        if not Config.Autoblock.AutoCounter or not _uWPWO or skip then
            return true
        end
        local _tRHue = ReadGuiBar()
        if _tRHue then
            local _YdS4U = _tRHue:FindFirstChild("4") or _tRHue:FindFirstChild(4)
            local Base = _YdS4U and _YdS4U:FindFirstChild("Base")
            if Base and Base:FindFirstChild("Cooldown") then
                return true
            end
        end
        local _yu80O = GetCommunicate()
        if _yu80O and _uWPWO then
            _yu80O:FireServer({["IsAutoActivate"] = true, ["Goal"] = "Console Move", ["Tool"] = _uWPWO, ["ToolName"] = _uWPWO.Name})
            return false
        end
        return true
    end

    -- ========================================================================
    -- death counter, effects and part scanning
    -- ========================================================================

    -- post the 'Death Counter!' notification
    local function NotifyDeathCounter(player, char, part)
        if not (player and char and part) then
            return
        end
        ApplyESP(player, char, true)
        ShowNotification({
            ["Title"] = "喵浪",
            ["Description"] = string.format("%s 使用了 <font color=\"%s\"> 死亡计数器! </font>", player.DisplayName, ColorToHex(Config.Visuals.ESP.DeathCounterColor)),
            ["Image"] = GetAvatarThumbnail(player),
            ["Source"] = "Death Counter"
        })
        local _Lym94
        _Lym94 = SafeConnect(part.AncestryChanged, function(_gaaZQ, _pvDtO)
            if not _pvDtO then
                if (Config.Visuals.ESP.DeathCounterESP or Config.Visuals.ESP.SaitamaUltESP) and not Config.Visuals.ESP.Enabled then
                    RemoveESP(char, player, false)
                else
                    ApplyESP(player, char, true)
                end
                DisconnectConn(_Lym94)
            end
        end)
    end
    GameData.effectObjects = setmetatable({}, {["__mode"] = "k"})

    -- per-instance visual filter (NoNewLight / NoSmoke / ...)
    ApplyPartVisuals = function(obj)
        local Name = obj.Name
        if (obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight")) and Config.Visuals.NoNewLight then
            SetProperty(obj, "Enabled", false)
        elseif (SmokeNames[Name] and Config.Visuals.NoSmoke) or (Name == "Clone_Rig" and Config.Visuals.NoGarouC) or
            ((GameData.aura[Name] or Name == "CosmeticAuras") and Config.Visuals.NoAuras) or (GameData.cape[Name] and Config.Visuals.NoCapes) or
            (Name == "Ring" and Config.Visuals.NoRings) then
            task.defer(obj.Destroy, obj)
        elseif Config.Visuals.EffectsColor.Enabled and (obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam")) then
            local Flag7 = false
            if (Character and obj:IsDescendantOf(Character)) or obj:FindFirstAncestor(LocalPlayer.Name) then
                Flag7 = true
            else
                local _ldveg = EffectNames[Character2]
                if _ldveg and _ldveg[Name] then
                    Flag7 = true
                else
                    local BasePart = (obj:IsA("BasePart") and obj) or obj:FindFirstAncestorOfClass("BasePart")
                    if BasePart and RootPart then
                        local Dist = (BasePart.Position - RootPart.Position).Magnitude
                        if Dist <= 25 then
                            local LowerName = Name:lower()
                            if tonumber(Name) or Name:match("^%d+[%-_]%d+") or LowerName:find("trail", 1, true) or LowerName:find("spin", 1, true) or
                                LowerName:find("particle", 1, true) or LowerName:find("water", 1, true) or LowerName:find("hit", 1, true) or
                                LowerName:find("slash", 1, true) or LowerName:find("swing", 1, true) or LowerName:find("punch", 1, true) or
                                LowerName:find("impact", 1, true) or LowerName:find("flash", 1, true) or LowerName:find("line", 1, true) or
                                LowerName:find("real", 1, true) or LowerName:find("air", 1, true) or LowerName:find("blue", 1, true) or LowerName:find("big", 1, true) or
                                LowerName:find("spark", 1, true) or LowerName:find("splash", 1, true) then
                                Flag7 = true
                            end
                        end
                    end
                end
            end
            if Flag7 then
                SetProperty(obj, "Color", ColorSequence.new(Config.Visuals.EffectsColor.Color))
                GameData.effectObjects[obj] = true
            end
        end
    end

    -- recolour every tracked effect object
    local function ApplyEffectsColor()
        if not Config.Visuals.EffectsColor.Enabled then
            return
        end
        local Gradient = ColorSequence.new(Config.Visuals.EffectsColor.Color)
        for Index in pairs(GameData.effectObjects) do
            if Index.Parent then
                SetProperty(Index, "Color", Gradient)
            else
                GameData.effectObjects[Index] = nil
            end
        end
    end

    -- ========================================================================
    -- part scanning, then the Modules feature table
    -- ========================================================================

    -- walk every part of every character, apply/undo visual edits
    local function ProcessAllParts(onlySelf)
        if onlySelf then
            if Character then
                for Index, Value in pairs(Character:GetDescendants()) do
                    ApplyPartVisuals(Value)
                end
            end
            for Index, Value in pairs(Players:GetPlayers()) do
                local Character3 = Value.Character
                if Character3 and Character3 ~= Character then
                    for Index2, Value2 in pairs(Character3:GetDescendants()) do
                        ApplyPartVisuals(Value2)
                    end
                end
            end
            if MapRefs.Thrown then
                for Index, Value in pairs(MapRefs.Thrown:GetDescendants()) do
                    ApplyPartVisuals(Value)
                end
            end
        end
    end

    -- part/effect added on a character -> death counter, auto block, rage
    Modules.OnCombatEvent = function(char)
        if not char then
            return
        end
        if isrbxactive and not isrbxactive() then
            return
        end
        local Name = char.Name
        local Model = char:FindFirstAncestorWhichIsA("Model")
        if not Model and char.Parent then
            Model = char.Parent:FindFirstAncestorWhichIsA("Model")
        end
        if not Model then
            return
        end
        local Player = Players:FindFirstChild(Model.Name)
        local IsSelf = (Model == Character) or (Player and Player == LocalPlayer)
        ApplyPartVisuals(char)
        if not IsSelf and Model then
            local RootPart2 = Model:FindFirstChild("HumanoidRootPart")
            local Humanoid2 = Model:FindFirstChildOfClass("Humanoid") or Model:FindFirstChild("Humanoid")
            if not Humanoid2 or not RootPart2 or not RootPart or not Humanoid or Humanoid.Health <= 0 or Humanoid2.Health <= 0 then
                return
            end
            if Name == "Counter" and Player then
                NotifyDeathCounter(Player, Model, char)
            elseif Config.Autoblock.Enabled and not (Config.Misc.FriendCheck and Player and IsFriend(Player, false)) then
                local Dist = (RootPart.Position - RootPart2.Position).Magnitude
                local IsM1ing = (Name == "M1ing")
                local IsInterruptMove = GameData.interruptMoves[Name]
                local IsBarrageMove = GameData.barrageMoves[Name]
                local DashPredict = Config.Autoblock.DashPredict and Dist <= Distances.FarDash
                if not (IsM1ing or IsInterruptMove or IsBarrageMove or DashPredict) then
                    return
                end
                local _pIfT9 = (Name == "dodgevelocity" or Name == "InDash" or Name == "SideDash")
                local InM1Range = Dist <= Distances.M1
                local _zCIA_ = Dist <= Distances.MovingM1 and IsMovingTowardMe(RootPart2)
                local _wxUps = DashPredict and (_pIfT9 or IsPlayingAnim(AnimIds.lsideDash, Humanoid2) or IsPlayingAnim(AnimIds.rsideDash, Humanoid2))
                local Flag7 = false
                if IsM1ing then
                    Flag7 = InM1Range or _zCIA_ or _wxUps
                elseif IsBarrageMove then
                    Flag7 = Dist <= Distances.Barrage
                elseif IsInterruptMove then
                    Flag7 = Dist <= Distances.MovingM1
                elseif _wxUps then
                    Flag7 = true
                else
                    Flag7 = InM1Range or _zCIA_ or _wxUps
                end
                if Flag7 then
                    if IsActionable(Character, GameData.ignoreLocal) and IsActionable(Model, GameData.ignoreEnemy) then
                        if (IsM1ing or IsInterruptMove or IsBarrageMove or _wxUps) then
                            local _Sac2K = CanCounter(RootPart2, Humanoid2, _zCIA_)
                            if _Sac2K then
                                if IsM1ing then
                                    OnM1Detected(RootPart2, Humanoid2, _wxUps)
                                elseif IsInterruptMove then
                                    DoBlock(RootPart2, Humanoid2)
                                elseif IsBarrageMove then
                                    OnBarrageDetected(RootPart2, Humanoid2, Model, _wxUps)
                                elseif _wxUps then
                                    BlockWithRotation(0.35, RootPart2, Humanoid2)
                                end
                            end
                        end
                    end
                end
            end
        elseif IsSelf then
            if (Name == "Freeze" and Config.Rage.NoStun) or (Name == "Slowed" and Config.Rage.NoSlow) then
                task.defer(char.Destroy, char)
            elseif Config.Rage.NoSideDashCooldown and (Name == "UsedDash" or Name == "InDash" or Name == "DashCooldown" or Name == "SideDashCooldown") then
                task.defer(char.Destroy, char)
            elseif Name == "moveme" and Config.Rage.CustomFrontDash.Enabled and not Config.Rage.CustomFrontDash.OnlyOnKeybind and
                Config.Rage.CustomFrontDash.Distance > 1 then
                ApplySpeedBoost(GetPingSplit(Config.Rage.CustomFrontDash.Distance)[1], 0.05)
            elseif Name == "dodgevelocity" and Config.Rage.CustomSideDash.Distance > 1 and Config.Rage.CustomSideDash.Enabled and
                not Config.Rage.CustomSideDash.OnlyOnKeybind then
                ApplySpeedBoost(GetPingSplit(Config.Rage.CustomSideDash.Distance)[1], 0.05)
            end
        end
    end

    -- '<player> used <fighter> Ult!' toast
    Modules.NotifyUlt = function(_wZRJQ, char, player)
        if _wZRJQ == "Ulted" then
            if char:GetAttribute(_wZRJQ) then
                local Character3 = char:GetAttribute("Character")
                ShowNotification({
                    ["Title"] = "喵浪",
                    ["Description"] = string.format("%s 使用了 <font color=\"%s\">%s ULT!</font>", player.DisplayName, ColorToHex(GetESPColor(player, char)), TechToFighter[Character3] or tostring(Character3 or "")),
                    ["Image"] = GetAvatarThumbnail(player),
                    ["Source"] = "Ult"
                })
                if Character3 == "Bald" then
                    ApplyESP(player, char, true)
                else
                    ApplyESP(player, char)
                end
            elseif not Config.Visuals.ESP.Enabled and not char:FindFirstChild("Counter") then
                RemoveESP(char, player, false)
            else
                ApplyESP(player, char)
            end
        end
    end

    -- drop every connection tracked for one player
    Modules.ClearPlayerConnections = function(char)
        DisconnectAll(Tbl2[char])
        DisconnectAll(Tbl3[char])
        Tbl2[char] = {}
        Tbl3[char] = {}
        local Character3 = char.Character
        if not Character3 then
            Character3 = MapRefs.Live:FindFirstChild(char.Name)
        end
        ConnectTracked(Tbl2[char], char, "CharacterAdded", function(_ERCy9)
            ConnectTracked(Tbl3[char], _ERCy9, "DescendantAdded", Modules.OnCombatEvent)
            if char == LocalPlayer then
                return
            end
            ApplyESP(char, _ERCy9)
            ConnectTracked(Tbl3[char], _ERCy9, "AttributeChanged", function(_FWVpz) Modules.NotifyUlt(_FWVpz, _ERCy9, char) end)
        end)
        if char ~= LocalPlayer then
            ConnectTracked(Tbl2[char], char, "AttributeChanged", function(_SocAd)
                local Character4 = char.Character
                if _SocAd == "Ultimate" and Character4 then
                    ApplyESP(char, Character4)
                end
            end)
            if not Tbl6[char.Name] then
                Tbl6[char.Name] = "Neutral"
            end
            task.spawn(MarkFriendState, char)
            if Character3 then
                ApplyESP(char, Character3)
                ConnectTracked(Tbl3[char], Character3, "DescendantAdded", Modules.OnCombatEvent)
                ConnectTracked(Tbl3[char], Character3, "AttributeChanged", function(_kQZhn) Modules.NotifyUlt(_kQZhn, Character3, char) end)
            end
        elseif Character3 then
            ConnectTracked(Tbl3[char], Character3, "DescendantAdded", Modules.OnCombatEvent)
        end
        ConnectTracked(Tbl2[char], char, "CharacterRemoving", function(_xh7ey) if Tbl3[char] then DisconnectAll(Tbl3[char]) end end)
    end

    -- Config['A.B.C'] = value
    Modules.SetConfigPath = function(_beDfr, _oMugN)
        if not _beDfr then
            return
        end
        local _BvhF6 = Config
        for Index in string.gmatch(_beDfr, "[^%.]+") do
            if _BvhF6[Index] == nil then
                return
            end
            if Index ~= _beDfr:match("[^%.]+$") then
                _BvhF6 = _BvhF6[Index]
            else
                _BvhF6[Index] = _oMugN
            end
        end
    end

    -- re-apply whatever a setting affects
    Modules.OnConfigChanged = function(_gBdST, _FUqSa, _SDd9E)
        Modules.SetConfigPath(_gBdST, _SDd9E)
        if _FUqSa == "ESP" or _FUqSa == "NoBillboards" or _FUqSa == "BoxesESP" or _FUqSa == "HighlightESP" then
            RefreshPlayerESP()
        elseif _FUqSa == "Custom Ultbar Color" or _FUqSa == "Custom Ultbar Text" then
            task.spawn(pcall, ReadMagicHealthBar)
        elseif _FUqSa == "NoGShadows" then
            local _XgzmT = OriginalValue(Lighting, "GlobalShadows")
            Lighting.GlobalShadows = not _SDd9E and _XgzmT
        elseif _FUqSa == "Headless" then
            if _SDd9E then
                Tbl9.set(1)
                Tbl9.start()
            else
                Tbl9.stop()
                Tbl9.set(0)
            end
            if Config.Visuals.SelfChams.Enabled then
                ApplySelfChams()
            end
        elseif _FUqSa == "Korblox" then
            ApplyKorblox(_SDd9E)
        elseif _FUqSa == "SelfChams" then
            ApplySelfChams()
        elseif _FUqSa == "Atmosphere" then
            SetAtmosphere(_SDd9E)
        elseif _FUqSa == "MotionBlur" then
            BlurState.set(_SDd9E)
        else
            ProcessAllParts(_SDd9E)
        end
    end

    -- re-run the visual passes
    Modules.RefreshVisuals = function(key)
        TapKeyQuick(key)
        WaitShort()
        PressKey(S)
        TapKey(Q)
        WaitShort(0.1)
        ReleaseKey(S)
    end
    do

    -- ========================================================================
    -- UI construction -- library, tabs, sections and every config control
    -- ========================================================================

        Modules.Lib = Lib:new({["name"] = "喵浪 " .. _cpTDH, ["accent"] = Color3.fromRGB(142, 187, 255), ["textsize"] = 13, ["discord"] = _DTbHC})
        Modules.Pages ={
            ["Combat"] = Modules.Lib:page({["name"] = "战斗", ["pointer"] = "Combat Tab"}),
            ["Macro"] = Modules.Lib:page({["name"] = "技术", ["pointer"] = "Macro Tab"}),
            ["Visual"] = Modules.Lib:page({["name"] = "视觉", ["pointer"] = "Visual Tab"}),
            ["Rage"] = Modules.Lib:page({["name"] = "剥削", ["pointer"] = "Rage Tab"}),
            ["Notifications"] = Modules.Lib:page({["name"] = "通知", ["pointer"] = "Notification Tab"}),
            ["Misc"] = Modules.Lib:page({["name"] = "其他", ["pointer"] = "Misc Tab"})
        }
        Modules.UI ={
            ["AutoBlock"] = Modules.Pages.Combat:section({["name"] = "自动格挡", ["side"] = "left", ["size"] = 253, ["pointer"] = "Auto Block Section"}),
            ["MiscCombat"] = Modules.Pages.Combat:section({["name"] = "其他", ["side"] = "left", ["size"] = 325, ["pointer"] = "Misc Combat Section"}),
            ["AutoTech"] = Modules.Pages.Combat:section({["name"] = "自动 Tech", ["side"] = "right", ["size"] = 189, ["pointer"] = "Auto Tech Section"}),
            ["TechSettings"] = Modules.Pages.Combat:section({["name"] = "自动 Tech 设置", ["side"] = "right", ["size"] = 235, ["pointer"] = "Loop Dash v2 Section"}),
            ["CustomDash"] = Modules.Pages.Combat:section({["name"] = "Custom Dash", ["side"] = "right", ["size"] = 350, ["pointer"] = "Custom Dash Section"}),
            ["CustomDashv2"] = Modules.Pages.Combat:section({["name"] = "Custom Dash v2", ["side"] = "right", ["size"] = 415, ["pointer"] = "Custom Dash v2 Section"}),
            ["TrueDownSlam"] = Modules.Pages.Combat:section({["name"] = "追踪下踢", ["side"] = "left", ["size"] = 70, ["pointer"] = "TDS Section"}),
            ["LethalMain"] = Modules.Pages.Combat:section({["name"] = "自动 Lethal", ["side"] = "left", ["size"] = 109, ["pointer"] = "Auto Lethal Section"}),
            ["LethalTiming"] = Modules.Pages.Combat:section({["name"] = "Lethal 设置", ["side"] = "left", ["size"] = 163, ["pointer"] = "Auto Lethal Settings Section"}),
            ["TrueM1Reset"] = Modules.Pages.Macro:section({["name"] = "M1 重置", ["side"] = "left", ["size"] = 69, ["pointer"] = "m1 Reset Section"}),
            ["EmoteDash"] = Modules.Pages.Macro:section({["name"] = "表情侧闪", ["side"] = "left", ["size"] = 149, ["pointer"] = "EmoteDash Section"}),
            ["BackdashCancel"] = Modules.Pages.Macro:section({["name"] = "后空翻消除", ["side"] = "left", ["size"] = 195, ["pointer"] = "Backdash Section"}),
            ["Tech"] = Modules.Pages.Macro:section({["name"] = "额外Tech", ["side"] = "right", ["size"] = 191, ["pointer"] = "Tech Section"}),
            ["VisualMain"] = Modules.Pages.Visual:section({["name"] = "自定义视角", ["side"] = "left", ["size"] = 330, ["pointer"] = "Visuals Main Section"}),
            ["VisualUlt"] = Modules.Pages.Visual:section({["name"] = "自定义ULT栏", ["side"] = "right", ["size"] = 127, ["pointer"] = "Visuals Ult Section"}),
            ["VisualColor"] = Modules.Pages.Visual:section({["name"] = "自定义特效", ["side"] = "left", ["size"] = 67, ["pointer"] = "Visuals Color Section"}),
            ["VisualESP"] = Modules.Pages.Visual:section({["name"] = "ESP", ["side"] = "right", ["size"] = 413, ["pointer"] = "Visuals ESP Section"}),
            ["VisualChar"] = Modules.Pages.Visual:section({["name"] = "额外", ["side"] = "left", ["size"] = 210, ["pointer"] = "Visuals Character Section"}),
            ["VisualAtmosphere"] = Modules.Pages.Visual:section({["name"] = "自定义气场", ["side"] = "right", ["size"] = 183, ["pointer"] = "Visuals Atmosphere Section"}),
            ["VisualSky"] = Modules.Pages.Visual:section({["name"] = "自定义天空", ["side"] = "left", ["size"] = 157, ["pointer"] = "Visuals Sky Section"}),
            ["Rage"] = Modules.Pages.Rage:section({["name"] = "开关", ["side"] = "right", ["size"] = 107, ["pointer"] = "Rage Section"}),
            ["Fling"] = Modules.Pages.Rage:section({["name"] = "甩飞", ["side"] = "right", ["size"] = 132, ["pointer"] = "Fling Section"}),
            ["Front"] = Modules.Pages.Rage:section({["name"] = "追踪冲刺", ["side"] = "left", ["size"] = 120, ["pointer"] = "Front Dash Section"}),
            ["Side"] = Modules.Pages.Rage:section({["name"] = "追踪侧闪", ["side"] = "left", ["size"] = 265, ["pointer"] = "Side Dash Section"}),
            ["Notifs"] = Modules.Pages.Notifications:section({["name"] = "主要", ["side"] = "left", ["size"] = 127, ["pointer"] = "Notifications Section"}),
            ["Misc"] = Modules.Pages.Misc:section({["name"] = "其他", ["side"] = "left", ["size"] = 322, ["pointer"] = "Misc Section"}),
            ["Config"] = Modules.Pages.Misc:section({["name"] = "配置", ["side"] = "right", ["size"] = 254, ["pointer"] = "Config Section"}),
            ["PingSpoof"] = Modules.Pages.Misc:section({["name"] = "排行榜ping自定义", ["side"] = "right", ["size"] = 143, ["pointer"] = "Ping Spoofer Section"}),
            ["DeviceSpoof"] = Modules.Pages.Misc:section({["name"] = "排行榜设备自定义", ["side"] = "right", ["size"] = 147, ["pointer"] = "Device Spoofer Section"})
        }
        Modules.UI.Config:configloader({["folder"] = "KittyWare"})
        Modules.IconSpoof = {["icon"] = nil, ["folder"] = "KittyWare/icons", ["watching"] = false}

        -- true when a custom icon file is loaded and selected
        Modules.IconSpoof.custom = function()
            return Config.DeviceSpoof.Enabled and Config.DeviceSpoof.Device == "Custom Icon" and Modules.IconSpoof.icon ~= nil
        end

        -- the player's real touch / gamepad flags
        Modules.IconSpoof.real = function()
            return UserInputService.TouchEnabled, UserInputService.GamepadEnabled
        end

        -- the (mobile, console) pair to spoof
        Modules.IconSpoof.flags = function()
            local Device = Config.DeviceSpoof.Device
            if Device == "Custom Icon" then
                return Modules.IconSpoof.real()
            end
            return Device == "Mobile", Device == "Console"
        end

        -- the platform the server currently thinks we are
        Modules.IconSpoof.shown = function()
            if LocalPlayer:GetAttribute("Console") then
                return "Console"
            end
            if LocalPlayer:GetAttribute("Mobile") then
                return "Mobile"
            end
            return "PC"
        end

        -- FireServer Platform mobile / console
        Modules.IconSpoof.send = function(_tLrQq, _SjtwfD)
            local _XIWc9ET = Communicate
            if not (_XIWc9ET and _XIWc9ET.Parent) then
                return
            end
            pcall(function() _XIWc9ET:FireServer({["Goal"] = "Platform", ["mobile"] = _tLrQq}) end)
            pcall(function() _XIWc9ET:FireServer({["Goal"] = "Platform", ["console"] = _SjtwfD}) end)
        end

        -- apply the spoofed platform, re-sending until it sticks
        Modules.IconSpoof.apply = function()
            local _k5DLz5Gq, _yhMNeNZe = Modules.IconSpoof.flags()
            Modules.IconSpoof.send(_k5DLz5Gq, _yhMNeNZe)
            local Device = Config.DeviceSpoof.Device
            if Device == "Custom Icon" then
                return
            end
            task.delay(0.7, function()
                if IsUnloaded or not Config.DeviceSpoof.Enabled or Config.DeviceSpoof.Device ~= Device then
                    return
                end
                if Modules.IconSpoof.shown() == Device then
                    return
                end
                local _kwkuyl = Communicate
                if _kwkuyl and _kwkuyl.Parent then
                    for Index, Value in ipairs({" Platform ", "SetPlatform"}) do
                        pcall(function() _kwkuyl:FireServer({["Goal"] = Value, ["mobile"] = _k5DLz5Gq}) end)
                    end
                end
                task.wait(0.7)
                if IsUnloaded or not Config.DeviceSpoof.Enabled or Config.DeviceSpoof.Device ~= Device then
                    return
                end
                if Modules.IconSpoof.shown() ~= Device then
                    ShowNotification({
                        ["Title"] = "KittyWare",
                        ["Description"] = "服务器保留了您的旧设备 (" .. Modules.IconSpoof.shown() .. "). 它可能只在每次加入、重新加入并在开启此功能前选择设备时允许更改一次"
                    })
                end
            end)
        end

        -- put the real platform back
        Modules.IconSpoof.restore = function()
            Modules.IconSpoof.send(Modules.IconSpoof.real())
        end

        -- resolve the icon image for a platform
        Modules.IconSpoof.resolveIcon = function(_nxfO0)
            _nxfO0 = tostring(_nxfO0 or ""):match("^%s*(.-)%s*$")
            if _nxfO0 == "" then
                return ({})[1]
            end
            if _nxfO0:match("^%d+$") then
                return "rbxassetid://" .. _nxfO0
            end
            if _nxfO0:match("^rbxassetid://") or _nxfO0:match("^rbxasset://") then
                return _nxfO0
            end
            if not (getcustomasset and isfile and writefile and readfile) then
                return ({})[1]
            end
            if makefolder and isfolder and not isfolder(Modules.IconSpoof.folder) then
                pcall(makefolder, "KittyWare")
                pcall(makefolder, Modules.IconSpoof.folder)
            end
            local _gVtHCp
            if _nxfO0:match("^https?://") then
                _gVtHCp = Modules.IconSpoof.folder .. "/" .. _nxfO0:gsub("[^%w]", ""):sub(-40) .. ".png"
                if not isfile(_gVtHCp) then
                    local _ViXGeCA = pcall(function() writefile(_gVtHCp, game:HttpGet(_nxfO0)) end)
                    if not _ViXGeCA then
                        return ({})[1]
                    end
                end
            else
                _gVtHCp = Modules.IconSpoof.folder .. "/" .. _nxfO0
                if not isfile(_gVtHCp) then
                    return ({})[1]
                end
            end
            local Ok, Result = pcall(getcustomasset, _gVtHCp)
            return Ok and Result or ({})[1]
        end

        -- is this ImageLabel the local player's
        Modules.IconSpoof.isMine = function(char)
            local PlayerHeader = char:FindFirstChild("PlayerHeader", true)
            if not PlayerHeader then
                return false
            end
            local DisplayName = PlayerHeader:FindFirstChild("DisplayName", true)
            if DisplayName and DisplayName:IsA("TextLabel") and DisplayName.Text:sub(1, #LocalPlayer.DisplayName) == LocalPlayer.DisplayName then
                return true
            end
            local AvatarImage = PlayerHeader:FindFirstChild("AvatarImage", true)
            return AvatarImage ~= nil and (AvatarImage:IsA("ImageLabel") or AvatarImage:IsA("ImageButton")) and
                tostring(AvatarImage.Image):find(tostring(LocalPlayer.UserId), 1, true) ~= nil
        end

        -- swap an ImageLabel to the spoofed icon
        Modules.ApplySpoofedIcon = function(gui)
            if Modules.IconSpoof.custom() and gui.Image ~= Modules.IconSpoof.icon then
                gui.Image = Modules.IconSpoof.icon
            end
        end

        -- paint one ImageLabel
        Modules.IconSpoof.paint = function(char)
            if not Modules.IconSpoof.custom() then
                return
            end
            local DeviceIcon = char:FindFirstChild("DeviceIcon", true)
            if not (DeviceIcon and DeviceIcon:IsA("ImageLabel") and Modules.IconSpoof.isMine(char)) then
                return
            end
            Modules.ApplySpoofedIcon(DeviceIcon)
            SafeConnect(DeviceIcon:GetPropertyChangedSignal("Image"), function() Modules.ApplySpoofedIcon(DeviceIcon) end)
        end

        -- repaint every known icon label
        Modules.IconSpoof.repaint = function()
            for Index, Value in ipairs(PlayerGui:GetDescendants()) do
                if Value.Name == "ActiveDropdown" then
                    Modules.IconSpoof.paint(Value)
                end
            end
        end

        -- hook new labels as they appear
        Modules.IconSpoof.watch = function(_GzDh4)
            if _GzDh4 and not Modules.IconSpoof.watching then
                Modules.IconSpoof.watching = SafeConnect(PlayerGui.DescendantAdded, function(_vtThH)
                    if _vtThH.Name == "ActiveDropdown" then
                        task.defer(Modules.IconSpoof.paint, _vtThH)
                    end
                end)
            elseif not _GzDh4 and Modules.IconSpoof.watching then
                DisconnectConn(Modules.IconSpoof.watching)
                Modules.IconSpoof.watching = false
            end
        end

        -- load / set the custom icon file
        Modules.IconSpoof.setIcon = function(_cD5Pn)
            task.spawn( function()
                Modules.IconSpoof.icon = Modules.IconSpoof.resolveIcon(_cD5Pn)
                if _cD5Pn ~= "" and not Modules.IconSpoof.icon then
                    ShowNotification({["Title"] = "KittyWare", ["Description"] = "couldn't load that icon (asset id, https link to a png, or a file in KittyWare/icons)"})
                end
                if Modules.IconSpoof.custom() then
                    Modules.IconSpoof.repaint()
                end
            end)
        end
        Modules.PingSpoof = {["hooked"] = false, ["thread"] = false}

        -- the spoofed ping value to report
        Modules.PingSpoof.value = function()
            local PingSpoof = Config.PingSpoof
            return math.clamp(PingSpoof.Ping + math.random(-PingSpoof.Jitter, PingSpoof.Jitter), 0, 5000)
        end
        Modules.InputState = {["m1Down"] = false, ["gamepadDown"] = false, ["activeTouches"] = {}, ["punchBtnHeld"] = false}
        SafeConnect(UserInputService.InputBegan, function(input)
            local UserInputType = input.UserInputType
            if UserInputType == Enum.UserInputType.MouseButton1 then
                Modules.InputState.m1Down = true
            elseif UserInputType == Enum.UserInputType.Touch then
                Modules.InputState.activeTouches[input] = true
            elseif input.KeyCode == Enum.KeyCode.ButtonR2 or input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.ButtonX then
                Modules.InputState.gamepadDown = true
            end
        end)
        SafeConnect(UserInputService.InputEnded, function(input)
            local UserInputType = input.UserInputType
            if UserInputType == Enum.UserInputType.MouseButton1 then
                Modules.InputState.m1Down = false
            elseif UserInputType == Enum.UserInputType.Touch then
                Modules.InputState.activeTouches[input] = nil
            elseif input.KeyCode == Enum.KeyCode.ButtonR2 or input.KeyCode == Enum.KeyCode.ButtonB or input.KeyCode == Enum.KeyCode.ButtonX then
                Modules.InputState.gamepadDown = false
            end
        end)
        SafeConnect(UserInputService.TouchStarted, function(_gCaag) Modules.InputState.activeTouches[_gCaag] = true end)
        SafeConnect(UserInputService.TouchEnded, function(_bUio7) Modules.InputState.activeTouches[_bUio7] = nil end)

        -- m1 / gamepad / touch / on-screen punch button
        Modules.IsPunchHeld = function()
            if Modules.InputState.m1Down or Modules.InputState.gamepadDown or next(Modules.InputState.activeTouches) ~= nil or
                Modules.InputState.punchBtnHeld then
                return true
            end
            local Ok, Result = pcall(function() return UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) end)
            if Ok and Result then
                return true
            end
            local Ok2, Result2 = pcall(function() return UserInputService:GetTouches() end)
            if Ok2 and #Result2 > 0 then
                return true
            end
            for Index, Value in ipairs({Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX}) do
                local Ok3, Result3 = pcall(function() return UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Value) end)
                if Ok3 and Result3 then
                    return true
                end
            end
            local Ok3, Result3 = pcall( function()
                for Index, Value in ipairs(PlayerGui:GetChildren()) do
                    local PunchButton = Value:FindFirstChild("PunchButton", true)
                    if PunchButton and PunchButton:IsA("ImageButton") and tostring(PunchButton.Image):find("12253807149") then
                        return true
                    end
                end
                return false
            end)
            if Ok3 and Result3 then
                return true
            end
            return false
        end

        -- install the Stats / ping patch
        Modules.PingSpoof.install = function()
            if Modules.PingSpoof.hooked then
                return true
            end
            if not (hookmetamethod and newcclosure and getnamecallmethod and checkcaller) then
                return false
            end
            Modules.PingSpoof.hooked = true
            local _Av3hB
            _Av3hB = hookmetamethod(game, "__namecall", newcclosure( function(inst, ...)
                if not (Config.PingSpoof.Enabled or Config.DeviceSpoof.Enabled) or IsUnloaded then
                    return _Av3hB(inst, ...)
                end
                if checkcaller() then
                    return _Av3hB(inst, ...)
                end
                if getnamecallmethod() ~= "FireServer" then
                    return _Av3hB(inst, ...)
                end
                if typeof(inst) ~= "Instance" or inst.ClassName ~= "RemoteEvent" or inst.Name ~= "Communicate" then
                    return _Av3hB(inst, ...)
                end
                local _WspHX = ...
                if type(_WspHX) ~= "table" then
                    return _Av3hB(inst, ...)
                end
                local Goal = _WspHX.Goal
                local Copy
                if Goal == "ReportPing" and Config.PingSpoof.Enabled then
                    Copy = table.clone(_WspHX)
                    Copy.ms = Modules.PingSpoof.value()
                elseif Config.DeviceSpoof.Enabled and (Goal == "Platform" or Goal == " Platform " or Goal == "SetPlatform") then
                    local _NCLQ1, _amAq0 = Modules.IconSpoof.flags()
                    Copy = table.clone(_WspHX)
                    if Copy.mobile ~= nil then
                        Copy.mobile = _NCLQ1
                    end
                    if Copy.console ~= nil then
                        Copy.console = _amAq0
                    end
                elseif Config.DeviceSpoof.Enabled and Config.DeviceSpoof.Device ~= "Custom Icon" and (Goal == "LeftClick" or Goal == "LeftClickRelease") then
                    local _jl9eX, _wOuhB = Modules.IconSpoof.flags()
                    local _R9wJS = _jl9eX or _wOuhB
                    local TouchEnabled = (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled)
                    if TouchEnabled then
                        if _WspHX.Mobile ~= true then
                            return
                        end
                        Copy = table.clone(_WspHX)
                        if not _R9wJS then
                            Copy.Mobile = nil
                        else
                            Copy.Mobile = true
                        end
                    elseif _R9wJS then
                        Copy = table.clone(_WspHX)
                        Copy.Mobile = true
                        if Goal == "LeftClick" and Config.DeviceSpoof.TapClicks then
                            task.delay(0.06, function()
                                if not Config.DeviceSpoof.TapClicks then
                                    return
                                end
                                if Modules.IsPunchHeld() then
                                    return
                                end
                                pcall(function() inst:FireServer({["Goal"] = "LeftClickRelease", ["Mobile"] = true}) end)
                            end)
                        end
                    end
                end
                if Copy then
                    local _nXUHgYm, _AlgJtUCD = {...}, select("#", ...)
                    _nXUHgYm[1] = Copy
                    return _Av3hB(inst, table.unpack(_nXUHgYm, 1, _AlgJtUCD))
                end
                return _Av3hB(inst, ...)
            end))
            return true
        end

        -- keep the spoofed value applied
        Modules.PingSpoof.loop = function()
            if Modules.PingSpoof.thread then
                return
            end
            Modules.PingSpoof.thread = task.spawn( function()
                while Config.PingSpoof.Enabled and not IsUnloaded do
                    local _JENLv = Communicate
                    if _JENLv and _JENLv.Parent then
                        pcall(function() _JENLv:FireServer({["Goal"] = "ReportPing", ["ms"] = Modules.PingSpoof.value()}) end)
                    end
                    task.wait(Config.PingSpoof.Interval)
                end
                Modules.PingSpoof.thread = false
            end)
        end
        Modules.UI.LethalMain:toggle({["name"] = "启用", ["def"] = false, ["pointer"] = "Auto Lethal Enabled", ["callback"] = function(enabled)
            Config.AutoLethal.Enabled = enabled
        end})
        Modules.UI.LethalMain:keybind({["name"] = "Instant Lethal 快捷键", ["def"] = nil, ["pointer"] = "Auto Lethal KeyBind", ["callback"] = function(key)
            AutoLethalModule.fire()
        end})
        Modules.UI.LethalMain:toggle({["name"] = "高亮显示目标", ["def"] = true, ["pointer"] = "Auto Lethal Highlight", ["callback"] = function(enabled)
            Config.AutoLethal.Highlight = enabled
        end})
        Modules.UI.LethalMain:colorpicker({
            ["name"] = "高亮颜色",
            ["cpname"] = "",
            ["def"] = Config.AutoLethal.HighlightColor,
            ["pointer"] = "自动Lethal颜色",
            ["callback"] = function(color)
                Config.AutoLethal.HighlightColor = color
            end})
        Modules.UI.LethalTiming:slider({
            ["name"] = "Lethal 精准度",
            ["def"] = 35,
            ["max"] = 100,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = " Lethal ",
            ["callback"] = function(value)
                Config.AutoLethal.Precision = value / 100
            end})
        Modules.UI.LethalTiming:slider({
            ["name"] = "Lethal 第一次转向角度",
            ["def"] = 0,
            ["max"] = 360,
            ["min"] = -360,
            ["rounding"] = true,
            ["pointer"] = " Lethal ",
            ["callback"] = function(value)
                Config.AutoLethal.FirstFlickAngle = value
            end})
        Modules.UI.LethalTiming:slider({
            ["name"] = "Lethal 延时",
            ["def"] = 4,
            ["max"] = 20,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = " Lethal ",
            ["callback"] = function(value)
                Config.AutoLethal.SecondFlick = value / 100
            end})
        Modules.UI.LethalTiming:toggle({["name"] = "Lethal 跳跃", ["def"] = true, ["pointer"] = "Auto Lethal Jump", ["callback"] = function(enabled)
            Config.AutoLethal.Jump = enabled
        end})
        Modules.UI.LethalTiming:toggle({
            ["name"] = "Lethal 旋转视角",
            ["def"] = false,
            ["pointer"] = " Lethal ",
            ["tooltip"] = "镜头会与你一同转动，而不仅仅是你的角色",
            ["callback"] = function(enabled)
                Config.AutoLethal.RotateCam = enabled
            end})
        Modules.UI.PingSpoof:toggle({
            ["name"] = "启用",
            ["def"] = false,
            ["pointer"] = "Ping s",
            ["tooltip"] = "改变其他队员在你的个人资料卡/排行榜上看到的ping值。更新游戏的下一次ping报告（在5秒内）",
            ["callback"] = function(enabled)
                if enabled and not Modules.PingSpoof.install() then
                    Config.PingSpoof.Enabled = false
                    ShowNotification({["Title"] = "喵浪", ["Description"] = "你的执行者没有 hook metamethod，假ping更改无法运行"})
                    return
                end
                Config.PingSpoof.Enabled = enabled
                if enabled then
                    Modules.PingSpoof.loop()
                end
            end})
        Modules.UI.PingSpoof:slider({
            ["name"] = "Ping",
            ["def"] = Config.PingSpoof.Ping,
            ["max"] = 5000,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Ping  Ping",
            ["tooltip"] = "十分黑客",
            ["callback"] = function(value)
                Config.PingSpoof.Ping = value
            end})
        Modules.UI.PingSpoof:slider({
            ["name"] = "波动",
            ["def"] = Config.PingSpoof.Jitter,
            ["max"] = 50,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Ping Spoofer Jitter",
            ["tooltip"] = "每份报告都有随机的±毫秒误差，因此不会只依赖一个数字",
            ["callback"] = function(value)
                Config.PingSpoof.Jitter = value
            end})
        Modules.UI.PingSpoof:slider({
            ["name"] = "报告率 (x0.1s)",
            ["def"] = math.floor(Config.PingSpoof.Interval * 10),
            ["max"] = 50,
            ["min"] = 2,
            ["rounding"] = true,
            ["pointer"] = "Ping Spoofer Rate",
            ["tooltip"] = "虚假 Ping 发送的频率。10 = 每 1 秒，2 = 每 0.2 秒（游戏本身仅每 5 秒报告一次）",
            ["callback"] = function(value)
                Config.PingSpoof.Interval = value / 10
            end})
        Modules.UI.DeviceSpoof:toggle({
            ["name"] = "启用",
            ["def"] = false,
            ["pointer"] = "Device Spoofer Enabled",
            ["tooltip"] = "更改其他队员在你的个人资料卡/排行榜上看到的设备图标",
            ["callback"] = function(enabled)
                if enabled and not Modules.PingSpoof.install() then
                    Config.DeviceSpoof.Enabled = false
                    ShowNotification({["Title"] = "喵浪", ["Description"] = "你的执行器没有 hookmetamethod, 设备选择器不可运行"})
                    return
                end
                Config.DeviceSpoof.Enabled = enabled
                Modules.IconSpoof.watch(enabled and Config.DeviceSpoof.Device == "Custom Icon")
                if enabled then
                    Modules.IconSpoof.apply()
                    Modules.IconSpoof.repaint()
                else
                    Modules.IconSpoof.restore()
                end
            end})
        Modules.UI.DeviceSpoof:toggle({
            ["name"] = "虚拟长按屏幕",
            ["def"] = Config.DeviceSpoof.TapClicks,
            ["pointer"] = "Device Spoofer Tap Clicks",
            ["tooltip"] = "适用于移动设备/主机：每次点击后立即发送松开指令，因此不会持续自动点击。如果您希望像正常情况一样按住点击，请关闭此功能",
            ["callback"] = function(enabled)
                Config.DeviceSpoof.TapClicks = enabled
            end})
        Modules.UI.DeviceSpoof:dropdown({
            ["name"] = "选择要更改的设备",
            ["def"] = Config.DeviceSpoof.Device,
            ["max"] = 4,
            ["options"] = {"PC", "Mobile", "Console", "Custom Icon"},
            ["pointer"] = "Device Spoofer Device",
            ["callback"] = function(option)
                Config.DeviceSpoof.Device = option
                if Config.DeviceSpoof.Enabled then
                    Modules.IconSpoof.watch(option == "Custom Icon")
                    Modules.IconSpoof.apply()
                    Modules.IconSpoof.repaint()
                end
            end})
        Modules.UI.DeviceSpoof:textbox({
            ["name"] = "自定义图标",
            ["def"] = "",
            ["placeholder"] = "id, https link or file",
            ["pointer"] = "Device Spoofer Icon",
            ["tooltip"] = "当设备使用自定义图标时。资源ID（123456）、指向PNG文件的直接HTTPS链接（仅下载一次），或您放置在workspace/KittyWare/icons中的文件。只有您能看到它，其他队员的屏幕会显示真实的图标",
            ["callback"] = function(text)
                Config.DeviceSpoof.Icon = text
                Modules.IconSpoof.setIcon(text)
            end})
        Modules.IsMobile = (Modules.Lib and Modules.Lib.isMobile ~= nil and Modules.Lib.isMobile) or
            (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) or
            (CurrentCamera.ViewportSize.X < 900 and UserInputService.TouchEnabled)

        -- lower settings when on a phone
        Modules.OptimizeMobile = function()
            if Modules.Lib and Modules.Lib.optimizemobile then
                Modules.Lib:optimizemobile(true)
            end
        end

        -- show or hide the mobile punch button
        Modules.ToggleMobileButton = function(_us_RA)
            if Modules.Lib and Modules.Lib.togglemobilebutton then
                Modules.Lib:togglemobilebutton(_us_RA)
            end
        end
        if Modules.IsMobile then
            task.defer(function() Modules.OptimizeMobile(); Modules.ToggleMobileButton(true) end)
        end
        Modules.UI.AutoBlockToggle = Modules.UI.AutoBlock:toggle({
            ["name"] = "启用",
            ["def"] = Config.Autoblock.Enabled,
            ["pointer"] = "Auto Block Toggle",
            ["callback"] = function(enabled)
                Config.Autoblock.Enabled = enabled
            end})
        Modules.UI.AutoBlockHold = false
        Modules.UI.AutoBlockKey = Modules.UI.AutoBlock:keybind({["name"] = "自动格挡快捷键", ["def"] = nil, ["pointer"] = "Auto Block Keybind", ["callback"] = function(key)
            if IsUnloaded then
                return
            end
            local Flag7
            if Modules.UI.AutoBlockHold then
                Flag7 = true
            else
                Flag7 = not Config.Autoblock.Enabled
            end
            Modules.UI.AutoBlockToggle:set(Flag7)
            if not Modules.UI.AutoBlockHold then
                ShowNotification({["Title"] = "喵浪", ["Description"] = "自动格挡 " .. (Flag7 and "on" or "off"), ["Source"] = "Auto Block"})
            end
        end})
        Modules.UI.AutoBlock:toggle({
            ["name"] = "快捷键样式方式: 按住",
            ["def"] = false,
            ["pointer"] = "Auto Block Keybind Hold",
            ["tooltip"] = "关闭 = 按键开启/关闭自动防御。开启 = 只有按住按键时自动防御才会生效",
            ["callback"] = function(enabled)
                Modules.UI.AutoBlockHold = enabled
            end})
        SafeConnect(UserInputService.InputEnded, function(input)
            if not Modules.UI.AutoBlockHold or not Config.Autoblock.Enabled then
                return
            end
            local Current = Modules.UI.AutoBlockKey.current
            if not Current then
                return
            end
            if (Current[1] == "KeyCode" and input.KeyCode.Name == Current[2]) or (Current[1] == "UserInputType" and input.UserInputType.Name == Current[2]) then
                Modules.UI.AutoBlockToggle:set(false)
            end
        end)
        Modules.UI.AutoBlock:toggle({["name"] = "自动 m1 攻击", ["def"] = Config.Autoblock.AutoM1, ["pointer"] = "AutoM1", ["callback"] = function(enabled)
            Config.Autoblock.AutoM1 = enabled
        end})
        Modules.UI.AutoBlock:toggle({["name"] = "自动防反", ["def"] = Config.Autoblock.AutoCounter, ["pointer"] = "Autocounter", ["callback"] = function(enabled)
            Config.Autoblock.AutoCounter = enabled
        end})
        Modules.UI.AutoBlock:toggle({
            ["name"] = "侧闪预判",
            ["def"] = Config.Autoblock.DashPredict,
            ["pointer"] = "Dash Prediction Enabled",
            ["tooltip"] = "使自动阻挡对侧向冲撞做出反应",
            ["callback"] = function(enabled)
                Config.Autoblock.DashPredict = enabled
            end})
        Modules.UI.AutoBlock:toggle({
            ["name"] = "仅移动角色",
            ["def"] = Config.Autoblock.RotateChar,
            ["pointer"] = "Character Easing Toggle",
            ["callback"] = function(enabled)
                Config.Autoblock.RotateChar = enabled
            end})
        Modules.UI.AutoBlock:toggle({["name"] = "仅移动视角", ["def"] = Config.Autoblock.RotateCam, ["pointer"] = "Cam Easing Toggle", ["callback"] = function(enabled)
            Config.Autoblock.RotateCam = enabled
        end})
        Modules.UI.AutoBlock:slider({
            ["name"] = "视角移动速度",
            ["def"] = 0,
            ["max"] = 100,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Cam Easing",
            ["callback"] = function(value)
                Config.Autoblock.CamEasing = value / 1000
            end})
        Modules.UI.AutoBlock:slider({
            ["name"] = "角色移动速度", 
            ["def"] = 100,
            ["max"] = 100,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Char Easing",
            ["callback"] = function(value)
                Config.Autoblock.CharEasing = value / 1000
            end})
        Modules.UI.MiscCombat:toggle({["name"] = "好友检测", ["def"] = Config.Misc.FriendCheck, ["pointer"] = "Friend Check", ["callback"] = function(enabled)
            Config.Misc.FriendCheck = enabled
        end})
        Modules.UI.MiscCombat:toggle({
            ["name"] = "没有侧闪后冲刺延迟",
            ["def"] = Config.Misc.NoDashEndLag,
            ["pointer"] = "No Dash Endlag",
            ["tooltip"] = "禁用冲刺结束时的引擎延迟，该延迟会阻止你再次冲刺",
            ["callback"] = function(enabled)
                Config.Misc.NoDashEndLag = enabled
            end})

        -- stop pulling and release the target
        MagnetPull.stop = function()
            if MagnetPull.conn then
                DisconnectConn(MagnetPull.conn)
                MagnetPull.conn = nil
            end
        end

        -- current magnet target
        MagnetPull.getTarget = function()
            local _G41b6 = nil
            local _Rsthx = Config.Misc.Magnet.MaxDistance or (100)
            if not (Character and RootPart) then
                return ({})[1]
            end
            local Position = RootPart.Position
            if MapRefs and MapRefs.Live then
                for Index, Value in ipairs(MapRefs.Live:GetChildren()) do
                    if Value ~= Character and Value:IsA("Model") then
                        local Player = Players:GetPlayerFromCharacter(Value)
                        if not IsFriend(Player, true) then
                            local RootPart2 = Value:FindFirstChild("HumanoidRootPart")
                            local Humanoid2 = Value:FindFirstChildOfClass("Humanoid")
                            if RootPart2 and Humanoid2 and Humanoid2.Health > 0 then
                                local Dist = (Position - RootPart2.Position).Magnitude
                                if Dist < _Rsthx and Dist > 0.1 then
                                    _Rsthx = Dist
                                    _G41b6 = RootPart2
                                end
                            end
                        end
                    end
                end
            end
            if not _G41b6 then
                for Index, Value in ipairs(Players:GetPlayers()) do
                    if Value ~= LocalPlayer and Value.Character and Value.Character ~= Character then
                        if not IsFriend(Value, true) then
                            local Character3 = Value.Character
                            local RootPart2 = Character3:FindFirstChild("HumanoidRootPart")
                            local Humanoid2 = Character3:FindFirstChildOfClass("Humanoid")
                            if RootPart2 and Humanoid2 and Humanoid2.Health > 0 then
                                local Dist = (Position - RootPart2.Position).Magnitude
                                if Dist < _Rsthx and Dist > 0.1 then
                                    _Rsthx = Dist
                                    _G41b6 = RootPart2
                                end
                            end
                        end
                    end
                end
            end
            return _G41b6
        end

        -- per-frame pull step
        MagnetPull.onStep = function()
            if not Config.Misc.Magnet.Enabled or IsUnloaded then
                MagnetPull.stop()
                return
            end
            if not (Character and RootPart and Humanoid and Humanoid.Health > 0) then
                MagnetPull.stop()
                return
            end
            local Tick = tick() - MagnetPull.startTime
            if Tick >= MagnetPull.duration then
                MagnetPull.stop()
                return
            end
            local TargetOverride = (MagnetPull.targetOverride and MagnetPull.targetOverride.Parent and MagnetPull.targetOverride) or MagnetPull.getTarget()
            if not TargetOverride then
                return
            end
            local Position = RootPart.Position
            local Vec3 = Vector3.new(TargetOverride.Position.X, Position.Y, TargetOverride.Position.Z)
            local Unit = (Vec3 - Position)
            local Dist = Unit.Magnitude
            if Dist > 1 then
                Unit = Unit.Unit
                local _k2f_AHiI = Unit * MagnetPull.strength
                local AssemblyLinearVelocity = RootPart.AssemblyLinearVelocity
                local _at_zrT = AssemblyLinearVelocity:Lerp(_k2f_AHiI, MagnetPull.smoothness)
                RootPart.AssemblyLinearVelocity = Vector3.new(_at_zrT.X * 0.85, AssemblyLinearVelocity.Y, _at_zrT.Z * 0.85)
            end
        end

        -- start pulling a target
        MagnetPull.startPull = function(_HZGJEc5)
            MagnetPull.stop()
            MagnetPull.startTime = tick()
            MagnetPull.duration = Config.Misc.Magnet.Duration or (0.5)
            MagnetPull.strength = Config.Misc.Magnet.Strength or 50
            MagnetPull.smoothness = Config.Misc.Magnet.Smoothness or (0.65)
            MagnetPull.targetOverride = _HZGJEc5
            MagnetPull.onStep()
            MagnetPull.conn = SafeConnect(RunService.Heartbeat, MagnetPull.onStep)
        end

        -- run the magnet move on one character
        MagnetPull.execute = function(obj)
            if not Config.Misc.Magnet.Enabled then
                return
            end
            local _DoIR7 = Character or LocalPlayer.Character
            if not _DoIR7 then
                return
            end
            local Humanoid2 = Humanoid or _DoIR7:FindFirstChildOfClass("Humanoid")
            local RootPart2 = RootPart or _DoIR7:FindFirstChild("HumanoidRootPart")
            if not (Humanoid2 and RootPart2 and Humanoid2.Health > 0 and _DoIR7.Parent) then
                return
            end
            if Config.Misc.Magnet.DashCancel then
                for Index, Value in ipairs(Character:GetChildren()) do
                    if Value:IsA("BodyVelocity") or Value:IsA("LinearVelocity") then
                        Value:Destroy()
                    end
                end
                for Index, Value in ipairs(RootPart:GetChildren()) do
                    if Value:IsA("BodyVelocity") or Value:IsA("LinearVelocity") then
                        Value:Destroy()
                    end
                end
                local AssemblyLinearVelocity = RootPart.AssemblyLinearVelocity
                RootPart.AssemblyLinearVelocity = Vector3.new(0, AssemblyLinearVelocity.Y, 0)
            end
            local _CPqxT = (obj and obj.Parent and obj) or MagnetPull.getTarget()
            if _CPqxT then
                local _jndhg = Config.Misc.Magnet.Height or 2
                local Vec3 = _CPqxT.Position + Vector3.new(0, _jndhg, 0)
                RootPart.CFrame = CFrame.new(Vec3.X, Vec3.Y, Vec3.Z)
                MagnetPull.startPull(_CPqxT)
            end
        end

        -- a tech fired -> schedule MagnetPull.execute
        OnTechUsed = function(_hZhtR, _KIUwT)
            if not Config.Misc.Magnet.Enabled then
                return
            end
            local TechTrigger = Config.Misc.Magnet.TechTrigger
            if not TechTrigger or TechTrigger == "Disabled" or TechTrigger == "None" then
                return
            end
            local Flag7 = false
            if TechTrigger == "All 3" or TechTrigger == "All" then
                Flag7 = (_hZhtR == "Loop Dash v2" or _hZhtR == "Custom Dash" or _hZhtR == "Custom Dash v2")
            else
                Flag7 = (_hZhtR == TechTrigger)
            end
            if Flag7 then
                task.spawn( function()
                    local _BxW5v = Config.Misc.Magnet.TechDelay or 0
                    if _BxW5v > 0 then
                        task.wait(_BxW5v / 1000)
                    end
                    MagnetPull.execute(_KIUwT)
                end)
            end
        end
        Modules.UI.MiscCombat:toggle({
            ["name"] = "自动传人(这很危险)",
            ["def"] = Config.Misc.Magnet.Enabled,
            ["pointer"] = "Magnet Enabled",
            ["tooltip"] = "传送至最近目标的上方并朝其移动",
            ["callback"] = function(enabled)
                Config.Misc.Magnet.Enabled = enabled
                if not enabled then
                    MagnetPull.stop()
                end
            end})
        Modules.UI.MiscCombat:keybind({
            ["name"] = "传送快捷键",
            ["def"] = nil,
            ["pointer"] = "Magnet Keybind",
            ["tooltip"] = "按下以激活传送和磁力吸引",
            ["callback"] = function(key)
                MagnetPull.execute()
            end})
        Modules.UI.MiscCombat:dropdown({
            ["name"] = "Tech 类型",
            ["def"] = Config.Misc.Magnet.TechTrigger,
            ["max"] = 5,
            ["options"] = {"Disabled", "Loop Dash v2", "Custom Dash", "Custom Dash v2", "All 3"},
            ["pointer"] = "Magnet Tech Trigger",
            ["tooltip"] = "Automatically triggers magnet after selected uppercut tech",
            ["callback"] = function(option)
                Config.Misc.Magnet.TechTrigger = option
            end})
        Modules.UI.MiscCombat:slider({
            ["name"] = "Tech 冷却",
            ["def"] = Config.Misc.Magnet.TechDelay,
            ["max"] = 500,
            ["min"] = 0,
            ["rounding"] = true,
            ["measurement"] = "ms",
            ["pointer"] = "Magnet Tech Delay",
            ["tooltip"] = "上勾拳击中后磁铁激活的延迟（0 毫秒 = 击中即激活）",
            ["callback"] = function(value)
                Config.Misc.Magnet.TechDelay = value
            end})
        Modules.UI.MiscCombat:slider({
            ["name"] = "拉取时长",
            ["def"] = math.floor(Config.Misc.Magnet.Duration * 1000),
            ["max"] = 2000,
            ["min"] = 100,
            ["rounding"] = true,
            ["measurement"] = "ms",
            ["pointer"] = "Magnet Duration",
            ["tooltip"] = "类似子弹追踪效果",
            ["callback"] = function(value)
                Config.Misc.Magnet.Duration = value / 1000
            end})
        Modules.UI.MiscCombat:slider({
            ["name"] = "TP 高度",
            ["def"] = Config.Misc.Magnet.Height,
            ["max"] = 15,
            ["min"] = 0,
            ["rounding"] = true,
            ["measurement"] = " studs",
            ["pointer"] = "Magnet Height",
            ["tooltip"] = "H从目标到 TP 的studs高度",
            ["callback"] = function(value)
                Config.Misc.Magnet.Height = value
            end})
        Modules.UI.MiscCombat:slider({
            ["name"] = "拉力强度",
            ["def"] = Config.Misc.Magnet.Strength,
            ["max"] = 150,
            ["min"] = 10,
            ["rounding"] = true,
            ["pointer"] = "Magnet Strength",
            ["tooltip"] = "吸力的强度和速度",
            ["callback"] = function(value)
                Config.Misc.Magnet.Strength = value
            end})
        Modules.UI.MiscCombat:slider({
            ["name"] = "最大距离",
            ["def"] = Config.Misc.Magnet.MaxDistance,
            ["max"] = 300,
            ["min"] = 10,
            ["rounding"] = true,
            ["measurement"] = " studs",
            ["pointer"] = "Magnet Distance",
            ["tooltip"] = "Maximum distance to detect targets",
            ["callback"] = function(value)
                Config.Misc.Magnet.MaxDistance = value
            end})
        Modules.UI.MiscCombat:toggle({
            ["name"] = "后空翻消除",
            ["def"] = Config.Misc.Magnet.DashCancel,
            ["pointer"] = "Magnet Dash Cancel",
            ["tooltip"] = "激活时取消当前移动速度",
            ["callback"] = function(enabled)
                Config.Misc.Magnet.DashCancel = enabled
            end})
        Modules.UI.TrueDownSlam:toggle({["name"] = "启用", ["def"] = Config.Misc.TDSEnabled, ["pointer"] = "TDS Enabled", ["callback"] = function(enabled)
            Config.Misc.TDSEnabled = enabled
        end})
        Modules.UI.TrueDownSlam:keybind({["name"] = "快捷键", ["def"] = nil, ["pointer"] = "TDS KeyBind", ["callback"] = function(key)
            if not Config.Misc.TDSEnabled then
                return
            end
            local _JGVcB = Character or LocalPlayer.Character
            if not _JGVcB then
                return
            end
            local Humanoid2 = Humanoid or _JGVcB:FindFirstChildOfClass("Humanoid")
            local RootPart2 = RootPart or _JGVcB:FindFirstChild("HumanoidRootPart")
            if not (Humanoid2 and RootPart2 and Humanoid2.Health > 0 and _JGVcB.Parent) then
                return
            end
            local NoJump = _JGVcB:FindFirstChild("NoJump")
            if NoJump then
                task.defer(NoJump.Destroy, NoJump)
            end
            Humanoid2:ChangeState(Enum.HumanoidStateType.Jumping)
            task.wait(0.01)
            if RootPart2 and RootPart2.Parent then
                RootPart2.Velocity = Vector3.new(RootPart2.Velocity.X, 35, RootPart2.Velocity.Z)
            end
            SyncSpoofedDevice()
        end})
        Modules.UI.AutoTech:toggle({["name"] = "启用", ["def"] = Config.AutoTech.Enabled, ["pointer"] = "Auto Tech Toggle", ["callback"] = function(enabled)
            Config.AutoTech.Enabled = enabled
        end})
        Modules.UI.AutoTech:dropdown({
            ["name"] = "自动Tech类型",
            ["def"] = Config.AutoTech.Tech,
            ["max"] = 7,
            ["options"] = {"Kiba", "Supa", "Lock On Dash", "Loop Dash", "Loop Dash v2", "Custom Dash", "Custom Dash v2"},
            ["pointer"] = "Auto Tech Variant",
            ["callback"] = function(option)
                Config.AutoTech.Tech = option
            end})
        Modules.UI.AutoTech:dropdown({
            ["name"] = "自动 Tech 方式",
            ["def"] = Config.AutoTech.Method,
            ["max"] = 2,
            ["options"] = {"Perform Always", "Perform Once"},
            ["pointer"] = "Auto Tech Method",
            ["callback"] = function(option)
                Config.AutoTech.Method = option
            end})
        Modules.UI.AutoTech:dropdown({
            ["name"] = "目标部位",
            ["def"] = Config.AutoTech.TargetPart,
            ["max"] = 3,
            ["options"] = {"HumanoidRootPart", "Torso", "Head"},
            ["pointer"] = "Auto Tech Target Part",
            ["tooltip"] = "What auto tech, custom dash, auto lethal and lock on aim at",
            ["callback"] = function(option)
                Config.AutoTech.TargetPart = option
            end})
        Modules.UI.AutoTech:keybind({
            ["name"] = "perforonce变体",
            ["def"] = Config.AutoTech.PerformOnce,
            ["pointer"] = "Single Perform Keybind",
            ["callback"] = function(key)
                CancelTask(_i3Z2l)
                Config.AutoTech.PerformOnce = true
                ShowNotification({
                    ["Title"] = "喵浪",
                    ["Description"] = "自动tech会在下一次自动执行",
                    ["Image"] = GetAvatarThumbnail(LocalPlayer),
                    ["Source"] = "Auto Tech"
                })
                _i3Z2l = task.delay(5, function()
                    Config.AutoTech.PerformOnce = false
                    ShowNotification({["Title"] = "喵浪", ["Description"] = "自动tech已关闭", ["Image"] = GetAvatarThumbnail(LocalPlayer), ["Source"] = "Auto Tech"})
                end)
            end})
        Modules.UI.TechSettings:slider({
            ["name"] = "Loop v2 精准度",
            ["def"] = 35,
            ["max"] = 100,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Precision",
            ["callback"] = function(value)
                Config.AutoTech.Loopv2.Precision = value / 100
            end})
        Modules.UI.TechSettings:slider({
            ["name"] = "Loop v2 第一次转向延迟",
            ["def"] = 0,
            ["max"] = 360,
            ["min"] = -360,
            ["rounding"] = true,
            ["pointer"] = "1 Flick Delay",
            ["callback"] = function(value)
                Config.AutoTech.Loopv2.FirstFlickAngle = value
            end})
        Modules.UI.TechSettings:slider({
            ["name"] = "Loop v2 延时",
            ["def"] = 5,
            ["max"] = 50,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Flick Delay",
            ["callback"] = function(value)
                Config.AutoTech.Loopv2.SecondFlick = value / 100
            end})
        Modules.UI.TechSettings:toggle({["name"] = "Loop v2 跳起来", ["def"] = Config.AutoTech.Loopv2.Jump, ["pointer"] = "Loop Jump", ["callback"] = function(enabled)
            Config.AutoTech.Loopv2.Jump = enabled
        end})
        Modules.UI.TechSettings:toggle({
            ["name"] = "Loop v2 移动视角",
            ["def"] = Config.AutoTech.Loopv2.RotateCam,
            ["pointer"] = "Loop Rotate Camera",
            ["callback"] = function(enabled)
                Config.AutoTech.Loopv2.RotateCam = enabled
            end})
        Modules.UI.TechSettings:slider({
            ["name"] = "Lockon dash 精准度",
            ["def"] = 100,
            ["max"] = 100,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Lockon Precision",
            ["callback"] = function(value)
                Config.AutoTech.LockonPrecision = value / 1000
            end})
        Modules.UI.TechSettings:toggle({
            ["name"] = "Supa 使用 Heartbeat",
            ["def"] = false,
            ["pointer"] = "Supa Method",
            ["tooltip"] = "更真实更准确",
            ["callback"] = function(enabled)
                if enabled then
                    Config.AutoTech.SupaMethod = "Heartbeat"
                else
                    Config.AutoTech.SupaMethod = "RenderStepped"
                end
            end})
        Modules.UI.TechSettings:toggle({
            ["name"] = "Loop Dash 角色朝上",
            ["def"] = false,
            ["pointer"] = "Loop Dash Looks Up",
            ["tooltip"] = "让循环冲刺看起来更自然，这样它在95%的情况下都能成功落地，显得不那么可疑",
            ["callback"] = function(enabled)
                Config.AutoTech.LoopDashLooksUp = enabled
            end})
        Modules.UI.CustomDash:toggle({["name"] = "跳起来", ["def"] = Config.AutoTech.Customdash.Jump, ["pointer"] = "Custom Dash Jump", ["callback"] = function(enabled)
            Config.AutoTech.Customdash.Jump = enabled
        end})
        Modules.UI.CustomDash:toggle({
            ["name"] = "移动视角",
            ["def"] = Config.AutoTech.Customdash.RotateCam,
            ["pointer"] = "Custom Dash Rotate Camera",
            ["callback"] = function(enabled)
                Config.AutoTech.Customdash.RotateCam = enabled
            end})
        Modules.UI.CustomDash:slider({
            ["name"] = "第一次转向角度",
            ["def"] = 0,
            ["max"] = 360,
            ["min"] = -360,
            ["rounding"] = true,
            ["pointer"] = "Custom Dash First Flick Angle",
            ["tooltip"] = " ",
            ["callback"] = function(value)
                Config.AutoTech.Customdash.StartFlickAngle = value
                Config.AutoTech.Customdash.FirstFlickAngle = value
            end})
        Modules.UI.CustomDash:slider({
            ["name"] = "延迟",
            ["def"] = 5,
            ["max"] = 50,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Custom Dash Second Flick Delay",
            ["tooltip"] = " ",
            ["callback"] = function(value)
                Config.AutoTech.Customdash.SecondFlickDelay = value / 100
            end})
        Modules.UI.CustomDash:slider({
            ["name"] = "第二次转向角度",
            ["def"] = 0,
            ["max"] = 360,
            ["min"] = -360,
            ["rounding"] = true,
            ["pointer"] = "Custom Dash Second Flick Angle",
            ["tooltip"] = " ",
            ["callback"] = function(value)
                Config.AutoTech.Customdash.SecondFlickAngle = value
            end})
        Modules.UI.CustomDash:slider({
            ["name"] = "延迟",
            ["def"] = 5,
            ["max"] = 50,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Custom Dash Third Flick Delay",
            ["tooltip"] = " ",
            ["callback"] = function(value)
                Config.AutoTech.Customdash.ThirdFlickDelay = value / 100
            end})
        Modules.UI.CustomDash:slider({
            ["name"] = "第三次角度",
            ["def"] = 0,
            ["max"] = 360,
            ["min"] = -360,
            ["rounding"] = true,
            ["pointer"] = "Custom Dash Third Flick Angle",
            ["tooltip"] = " ",
            ["callback"] = function(value)
                Config.AutoTech.Customdash.ThirdFlickAngle = value
            end})
        Modules.UI.CustomDash:toggle({["name"] = "锁定", ["def"] = Config.AutoTech.Customdash.LockOn, ["pointer"] = "Custom Dash Lock On", ["callback"] = function(enabled)
            Config.AutoTech.Customdash.LockOn = enabled
        end})
        Modules.UI.CustomDash:dropdown({
            ["name"] = "锁定时间",
            ["def"] = Config.AutoTech.Customdash.LockOnAfter,
            ["max"] = 2,
            ["options"] = {"Second Flick", "Third Flick"},
            ["pointer"] = "Custom Dash Lock On After",
            ["callback"] = function(option)
                Config.AutoTech.Customdash.LockOnAfter = option
            end})
        Modules.UI.CustomDash:slider({
            ["name"] = "锁定精准度",
            ["def"] = 100,
            ["max"] = 100,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Custom Dash Lock On Precision",
            ["callback"] = function(value)
                Config.AutoTech.Customdash.LockOnPrecision = value / 1000
            end})
        Modules.UI.CustomDash:slider({
            ["name"] = "锁定延迟",
            ["def"] = 0,
            ["max"] = 10,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Custom Dash Lock On Delay",
            ["callback"] = function(value)
                Config.AutoTech.Customdash.LockOnDelay = value / 100
            end})
        Modules.UI.CustomDashv2:toggle({["name"] = "跳跃", ["def"] = Config.AutoTech.Customdashv2.Jump, ["pointer"] = "Custom Dash v2 Jump", ["callback"] = function(enabled)
            Config.AutoTech.Customdashv2.Jump = enabled
        end})
        Modules.UI.CustomDashv2:toggle({
            ["name"] = "转动视角",
            ["def"] = Config.AutoTech.Customdashv2.RotateCam,
            ["pointer"] = "Custom Dash v2 Rotate Camera",
            ["callback"] = function(enabled)
                Config.AutoTech.Customdashv2.RotateCam = enabled
            end})
        Modules.UI.CustomDashv2:slider({
            ["name"] = "第一次转向角度",
            ["def"] = Config.AutoTech.Customdashv2.StartFlickAngle,
            ["max"] = 360,
            ["min"] = -360,
            ["rounding"] = true,
            ["pointer"] = "Custom Dash v2 First Flick Angle",
            ["tooltip"] = "角度（以度为单位，-360 到 360）。拖拽或点击框以输入",
            ["callback"] = function(value)
                Config.AutoTech.Customdashv2.StartFlickAngle = value
            end})
        Modules.UI.CustomDashv2:slider({
            ["name"] = "延迟",
            ["def"] = Config.AutoTech.Customdashv2.SecondFlickDelay,
            ["max"] = 50,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Custom Dash v2 Second Flick Delay",
            ["tooltip"] = " ",
            ["callback"] = function(value)
                Config.AutoTech.Customdashv2.SecondFlickDelay = value / 100
            end})
        Modules.UI.CustomDashv2:slider({
            ["name"] = "第二次转向延迟",
            ["def"] = Config.AutoTech.Customdashv2.SecondFlickDuration,
            ["max"] = 100,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Custom Dash v2 Second Flick Duration",
            ["tooltip"] = "",
            ["callback"] = function(value)
                Config.AutoTech.Customdashv2.SecondFlickDuration = value / 100
            end})
        Modules.UI.CustomDashv2:slider({
            ["name"] = "第二次角度",
            ["def"] = Config.AutoTech.Customdashv2.SecondFlickAngle,
            ["max"] = 360,
            ["min"] = -360,
            ["rounding"] = true,
            ["pointer"] = "Custom Dash v2 Second Flick Angle",
            ["tooltip"] = "",
            ["callback"] = function(value)
                Config.AutoTech.Customdashv2.SecondFlickAngle = value
            end})
        Modules.UI.CustomDashv2:slider({
            ["name"] = "第二次延迟",
            ["def"] = Config.AutoTech.Customdashv2.ThirdFlickDelay,
            ["max"] = 50,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Custom Dash v2 Third Flick Delay",
            ["tooltip"] = "",
            ["callback"] = function(value)
                Config.AutoTech.Customdashv2.ThirdFlickDelay = value / 100
            end})
        Modules.UI.CustomDashv2:slider({
            ["name"] = "第三次转向延迟",
            ["def"] = Config.AutoTech.Customdashv2.ThirdFlickDuration,
            ["max"] = 100,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Custom Dash v2 Third Flick Duration",
            ["tooltip"] = " ",
            ["callback"] = function(value)
                Config.AutoTech.Customdashv2.ThirdFlickDuration = value / 100
            end})
        Modules.UI.CustomDashv2:slider({
            ["name"] = "第三次转向角度",
            ["def"] = Config.AutoTech.Customdashv2.ThirdFlickAngle,
            ["max"] = 360,
            ["min"] = -360,
            ["rounding"] = true,
            ["pointer"] = "Custom Dash v2 Third Flick Angle",
            ["tooltip"] = " ",
            ["callback"] = function(value)
                Config.AutoTech.Customdashv2.ThirdFlickAngle = value
            end})
        Modules.UI.CustomDashv2:toggle({
            ["name"] = "锁定",
            ["def"] = Config.AutoTech.Customdashv2.LockOn,
            ["pointer"] = "Custom Dash v2 Lock On",
            ["callback"] = function(enabled)
                Config.AutoTech.Customdashv2.LockOn = enabled
            end})
        Modules.UI.CustomDashv2:dropdown({
            ["name"] = "锁定时间",
            ["def"] = Config.AutoTech.Customdashv2.LockOnAfter,
            ["max"] = 2,
            ["options"] = {"Second Flick", "Third Flick"},
            ["pointer"] = "Custom Dash v2 Lock On After",
            ["callback"] = function(option)
                Config.AutoTech.Customdashv2.LockOnAfter = option
            end})
        Modules.UI.CustomDashv2:slider({
            ["name"] = "锁定精准度",
            ["def"] = 100,
            ["max"] = 100,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Custom Dash v2 Lock On Precision",
            ["tooltip"] = " ",
            ["callback"] = function(value)
                Config.AutoTech.Customdashv2.LockOnPrecision = value / 1000
            end})
        Modules.UI.CustomDashv2:slider({
            ["name"] = "锁定延迟",
            ["def"] = 0,
            ["max"] = 10,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Custom Dash v2 Lock On Delay",
            ["tooltip"] = " ",
            ["callback"] = function(value)
                Config.AutoTech.Customdashv2.LockOnDelay = value / 100
            end})
        Modules.UI.Tech:toggle({["name"] = "启用", ["def"] = Config.Macro.TechHelper.Enabled, ["pointer"] = "Tech Helper Toggle", ["callback"] = function(enabled)
            Config.Macro.TechHelper.Enabled = enabled
        end})
        Modules.UI.Tech:dropdown({
            ["name"] = "手动Tech 类型",
            ["def"] = Config.Macro.TechHelper.Tech,
            ["max"] = 5,
            ["options"] = {"Humbled Twisted", "Loop Dash", "Instant Lee", "Oreo Tech", "Lix Tech"},
            ["pointer"] = "Tech Helper Variant",
            ["callback"] = function(option)
                Config.Macro.TechHelper.Tech = option
            end})
        Modules.UI.Tech:keybind({
            ["name"] = "手动Tech 快捷键",
            ["def"] = nil,
            ["pointer"] = "Tech Helper KeyBind",
            ["tooltip"] = "Press on third m1",
            ["callback"] = function(key)
                if not Config.Macro.TechHelper.Enabled or Config.Macro.TechHelper.Tech == "" then
                    return
                end
                local _idNMS = GetPingSplit(0.36)
                if Config.Macro.TechHelper.Tech == "Humbled Twisted" then
                    SyncSpoofedDevice()
                    task.wait(_idNMS[1] - 0.05)
                    FrontDash()
                    task.wait(0.075 - _idNMS[2])
                    SmoothRotateCamera(-90, 0.1)
                    task.wait(0.1)
                    SmoothRotateCamera(180, 0.1)
                    task.wait(0.125)
                    SmoothRotateCamera(-90, 0.1)
                elseif Config.Macro.TechHelper.Tech == "Loop Dash" then
                    TapJump()
                    task.wait(_idNMS[1])
                    FrontDash()
                    SetCameraAngle(45)
                    SmoothRotateCamera(340, 0.4 - _idNMS[2])
                elseif Config.Macro.TechHelper.Tech == "Instant Lee" then
                    SyncSpoofedDevice()
                    task.wait(_idNMS[1] - 0.05)
                    FrontDash()
                    task.wait(_idNMS[2])
                    SetCameraAngle(145)
                    task.wait(0.075 + _idNMS[2])
                    SmoothRotateCamera(-175, 0.1)
                elseif Config.Macro.TechHelper.Tech == "Oreo Tech" then
                    TapJump()
                    task.wait(_idNMS[1])
                    SetCameraAngle(180)
                    FrontDash()
                    task.wait(0.18 + _idNMS[2])
                    SetCameraAngle(180)
                elseif Config.Macro.TechHelper.Tech == "Lix Tech" then
                    TapJump()
                    task.wait(_idNMS[1])
                    FrontDash()
                    task.wait(0.16 + _idNMS[2])
                    SetCameraAngle(180)
                end
            end})
        Modules.UI.Tech:toggle({["name"] = "启用", ["def"] = Config.Macro.ExtraTechHelper.Enabled, ["pointer"] = "Extra Tech Toggle", ["callback"] = function(enabled)
            Config.Macro.ExtraTechHelper.Enabled = enabled
        end})
        Modules.UI.Tech:keybind({
            ["name"] = "额外手动 Tech",
            ["def"] = nil,
            ["pointer"] = "Extra Tech Helper",
            ["tooltip"] = "当需要执行第二个动作时，使用“即时致命按键绑定”，在切换成Saitama后，落地3分1秒时靠近敌人，稍作延迟后按下该按键",
            ["callback"] = function(key)
                if not Config.Macro.ExtraTechHelper.Enabled or Config.Macro.ExtraTechHelper.Tech == "" then
                    return
                end
                local Child = nil
                local LastM1Hitted = Character and Character:GetAttribute("LastM1Hitted")
                if LastM1Hitted then
                    local _YqQ7X = LastM1Hitted:match("^(.-);;")
                    if _YqQ7X then
                        Child = MapRefs.Live:FindFirstChild(_YqQ7X)
                    end
                end
                if not Child then
                    Child = AutoLethalModule.getTarget(35)
                end
                if Config.Macro.ExtraTechHelper.Tech == "Instant Lethal Shift Lock" then
                    local _Flv7h = GetPingSplit(2.2)
                    local _eESHJ = AutoLethalModule.elapsed()
                    if _eESHJ then
                        task.wait(math.max(0, _Flv7h[1] - _eESHJ))
                    else
                        TapKeyQuick(Enum.KeyCode.Two)
                        task.wait(_Flv7h[1])
                    end
                    PressKey(Space)
                    FrontDash()
                    task.wait(0.18 + _Flv7h[2])
                    SetCameraAngle(180)
                    ReleaseKey(Space)
                elseif Config.Macro.ExtraTechHelper.Tech == "Instant Lethal Loop Dash" then
                    local _Lw8tl = GetPingSplit(2.2)
                    local _shNHy = AutoLethalModule.elapsed()
                    if _shNHy then
                        task.wait(math.max(0, _Lw8tl[1] - _shNHy))
                    else
                        TapKeyQuick(Enum.KeyCode.Two)
                        task.wait(_Lw8tl[1])
                    end
                    PressKey(Space)
                    FrontDash()
                    task.wait(0.05 - _Lw8tl[2])
                    SetCameraAngle(45)
                    SmoothRotateCamera(275, 0.25)
                    ReleaseKey(Space)
                elseif Config.Macro.ExtraTechHelper.Tech == "Materia Tech" then
                    if not Child then
                        return
                    end
                    local RootPart2 = Child:FindFirstChild("HumanoidRootPart")
                    if not RootPart2 then
                        return
                    end
                    local _KZraQ = RunService.Heartbeat:Connect(function() SetCameraAngle(nil, Tbl8.pos(RootPart2)) end)
                    TapKeyQuick(Enum.KeyCode.Three)
                    task.wait(0.64)
                    PressKey(D)
                    task.wait(0.005)
                    DisconnectConn(_KZraQ)
                    SetCameraAngle(90)
                    TapKey(Q)
                    ReleaseKey(D)
                    SyncSpoofedDevice()
                end
            end})
        Modules.UI.Tech:dropdown({
            ["name"] = "特殊tech类型",
            ["def"] = Config.Macro.ExtraTechHelper.Tech ~= "" and Config.Macro.ExtraTechHelper.Tech or "Instant Lethal Shift Lock",
            ["max"] = 3,
            ["options"] = {"Instant Lethal Shift Lock", "Instant Lethal Loop Dash", "Materia Tech"},
            ["pointer"] = "Extra Tech Helper Variant",
            ["callback"] = function(value)
                Config.Macro.ExtraTechHelper.Tech = value
            end})
        Modules.UI.TrueM1Reset:toggle({["name"] = "启用", ["def"] = false, ["pointer"] = "True M1 Reset Toggle", ["callback"] = function(enabled)
            Config.Macro.m1ResetEnabled = enabled
        end})
        Modules.UI.TrueM1Reset:keybind({
            ["name"] = "M1 重置快捷键",
            ["def"] = nil,
            ["pointer"] = "M1 Reset Keybind",
            ["tooltip"] = "在第二次 M1 之后，当你拥有侧向冲刺和前方冲刺时，按下一个按键绑定。",
            ["callback"] = function(key)
                if not Config.Macro.m1ResetEnabled then
                    return
                end
                local _eIGeC = GetPingSplit(0.28)[1]
                SyncSpoofedDevice()
                task.wait(_eIGeC)
                SetCameraAngle(-90)
                PressKey(D)
                TapKey(Q)
                task.wait(_eIGeC)
                ReleaseKey(D)
                SetCameraAngle(90)
                FrontDash()
            end})
        Modules.UI.EmoteDash:toggle({["name"] = "启用", ["def"] = false, ["pointer"] = "Emote Dash Toggle", ["callback"] = function(enabled)
            Config.Macro.EmoteDash.Enabled = enabled
        end})
        Modules.UI.EmoteDash:keybind({["name"] = "快捷键", ["def"] = nil, ["pointer"] = "Emote Dash KeyBind", ["callback"] = function(key)
            if not Config.Macro.EmoteDash.Enabled or not (Humanoid and RootPart and Humanoid.Health > 0) then
                return
            end
            ReleaseKey(W)
            ReleaseKey(S)
            if Config.Macro.EmoteDash.Type == "Straight" then
                SetCameraAngle(90)
            end
            if Config.Macro.EmoteDash.Type == "Straight" or Config.Macro.EmoteDash.Type == "Right" then
                PressKey(D)
            elseif Config.Macro.EmoteDash.Type == "Left" then
                PressKey(A)
            end
            Humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
            task.wait(0.005)
            TapKey(Q)
            task.wait(Config.Macro.EmoteDash.Delay)
            local Dodgevelocity = RootPart:FindFirstChild("dodgevelocity")
            if Dodgevelocity then
                Dodgevelocity:Destroy()
                StopAnimationById(AnimIds.rsideDash)
                StopAnimationById(AnimIds.lsideDash)
            end
            ReleaseKey(D)
            ReleaseKey(A)
            if Config.Macro.EmoteDash.Type == "Straight" then
                SetCameraAngle(-90)
            end
        end})
        Modules.UI.EmoteDash:textbox({
            ["name"] = "延迟",
            ["def"] = Config.Macro.EmoteDash.Delay,
            ["placeholder"] = "",
            ["pointer"] = "Emote Dash Delay",
            ["callback"] = function(text)
                Config.Macro.EmoteDash.Delay = math.clamp(tonumber(text) or (0.05), 0, 1)
            end})
        Modules.UI.EmoteDash:dropdown({
            ["name"] = "类型",
            ["def"] = Config.Macro.EmoteDash.Type,
            ["max"] = 3,
            ["options"] = {"Right", "Left", "Straight"},
            ["pointer"] = "Emote Dash Type",
            ["callback"] = function(option)
                Config.Macro.EmoteDash.Type = option
            end})
        Modules.UI.BackdashCancel:keybind({["name"] = "技能1", ["def"] = nil, ["pointer"] = "Backdash Cancel 1 Keybind", ["callback"] = function(key)
            if not Config.Macro.BackDashCancel1.Enabled then
                return
            end
            Modules.RefreshVisuals(Enum.KeyCode.One)
        end})
        Modules.UI.BackdashCancel:toggle({["name"] = "1", ["def"] = false, ["pointer"] = "Backdash Cancel 1 Enabled", ["callback"] = function(enabled)
            Config.Macro.BackDashCancel1.Enabled = enabled
        end})
        Modules.UI.BackdashCancel:keybind({["name"] = "技能2", ["def"] = nil, ["pointer"] = "Backdash Cancel 2 Keybind", ["callback"] = function(key)
            if not Config.Macro.BackDashCancel2.Enabled then
                return
            end
            Modules.RefreshVisuals(Enum.KeyCode.Two)
        end})
        Modules.UI.BackdashCancel:toggle({["name"] = "2", ["def"] = false, ["pointer"] = "Backdash Cancel 2 Enabled", ["callback"] = function(enabled)
            Config.Macro.BackDashCancel2.Enabled = enabled
        end})
        Modules.UI.BackdashCancel:keybind({["name"] = "技能3", ["def"] = nil, ["pointer"] = "Backdash Cancel 3 Keybind", ["callback"] = function(key)
            if not Config.Macro.BackDashCancel3.Enabled then
                return
            end
            Modules.RefreshVisuals(Enum.KeyCode.Three)
        end})
        Modules.UI.BackdashCancel:toggle({["name"] = "3", ["def"] = false, ["pointer"] = "Backdash Cancel 3 Enabled", ["callback"] = function(enabled)
            Config.Macro.BackDashCancel3.Enabled = enabled
        end})
        Modules.UI.BackdashCancel:keybind({["name"] = "技能 4", ["def"] = nil, ["pointer"] = "Backdash Cancel 4 Keybind", ["callback"] = function(key)
            if not Config.Macro.BackDashCancel4.Enabled then
                return
            end
            Modules.RefreshVisuals(Enum.KeyCode.Four)
        end})
        Modules.UI.BackdashCancel:toggle({["name"] = "4", ["def"] = false, ["pointer"] = "Backdash Cancel 4 Enabled", ["callback"] = function(enabled)
            Config.Macro.BackDashCancel4.Enabled = enabled
        end})
        Modules.UI.VisualMain:toggle({
            ["name"] = " 无纹理 (低 GFX)",
            ["def"] = false,
            ["pointer"] = "No Textures",
            ["tooltip"] = "将部分材料（木板、木材、砖块……）、网格纹理、表面外观和地图上的贴花进行简化，并将渲染质量降至最低级别。关闭此功能可恢复所有设置",
            ["callback"] = function(enabled)
                PropsSynced = enabled
                SyncPropBackup(false, enabled)
            end})
        Modules.UI.VisualMain:button({["name"] = "更新列表", ["callback"] = function() SyncPropBackup(true, PropsSynced) end})
        Modules.UI.VisualMain:toggle({["name"] = "无阴影", ["def"] = false, ["pointer"] = "No Shadows", ["callback"] = function(enabled)
            Modules.OnConfigChanged("Visuals.NoShadows", "NoGShadows", enabled)
        end})
        Modules.UI.VisualMain:toggle({["name"] = "无烟雾", ["def"] = false, ["pointer"] = "No Smoke", ["callback"] = function(enabled)
            Modules.OnConfigChanged("Visuals.NoSmoke", "No Smoke", enabled)
        end})
        Modules.UI.VisualMain:toggle({["name"] = "无饰品", ["def"] = false, ["pointer"] = "No Rings", ["callback"] = function(enabled)
            Modules.OnConfigChanged("Visuals.NoRings", "No Rings", enabled)
        end})
        Modules.UI.VisualMain:toggle({["name"] = "无披风", ["def"] = false, ["pointer"] = "No Capes", ["callback"] = function(enabled)
            Modules.OnConfigChanged("Visuals.NoCapes", "No Capes", enabled)
        end})
        Modules.UI.VisualMain:toggle({["name"] = "无光环", ["def"] = false, ["pointer"] = "No Auras", ["callback"] = function(enabled)
            Modules.OnConfigChanged("Visuals.NoAuras", "No Auras", enabled)
        end})
        Modules.UI.VisualMain:toggle({["name"] = "无饿狼图像", ["def"] = false, ["pointer"] = "No Garou After Images", ["callback"] = function(enabled)
            Modules.OnConfigChanged("Visuals.NoGarouC", "No Garou Clones", enabled)
        end})
        Modules.UI.VisualMain:toggle({["name"] = "无灯光", ["def"] = false, ["pointer"] = "No New Light", ["callback"] = function(enabled)
            Modules.OnConfigChanged("Visuals.NoNewLight", "No New Light", enabled)
        end})
        Modules.UI.VisualMain:slider({
            ["name"] = "饱和度",
            ["def"] = 0,
            ["max"] = 200,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Saturation",
            ["callback"] = function(value)
                SetProperty(ColorCorrectionEffect, "Saturation", value / 100)
            end})
        Modules.UI.VisualMain:slider({["name"] = "视角大小", ["def"] = 70, ["max"] = 120, ["min"] = 1, ["rounding"] = true, ["pointer"] = "FOV", ["callback"] = function(value)
            Config.Visuals.FOV = value
            SetProperty(CurrentCamera, "FieldOfView", value)
        end})
        Modules.UI.VisualMain:toggle({
            ["name"] = "动态模糊",
            ["def"] = false,
            ["pointer"] = "Motion Blur Toggle",
            ["tooltip"] = "在旋转相机或快速移动时添加平滑的动态运动模糊",
            ["callback"] = function(enabled)
                Modules.OnConfigChanged("Visuals.MotionBlur.Enabled", "MotionBlur", enabled)
            end})
        Modules.UI.VisualMain:slider({
            ["name"] = "运动模糊强度",
            ["def"] = 10,
            ["max"] = 30,
            ["min"] = 1,
            ["rounding"] = true,
            ["pointer"] = "Motion Blur Intensity",
            ["tooltip"] = "相机旋转时的运动模糊强度",
            ["callback"] = function(value)
                Config.Visuals.MotionBlur.Intensity = value
            end})
        Modules.UI.VisualESP:toggle({["name"] = "启用", ["def"] = false, ["pointer"] = "ESP Toggle", ["callback"] = function(enabled)
            Modules.OnConfigChanged("Visuals.ESP.Enabled", "ESP", enabled)
        end})
        Modules.UI.VisualESP:toggle({
            ["name"] = "高亮",
            ["def"] = true,
            ["pointer"] = "ESP Highlight Toggle",
            ["tooltip"] = "玩家上方的彩色填充。仅用于框/文本时请关闭y",
            ["callback"] = function(enabled)
                Modules.OnConfigChanged("Visuals.ESP.Highlight", "HighlightESP", enabled)
            end})
        Modules.UI.VisualESP:toggle({["name"] = "盒子", ["def"] = false, ["pointer"] = "Boxes ESP Toggle", ["callback"] = function(enabled)
            Config.Visuals.ESP.Boxes = enabled
            Modules.OnConfigChanged("Visuals.ESP.Boxes", "BoxesESP", enabled)
        end})
        Modules.UI.VisualESP:toggle({["name"] = "盆友/敌人颜色", ["def"] = true, ["pointer"] = "Box Team Color Toggle", ["callback"] = function(enabled)
            Config.Visuals.ESP.BoxUseESPColor = enabled
            ForEachPlayerCharacter(false, false)
        end})
        Modules.UI.VisualESP:colorpicker({
            ["name"] = "盒子颜色",
            ["cpname"] = "",
            ["def"] = Config.Visuals.ESP.BoxColor,
            ["pointer"] = "Box Custom Color",
            ["callback"] = function(color)
                Config.Visuals.ESP.BoxColor = color
                ForEachPlayerCharacter(false, false)
            end})
        Modules.UI.VisualESP:slider({
            ["name"] = "盒子厚度",
            ["def"] = 1,
            ["max"] = 6,
            ["min"] = 1,
            ["rounding"] = true,
            ["pointer"] = "Box Line Thickness",
            ["tooltip"] = "仅限2d",
            ["callback"] = function(value)
                Config.Visuals.ESP.BoxThickness = value
                ForEachPlayerCharacter(false, false)
            end})
        Modules.UI.VisualESP:toggle({["name"] = "盒子填充", ["def"] = false, ["pointer"] = "Box Filled Toggle", ["callback"] = function(enabled)
            Config.Visuals.ESP.BoxFilled = enabled
            ForEachPlayerCharacter(false, false)
        end})
        Modules.UI.VisualESP:colorpicker({
            ["name"] = "朋友颜色",
            ["cpname"] = "",
            ["def"] = Config.Visuals.ESP.FriendColor,
            ["pointer"] = "Friend Color",
            ["callback"] = function(color)
                Config.Visuals.ESP.FriendColor = color
                ForEachPlayerCharacter(false, false)
            end})
        Modules.UI.VisualESP:colorpicker({
            ["name"] = " 敌人颜色",
            ["cpname"] = "",
            ["def"] = Config.Visuals.ESP.EnemyColor,
            ["pointer"] = "敌人颜色",
            ["callback"] = function(color)
                Config.Visuals.ESP.EnemyColor = color
                ForEachPlayerCharacter(false, false)
            end})
        Modules.UI.VisualESP:colorpicker({
            ["name"] = "路人颜色",
            ["cpname"] = "",
            ["def"] = Config.Visuals.ESP.NeutralColor,
            ["pointer"] = "Neutral Color",
            ["callback"] = function(color)
                Config.Visuals.ESP.NeutralColor = color
                ForEachPlayerCharacter(false, false)
            end})
        Modules.UI.VisualESP:colorpicker({
            ["name"] = "Ult颜色",
            ["cpname"] = "",
            ["def"] = Config.Visuals.ESP.UltColor,
            ["pointer"] = "Ultimate Color",
            ["callback"] = function(color)
                Config.Visuals.ESP.UltColor = color
                ForEachPlayerCharacter(false, false)
            end})
        Modules.UI.VisualESP:colorpicker({
            ["name"] = "埼玉ult后颜色",
            ["cpname"] = "",
            ["def"] = Config.Visuals.ESP.SaitamaUltColor,
            ["pointer"] = "Saitama Ultimate Color",
            ["callback"] = function(color)
                Config.Visuals.ESP.SaitamaUltColor = color
                ForEachPlayerCharacter(false, false)
            end})
        Modules.UI.VisualESP:colorpicker({
            ["name"] = "死亡计数器颜色",
            ["cpname"] = "",
            ["def"] = Config.Visuals.ESP.DeathCounterColor,
            ["pointer"] = "Death Counter Color",
            ["callback"] = function(color)
                Config.Visuals.ESP.DeathCounterColor = color
                ForEachPlayerCharacter(false, false)
            end})
        Modules.UI.VisualESP:slider({
            ["name"] = "轮廓透明度",
            ["def"] = 70,
            ["max"] = 100,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Outline Transparency",
            ["callback"] = function(value)
                Config.Visuals.ESP.OutlineTransparency = value / 100
                ForEachPlayerCharacter(false, false)
            end})
        Modules.UI.VisualESP:toggle({["name"] = "死亡计数器esp", ["def"] = false, ["pointer"] = "Death Counter Without ESP", ["callback"] = function(enabled)
            Config.Visuals.ESP.DeathCounterESP = enabled
        end})
        Modules.UI.VisualESP:toggle({["name"] = "埼玉ult esp", ["def"] = false, ["pointer"] = "Saitama Ult Without ESP", ["callback"] = function(enabled)
            Config.Visuals.ESP.SaitamaUltESP = enabled
        end})
        Modules.UI.VisualESP:toggle({
            ["name"] = "名字/ult文本",
            ["def"] = true,
            ["pointer"] = "ESP Text Toggle",
            ["tooltip"] = "队员上方的大号文字（角色、终极技能百分比和名字）。它有自己的选项，无论是否使用高亮和框线都有效",
            ["callback"] = function(enabled)
                Modules.OnConfigChanged("Visuals.ESP.NoBillboards", "NoBillboards", not enabled)
            end})
        Modules.UI.VisualESP:keybind({["name"] = "添加朋友/敌人快捷键", ["def"] = nil, ["pointer"] = "Add Friend Keybind", ["callback"] = function(key)
            local Target = Mouse.Target
            if not Target then
                return
            end
            local Model = Target:FindFirstAncestorOfClass("Model")
            if not Model or not Model:FindFirstChildOfClass("Humanoid") then
                return
            end
            local Player = Players:FindFirstChild(Model.Name)
            if not Player then
                return
            end
            if not Tbl6[Player.Name] then
                Tbl6[Player.Name] = "Neutral"
            end
            if Tbl6[Player.Name] == "Friend" then
                Tbl6[Player.Name] = "Neutral"
            elseif Tbl6[Player.Name] == "Neutral" then
                Tbl6[Player.Name] = "Enemy"
            elseif Tbl6[Player.Name] == "Enemy" then
                Tbl6[Player.Name] = "Friend"
            end
            ApplyESP(Player, Model)
        end})
        Modules.UI.VisualUlt:toggle({["name"] = "自定义ult栏文本", ["def"] = false, ["pointer"] = "Custom Ultbar Text Toggle", ["callback"] = function(enabled)
            Modules.OnConfigChanged("Visuals.CustomUltbar.UltbarText.Enabled", "Custom Ultbar Text", enabled)
        end})
        Modules.UI.VisualUlt:textbox({
            ["name"] = "Ultbar Text",
            ["def"] = Config.Visuals.CustomUltbar.UltbarText.Text,
            ["placeholder"] = "",
            ["pointer"] = "Custom Ultbar Text",
            ["callback"] = function(text)
                Config.Visuals.CustomUltbar.UltbarText.Text = text
                Modules.OnConfigChanged(nil, "自定义ult栏颜色", Config.Visuals.CustomUltbar.UltbarText.Enabled)
            end})
        Modules.UI.VisualUlt:toggle({["name"] = "自定义ult栏颜色", ["def"] = false, ["pointer"] = "Custom Ultbar Color Toggle", ["callback"] = function(enabled)
            Modules.OnConfigChanged("Visuals.CustomUltbar.UltbarColor.Enabled", "Custom Ultbar Color", enabled)
        end})

        -- re-read the ult bar state for every tracked player
        GameData.refreshUltbar = function()
            if GameData.ultbarPending then
                return
            end
            GameData.ultbarPending = true
            task.delay(0.1, function() GameData.ultbarPending = false; if not IsUnloaded then pcall(ReadMagicHealthBar) end end)
        end
        Modules.UI.VisualUlt:colorpicker({
            ["name"] = "Ultbar Color",
            ["cpname"] = "",
            ["def"] = Config.Visuals.CustomUltbar.UltbarColor.Color,
            ["pointer"] = "Ultbar Color",
            ["callback"] = function(color)
                Config.Visuals.CustomUltbar.UltbarColor.Color = color
                GameData.refreshUltbar()
            end})
        Modules.UI.VisualColor:toggle({["name"] = "启用", ["def"] = false, ["pointer"] = "Custom Effects Toggle", ["callback"] = function(enabled)
            Modules.OnConfigChanged("Visuals.EffectsColor.Enabled", "Custom Effects Color", enabled)
        end})
        Modules.UI.VisualColor:colorpicker({
            ["name"] = "特效颜色",
            ["cpname"] = "",
            ["def"] = Config.Visuals.EffectsColor.Color,
            ["pointer"] = "Custom Effects Color",
            ["callback"] = function(color)
                Config.Visuals.EffectsColor.Color = color
                ApplyEffectsColor()
            end})
        Modules.UI.VisualChar:toggle({["name"] = "无头", ["def"] = false, ["pointer"] = "Headless Toggle", ["callback"] = function(enabled)
            Modules.OnConfigChanged("Visuals.Headless", "Headless", enabled)
        end})
        Modules.UI.VisualChar:toggle({["name"] = "断腿", ["def"] = false, ["pointer"] = "Korblox Toggle", ["callback"] = function(enabled)
            Modules.OnConfigChanged("Visuals.Korblox", "Korblox", enabled)
        end})
        Modules.UI.VisualChar:toggle({["name"] = "显示自己", ["def"] = false, ["pointer"] = "Self Chams Toggle", ["callback"] = function(enabled)
            Modules.OnConfigChanged("Visuals.SelfChams.Enabled", "SelfChams", enabled)
        end})
        Modules.UI.VisualChar:colorpicker({
            ["name"] = "显示自己颜色",
            ["cpname"] = "",
            ["def"] = Config.Visuals.SelfChams.Color,
            ["pointer"] = "Chams Color",
            ["callback"] = function(color)
                Config.Visuals.SelfChams.Color = color
                ApplySelfChams()
            end})
        Modules.UI.VisualChar:dropdown({
            ["name"] = "显示自己类型",
            ["def"] = "ForceField",
            ["max"] = 3,
            ["options"] = {"None", "ForceField", "Neon", "Glass", "SmoothPlastic", "Plastic", "Foil", "DiamondPlate"},
            ["pointer"] = "Chams Material",
            ["callback"] = function(option)
                Config.Visuals.SelfChams.Material = option
                ApplySelfChams()
            end})
        Modules.UI.VisualChar:slider({
            ["name"] = "填充透明度",
            ["def"] = 50,
            ["max"] = 100,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Chams Fill Transp",
            ["callback"] = function(value)
                Config.Visuals.SelfChams.FillTransparency = value / 100
                ApplySelfChams()
            end})
        Modules.UI.VisualChar:slider({
            ["name"] = "轮廓透明度",
            ["def"] = 0,
            ["max"] = 100,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Chams Outline Transp",
            ["callback"] = function(value)
                Config.Visuals.SelfChams.OutlineTransparency = value / 100
                ApplySelfChams()
            end})
        Modules.UI.VisualSky:toggle({["name"] = "启用", ["def"] = false, ["pointer"] = "Custom Sky Toggle", ["callback"] = function(enabled)
            Config.Visuals.Sky.Enabled = enabled
            PartCache.apply()
        end})
        Modules.UI.VisualSky:dropdown({
            ["name"] = "天空预设",
            ["def"] = Config.Visuals.Sky.Preset,
            ["max"] = 4,
            ["options"] = PartCache.order,
            ["pointer"] = "Custom Sky Preset",
            ["callback"] = function(option)
                Config.Visuals.Sky.Preset = option
                if Config.Visuals.Sky.Enabled then
                    PartCache.apply()
                end
            end})
        Modules.UI.VisualSky:slider({
            ["name"] = "星星数量",
            ["def"] = Config.Visuals.Sky.Stars,
            ["max"] = 5000,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Custom Sky Stars",
            ["callback"] = function(value)
                Config.Visuals.Sky.Stars = value
                if Config.Visuals.Sky.Enabled then
                    PartCache.apply()
                end
            end})
        Modules.UI.VisualSky:textbox({
            ["name"] = "天空盒自定义图片",
            ["def"] = "",
            ["placeholder"] = "image id",
            ["pointer"] = "Custom Sky Image",
            ["tooltip"] = "由“自定义天空盒”预设使用。输入图像资源ID（不是贴花ID），它将应用到所有六个面",
            ["callback"] = function(text)
                Config.Visuals.Sky.SkyboxId = text
                if Config.Visuals.Sky.Enabled and Config.Visuals.Sky.Preset == "Custom Skybox" then
                    PartCache.apply()
                end
            end})
        Modules.UI.VisualAtmosphere:toggle({["name"] = " 启用 ", ["def"] = false, ["pointer"] = "Atmosphere Toggle", ["callback"] = function(enabled)
            Modules.OnConfigChanged("Visuals.Atmosphere.Enabled", "Atmosphere", enabled)
        end})
        Modules.UI.VisualAtmosphere:colorpicker({
            ["name"] = "氛围色彩",
            ["cpname"] = "",
            ["def"] = Config.Visuals.Atmosphere.Color,
            ["pointer"] = "Atmosphere Color",
            ["callback"] = function(color)
                Config.Visuals.Atmosphere.Color = color
                if Config.Visuals.Atmosphere.Enabled then
                    SetAtmosphere(true)
                end
            end})
        Modules.UI.VisualAtmosphere:colorpicker({
            ["name"] = "褪色颜色",
            ["cpname"] = "",
            ["def"] = Config.Visuals.Atmosphere.Decay,
            ["pointer"] = "Atmosphere Decay Color",
            ["callback"] = function(color)
                Config.Visuals.Atmosphere.Decay = color
                if Config.Visuals.Atmosphere.Enabled then
                    SetAtmosphere(true)
                end
            end})
        Modules.UI.VisualAtmosphere:slider({
            ["name"] = "密度",
            ["def"] = 35,
            ["max"] = 100,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Atmosphere Density",
            ["callback"] = function(value)
                Config.Visuals.Atmosphere.Density = value / 100
                if Config.Visuals.Atmosphere.Enabled then
                    SetAtmosphere(true)
                end
            end})
        Modules.UI.VisualAtmosphere:slider({
            ["name"] = "阴霾",
            ["def"] = 0,
            ["max"] = 100,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Atmosphere Haze",
            ["callback"] = function(value)
                Config.Visuals.Atmosphere.Haze = value / 10
                if Config.Visuals.Atmosphere.Enabled then
                    SetAtmosphere(true)
                end
            end})
        Modules.UI.VisualAtmosphere:slider({
            ["name"] = "强光(画质高的不要用会掉帧)",
            ["def"] = 0,
            ["max"] = 100,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Atmosphere Glare",
            ["callback"] = function(value)
                Config.Visuals.Atmosphere.Glare = value / 100
                if Config.Visuals.Atmosphere.Enabled then
                    SetAtmosphere(true)
                end
            end})
        Modules.UI.Rage:toggle({["name"] = "无晕", ["def"] = false, ["pointer"] = "No Stun", ["callback"] = function(enabled)
            Config.Rage.NoStun = enabled
        end})
        Modules.UI.Rage:toggle({["name"] = "无减速", ["def"] = false, ["pointer"] = "No Slow", ["callback"] = function(enabled)
            Config.Rage.NoSlow = enabled
        end})
        Modules.UI.Rage:toggle({["name"] = "无疲劳", ["def"] = false, ["pointer"] = "No Fatigue", ["callback"] = function(enabled)
            Config.Rage.NoFatigue = enabled
        end})
        Modules.UI.Rage:toggle({["name"] = "没有无法跳跃", ["def"] = false, ["pointer"] = "No No Jump", ["callback"] = function(enabled)
            Config.Rage.AlwaysJump = enabled
        end})
        Modules.UI.Fling:textbox({["name"] = "输入甩飞目标", ["def"] = "", ["placeholder"] = "", ["pointer"] = "Fling Target", ["callback"] = function(text)
            Config.Rage.Fling.Target = text
        end})
        Modules.UI.Fling:toggle({["name"] = "循环甩飞", ["def"] = false, ["pointer"] = "Loop Fling", ["callback"] = function(enabled)
            Config.Rage.Fling.LoopFling = enabled
        end})
        Modules.UI.Fling:button({["name"] = "甩飞一次", ["callback"] = function()
            repeat
                local _sE20E
                for Index, Value in pairs(Players:GetPlayers()) do
                    if Value.Name == Config.Rage.Fling.Target or Value.DisplayName == Config.Rage.Fling.Target then
                        _sE20E = Value
                    end
                end
                if _sE20E then
                    local Character3 = _sE20E.Character
                    if Character3 then
                        ApplyDashVelocity(Character3)
                    end
                else
                    ShowNotification({["Title"] = "喵浪", ["Description"] = "目标不在此服务器", ["Source"] = "Fling"})
                    break
                end
                task.wait(3)
            until not Config.Rage.Fling.LoopFling
        end})
        Modules.UI.Fling:toggle({["name"] = " 反甩飞", ["def"] = false, ["pointer"] = "反甩飞", ["callback"] = function(enabled)
            DisconnectConn(FeatureConns.antifling)
            FeatureConns.antifling = nil
            if enabled then
                local CFrame2 = nil
                FeatureConns.antifling = SafeConnect(RunService.Heartbeat, function()
                    local _fQ9_vfz = RootPart
                    if not (_fQ9_vfz and _fQ9_vfz.Parent) then
                        return
                    end
                    local Moveme = tick() < GameData.boostUntil or _fQ9_vfz:FindFirstChild("moveme") or _fQ9_vfz:FindFirstChild("dodgevelocity")
                    if (not Moveme and _fQ9_vfz.AssemblyLinearVelocity.Magnitude > 250) or _fQ9_vfz.AssemblyAngularVelocity.Magnitude > 250 then
                        _fQ9_vfz.AssemblyAngularVelocity = Vector3.zero
                        _fQ9_vfz.AssemblyLinearVelocity = Vector3.zero
                        if CFrame2 then
                            _fQ9_vfz.CFrame = CFrame2
                        end
                    elseif _fQ9_vfz.AssemblyLinearVelocity.Magnitude < 50 and _fQ9_vfz.AssemblyAngularVelocity.Magnitude < 50 then
                        CFrame2 = _fQ9_vfz.CFrame
                    end
                end)
            end
        end})

    -- ========================================================================
    -- kill switch -- destroy the UI, disconnect everything
    -- ========================================================================

        Modules.Unload = function()
            if IsUnloaded then
                return
            end
            IsUnloaded = true
            pcall( function()
                if Modules.Lib then
                    if Modules.Lib.screen then
                        Modules.Lib.screen.Enabled = false
                        pcall(function() Modules.Lib.screen:Destroy() end)
                    end
                    if Modules.Lib.destroy then
                        pcall(function() Modules.Lib:destroy() end)
                    elseif Modules.Lib.connections then
                        for Index, Value in ipairs(Modules.Lib.connections) do
                            pcall(function() Value:Disconnect() end)
                        end
                    end
                end
                if NotifyLib and NotifyLib.Destroy then
                    pcall(NotifyLib.Destroy)
                end
            end)
            for Index in pairs(Tbl4) do
                Index:Disconnect()
            end
            table.clear(Tbl4)
            Tbl4 = {}
            for Index in pairs(Tbl5) do
                RunService:UnbindFromRenderStep(Index)
            end
            table.clear(Tbl5)
            Tbl5 = {}
            CancelTask(_i3Z2l)
            _i3Z2l = nil
            AutoLethalModule.armedUntil = 0
            AutoLethalModule.busy = false
            IsDashing = false
            Config.Misc.StretchEnabled = false
            Config.Misc.LockOnEnabled = false
            if Config.Misc.Magnet then
                Config.Misc.Magnet.Enabled = false
            end
            MagnetPull.stop()
            if Config.Rage.NoSideDashCooldown then
                Config.Rage.NoSideDashCooldown = false
                SpoofDashAttributes(false)
                if Character then
                    Character:SetAttribute("CustomSideDashCooldown", nil)
                end
            end
            Config.Rage.Fling.LoopFling = false
            Config.AutoTech.Enabled = false
            Config.AutoLethal.Enabled = false
            Config.PingSpoof.Enabled = false
            if Config.DeviceSpoof.Enabled then
                Config.DeviceSpoof.Enabled = false
                pcall(Modules.IconSpoof.restore)
            end
            Config.Autoblock.Enabled = false
            Config.Visuals.SelfChams.Enabled = false
            Config.Visuals.Atmosphere.Enabled = false
            Config.Visuals.Sky.Enabled = false
            Config.Visuals.MotionBlur.Enabled = false
            ReleaseBlock()
            DisconnectAll(Tbl)
            for Index, Value in pairs(Tbl2) do
                DisconnectAll(Value)
            end
            for Index, Value in pairs(Tbl3) do
                DisconnectAll(Value)
            end
            table.clear(Tbl)
            table.clear(Tbl2)
            table.clear(Tbl3)
            if _r6zpd then
                pcall(function() _r6zpd:Destroy() end)
                _r6zpd = nil
            end
            if AutoLethalModule.highlight then
                pcall(function() AutoLethalModule.highlight:Destroy() end)
                AutoLethalModule.highlight = nil
            end
            pcall(ForEachPlayerCharacter, true)
            pcall(NotifState.destroy)
            pcall(ApplySelfChams)
            pcall(SetAtmosphere, false)
            pcall(PartCache.restore)
            pcall(BlurState.set, false)
            task.spawn(pcall, PropBackup.restore, true)
            local _ud6LqH = Character
            if _ud6LqH then
                for Index, Value in ipairs(_ud6LqH:GetChildren()) do
                    if Value.Name == "KittyKorbloxCM" then
                        pcall(function() Value:Destroy() end)
                    end
                end
                local RightLeg = _ud6LqH:FindFirstChild("Right Leg")
                local KittyKorbloxSM = RightLeg and RightLeg:FindFirstChild("KittyKorbloxSM")
                if KittyKorbloxSM then
                    pcall(function() KittyKorbloxSM:Destroy() end)
                end
            end
            if Config.Visuals.Korblox and Humanoid and _ElMhN then
                local _JkBS2, _wRynk = Humanoid, _ElMhN
                task.spawn(function() pcall(function() _JkBS2:ApplyDescription(_wRynk) end) end)
            end
            if Humanoid and DefaultChar then
                pcall(function() Humanoid.AutoRotate = DefaultChar.AutoRotate; Humanoid.JumpPower = DefaultChar.JumpPower end)
            end
            if Head and DefaultChar and DefaultChar.HeadTransparency ~= nil then
                pcall(function() Head.Transparency = DefaultChar.HeadTransparency end)
            end
            if Face and DefaultChar and DefaultChar.FaceTransparency ~= nil then
                pcall(function() Face.Transparency = DefaultChar.FaceTransparency end)
            end
            ApplyQueuedProps()
            pcall(function() Lighting.GlobalShadows = _LMfeK.GlobalShadows end)
            pcall(function() Lighting.ClockTime = _LMfeK.ClockTime end)
            if _LMfeK.createdCC then
                pcall(function() ColorCorrectionEffect:Destroy() end)
            else
                pcall(function() ColorCorrectionEffect.Saturation = _LMfeK.Saturation end)
                pcall(function() ColorCorrectionEffect.Name = _LMfeK.originalCCName end)
            end
            pcall(function() CurrentCamera.FieldOfView = _LMfeK.FieldOfView end)
            pcall(function() workspace.FallenPartsDestroyHeight = FallenPartsDestroyHeight end)
            for Index, Value in ipairs({W, A, S, D, Q, Space, Enum.KeyCode.One, Enum.KeyCode.Two, Enum.KeyCode.Three, Enum.KeyCode.Four}) do
                pcall(ReleaseKey, Value)
            end
        end
        Modules.UI.Front:toggle({["name"] = "启用", ["def"] = false, ["pointer"] = "Custom Front Dash Enabled", ["callback"] = function(enabled)
            Config.Rage.CustomFrontDash.Enabled = enabled
        end})
        Modules.UI.Front:toggle({["name"] = "锁定快捷键", ["def"] = false, ["pointer"] = "Custom front only on kebab", ["callback"] = function(enabled)
            Config.Rage.CustomFrontDash.OnlyOnKeybind = enabled
        end})
        Modules.UI.Front:slider({
            ["name"] = "追踪距离",
            ["def"] = 10,
            ["max"] = 100,
            ["min"] = 1,
            ["rounding"] = true,
            ["pointer"] = "Front Dash Distance",
            ["callback"] = function(value)
                Config.Rage.CustomFrontDash.Distance = value / 10
            end})
        Modules.UI.Front:keybind({["name"] = "快捷键", ["def"] = nil, ["pointer"] = "front keybind", ["callback"] = function(key)
            if not Config.Rage.CustomFrontDash.Enabled then
                return
            end
            if FrontDash() then
                ApplySpeedBoost(GetPingSplit(Config.Rage.CustomFrontDash.Distance)[1], 0.05)
            end
        end})
        Modules.UI.Side:toggle({
            ["name"] = "无侧闪冷却时间",
            ["def"] = Config.Rage.NoSideDashCooldown,
            ["pointer"] = "No Side Dash Cooldown",
            ["tooltip"] = "移除侧向冲刺之间的冷却时间，以便你可以连续冲刺",
            ["callback"] = function(enabled)
                Config.Rage.NoSideDashCooldown = enabled
                if enabled then
                    pcall(function() if Character then Character:SetAttribute("CustomSideDashCooldown", 0) end end)
                    SpoofDashAttributes(true)
                else
                    pcall(function() if Character then Character:SetAttribute("CustomSideDashCooldown", nil); Character:SetAttribute("AfterimageDash", nil) end end)
                    SpoofDashAttributes(false)
                end
            end})
        Modules.UI.Side:toggle({["name"] = "启用", ["def"] = false, ["pointer"] = "Custom Side Dash Enabled", ["callback"] = function(enabled)
            Config.Rage.CustomSideDash.Enabled = enabled
        end})
        Modules.UI.Side:toggle({["name"] = "快捷键", ["def"] = false, ["pointer"] = "Side only on keybind", ["callback"] = function(enabled)
            Config.Rage.CustomSideDash.OnlyOnKeybind = enabled
        end})
        Modules.UI.Side:slider({
            ["name"] = "侧闪距离",
            ["def"] = 10,
            ["max"] = 100,
            ["min"] = 1,
            ["rounding"] = true,
            ["pointer"] = "Side Dash Distance",
            ["callback"] = function(value)
                Config.Rage.CustomSideDash.Distance = value / 10
            end})
        Modules.UI.Side:dropdown({
            ["name"] = "侧闪类型",
            ["def"] = Config.Rage.CustomSideDash.Side,
            ["max"] = 3,
            ["options"] = {"Right", "Left", "Straight"},
            ["pointer"] = "CustomSideDashType",
            ["callback"] = function(option)
                Config.Rage.CustomSideDash.Side = option
            end})
        Modules.UI.Side:keybind({["name"] = "快捷键", ["def"] = nil, ["pointer"] = "Side keybind", ["callback"] = function(key)
            if not Config.Rage.CustomSideDash.Enabled or not (Humanoid and RootPart and Humanoid.Health > 0) then
                return
            end
            ReleaseKey(W)
            ReleaseKey(S)
            if Config.Rage.CustomSideDash.Side == "Straight" then
                SetCameraAngle(90)
            end
            if Config.Rage.CustomSideDash.Side == "Straight" or Config.Rage.CustomSideDash.Side == "Right" then
                PressKey(D)
            elseif Config.Rage.CustomSideDash.Side == "Left" then
                PressKey(A)
            end
            if Config.Rage.CustomSideDash.Jump then
                PressKey(Space)
            end
            task.wait(0.005)
            TapKey(Q)
            if Config.Rage.CustomSideDash.RemoveInertia then
                task.wait(Config.Rage.CustomSideDash.RMIDelay)
                local Dodgevelocity = RootPart:FindFirstChild("dodgevelocity")
                if Config.Rage.CustomSideDash.RemoveInertia and Dodgevelocity then
                    Dodgevelocity:Destroy()
                    StopAnimationById(AnimIds.rsideDash)
                    StopAnimationById(AnimIds.lsideDash)
                end
            end
            ReleaseKey(Space)
            ReleaseKey(D)
            ReleaseKey(A)
            if Config.Rage.CustomSideDash.Side == "Straight" then
                SetCameraAngle(-90)
            end
            ApplySpeedBoost(Config.Rage.CustomSideDash.Distance, 0.05)
        end})
        Modules.UI.Side:toggle({["name"] = "跳跃", ["def"] = false, ["pointer"] = "SDJ", ["callback"] = function(enabled)
            Config.Rage.CustomSideDash.Jump = enabled
        end})
        Modules.UI.Side:toggle({["name"] = "消除惯性", ["def"] = false, ["pointer"] = "Remove Ineria", ["callback"] = function(enabled)
            Config.Rage.CustomSideDash.RemoveInertia = enabled
        end})
        Modules.UI.Side:slider({["name"] = "RM 惯性延迟", ["def"] = 70, ["max"] = 100, ["min"] = 1, ["rounding"] = true, ["pointer"] = "RMID", ["callback"] = function(value)
            Config.Rage.CustomSideDash.RMIDelay = value / 1000
        end})
        Modules.UI.Misc:toggle({["name"] = "显示攻击盒", ["def"] = false, ["pointer"] = "Display Hitbox", ["callback"] = function(enabled)
            if _r6zpd then
                pcall(function() _r6zpd:Destroy() end)
                _r6zpd = nil
            end
            DisconnectConn(FeatureConns.getping)
            DisconnectConn(FeatureConns.hitbox)
            FeatureConns.getping, FeatureConns.hitbox = nil, nil
            if enabled then
                _r6zpd = Instance.new("Part")
                _r6zpd.Size = Vector3.new(2, 2, 1)
                _r6zpd.Color = Color3.new(1, 0, 0)
                _r6zpd.Transparency = 0.5
                _r6zpd.Anchored = true
                _r6zpd.CanCollide = false
                _r6zpd.CanQuery = false
                _r6zpd.CanTouch = false
                _r6zpd.Name = "PingGhost"
                _r6zpd.Parent = workspace
                FeatureConns.getping = SafeConnect(RunService.Heartbeat, function(_LqBdY)
                    local Tick = tick()
                    if not (RootPart and RootPart.Parent) then
                        return
                    end
                    table.insert(Tbl7, {["time"] = Tick, ["cf"] = RootPart.CFrame})
                    while Tbl7[1] and Tick - Tbl7[1].time > 2 do
                        table.remove(Tbl7, 1)
                    end
                end)
                FeatureConns.hitbox = SafeConnect(RunService.RenderStepped, function()
                    local Tick = tick() - GetPing(1000)
                    local _y5TZl = SortByDistance(Tick)
                    if _y5TZl and _r6zpd then
                        _r6zpd.CFrame = _y5TZl
                    end
                end)
            end
        end})

        Modules.UI.Misc:button({["name"] = "重进", ["callback"] = function()
            if #Players:GetPlayers() <= 1 then
                game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer)
            else
                game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
            end
        end})
        Modules.UI.Misc:button({["name"] = "复制群聊", ["callback"] = function()
            local _JDiR8 = setclipboard or toclipboard or (Clipboard and Clipboard.set)
            if _JDiR8 then
                pcall(_JDiR8, _DTbHC)
                ShowNotification({["Title"] = "好的", ["Description"] = "copied " .. _DTbHC})
            else
                ShowNotification({["Title"] = "失败了", ["Description"] = "你的执行者无法复制，邀请是  " .. _DTbHC})
            end
        end})
        Modules.UI.Misc:button({["name"] = "关闭脚本", ["tooltip"] = "Shuts down the script immediately", ["callback"] = Modules.Unload})
        Modules.UI.Misc:keybind({["name"] = "GUI快捷键", ["def"] = Enum.KeyCode.RightShift, ["allowed"] = 0, ["pointer"] = "GUI Keybind", ["changeCallback"] = function(_kU_x0)
            Modules.Lib:setkey(_kU_x0)
            Modules.Lib.key = _kU_x0
        end})
        Modules.UI.Misc:toggle({["name"] = "屏幕拉伸", ["def"] = false, ["pointer"] = "Stretch Screen Toggle", ["callback"] = function(enabled)
            Config.Misc.StretchEnabled = enabled
            DisconnectConn(FeatureConns.stretch)
            FeatureConns.stretch = nil
            if enabled then
                FeatureConns.stretch = SafeConnect(RunService.RenderStepped, function()
                    CurrentCamera.CFrame = (CurrentCamera.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, Config.Misc.StretchValue, 0, 0, 0, 1))
                end)
            end
        end})
        
        Modules.UI.Misc:slider({
            ["name"] = "拉伸强度",
            ["def"] = 100,
            ["max"] = 120,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "Stretch Screen Value",
            ["callback"] = function(value)
                Config.Misc.StretchValue = value / 100
            end})
        Modules.UI.Misc:slider({
            ["name"] = "时间",
            ["def"] = math.floor(Lighting.ClockTime),
            ["max"] = 24,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "CycleTime",
            ["tooltip"] = "一天中的时间（-24）。拖动或点击框以输入",
            ["callback"] = function(value)
                SetProperty(Lighting, "ClockTime", value)
            end})
        Modules.UI.Misc:toggle({["name"] = "自瞄", ["def"] = false, ["pointer"] = "Lock On Enabled", ["callback"] = function(enabled)
            Config.Misc.LockOnEnabled = enabled
            DisconnectConn(FeatureConns.lockon)
            FeatureConns.lockon = nil
        end})
        Modules.UI.Misc:slider({
            ["name"] = "自瞄强度",
            ["def"] = 100,
            ["max"] = 100,
            ["min"] = 0,
            ["rounding"] = true,
            ["pointer"] = "lockonprec",
            ["callback"] = function(value)
                Config.Misc.LockOnPrecision = value / 100
            end})
        Modules.UI.Misc:keybind({["name"] = "快捷键", ["def"] = nil, ["pointer"] = "Lock On Keybind", ["callback"] = function(key)
            if not Config.Misc.LockOnEnabled then
                return
            end
            if FeatureConns.lockon then
                FeatureConns.lockon:Disconnect()
                FeatureConns.lockon = nil
            else
                local _J5kZQ = nil
                local _wdPkn = nil
                local _HVms6 = 100
                for Index, Value in pairs(Players:GetPlayers()) do
                    local Character3 = Value.Character
                    if Value ~= LocalPlayer and Character3 then
                        local RootPart2 = Character3:FindFirstChild("HumanoidRootPart")
                        local Humanoid2 = Character3:FindFirstChild("Humanoid")
                        if RootPart2 and Humanoid2 and Humanoid2.Health > 0 then
                            local _Vij_L, _wLk4K = CurrentCamera:WorldToViewportPoint(RootPart2.Position)
                            if _wLk4K then
                                local Vec2 = Vector2.new(Mouse.X, Mouse.Y)
                                local Vec22 = Vector2.new(_Vij_L.X, _Vij_L.Y)
                                local Dist = (Vec2 - Vec22).Magnitude
                                if Dist < _HVms6 then
                                    _HVms6 = Dist
                                    _J5kZQ = RootPart2
                                    _wdPkn = Humanoid2
                                end
                            end
                        end
                    end
                end
                if not _J5kZQ or not _wdPkn then
                    return
                end
                FeatureConns.lockon = SafeConnect(RunService.Heartbeat, function()
                    if not _J5kZQ.Parent or _wdPkn.Health <= 0 then
                        FeatureConns.lockon:Disconnect()
                        FeatureConns.lockon = nil
                        return
                    end
                    SetCameraAngle(nil, Tbl8.pos(_J5kZQ), false, false, Config.Misc.LockOnPrecision)
                end)
            end
        end})
        Modules.UI.Misc:toggle({["name"] = "手机ui开关按钮", ["def"] = Modules.IsMobile, ["pointer"] = "Mobile KW Button Toggle", ["callback"] = function(enabled)
            Modules.ToggleMobileButton(enabled)
        end})
        Modules.UI.Notifs:toggle({["name"] = "启用通知", ["def"] = true, ["pointer"] = "Notifications Toggle", ["callback"] = function(enabled)
            Config.Notifications.GlobalEnabled = enabled
        end})
        Modules.UI.Notifs:toggle({["name"] = "Ult通知", ["def"] = true, ["pointer"] = "Ult Notifications Toggle", ["callback"] = function(enabled)
            Config.Notifications.UltEnabled = enabled
        end})
        Modules.UI.Notifs:toggle({["name"] = "死亡计数器通知", ["def"] = true, ["pointer"] = "Death Counter Notifications Toggle", ["callback"] = function(enabled)
            Config.Notifications.DeathCounterEnabled = enabled
        end})
        Modules.UI.Notifs:toggle({["name"] = "自动tech通知", ["def"] = true, ["pointer"] = "Auto Tech Notifications Toggle", ["callback"] = function(enabled)
            Config.Notifications.AutoTechEnabled = enabled
        end})
        Modules.UI.Notifs:toggle({["name"] = "甩飞通知", ["def"] = true, ["pointer"] = "Fling Notifications Toggle", ["callback"] = function(enabled)
            Config.Notifications.FlingEnabled = enabled
        end})
        Modules.Pages.Combat:openpage()
    end
    for Index, Value in pairs(Players:GetPlayers()) do
        Modules.ClearPlayerConnections(Value)
    end
    SafeConnect(Players.PlayerAdded, Modules.ClearPlayerConnections)
    SafeConnect(Players.PlayerRemoving, function(_H4H9K)
        DisconnectAll(Tbl3[_H4H9K])
        DisconnectAll(Tbl2[_H4H9K])
        Tbl3[_H4H9K] = nil
        Tbl2[_H4H9K] = nil
        Tbl6[_H4H9K.Name] = nil
    end)
    SyncPropBackup(true)
    if LocalPlayer.Character then
        task.spawn(pcall, BindLocalCharacter, LocalPlayer.Character)
    end
    SafeConnect(LocalPlayer.CharacterAdded, function(_CsHCpB) task.spawn(pcall, BindLocalCharacter, _CsHCpB) end)
    SafeConnect(LocalPlayer.CharacterRemoving, function(_RSNI01_) pcall(RunCleanup) end)
    if MapRefs.Thrown and MapRefs.Thrown.DescendantAdded then
        SafeConnect(MapRefs.Thrown.DescendantAdded, ApplyPartVisuals)
    end
    SafeConnect(MapRefs.Terrain.DescendantAdded, ApplyPartVisuals)
    SafeConnect(Lighting:GetPropertyChangedSignal("GlobalShadows"), function()
        if Config.Visuals.NoShadows and Lighting.GlobalShadows then
            Lighting.GlobalShadows = false
        end
    end)
    SafeConnect(Lighting:GetPropertyChangedSignal("ClockTime"), function()
        if PartCache.locking or not Config.Visuals.Sky.Enabled then
            return
        end
        local Preset = PartCache.presets[Config.Visuals.Sky.Preset]
        if Preset and math.abs(Lighting.ClockTime - Preset.clock) > 0.05 then
            PartCache.locking = true
            Lighting.ClockTime = Preset.clock
            PartCache.locking = false
        end
    end)
    SafeConnect(Lighting.ChildAdded, function(inst)
        if Config.Visuals.Sky.Enabled and (inst:IsA("Sky") or inst:IsA("Atmosphere")) then
            if inst.Name ~= "KittySky" and inst.Name ~= "KittySkyAtmosphere" then
                task.defer(function() if Config.Visuals.Sky.Enabled then PartCache.apply(true) end end)
            end
        end
    end)
    SafeConnect(LocalPlayer:GetAttributeChangedSignal("S_AutoUnequip"), function() SAutoUnequip = LocalPlayer:GetAttribute("S_AutoUnequip") end)
    SafeConnect(UserInputService.InputBegan, function(input, _ZSpdp)
        if _ZSpdp then
            return
        end
        if input.KeyCode == Q and Character then
            if not UserInputService:IsKeyDown(D) and not UserInputService:IsKeyDown(A) and Config.Misc.NoDashEndLag and
                not UserInputService:IsKeyDown(S) and Character:FindFirstChild("UsedDash") then
                FrontDash()
            elseif Config.Rage.NoSideDashCooldown and (UserInputService:IsKeyDown(D) or UserInputService:IsKeyDown(A)) and Character then
                local InDash = Character:FindFirstChild("InDash")
                if InDash then
                    InDash:Destroy()
                end
                local UsedDash = Character:FindFirstChild("UsedDash")
                if UsedDash then
                    UsedDash:Destroy()
                end
            end
        end
    end)
    SafeConnect(RunService.Heartbeat, function()
        if Humanoid and IsDashing then
            Humanoid.AutoRotate = false
        end
        if Config.Rage.NoSideDashCooldown and Character then
            if Character:GetAttribute("CustomSideDashCooldown") ~= 0 then
                pcall(Character.SetAttribute, Character, "CustomSideDashCooldown", 0)
            end
            local InDash = Character:FindFirstChild("InDash")
            if InDash then
                pcall(InDash.Destroy, InDash)
            end
            local UsedDash = Character:FindFirstChild("UsedDash")
            if UsedDash then
                pcall(UsedDash.Destroy, UsedDash)
            end
            SpoofDashAttributes(true)
        end
    end)
    if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then
        Modules.OptimizeMobile()
    end
end)()
-- validation: source=PASS formatted=PASS