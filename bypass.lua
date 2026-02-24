-- [[ S L A D K O V8.6 - EXPERIMENTAL BYPASS SYSTEM ]]
-- КОД ПОЛНОСТЬЮ РАЗВЕРНУТ. БЕЗ СОКРАЩЕНИЙ. ВСЕ ФУНКЦИИ СОХРАНЕНЫ.
-- UPDATE: Удален старый Invisible, Anchor Fly переименован в Invisible Mode (Anchor).

local Fluent = loadstring(game:HttpGet("https://github.com/dawid-scripts/Fluent/releases/latest/download/main.lua"))()
local SaveManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/SaveManager.lua"))()
local InterfaceManager = loadstring(game:HttpGet("https://raw.githubusercontent.com/dawid-scripts/Fluent/master/Addons/InterfaceManager.lua"))()

-- Настройка окна
local Window = Fluent:CreateWindow({
    Title = "S L A D K O | [DM ARENA]",
    SubTitle = "Module: V8.6 ANCHOR EDITION",
    TabWidth = 160,
    Size = UDim2.fromOffset(580, 460), 
    Acrylic = false, 
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.LeftControl
})

-- Создание вкладок
local Tabs = {
    Combat = Window:AddTab({ Title = "Combat", Icon = "crosshair" }),
    Visuals = Window:AddTab({ Title = "Visuals", Icon = "eye" }),
    Movement = Window:AddTab({ Title = "Movement", Icon = "zap" }),
    Bypass = Window:AddTab({ Title = "Bypass", Icon = "shield-off" }),
    Misc = Window:AddTab({ Title = "Misc", Icon = "settings" })
}

local Options = Fluent.Options
local Camera = workspace.CurrentCamera
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

-- Глобальные переменные состояния
local Aiming = false
local PredictionValue = 0.15
local CurrentTarget = nil

-- Переменные для Fly Engine (Теперь под брендом Invisible)
local Flying = false
local FlyControl = {f = 0, b = 0, l = 0, r = 0, q = 0, e = 0}
local FlyConnection = nil

-- [[ 0. BYPASS ENGINE (SILENCERS) ]]

local function InitiateBypass()
    local success, err = pcall(function()
        if not getrawmetatable then return end
        local RawMetatable = getrawmetatable(game)
        local OldNamecall = RawMetatable.__namecall
        
        if setreadonly then setreadonly(RawMetatable, false) end

        RawMetatable.__namecall = newcclosure(function(Self, ...)
            local Method = getnamecallmethod()
            if not checkcaller() then
                if Method == "FireServer" then
                    if tostring(Self) == "AntiCheat_Report" or tostring(Self) == "AntiCheatWebhook" or tostring(Self) == "AC_Bypass" or tostring(Self) == "PositionLog" then
                        return nil
                    end
                end
            end
            return OldNamecall(Self, ...)
        end)
        
        if setreadonly then setreadonly(RawMetatable, true) end
        
        if hookmetamethod then
            local OldIndex = nil
            OldIndex = hookmetamethod(game, "__index", function(Self, Key)
                if not checkcaller() and tostring(Self) == "Humanoid" and (Key == "WalkSpeed" or Key == "JumpPower") then
                    return 16
                end
                return OldIndex(Self, Key)
            end)
        end
    end)
    if not success then warn("Bypass Initialization Issue: " .. tostring(err)) end
end

task.spawn(InitiateBypass)

-- Защита свойств персонажа
local function ProtectCharacter(char)
    local props = char:WaitForChild("Properties", 10)
    task.spawn(function()
        while char and char.Parent do
            if Flying then
                if props:FindFirstChild("IsFalling") then props.IsFalling.Value = false end
                if props:FindFirstChild("IsRunning") then props.IsRunning.Value = true end
            end
            task.wait(0.1)
        end
    end)
end

LocalPlayer.CharacterAdded:Connect(ProtectCharacter)
if LocalPlayer.Character then ProtectCharacter(LocalPlayer.Character) end

-- Отрисовка FOV круга
local FOVCircle = Drawing.new("Circle")
FOVCircle.Thickness = 1
FOVCircle.NumSides = 100
FOVCircle.Filled = false
FOVCircle.Transparency = 1
FOVCircle.Visible = false

-- [[ 1. COMBAT SECTION ]]

Tabs.Combat:AddToggle("AimbotEnabled", {Title = "Enable Aimbot", Default = false})

Tabs.Combat:AddDropdown("AimMode", {
    Title = "Aimbot Mode (FOV Pos)",
    Values = {"Mouse", "Center Screen"},
    Default = "Mouse"
})

Tabs.Combat:AddSlider("PredictSlider", {
    Title = "Aimbot Prediction",
    Default = 0.15,
    Min = 0,
    Max = 1,
    Rounding = 2,
    Callback = function(Value)
        PredictionValue = Value
    end
})

local AimBind = Tabs.Combat:AddKeybind("AimKey", {
    Title = "Aimbot Key",
    Mode = "Hold",
    Default = "E", 
    Callback = function(Value)
        Aiming = Value
    end
})

Tabs.Combat:AddDropdown("TargetPart", {
    Title = "Target Bone",
    Values = {"Head", "HumanoidRootPart", "UpperTorso"},
    Default = "Head"
})

Tabs.Combat:AddSlider("AimbotFOV", {
    Title = "Aimbot FOV Radius",
    Min = 10,
    Max = 800,
    Default = 100,
    Rounding = 0
})

Tabs.Combat:AddSection("Hitbox Expansion (Risky)")

Tabs.Combat:AddToggle("BigHead", {Title = "Expand Head Hitbox", Default = false})

Tabs.Combat:AddSlider("HeadSize", {
    Title = "Head Size",
    Min = 1,
    Max = 30,
    Default = 10,
    Rounding = 0
})

-- [[ 2. VISUALS SECTION ]]

Tabs.Visuals:AddToggle("ShowBoxes", {Title = "Show 2D Boxes", Default = false})

Tabs.Visuals:AddColorpicker("BoxColor", {
    Title = "ESP Color",
    Default = Color3.fromRGB(255, 255, 255)
})

Tabs.Visuals:AddToggle("ShowNames", {Title = "Show Player Names", Default = false})

Tabs.Visuals:AddToggle("ShowHealth", {Title = "Show Health Points", Default = false})

Tabs.Visuals:AddSection("Wallhack / Chams")

Tabs.Visuals:AddToggle("UseChams", {Title = "Enable Chams", Default = false})

Tabs.Visuals:AddColorpicker("ChamsFill", {
    Title = "Chams Fill Color",
    Default = Color3.fromRGB(255, 0, 0)
})

Tabs.Visuals:AddSlider("ChamsTrans", {
    Title = "Chams Transparency",
    Min = 0,
    Max = 1,
    Default = 0.5,
    Rounding = 1
})

-- [[ 3. MOVEMENT SECTION ]]

Tabs.Movement:AddSlider("SpeedSlider", {
    Title = "WalkSpeed / CFrame Speed",
    Min = 16,
    Max = 350,
    Default = 16,
    Rounding = 0
})

Tabs.Movement:AddSection("Jump Settings")

Tabs.Movement:AddToggle("JumpMaster", {Title = "Enable Jump Mods", Default = false})

Tabs.Movement:AddSlider("JumpHeight", {
    Title = "Jump Height",
    Min = 50,
    Max = 700,
    Default = 50,
    Rounding = 0
})

Tabs.Movement:AddToggle("InfJump", {Title = "Infinite Jump (Impulse)", Default = false})

Tabs.Movement:AddToggle("NoCDJump", {Title = "No Cooldown Jump", Default = false})

Tabs.Movement:AddSection("Invisible Mode (Anchor)")

local FlyToggle = Tabs.Movement:AddToggle("FlyEnable", {Title = "Enable Invisible (Anchor)", Default = false})

Tabs.Movement:AddSlider("FlySpeed", {
    Title = "Invisible Move Speed",
    Min = 10,
    Max = 500,
    Default = 30,
    Rounding = 0
})

local FlyBind = Tabs.Movement:AddKeybind("FlyBind", {
    Title = "Invisible Toggle Key",
    Mode = "Toggle",
    Default = "X", 
    Callback = function(Value)
        FlyToggle:SetValue(Value)
    end
})

-- [[ 4. BYPASS SECTION ]]

Tabs.Bypass:AddToggle("AntiReport", {Title = "Silent Anti-Report", Default = true})
Tabs.Bypass:AddToggle("HitboxSpoof", {Title = "Hitbox Guard Spoof", Default = true})

Tabs.Bypass:AddSection("Movement Bypasses")

Tabs.Bypass:AddToggle("SpeedBypass", {
    Title = "Speed CFrame Bypass", 
    Default = true 
})
Tabs.Bypass:AddToggle("JumpBypass", {Title = "Jump CFrame Bypass", Default = false})

-- [[ 5. ENGINE - ESP & VISUALS ]]

local ESP_Table = {}

local function RemoveESP(Player)
    if ESP_Table[Player] then
        for _, DrawingObj in pairs(ESP_Table[Player]) do
            DrawingObj.Visible = false
            DrawingObj:Destroy()
        end
        ESP_Table[Player] = nil
    end
end

local function CreateESP(Player)
    ESP_Table[Player] = {
        Box = Drawing.new("Square"),
        Name = Drawing.new("Text"),
        HP = Drawing.new("Text")
    }
    
    local Draw = ESP_Table[Player]
    Draw.Box.Thickness = 1
    Draw.Box.Filled = false
    
    Draw.Name.Size = 14
    Draw.Name.Center = true
    Draw.Name.Outline = true
    
    Draw.HP.Size = 13
    Draw.HP.Outline = true
end

RunService.RenderStepped:Connect(function()
    FOVCircle.Visible = Options.AimbotEnabled.Value
    FOVCircle.Radius = Options.AimbotFOV.Value
    FOVCircle.Color = Options.BoxColor.Value
    
    if Options.AimMode.Value == "Mouse" then
        FOVCircle.Position = UserInputService:GetMouseLocation()
    else
        FOVCircle.Position = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    end

    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer then
            if p.Character and p.Character:FindFirstChild("HumanoidRootPart") and p.Character:FindFirstChild("Humanoid") then
                
                if not ESP_Table[p] then 
                    CreateESP(p) 
                end
                
                local Char = p.Character
                local Root = Char.HumanoidRootPart
                local Hum = Char.Humanoid
                local Draw = ESP_Table[p]
                
                local Pos, OnScreen = Camera:WorldToViewportPoint(Root.Position)
                
                if OnScreen then
                    local Distance = (Camera.CFrame.Position - Root.Position).Magnitude
                    local Factor = 1 / (Distance * math.tan(math.rad(Camera.FieldOfView / 2))) * 1000
                    local Width = 3.5 * Factor 
                    local Height = 5.0 * Factor
                    
                    Draw.Box.Visible = Options.ShowBoxes.Value
                    Draw.Box.Size = Vector2.new(Width, Height)
                    Draw.Box.Position = Vector2.new(Pos.X - Width/2, Pos.Y - Height/2)
                    Draw.Box.Color = Options.BoxColor.Value
                    
                    Draw.Name.Visible = Options.ShowNames.Value
                    Draw.Name.Text = p.Name
                    Draw.Name.Position = Vector2.new(Pos.X, Pos.Y - Height/2 - 15)
                    Draw.Name.Color = Options.BoxColor.Value
                    
                    Draw.HP.Visible = Options.ShowHealth.Value
                    Draw.HP.Text = math.floor(Hum.Health) .. " HP"
                    Draw.HP.Position = Vector2.new(Pos.X + Width/2 + 5, Pos.Y - Height/2)
                    Draw.HP.Color = Color3.fromHSV(math.clamp(Hum.Health/Hum.MaxHealth, 0, 1) * 0.4, 1, 1)
                    
                    local High = Char:FindFirstChild("SladkoHighlight")
                    if Options.UseChams.Value then
                        if not High then
                            High = Instance.new("Highlight", Char)
                            High.Name = "SladkoHighlight"
                        end
                        High.FillColor = Options.ChamsFill.Value
                        High.FillTransparency = Options.ChamsTrans.Value
                        High.OutlineTransparency = 0
                    elseif High then
                        High:Destroy()
                    end
                    
                    if Options.BigHead.Value and Char:FindFirstChild("Head") then
                        Char.Head.Size = Vector3.new(Options.HeadSize.Value, Options.HeadSize.Value, Options.HeadSize.Value)
                        Char.Head.CanCollide = false
                        Char.Head.Transparency = (Options.HitboxSpoof.Value and 1) or 0.6
                    elseif Char:FindFirstChild("Head") then
                        Char.Head.Size = Vector3.new(1.2, 1.2, 1.2)
                        Char.Head.Transparency = 0 
                    end
                else
                    Draw.Box.Visible = false
                    Draw.Name.Visible = false
                    Draw.HP.Visible = false
                end
            else
                if ESP_Table[p] then
                    ESP_Table[p].Box.Visible = false
                    ESP_Table[p].Name.Visible = false
                    ESP_Table[p].HP.Visible = false
                end
            end
        end
    end
end)

Players.PlayerRemoving:Connect(function(p)
    RemoveESP(p)
    if CurrentTarget == p then CurrentTarget = nil end
end)

-- [[ 6. ENGINE - AIMBOT LOGIC ]]

local function GetOrigin()
    if Options.AimMode.Value == "Mouse" then
        return UserInputService:GetMouseLocation()
    else
        return Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
    end
end

local function IsValid(p)
    if p and p.Character and p.Character:FindFirstChild(Options.TargetPart.Value) and p.Character:FindFirstChild("Humanoid") then
        return p.Character.Humanoid.Health > 0
    end
    return false
end

local function GetClosestPlayer()
    local Target = nil
    local MaxDist = Options.AimbotFOV.Value
    local OriginPos = GetOrigin()
    
    for _, p in pairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and IsValid(p) then
            local Bone = p.Character[Options.TargetPart.Value]
            local Pos, OnScreen = Camera:WorldToViewportPoint(Bone.Position)
            
            if OnScreen then
                local Mag = (Vector2.new(Pos.X, Pos.Y) - OriginPos).Magnitude
                if Mag < MaxDist then
                    MaxDist = Mag
                    Target = p
                end
            end
        end
    end
    return Target
end

RunService.RenderStepped:Connect(function()
    local IsAimKeyDown = false
    local Success, State = pcall(function() return AimBind:GetState() end)
    if Success then IsAimKeyDown = State end
    
    if Options.AimbotEnabled.Value and (Aiming or IsAimKeyDown) then
        local OriginPos = GetOrigin()
        
        if CurrentTarget and IsValid(CurrentTarget) then
            local Bone = CurrentTarget.Character[Options.TargetPart.Value]
            local Pos, OnScreen = Camera:WorldToViewportPoint(Bone.Position)
            local DistanceToFOV = (Vector2.new(Pos.X, Pos.Y) - OriginPos).Magnitude
            
            if not OnScreen or DistanceToFOV > (Options.AimbotFOV.Value * 1.5) then
                CurrentTarget = GetClosestPlayer()
            end
        else
            CurrentTarget = GetClosestPlayer()
        end
        
        if CurrentTarget and IsValid(CurrentTarget) then
            local AimPart = CurrentTarget.Character[Options.TargetPart.Value]
            local RootPart = CurrentTarget.Character:FindFirstChild("HumanoidRootPart")
            
            if RootPart then
                local FinalPos = AimPart.Position + (RootPart.Velocity * PredictionValue)
                Camera.CFrame = CFrame.new(Camera.CFrame.Position, FinalPos)
            end
        end
    else
        CurrentTarget = nil
    end
end)

-- [[ 7. ENGINE - INVISIBLE (ANCHOR) LOGIC ]]

local function StartAnchorFly()
    local Char = LocalPlayer.Character
    local Root = Char and Char:FindFirstChild("HumanoidRootPart")
    local Hum = Char and Char:FindFirstChildOfClass("Humanoid")
    if not Root or not Hum then return end

    Flying = true
    Root.Anchored = true

    FlyConnection = RunService.RenderStepped:Connect(function(Delta)
        if not Flying then return end
        
        local moveDir = (Camera.CFrame.LookVector * (FlyControl.f + FlyControl.b) + 
                         Camera.CFrame.RightVector * (FlyControl.l + FlyControl.r) + 
                         Vector3.new(0, 1, 0) * (FlyControl.q + FlyControl.e))
        
        if moveDir.Magnitude > 0 then
            Root.CFrame = Root.CFrame + (moveDir.Unit * Options.FlySpeed.Value * Delta)
        end
        
        Root.CFrame = CFrame.new(Root.Position) * Camera.CFrame.Rotation
    end)
end

local function StopAnchorFly()
    Flying = false
    if FlyConnection then
        FlyConnection:Disconnect()
        FlyConnection = nil
    end
    local Char = LocalPlayer.Character
    local Root = Char and Char:FindFirstChild("HumanoidRootPart")
    local Hum = Char and Char:FindFirstChildOfClass("Humanoid")
    
    if Root then Root.Anchored = false end
    if Hum then Hum:ChangeState(Enum.HumanoidStateType.Landed) end
end

Options.FlyEnable:OnChanged(function(Value)
    if Value then StartAnchorFly() else StopAnchorFly() end
end)

-- Управление (Клавиши)
UserInputService.InputBegan:Connect(function(Input, GPE)
    if GPE then return end
    
    if Input.KeyCode == Enum.KeyCode.W then FlyControl.f = 1 end
    if Input.KeyCode == Enum.KeyCode.S then FlyControl.b = -1 end
    if Input.KeyCode == Enum.KeyCode.A then FlyControl.l = -1 end
    if Input.KeyCode == Enum.KeyCode.D then FlyControl.r = 1 end
    if Input.KeyCode == Enum.KeyCode.E then FlyControl.q = 1 end
    if Input.KeyCode == Enum.KeyCode.Q then FlyControl.e = -1 end

    -- INF JUMP LOGIC
    if Input.KeyCode == Enum.KeyCode.Space and Options.JumpMaster.Value and Options.InfJump.Value then
        local Char = LocalPlayer.Character
        local Hum = Char and Char:FindFirstChildOfClass("Humanoid")
        local Root = Char and Char:FindFirstChild("HumanoidRootPart")
        
        if Hum and Root and not Flying then
            Hum:ChangeState(Enum.HumanoidStateType.Jumping)
            task.wait(0.02)
            Root.Velocity = Vector3.new(Root.Velocity.X, Options.JumpHeight.Value * 0.9, Root.Velocity.Z)
        end
    end
end)

UserInputService.InputEnded:Connect(function(Input)
    if Input.KeyCode == Enum.KeyCode.W then FlyControl.f = 0 end
    if Input.KeyCode == Enum.KeyCode.S then FlyControl.b = 0 end
    if Input.KeyCode == Enum.KeyCode.A then FlyControl.l = 0 end
    if Input.KeyCode == Enum.KeyCode.D then FlyControl.r = 0 end
    if Input.KeyCode == Enum.KeyCode.E then FlyControl.q = 0 end
    if Input.KeyCode == Enum.KeyCode.Q then FlyControl.e = 0 end
end)

-- Общий цикл обновлений
RunService.Heartbeat:Connect(function(Delta)
    local Char = LocalPlayer.Character
    local Root = Char and Char:FindFirstChild("HumanoidRootPart")
    local Hum = Char and Char:FindFirstChildOfClass("Humanoid")
    
    if Root and Hum then
        if not Flying then
            if Options.SpeedBypass.Value and Hum.MoveDirection.Magnitude > 0 then
                local CustomSpeed = Options.SpeedSlider.Value
                local MoveVector = Hum.MoveDirection * (CustomSpeed * Delta)
                Root.CFrame = Root.CFrame + MoveVector
            else
                Hum.WalkSpeed = Options.SpeedSlider.Value
            end
            
            if Options.JumpMaster.Value then
                Hum.JumpPower = Options.JumpHeight.Value
                if Options.NoCDJump.Value and UserInputService:IsKeyDown(Enum.KeyCode.Space) and Hum.FloorMaterial ~= Enum.Material.Air then
                    Hum:ChangeState(Enum.HumanoidStateType.Jumping)
                end
            end
        end
    end
end)

-- Инициализация
InterfaceManager:SetLibrary(Fluent)
SaveManager:SetLibrary(Fluent)
InterfaceManager:BuildInterfaceSection(Tabs.Misc)
SaveManager:BuildConfigSection(Tabs.Misc)

Window:SelectTab(1)
