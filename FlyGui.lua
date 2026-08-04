-- ============================================
-- FlyGUI.lua - Negen Hub Fly GUI Module
-- by Thanh Khôi
-- ============================================
-- Standalone module: UI + logic Fly GUI
--
-- CÁCH DÙNG (từ main script):
--   local FlyGUI = loadstring(game:HttpGet("RAW_URL_CUA_BAN"))()
--   FlyGUI.Init({
--       LocalPlayer       = LocalPlayer,
--       RunService        = RunService,
--       UserInputService  = UserInputService,
--       TweenService      = TweenService,
--       parentGuiSafe     = parentGuiSafe,  -- function(gui) -> parent an toàn
--       notify            = notify,          -- function(title, content, dur)
--       setToggle         = setToggle,       -- function(flagName, value)
--       getHRP            = getHRP,          -- function(player) -> HRP
--       getHum            = getHum,          -- function(player) -> Humanoid
--   })
--   FlyGUI.Create()    -- mở GUI
--   FlyGUI.Destroy()   -- đóng GUI
--   FlyGUI.OnRespawn() -- reset state khi character respawn
-- ============================================

local M = {}

local deps -- được set qua M.Init

-- State nội bộ của module
local gui       = nil
local enabled   = false
local speed     = 1
local tpwalking = false
local bodyVel   = nil
local bodyGyro  = nil
local conn      = nil

-- Danh sách HumanoidStateType để bật/tắt khi fly
local FLY_STATES = {
    Enum.HumanoidStateType.Climbing, Enum.HumanoidStateType.FallingDown,
    Enum.HumanoidStateType.Flying,   Enum.HumanoidStateType.Freefall,
    Enum.HumanoidStateType.GettingUp, Enum.HumanoidStateType.Jumping,
    Enum.HumanoidStateType.Landed,   Enum.HumanoidStateType.Physics,
    Enum.HumanoidStateType.PlatformStanding, Enum.HumanoidStateType.Ragdoll,
    Enum.HumanoidStateType.Running,  Enum.HumanoidStateType.RunningNoPhysics,
    Enum.HumanoidStateType.Seated,   Enum.HumanoidStateType.StrafingNoPhysics,
    Enum.HumanoidStateType.Swimming,
}

local function setHumanoidStates(hum, on)
    for _, st in ipairs(FLY_STATES) do hum:SetStateEnabled(st, on) end
end

local function getHRP() return deps.getHRP(deps.LocalPlayer) end
local function getHum() return deps.getHum(deps.LocalPlayer) end

-- ── tpwalking: chạy song song nhiều thread theo speed ──
local function startTpwalking()
    tpwalking = false
    for _ = 1, speed do
        task.spawn(function()
            local hb = deps.RunService.Heartbeat
            tpwalking = true
            local chr = deps.LocalPlayer.Character
            local hum = chr and chr:FindFirstChildWhichIsA("Humanoid")
            while tpwalking and hb:Wait() and chr and hum and hum.Parent do
                if hum.MoveDirection.Magnitude > 0 then
                    chr:TranslateBy(hum.MoveDirection)
                end
            end
        end)
    end
end

-- ── Tắt fly: dọn BodyVelocity/Gyro/connection, khôi phục humanoid ──
local function stopFly()
    enabled  = false
    tpwalking = false
    local hum = getHum()
    if hum then
        hum.PlatformStand = false
        setHumanoidStates(hum, true)
        hum:ChangeState(Enum.HumanoidStateType.RunningNoPhysics)
    end
    if bodyVel then bodyVel:Destroy(); bodyVel = nil end
    if bodyGyro then bodyGyro:Destroy(); bodyGyro = nil end
    if conn then conn:Disconnect(); conn = nil end
    local char = deps.LocalPlayer.Character
    local anim = char and char:FindFirstChild("Animate")
    if anim then anim.Disabled = false end
end

-- ── Bật fly ──
local function startFly()
    enabled = true
    startTpwalking()

    local char = deps.LocalPlayer.Character
    if char then
        local anim = char:FindFirstChild("Animate")
        if anim then anim.Disabled = true end
        local hum = char:FindFirstChildOfClass("Humanoid") or char:FindFirstChildOfClass("AnimationController")
        if hum then
            for _, v in next, hum:GetPlayingAnimationTracks() do v:AdjustSpeed(0) end
        end
    end

    local hum = getHum()
    if hum then
        setHumanoidStates(hum, false)
        hum:ChangeState(Enum.HumanoidStateType.Swimming)
        hum.PlatformStand = true
    end

    local hrp = getHRP()
    if hrp then
        bodyVel = Instance.new("BodyVelocity")
        bodyVel.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
        bodyVel.Velocity = Vector3.new(0, 0, 0)
        bodyVel.Parent = hrp

        bodyGyro = Instance.new("BodyGyro")
        bodyGyro.MaxTorque = Vector3.new(math.huge, math.huge, math.huge)
        bodyGyro.P = 9e4
        bodyGyro.Parent = hrp

        local UIS = deps.UserInputService
        conn = deps.RunService.RenderStepped:Connect(function()
            if not enabled or not hrp.Parent then return end
            local camCF = workspace.CurrentCamera.CFrame
            local moveDir = Vector3.new(0, 0, 0)
            if UIS:IsKeyDown(Enum.KeyCode.W) then moveDir += camCF.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.S) then moveDir -= camCF.LookVector end
            if UIS:IsKeyDown(Enum.KeyCode.A) then moveDir -= camCF.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.D) then moveDir += camCF.RightVector end
            if UIS:IsKeyDown(Enum.KeyCode.Space) then moveDir += Vector3.new(0,1,0) end
            if UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
                moveDir -= Vector3.new(0,1,0)
            end
            bodyVel.Velocity = moveDir.Magnitude > 0 and moveDir.Unit * (speed * 50) or Vector3.new(0,0,0)
            bodyGyro.CFrame = camCF
        end)
    end
end

-- ── Helper tạo Instance nhanh ──
local function new(class, props, parent)
    local inst = Instance.new(class)
    for k, v in pairs(props or {}) do
        if k ~= "Parent" then inst[k] = v end
    end
    inst.Parent = parent or (props and props.Parent)
    return inst
end

-- ── Tạo Fly GUI ──
local function createFlyGui()
    if gui then return end

    local ScreenGui = new("ScreenGui", {
        Name = "FlyGUI",
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        ResetOnSpawn = false,
    })
    deps.parentGuiSafe(ScreenGui)

    local TweenService = deps.TweenService

    -- Main Window
    local MainFrame = new("Frame", {
        Name = "MainWindow",
        Size = UDim2.new(0, 260, 0, 220),
        Position = UDim2.new(0.5, -130, 0.5, -110),
        BackgroundColor3 = Color3.fromRGB(18, 18, 24),
        BorderSizePixel = 0,
        Active = true,
        Draggable = true,
    }, ScreenGui)
    new("UICorner", { CornerRadius = UDim.new(0, 12) }, MainFrame)
    new("UIStroke", {
        Color = Color3.fromRGB(80, 120, 255),
        Thickness = 1.5,
        Transparency = 0.4,
    }, MainFrame)

    -- Shadow
    new("ImageLabel", {
        Name = "Shadow",
        Size = UDim2.new(1, 30, 1, 30),
        Position = UDim2.new(0, -15, 0, -15),
        BackgroundTransparency = 1,
        Image = "rbxassetid://6015897843",
        ImageColor3 = Color3.fromRGB(0, 0, 0),
        ImageTransparency = 0.5,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(49, 49, 450, 450),
        ZIndex = -1,
    }, MainFrame)

    -- Title Bar
    local TitleBar = new("Frame", {
        Name = "TitleBar",
        Size = UDim2.new(1, 0, 0, 36),
        BackgroundColor3 = Color3.fromRGB(25, 25, 35),
        BorderSizePixel = 0,
    }, MainFrame)
    new("UICorner", { CornerRadius = UDim.new(0, 12) }, TitleBar)
    new("Frame", {
        Size = UDim2.new(1, 0, 0, 12),
        Position = UDim2.new(0, 0, 1, -12),
        BackgroundColor3 = Color3.fromRGB(25, 25, 35),
        BorderSizePixel = 0,
    }, TitleBar)
    new("TextLabel", {
        Size = UDim2.new(1, -80, 1, 0),
        Position = UDim2.new(0, 12, 0, 0),
        BackgroundTransparency = 1,
        Text = "✈ Fly GUI",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 14,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, TitleBar)

    -- Close + Minimize
    local CloseBtn = new("TextButton", {
        Name = "CloseBtn",
        Size = UDim2.new(0, 24, 0, 24),
        Position = UDim2.new(1, -30, 0, 6),
        BackgroundColor3 = Color3.fromRGB(255, 70, 70),
        Text = "✕",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 12,
        Font = Enum.Font.GothamBold,
        BorderSizePixel = 0,
    }, TitleBar)
    new("UICorner", { CornerRadius = UDim.new(0, 6) }, CloseBtn)

    local MinBtn = new("TextButton", {
        Name = "MinBtn",
        Size = UDim2.new(0, 24, 0, 24),
        Position = UDim2.new(1, -58, 0, 6),
        BackgroundColor3 = Color3.fromRGB(255, 190, 50),
        Text = "—",
        TextColor3 = Color3.fromRGB(0, 0, 0),
        TextSize = 14,
        Font = Enum.Font.GothamBold,
        BorderSizePixel = 0,
    }, TitleBar)
    new("UICorner", { CornerRadius = UDim.new(0, 6) }, MinBtn)

    -- Content
    local Content = new("Frame", {
        Name = "Content",
        Size = UDim2.new(1, -20, 1, -46),
        Position = UDim2.new(0, 10, 0, 42),
        BackgroundTransparency = 1,
    }, MainFrame)

    -- Fly toggle button
    local FlyToggle = new("TextButton", {
        Name = "FlyToggle",
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundColor3 = Color3.fromRGB(40, 40, 55),
        Text = "🚀 FLY: OFF",
        TextColor3 = Color3.fromRGB(180, 180, 180),
        TextSize = 15,
        Font = Enum.Font.GothamBold,
        BorderSizePixel = 0,
    }, Content)
    new("UICorner", { CornerRadius = UDim.new(0, 8) }, FlyToggle)
    local flyStroke = new("UIStroke", {
        Color = Color3.fromRGB(100, 100, 120),
        Thickness = 1,
    }, FlyToggle)

    -- Speed label + display
    new("TextLabel", {
        Size = UDim2.new(0, 80, 0, 20),
        Position = UDim2.new(0, 0, 0, 50),
        BackgroundTransparency = 1,
        Text = "SPEED",
        TextColor3 = Color3.fromRGB(140, 140, 160),
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, Content)

    local SpeedDisplay = new("TextLabel", {
        Name = "SpeedDisplay",
        Size = UDim2.new(0, 50, 0, 30),
        Position = UDim2.new(0.5, -25, 0, 72),
        BackgroundColor3 = Color3.fromRGB(30, 30, 42),
        Text = "1",
        TextColor3 = Color3.fromRGB(120, 200, 255),
        TextSize = 18,
        Font = Enum.Font.GothamBold,
        BorderSizePixel = 0,
    }, Content)
    new("UICorner", { CornerRadius = UDim.new(0, 8) }, SpeedDisplay)
    new("UIStroke", {
        Color = Color3.fromRGB(80, 150, 255),
        Thickness = 1,
        Transparency = 0.5,
    }, SpeedDisplay)

    local MinusBtn = new("TextButton", {
        Size = UDim2.new(0, 36, 0, 30),
        Position = UDim2.new(0.5, -75, 0, 72),
        BackgroundColor3 = Color3.fromRGB(255, 80, 80),
        Text = "−",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 20,
        Font = Enum.Font.GothamBold,
        BorderSizePixel = 0,
    }, Content)
    new("UICorner", { CornerRadius = UDim.new(0, 8) }, MinusBtn)

    local PlusBtn = new("TextButton", {
        Size = UDim2.new(0, 36, 0, 30),
        Position = UDim2.new(0.5, 39, 0, 72),
        BackgroundColor3 = Color3.fromRGB(80, 200, 120),
        Text = "+",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 20,
        Font = Enum.Font.GothamBold,
        BorderSizePixel = 0,
    }, Content)
    new("UICorner", { CornerRadius = UDim.new(0, 8) }, PlusBtn)

    -- Vertical label
    new("TextLabel", {
        Size = UDim2.new(0, 120, 0, 20),
        Position = UDim2.new(0, 0, 0, 112),
        BackgroundTransparency = 1,
        Text = "VERTICAL MOVE",
        TextColor3 = Color3.fromRGB(140, 140, 160),
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, Content)

    local UpBtn = new("TextButton", {
        Size = UDim2.new(0.48, 0, 0, 34),
        Position = UDim2.new(0, 0, 0, 134),
        BackgroundColor3 = Color3.fromRGB(60, 130, 255),
        Text = "▲ UP",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        BorderSizePixel = 0,
    }, Content)
    new("UICorner", { CornerRadius = UDim.new(0, 8) }, UpBtn)

    local DownBtn = new("TextButton", {
        Size = UDim2.new(0.48, 0, 0, 34),
        Position = UDim2.new(0.52, 0, 0, 134),
        BackgroundColor3 = Color3.fromRGB(180, 80, 255),
        Text = "▼ DOWN",
        TextColor3 = Color3.fromRGB(255, 255, 255),
        TextSize = 13,
        Font = Enum.Font.GothamBold,
        BorderSizePixel = 0,
    }, Content)
    new("UICorner", { CornerRadius = UDim.new(0, 8) }, DownBtn)

    -- Mini Frame (khi minimize)
    local MiniFrame = new("Frame", {
        Name = "MiniFrame",
        Size = UDim2.new(0, 44, 0, 44),
        Position = UDim2.new(0, 10, 0.5, -22),
        BackgroundColor3 = Color3.fromRGB(25, 25, 35),
        Visible = false,
    }, ScreenGui)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, MiniFrame)
    new("UIStroke", {
        Color = Color3.fromRGB(80, 120, 255),
        Thickness = 2,
    }, MiniFrame)
    local MiniBtn = new("TextButton", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 1,
        Text = "✈",
        TextColor3 = Color3.fromRGB(120, 200, 255),
        TextSize = 20,
        Font = Enum.Font.GothamBold,
    }, MiniFrame)

    -- ========== Hover ==========
    local function addHover(btn, normal, hover)
        btn.MouseEnter:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundColor3 = hover }):Play()
        end)
        btn.MouseLeave:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.15), { BackgroundColor3 = normal }):Play()
        end)
    end
    addHover(FlyToggle, Color3.fromRGB(40,40,55),   Color3.fromRGB(55,55,75))
    addHover(MinusBtn,  Color3.fromRGB(255,80,80),  Color3.fromRGB(255,110,110))
    addHover(PlusBtn,   Color3.fromRGB(80,200,120), Color3.fromRGB(110,230,150))
    addHover(UpBtn,     Color3.fromRGB(60,130,255), Color3.fromRGB(90,160,255))
    addHover(DownBtn,   Color3.fromRGB(180,80,255), Color3.fromRGB(210,120,255))
    addHover(CloseBtn,  Color3.fromRGB(255,70,70),  Color3.fromRGB(255,100,100))
    addHover(MinBtn,    Color3.fromRGB(255,190,50), Color3.fromRGB(255,210,90))

    -- ========== FLY TOGGLE ==========
    local function updateFlyUI()
        if enabled then
            FlyToggle.Text = "🚀 FLY: ON"
            FlyToggle.TextColor3 = Color3.fromRGB(80, 255, 150)
            flyStroke.Color = Color3.fromRGB(80, 255, 150)
        else
            FlyToggle.Text = "🚀 FLY: OFF"
            FlyToggle.TextColor3 = Color3.fromRGB(180, 180, 180)
            flyStroke.Color = Color3.fromRGB(100, 100, 120)
        end
    end

    FlyToggle.MouseButton1Click:Connect(function()
        if enabled then stopFly() else startFly() end
        updateFlyUI()
    end)

    -- ========== UP / DOWN hold ==========
    local function bindHold(btn, dy)
        local conn2
        btn.MouseButton1Down:Connect(function()
            conn2 = btn.MouseEnter:Connect(function()
                while conn2 do
                    task.wait()
                    local hrp = getHRP()
                    if hrp then hrp.CFrame *= CFrame.new(0, dy, 0) end
                end
            end)
        end)
        btn.MouseLeave:Connect(function()
            if conn2 then conn2:Disconnect(); conn2 = nil end
        end)
    end
    bindHold(UpBtn,   1)
    bindHold(DownBtn, -1)

    -- ========== Speed +/- ==========
    local function bumpSpeedDisplay()
        TweenService:Create(SpeedDisplay, TweenInfo.new(0.1), { Size = UDim2.new(0,56,0,34) }):Play()
        task.wait(0.1)
        TweenService:Create(SpeedDisplay, TweenInfo.new(0.1), { Size = UDim2.new(0,50,0,30) }):Play()
    end

    PlusBtn.MouseButton1Click:Connect(function()
        speed += 1
        SpeedDisplay.Text = tostring(speed)
        bumpSpeedDisplay()
        if enabled then startTpwalking() end
    end)

    MinusBtn.MouseButton1Click:Connect(function()
        if speed <= 1 then
            SpeedDisplay.Text = "MIN"
            SpeedDisplay.TextColor3 = Color3.fromRGB(255, 80, 80)
            task.wait(0.8)
            SpeedDisplay.Text = tostring(speed)
            SpeedDisplay.TextColor3 = Color3.fromRGB(120, 200, 255)
        else
            speed -= 1
            SpeedDisplay.Text = tostring(speed)
            bumpSpeedDisplay()
            if enabled then startTpwalking() end
        end
    end)

    -- ========== Close / Minimize ==========
    CloseBtn.MouseButton1Click:Connect(function()
        if enabled then stopFly(); updateFlyUI() end
        TweenService:Create(MainFrame, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
            Size = UDim2.new(0, 0, 0, 0),
            Position = UDim2.new(0.5, 0, 0.5, 0)
        }):Play()
        task.wait(0.3)
        ScreenGui:Destroy()
        gui = nil
        deps.setToggle("FlyGuiToggle", false)
    end)

    MinBtn.MouseButton1Click:Connect(function()
        MainFrame.Visible = false
        MiniFrame.Visible = true
    end)

    MiniBtn.MouseButton1Click:Connect(function()
        MiniFrame.Visible = false
        MainFrame.Visible = true
        MainFrame.Size = UDim2.new(0, 0, 0, 0)
        TweenService:Create(MainFrame, TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Size = UDim2.new(0, 260, 0, 220)
        }):Play()
    end)

    -- Entrance animation
    MainFrame.Size = UDim2.new(0,0,0,0)
    MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
    TweenService:Create(MainFrame, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.new(0, 260, 0, 220),
        Position = UDim2.new(0.5, -130, 0.5, -110)
    }):Play()

    gui = ScreenGui
end

local function destroyFlyGui()
    if enabled then stopFly() end
    if gui then gui:Destroy(); gui = nil end
end

-- ============================================
-- PUBLIC API
-- ============================================
function M.Init(d) deps = d end
function M.Create()  createFlyGui() end
function M.Destroy() destroyFlyGui() end
function M.OnRespawn()
    local char = deps.LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then hum.PlatformStand = false end
    local anim = char and char:FindFirstChild("Animate")
    if anim then anim.Disabled = false end
    enabled = false
    tpwalking = false
end

return M
