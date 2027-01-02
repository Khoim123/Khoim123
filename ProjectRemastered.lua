local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local Players           = game:GetService("Players")
local CoreGui           = game:GetService("CoreGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace         = game:GetService("Workspace")
local RunService        = game:GetService("RunService")
local HttpService       = game:GetService("HttpService")
local TeleportService   = game:GetService("TeleportService")

Sea1, Sea2 = false, false
local PlaceId = game.PlaceId
if PlaceId == 75616037906915 then
Sea1 = true
else 
Sea2 = true
end

repeat task.wait() until game:IsLoaded() and Players.LocalPlayer
local player = Players.LocalPlayer
if player.Team == nil then
    ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("TeamChosen"):FireServer("Pirates")
end

local Fluent = loadstring(game:HttpGet("https://raw.githubusercontent.com/Khoim123/Fluent/refs/heads/master/Main.lua?t=" .. os.time()))()

Fluent:Notify({
    Title = "Negen Hub",
    Content = "Script Loading...",
    Duration = 5
})

-- ============================================
-- WINDOW
-- ============================================
local Window = Fluent:CreateWindow({
    Title = "Negen Hub",
    SubTitle = "by Thanh Khôi",
    TabWidth = 120,
    Size = UDim2.fromOffset(520, 460),
    Acrylic = false,
    Theme = "Dark",
    MinimizeKey = Enum.KeyCode.RightControl,
})
local Options = Fluent.Options

-- ============================================
-- TÌM SCREENGUI CỦA FLUENT & NÚT BẬT/TẮT UI
-- ============================================
local BTN_REST_SIZE  = 52
local BTN_PRESS_SIZE = 48
local DRAG_THRESHOLD = 8
local MIN_VISIBLE_PX = 4

local function getContainers()
    local list = {}
    if gethui then
        local ok, hui = pcall(gethui)
        if ok and hui then table.insert(list, hui) end
    end
    table.insert(list, CoreGui)
    local ok, pg = pcall(function()
        return player:FindFirstChild("PlayerGui") or player:WaitForChild("PlayerGui", 3)
    end)
    if ok and pg then table.insert(list, pg) end
    return list
end

local function findFluentGui(win)
    if win and win.Root and win.Root.Parent then
        local p = win.Root.Parent
        if p:IsA("ScreenGui") then return p end
    end
    if Fluent and Fluent.Root and Fluent.Root:IsA("ScreenGui") then
        return Fluent.Root
    end
    if Fluent and Fluent.Windows then
        for _, w in pairs(Fluent.Windows) do
            if w.Root and w.Root.Parent and w.Root.Parent:IsA("ScreenGui") then
                return w.Root.Parent
            end
        end
    end
    for _, c in ipairs(getContainers()) do
        local ok, children = pcall(function() return c:GetChildren() end)
        if ok and children then
            for _, gui in ipairs(children) do
                if gui:IsA("ScreenGui") and gui.Name:lower():find("fluent", 1, true) then
                    return gui
                end
            end
        end
    end
    return nil
end

local fluentGui = findFluentGui(Window)

local function toggleGui()
    if not (fluentGui and fluentGui.Parent) then
        fluentGui = findFluentGui(Window)
    end
    if fluentGui and fluentGui.Parent then
        fluentGui.Enabled = not fluentGui.Enabled
    end
end

if not UserInputService.TouchEnabled then
    UserInputService.InputBegan:Connect(function(input, gpe)
        if not gpe and input.KeyCode == Enum.KeyCode.LeftControl then
            toggleGui()
        end
    end)
else
    local function parentSafe(gui)
        local ok = pcall(function()
            if gethui then
                local hui = gethui()
                if hui then gui.Parent = hui end
            end
            if not gui.Parent then gui.Parent = CoreGui end
        end)
        if not ok or not gui.Parent then
            pcall(function() gui.Parent = CoreGui end)
        end
        if not gui.Parent then
            gui.Parent = player:WaitForChild("PlayerGui")
        end
    end

    local MobileGui = Instance.new("ScreenGui")
    MobileGui.Name = "FluentToggleGui"
    MobileGui.ResetOnSpawn = false
    MobileGui.DisplayOrder = 9999
    MobileGui.IgnoreGuiInset = true
    parentSafe(MobileGui)

    local ToggleButton = Instance.new("ImageButton")
    ToggleButton.Name = "ToggleBtn"
    ToggleButton.Size = UDim2.new(0, BTN_REST_SIZE, 0, BTN_REST_SIZE)
    ToggleButton.Position = UDim2.new(0, 70, 0, 40)
    ToggleButton.Image = "rbxassetid://108674032232259"
    ToggleButton.BackgroundTransparency = 1
    ToggleButton.AutoButtonColor = false
    ToggleButton.Parent = MobileGui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 14)
    corner.Parent = ToggleButton

    local activeInput, dragStartPos, btnStartPos, dragMoved, pressTween, inputChangedConn

    local function clampPosition(pos)
        local cam = Workspace.CurrentCamera
        if not cam then return pos end
        local vs = cam.ViewportSize
        if vs.X <= 0 or vs.Y <= 0 then return pos end
        return UDim2.new(
            pos.X.Scale, math.clamp(pos.X.Offset, -BTN_REST_SIZE + MIN_VISIBLE_PX, vs.X - MIN_VISIBLE_PX),
            pos.Y.Scale, math.clamp(pos.Y.Offset, MIN_VISIBLE_PX, vs.Y - BTN_REST_SIZE - MIN_VISIBLE_PX)
        )
    end

    local function cancelState(skipTween)
        activeInput, dragMoved, dragStartPos, btnStartPos = nil, false, nil, nil
        if inputChangedConn then inputChangedConn:Disconnect(); inputChangedConn = nil end
        if pressTween then pressTween:Cancel(); pressTween = nil end
        if not skipTween and ToggleButton.Parent then
            TweenService:Create(ToggleButton, TweenInfo.new(0.1), {
                Size = UDim2.new(0, BTN_REST_SIZE, 0, BTN_REST_SIZE)
            }):Play()
        end
    end

    ToggleButton.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        if activeInput then return end
        activeInput  = input
        dragMoved    = false
        dragStartPos = input.Position
        btnStartPos  = ToggleButton.Position
        pressTween = TweenService:Create(ToggleButton, TweenInfo.new(0.1), {
            Size = UDim2.new(0, BTN_PRESS_SIZE, 0, BTN_PRESS_SIZE)
        })
        pressTween:Play()
        inputChangedConn = input.Changed:Connect(function(prop)
            if prop == "UserInputState" and input.UserInputState == Enum.UserInputState.Cancel then
                cancelState(false)
            end
        end)
    end)

    UserInputService.InputChanged:Connect(function(input)
        if not activeInput or input ~= activeInput then return end
        if input.UserInputType ~= Enum.UserInputType.MouseMovement
            and input.UserInputType ~= Enum.UserInputType.Touch then return end
        local delta = input.Position - dragStartPos
        if delta.Magnitude > DRAG_THRESHOLD then
            dragMoved = true
            ToggleButton.Position = clampPosition(UDim2.new(
                btnStartPos.X.Scale, btnStartPos.X.Offset + delta.X,
                btnStartPos.Y.Scale, btnStartPos.Y.Offset + delta.Y
            ))
        end
    end)

    UserInputService.InputEnded:Connect(function(input)
        if not activeInput or input ~= activeInput then return end
        local wasDrag = dragMoved
        cancelState(true)
        if ToggleButton.Parent then
            TweenService:Create(ToggleButton, TweenInfo.new(0.15, Enum.EasingStyle.Back), {
                Size = UDim2.new(0, BTN_REST_SIZE, 0, BTN_REST_SIZE)
            }):Play()
        end
        if not wasDrag then toggleGui() end
    end)

    local lastCamConn
    local function attachViewportGuard(cam)
        if lastCamConn then
            lastCamConn:Disconnect()
            lastCamConn = nil
        end
        if not cam then return end
        lastCamConn = cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
            if ToggleButton.Parent and not activeInput then
                ToggleButton.Position = clampPosition(ToggleButton.Position)
            end
        end)
    end
    attachViewportGuard(Workspace.CurrentCamera)
    Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        attachViewportGuard(Workspace.CurrentCamera)
    end)
end

--!nolint
-- ============================================
-- TWEEN ENGINE
-- ============================================
local character = player.Character or player.CharacterAdded:Wait()
local part: BasePart = character:WaitForChild("HumanoidRootPart")

local connection: RBXScriptConnection? = nil
local tweening = false

function StopTween(): boolean
    local wasTweening = tweening
    tweening = false
    if connection then
        connection:Disconnect()
        connection = nil
    end
    return wasTweening
end

function TweenTo(target: CFrame, speed: number, easing: ((number) -> number)?): number
    assert(typeof(target) == "CFrame", "TweenTo: tham số 1 phải là CFrame")
    assert(type(speed) == "number" and speed > 0, "TweenTo: tốc độ phải là số dương (studs/s)")

    if tweening then
        StopTween()
    end

    local startCF = part.CFrame
    local distance = (target.Position - startCF.Position).Magnitude

    if distance < 1e-4 then
        part.CFrame = target
        return 0
    end

    local duration = distance / speed
    local ease = easing or function(a: number): number
        return a
    end

    local elapsed = 0
    tweening = true

    connection = RunService.Heartbeat:Connect(function(dt: number)
        if not part or part.Parent == nil then
            StopTween()
            return
        end

        elapsed += dt
        local alpha = math.clamp(elapsed / duration, 0, 1)

        part.CFrame = startCF:Lerp(target, ease(alpha))

        if alpha >= 1 then
            part.CFrame = target
            StopTween()
        end
    end)

    return duration
end

-- ============================================
-- TABS
-- ============================================
local Tabs = {
    Shop = Window:AddTab({ Title = "Shop" }),
    SettingsFarm = Window:AddTab({ Title = "Settings Farm" }),
    LocalPlayertabs = Window:AddTab({ Title = "LocalPlayer", Icon = "" }),
    Farming = Window:AddTab({ Title = "Farming", Icon = "" }),
    Travel = Window:AddTab({ Title = "Travel", Icon = "" }),
    Settings = Window:AddTab({ Title = "Settings", Icon = "settings" })
}

-- ============================================
-- CONFIG: TỰ LƯU & KHÔI PHỤC (workspace/NegenHub/config.json)
-- ============================================
local CONFIG_DIR = "NegenHub"
local CONFIG_FILE = ("Project Remastered_%s.json"):format(player.Name)
local CONFIG_PATH = CONFIG_DIR .. "/" .. CONFIG_FILE

local Config = {}
local canFS = (type(writefile) == "function" and type(readfile) == "function")
do
    local ok, data = pcall(function()
        if canFS and isfile and isfile(CONFIG_PATH) then
            return HttpService:JSONDecode(readfile(CONFIG_PATH))
        end
    end)
    if ok and type(data) == "table" then Config = data end
end

local savePending = false
local warnedFS = false
local function SaveConfig()
    if not canFS then
        if not warnedFS then
            warnedFS = true
            Fluent:Notify({ Title = "Negen Hub", Content = "Executor không hỗ trợ writefile — không lưu được config.", Duration = 6 })
        end
        return
    end
    pcall(function()
        if makefolder and isfolder and not isfolder(CONFIG_DIR) then makefolder(CONFIG_DIR) end
        writefile(CONFIG_PATH, HttpService:JSONEncode(Config))
    end)
end

-- Gom thay đổi, 1s sau mới ghi file (tránh ghi liên tục khi kéo slider)
local function QueueSave()
    if savePending then return end
    savePending = true
    task.delay(1, function()
        savePending = false
        SaveConfig()
    end)
end

-- Default lấy từ config nếu đã lưu
local function cfg(key, fallback)
    local v = Config[key]
    if v == nil then return fallback end
    return v
end

-- ============================================
-- LEVEL & QUEST DATA (Level nằm trực tiếp trên Player)
-- ============================================
local function getLevel()
    local lvObj = player:FindFirstChild("Level")
    if not lvObj then
        local data = player:FindFirstChild("Data")
        lvObj = data and data:FindFirstChild("Level")
    end
    return lvObj and lvObj.Value or nil
end

local function checklv()
    local lv = getLevel()
    if not lv then return nil end

    -- Quest Bandit: level 1-9 (vẫn nhận quest như cũ)
    if lv >= 1 and lv < 10 then
        return {
            npcquest = "Bandit Quest Giver",
            npccf = CFrame.new(1059.37195, 17.4500008, 1550.42297, 0.939700544, 0, -0.341998369, 0, 1, 0, 0.341998369, 0, 0.939700544),
            mob = "Bandit",
            mobcf = CFrame.new(1232.51709, 20.6814613, 1539.78906, -0.984812617, 0, -0.173621148, 0, 1, 0, 0.173621148, 0, -0.984812617),
            Number = 1,
            Table = "BanditQuest1",
        }
    elseif lv >= 10 and lv < 40 then
        -- Lv 10-100: farm Royal Soldier (Skylands), KHÔNG nhận nhiệm vụ
        -- (>100 tạm vẫn Royal Soldier để farm không đứng im, có data mob mới thì thêm mốc)
        return {
            mob = "Royal Soldier",
            mobcf = CFrame.new(-7946.9502, 5610.93652, -1824.01306, -0.173624277, 0, -0.984811902, 0, 1, 0, 0.984811902, 0, -0.173624277),
            NoQuest = true, -- cờ báo cho vòng farm: bỏ qua bước quest
        }
    elseif lv >= 40 and lv < 60 then
        return {
            npcquest = "Pirate Adventurer",
            npccf = CFrame.new(-1141.07495, 4.0999999, 3831.55005, 0.965929627, -0, -0.258804798, 0, 1, -0, 0.258804798, 0, 0.965929627),
            mob = "Brute",
            mobcf = CFrame.new(-1048.64343, 13.6913252, 4405.35938, 0.999391913, -0, -0.0348687991, 0, 1, -0, 0.0348687991, 0, 0.999391913),
            Number = 2,
            Table = "BuggyQuest1",
        }
    elseif lv >= 60 and lv < 75 then
        return {
            npcquest = "Desert Adventurer",
            npccf = CFrame.new(894.489014, 5.13999987, 4392.43408, 0.819155693, -0, -0.573571265, 0, 1, -0, 0.573571265, 0, 0.819155693),
            mob = "Desert Bandit",
            mobcf = CFrame.new(931.704895, 5.14744186, 4534.03271, 1, 0, 0, 0, 1, 0, 0, 0, 1),
            Number = 1,
            Table = "DesertQuest",
        }
    elseif lv >= 75 and lv < 90 then
        return {
            npcquest = "Desert Adventurer",
            npccf = CFrame.new(894.489014, 5.13999987, 4392.43408, 0.819155693, -0, -0.573571265, 0, 1, -0, 0.573571265, 0, 0.819155693),
            mob = "Desert Officer",
            mobcf = CFrame.new(1664.67639, 18.7478714, 4317.79102, -0.341745615, 0, 0.939792514, 0, 1, 0, -0.939792514, 0, -0.341745615),
            Number = 2,
            Table = "DesertQuest",
        }
    elseif lv >= 90 and lv < 100 then
        return {
            npcquest = "Villager",
            npccf = CFrame.new(1389.74402, 86.1360016, -1298.90796, -0.342042685, 0, 0.939684391, 0, 1, 0, -0.939684391, 0, -0.342042685),
            mob = "Snow Bandit",
            mobcf = CFrame.new(1381.32471, 85.9705887, -1464.94336, -0.965929747, 0, 0.258804798, 0, 1, 0, -0.258804798, 0, -0.965929747),
            Number = 1,
            Table = "SnowQuest",
        }
    elseif lv >= 100 and lv < 120 then
        return {
            npcquest = "Villager",
            npccf = CFrame.new(1389.74402, 86.1360016, -1298.90796, -0.342042685, 0, 0.939684391, 0, 1, 0, -0.939684391, 0, -0.342042685),
            mob = "Snowman",
            mobcf = CFrame.new(1035.97852, 104.463905, -1489.35962, -0.707134247, 0, 0.707079291, 0, 1, 0, -0.707079291, 0, -0.707134247),
            Number = 2,
            Table = "SnowQuest",
        }
    elseif lv >= 120 and lv < 150 then
        return {
            npcquest = "Marine",
            npccf = CFrame.new(-5039.58594, 27.3500004, 4324.68018, 0, 0, -1, 0, 1, 0, 1, 0, 0),
            mob = "Chief Petty Officer",
            mobcf = CFrame.new(-4923.10742, 24.5, 4076.94165, -0.996191859, 0, 0.0871884301, 0, 1, 0, -0.0871884301, 0, -0.996191859),
            Number = 1,
            Table = "MarineQuest2",
        }
    elseif lv >= 150 and lv < 175 then
        return {
            npcquest = "Sky Adventurer",
            npccf = CFrame.new(-4839.52979, 716.369019, -2619.44189, 0.866007268, 0, 0.500031412, 0, 1, 0, -0.500031412, 0, 0.866007268),
            mob = "Sky Bandit",
            mobcf = CFrame.new(-4944.96875, 281.914551, -2784.90552, 0.992550731, -0, -0.121831827, 0, 1, -0, 0.121831827, 0, 0.992550731),
            Number = 1,
            Table = "SkyQuest",
        }
    elseif lv >= 175 and lv < 250 then
        return {
            npcquest = "Sky Adventurer",
            npccf = CFrame.new(-4839.52979, 716.369019, -2619.44189, 0.866007268, 0, 0.500031412, 0, 1, 0, -0.500031412, 0, 0.866007268),
            mob = "Dark Master",
            mobcf = CFrame.new(-5171.18018, 387.350006, -2243.01416, 0.358377755, 0, 0.933576643, 0, 1, 0, -0.933576643, 0, 0.358377755),
            Number = 2,
            Table = "SkyQuest",
        }
    elseif lv >= 250 and lv < 275 then
        return {
            npcquest = "Colosseum Quest Giver",
            npccf = CFrame.new(-1580.047, 6.08704805, -2986.4751, -0.515037298, 0, -0.857167721, 0, 1, 0, 0.857167721, 0, -0.515037298),
            mob = "Toga Warrior",
            mobcf = CFrame.new(-1799.86157, 11.8789568, -2852.52515, -0.829036593, 0, -0.559194624, 0, 1, 0, 0.559194624, 0, -0.829036593),
            Number = 1,
            Table = "ColosseumQuest",
        }
    elseif lv >= 275 and lv < 300 then
        return {
            npcquest = "Colosseum Quest Giver",
            npccf = CFrame.new(-1580.047, 6.08704805, -2986.4751, -0.515037298, 0, -0.857167721, 0, 1, 0, 0.857167721, 0, -0.515037298),
            mob = "Gladiator",
            mobcf = CFrame.new(-1483.70422, 11.9462433, -3195.21216, -0.92051065, 0, -0.390717506, 0, 1, 0, 0.390717506, 0, -0.92051065),
            Number = 2,
            Table = "ColosseumQuest",
        }
    elseif lv >= 300 and lv < 325 then
        return {
            npcquest = "The Mayor",
            npccf = CFrame.new(-5313.37012, 10.9499998, 8515.29395, -0.499959469, 0, 0.866048813, 0, 1, 0, -0.866048813, 0, -0.499959469),
            mob = "Military Soldier",
            mobcf = CFrame.new(-5565.60156, 13.1000175, 8327.56934, -0.838688731, 0, -0.544611216, 0, 1, 0, 0.544611216, 0, -0.838688731),
            Number = 1,
            Table = "MagmaQuest",
        }
    elseif lv >= 325 and lv < 375 then
        return {
            npcquest = "The Mayor",
            npccf = CFrame.new(-5313.37012, 10.9499998, 8515.29395, -0.499959469, 0, 0.866048813, 0, 1, 0, -0.866048813, 0, -0.499959469),
            mob = "Military Spy",
            mobcf = CFrame.new(-5917.7041, 75.9284897, 8844.56934, 0.499959469, -0, -0.866048813, 0, 1, -0, 0.866048813, 0, 0.499959469),
            Number = 2,
            Table = "MagmaQuest",
        }
    elseif lv >= 375 and lv < 400 then
        return {
            npcquest = "King Neptune",
            npccf = CFrame.new(61121.1094, 17.9529991, 1564.526, -0.913477898, 0, -0.406888306, 0, 1, 0, 0.406888306, 0, -0.913477898),
            mob = "Fishman Warrior",
            mobcf = CFrame.new(60788.9023, 21.9492188, 1526.11133, -0.410564542, 0, -0.911831498, 0, 1, 0, 0.911831498, 0, -0.410564542),
            Number = 1,
            Table = "FishmanQuest",
        }
    elseif lv >= 400 and lv < 450 then
        return {
            npcquest = "King Neptune",
            npccf = CFrame.new(61121.1094, 17.9529991, 1564.526, -0.913477898, 0, -0.406888306, 0, 1, 0, 0.406888306, 0, -0.913477898),
            mob = "Fishman Commando",
            mobcf = CFrame.new(61697.8984, 22.0800781, 1519.11133, -0.99726367, 0, 0.0739273354, 0, 1, 0, -0.0739273354, 0, -0.99726367),
            Number = 2,
            Table = "FishmanQuest",
        }
    elseif lv >= 450 and lv < 475 then
        return {
            npcquest = "Mole",
            npccf = CFrame.new(-4725.367188, 845.672363, -1949.665039),
            mob = "God's Guard",
            mobcf = CFrame.new(-4685.839355, 844.672363, -1797.707275),
            Number = 1,
            Table = "SkyExp1Quest",
        }
    elseif lv >= 475 and lv < 525 then
        return {
            npcquest = "Mole",
            npccf = CFrame.new(-4725.367188, 845.672363, -1949.665039),
            mob = "Shanda",
            mobcf = CFrame.new(-7722.370605, 5545.888184, -587.289612),
            Number = 2,
            Table = "SkyExp1Quest",
        }
    elseif lv >= 525 and lv < 550 then
        return {
            npcquest = "Gan Fall Adventurer",
            npccf = CFrame.new(-7908.411621, 5636.358887, -1410.024414),
            mob = "Royal Squad",
            mobcf = CFrame.new(-7850.576660, 5607.273438, -1404.931030),
            Number = 1,
            Table = "SkyExp2Quest",
        }
    elseif lv >= 550 and lv < 625 then
        return {
            npcquest = "Gan Fall Adventurer",
            npccf = CFrame.new(-7908.411621, 5636.358887, -1410.024414),
            mob = "Royal Soldier",
            mobcf = CFrame.new(-7912.693848, 5607.273438, -1723.692871),
            Number = 2,
            Table = "SkyExp2Quest",
        }
    elseif lv >= 625 and lv < 650 then
        return {
            npcquest = "Freezeburg Quest Giver",
            npccf = CFrame.new(5260.125977, 38.896404, 4046.744629),
            mob = "Galley Pirate",
            mobcf = CFrame.new(5341.127441, 38.896187, 3966.755859),
            Number = 1,
            Table = "FountainQuest",
        }
    elseif lv >= 650 and lv < 700 then
        return {
            npcquest = "Freezeburg Quest Giver",
            npccf = CFrame.new(5260.125977, 38.896404, 4046.744629),
            mob = "Galley Captain",
            mobcf = CFrame.new(5940.033691, 47.834435, 4759.971680),
            Number = 2,
            Table = "FountainQuest",
        }
    end
    return nil
end

-- ============================================
-- DỮ LIỆU ĐẢO
-- ============================================
local IslandPos = {
    ["Windmill"] = CFrame.new(1105.236084, 18.502384, 1411.574341),
    ["Marine Start"] = CFrame.new(-2937.948730, 41.408539, 2027.026855),
    ["Colosseum"] = CFrame.new(-1662.457275, 7.784347, -2984.679443),
    ["Prison"]         = CFrame.new(5089.020508, 4.138402, 767.795776),
    ["Fountain City"]  = CFrame.new(5197.562500, 38.896404, 4113.525879),
    ["Desert"]         = CFrame.new(1263.084961, 14.658456, 4389.236816),
    ["Pirate Village"] = CFrame.new(-1171.074463, 5.147319, 3845.157227),
    ["Magma Village"] = CFrame.new(-5308.380859, 51.847927, 8501.152344),
    ["MiddleTown"]     = CFrame.new(-743.134521, 8.249804, 1555.248657),
    ["Marine Fortress"]= CFrame.new(-4911.521973, 21.047071, 4207.446777),
    ["Jungle"]         = CFrame.new(-1459.729126, 23.247412, 269.513733),
    ["Frozen Village"] = CFrame.new(1170.840088, 87.667671, -1329.679932),
    ["Mob Leader Island"] = CFrame.new(-2856.407471, 13.894659, 5483.343262),
    -- Bên trong Underwater City thật (gần King Neptune) — Travel tự đi qua cổng
    ["UnderWater City"] = CFrame.new(61121.1094, 21, 1564.526),
    -- Đảo mặt biển có cổng vào Underwater City (toạ độ cũ của "UnderWater City")
    ["Underwater Portal"] = CFrame.new(4049.855225, 16.845062, -1809.881104),
    ["Skylands 1"] = CFrame.new(-4785.531738, 718.083679, -2621.740723),
    ["Skylands 2"] = CFrame.new(-4694.217773, 845.672363, -1909.642456),
    ["Skylands 3"]       = CFrame.new(-7704.222656, 5620.876465, -1841.170776),
}

local IslandNames = {
    "Windmill","Marine Start","Colosseum","Prison", "Fountain City", "Desert", "Pirate Village","Magma Village",
    "MiddleTown", "Marine Fortress", "Jungle", "Frozen Village","Mob Leader Island","UnderWater City","Underwater Portal",
    "Skylands 1","Skylands 2","Skylands 3",
}

-- ============================================
-- TRẠNG THÁI & ĐỒNG BỘ CHARACTER
-- ============================================
local SpeedTween = 3000
local SelectedIsland = nil
local AutoTweenEnabled = false
local TweenToken = 0
local TweenToggle

local function refreshCharacter(char)
    if not char then return end
    character = char
    local hrp = char:WaitForChild("HumanoidRootPart", 10)
    if hrp then
        part = hrp
    end
end

player.CharacterAdded:Connect(function(char)
    StopTween()
    refreshCharacter(char)
    if AutoTweenEnabled and SelectedIsland then
        task.wait(1)
        if AutoTweenEnabled and SelectedIsland then
            TweenToggle:SetValue(false)
            task.wait(0.1)
            TweenToggle:SetValue(true)
        end
    end
end)

local function ensurePart()
    local char = player.Character or character
    if not char then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if hrp and hrp:IsA("BasePart") then
        part = hrp
        return hrp
    end
    return nil
end

local function getLastZone()
    local zd = player:FindFirstChild("ZoneData")
    if not zd then return nil end
    local lz = zd:FindFirstChild("LastZone")
    if not lz then return nil end
    return lz.Value
end

-- ============================================
-- QUEST: KIỂM TRA & NHẬN TỪ XA
-- ============================================
local QuestRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("QuestRequest")

local function getQuestGui()
    local pg = player:FindFirstChild("PlayerGui")
    local main = pg and pg:FindFirstChild("Main")
    return main and main:FindFirstChild("Quest")
end

local function hasQuest()
    local q = getQuestGui()
    return q ~= nil and q.Visible == true
end

local function getQuestText()
    local q = getQuestGui()
    if not q then return "" end
    local ok, txt = pcall(function()
        local container = q:FindFirstChild("Container")
        local qt = container and container:FindFirstChild("QuestTitle")
        local searchRoot = qt or q
        for _, d in ipairs(searchRoot:GetDescendants()) do
            if d:IsA("TextLabel") and d.Text ~= "" then
                return d.Text
            end
        end
        return ""
    end)
    return (ok and type(txt) == "string") and txt or ""
end

local function hasRightQuest(quest)
    if not hasQuest() then return false end
    local txt = getQuestText():lower()
    if txt == "" then return true end
    return txt:find(quest.mob:lower(), 1, true) ~= nil
end

local function startQuest(quest)
    local ok = pcall(function()
        QuestRemote:InvokeServer("StartQuest", {
            Number = quest.Number,
            Table = quest.Table,
        })
    end)
    return ok
end

local function abandonQuest()
    pcall(function()
        QuestRemote:InvokeServer("AbandonQuest")
    end)
end

-- ============================================
-- WEAPON FARM: TỰ CẦM VŨ KHÍ KHI FARM
-- Nhận diện qua Tool.ToolTip (Combat = "Melee"), fallback theo tên
-- ============================================
local WeaponType = "Melee"
local weaponWarned = nil

-- Args đánh theo loại vũ khí (mặc định giống Melee).
-- Nếu Sword/Gun/Fruit không ra damage: bắt remote bằng Cobalt rồi sửa ở đây.
local WeaponAttackArgs = {
    ["Melee"]      = {"CM1", 2},
    ["Sword"]      = {"CM1", 4},
    ["Gun"]        = {"CM1", 4},
    ["Blox Fruit"] = {"FM1", 3},
}

local function toolMatchesType(tool, toolType)
    local tip = (tool.ToolTip or ""):lower()
    local name = tool.Name:lower()
    if toolType == "Melee" then
        return tip == "melee" or name == "combat"
    elseif toolType == "Sword" then
        if tip == "sword" then return true end
        for _, kw in ipairs({"sword","saber","katana","cutlass","pipe","knife","bisento"}) do
            if name:find(kw, 1, true) then return true end
        end
    elseif toolType == "Gun" then
        if tip == "gun" then return true end
        for _, kw in ipairs({"gun","pistol","rifle","musket","flintlock","slingshot","cannon","bazooka"}) do
            if name:find(kw, 1, true) then return true end
        end
    elseif toolType == "Blox Fruit" then
        return tip:find("fruit", 1, true) ~= nil
    end
    return false
end

local function equipWeaponOfType(toolType)
    local char = player.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return end

    -- Đang cầm đúng loại rồi thì thôi
    local current = char:FindFirstChildOfClass("Tool")
    if current and toolMatchesType(current, toolType) then return end

    local found
    local backpack = player:FindFirstChildOfClass("Backpack")
    if backpack then
        for _, tool in ipairs(backpack:GetChildren()) do
            if tool:IsA("Tool") and toolMatchesType(tool, toolType) then
                found = tool
                break
            end
        end
    end

    if found then
        hum:EquipTool(found)
        weaponWarned = nil
    elseif weaponWarned ~= toolType then
        weaponWarned = toolType
        Fluent:Notify({
            Title = "Negen Hub",
            Content = "Không có vũ khí loại \"" .. toolType .. "\" trong Backpack.",
            Duration = 5
        })
    end
end

-- ============================================
-- ĐÁNH TỰ ĐỘNG — FARM TỪNG QUÁI, KHÔNG GIẬT VỀ BÃI
-- ============================================
local AttackConfig = {
    Cooldown     = 0.25,
    SearchRadius = 500,
    HoverHeight  = 3,
    DefaultMob   = "Bandit",
}

local AttackEnabled  = false
local AttackToken    = 0
local attackTarget   = nil
local hoverConn      = nil
local warnedNoRemote = false

-- Ưu tiên đúng remote đã chạy ổn: Character.Combat.RemoteEvent
local function getCombatRemote()
    local char = player.Character
    if not char then return nil end

    -- 1) Combat trong nhân vật (Melee) — đúng đường dẫn bản chạy ngon
    local combat = char:FindFirstChild("Combat")
    local remote = combat and combat:FindFirstChild("RemoteEvent")
    if remote and remote:IsA("RemoteEvent") then return remote end

    -- 2) Tool đang cầm (Sword/Gun/Fruit khi bật Weapon Farm)
    local tool = char:FindFirstChildOfClass("Tool")
    if tool then
        remote = tool:FindFirstChild("RemoteEvent")
        if remote and remote:IsA("RemoteEvent") then return remote end
        remote = tool:FindFirstChildWhichIsA("RemoteEvent", true)
        if remote then return remote end
    end

    -- 3) Fallback cuối: quét cả nhân vật
    return char:FindFirstChildWhichIsA("RemoteEvent", true)
end

-- Tìm quái ĐÚNG TÊN gần nhất từ vị trí hiện tại (không khớp tên gần giống)
local function findNearestMob(mobName)
    local enemies = Workspace:FindFirstChild("Enemies")
    local myRoot = ensurePart()
    if not enemies or not myRoot then return nil end

    local wanted = mobName:lower()
    local closest, shortest = nil, AttackConfig.SearchRadius
    for _, enemy in ipairs(enemies:GetChildren()) do
        if enemy.Name:lower() == wanted then -- so sánh bằng, không dùng find nữa
            local root = enemy:FindFirstChild("HumanoidRootPart")
            local hum = enemy:FindFirstChildOfClass("Humanoid")
            if root and hum and hum.Health > 0 then
                local dist = (myRoot.Position - root.Position).Magnitude
                if dist < shortest then
                    shortest = dist
                    closest = enemy
                end
            end
        end
    end
    return closest
end

local function hoverAboveTarget(target)
    local myRoot = ensurePart()
    if not (myRoot and target and target.Parent) then return end
    local head = target:FindFirstChild("Head") or target:FindFirstChild("HumanoidRootPart")
    if not head then return end

    local hoverPos = head.Position + Vector3.new(0, AttackConfig.HoverHeight + 2, 0)
    myRoot.CFrame = CFrame.new(hoverPos) * CFrame.Angles(math.rad(-90), 0, 0)
    myRoot.AssemblyLinearVelocity = Vector3.zero
    myRoot.AssemblyAngularVelocity = Vector3.zero
end

local BossOrbit = {
    Radius   = 5,
    Speed    = 3,
    Height   = 8,
}

-- Bay vòng tròn nhỏ quanh đầu boss, mặt nhìn vào boss
local function orbitAroundBoss(boss, dt)
    local myRoot = ensurePart()
    if not (myRoot and boss and boss.Parent) then return end
    local head = boss:FindFirstChild("Head") or boss:FindFirstChild("HumanoidRootPart")
    if not head then return end

    local angle = os.clock() * BossOrbit.Speed
    local center = head.Position + Vector3.new(0, BossOrbit.Height, 0)
    local pos = center + Vector3.new(
        math.cos(angle) * BossOrbit.Radius,
        0,
        math.sin(angle) * BossOrbit.Radius
    )
    myRoot.CFrame = CFrame.lookAt(pos, head.Position)
    myRoot.AssemblyLinearVelocity = Vector3.zero
    myRoot.AssemblyAngularVelocity = Vector3.zero
end

-- Chờ tween tới nơi (hoặc hết thời gian dự kiến)
local function farmWaitArrive(duration, token, targetPos)
    local t0 = os.clock()
    while AttackEnabled and token == AttackToken and os.clock() - t0 < duration + 1.5 do
        local hrp = ensurePart()
        if not hrp then break end
        if (hrp.Position - targetPos).Magnitude <= 10 then break end
        task.wait(0.1)
    end
end

-- ============================================
-- SKY HOVER: TỰ BẬT/TẮT THEO AUTO FARM LEVEL
-- Bay lơ lửng tại mobcf + SkyHoverHeight khi farm đang rảnh
-- ============================================
local SkyHoverEnabled = false
local SkyHoverHeight = 30 -- muốn cao hơn thì sửa số này
local _underwaterGate = false -- true khi đang chạy cổng vào/ra Underwater City
local underwaterGateToken = 0

-- ============================================
-- UNDERWATER CITY — toạ độ & cách nhận diện
-- Vùng Underwater City (UC) thật nằm ở X > 50000 (vùng quest Fishman).
-- Hòn đảo mặt biển ở (4050, 17, -1810) chỉ có CỔNG để vào UC.
-- ============================================
local UNDERWATER_ZONE_NAME = "Underwater City" -- giá trị ZoneData.LastZone khi đang trong UC
local ZONE_TIMEOUT         = 5                 -- giây chờ server đổi zone sau khi chạm cổng
local EXIT_ZONE_TIMEOUT    = 3                 -- giây chờ server đổi zone sau khi tới điểm exit
local PORTAL_RETRIES       = 2                 -- số lần chạm cổng nếu zone không đổi

local UNDERWATER_X_MIN = 50000 -- HumanoidRootPart.Position.X > số này = đang ở trong UC

-- Điểm trung chuyển BÊN TRONG UC: nơi tới sau khi vào, và nơi đứng để ra
local UNDERWATER_EXIT_CF = CFrame.new(
    61170.0469, -2, 1952.83398,
    -0.277895927, 0, 0.960609317,
    0, 1, 0,
    -0.96061039, 0, -0.277893841
)
-- Cổng trên đảo mặt biển (trùng IslandPos["Underwater Portal"])
local UNDERWATER_CITY_PORTAL = CFrame.new(4049.855225, 16.845062, -1809.881104)
-- Điểm lùi ra 15 studs trước khi chạm lại cổng
local PORTAL_BACKOFF_CF = UNDERWATER_CITY_PORTAL + Vector3.new(0, 15, 0)

local function inUnderwaterRegion(pos)
    return pos.X > UNDERWATER_X_MIN
end

-- Server đã coi mình đang ở trong UC chưa
local function zoneIsUnderwater()
    return getLastZone() == UNDERWATER_ZONE_NAME
end

-- Vị trí HumanoidRootPart có đang ở trong UC không
local function positionInUnderwater()
    local hrp = ensurePart()
    return hrp ~= nil and inUnderwaterRegion(hrp.Position)
end

local skyHoverConn = nil
local skyHoverCF = nil
local lastSkyRoot = nil
local lastSkyTargetSeen = 0
local lastSkyRefresh = 0

-- Chiều cao bay về bãi của farm: khớp với điểm Sky Hover giữ
local function CampHeight()
    return SkyHoverEnabled and SkyHoverHeight or 6
end

local function getSkyHoverCF()
    local quest = checklv()
    if quest and quest.mobcf then
        return CFrame.new(quest.mobcf.Position + Vector3.new(0, SkyHoverHeight, 0))
    end
    return nil
end

local function StopSkyHover()
    SkyHoverEnabled = false
    if skyHoverConn then
        skyHoverConn:Disconnect()
        skyHoverConn = nil
    end
    skyHoverCF = nil
    lastSkyRoot = nil
end

local function StartSkyHover()
    if SkyHoverEnabled then return end
    local cf = getSkyHoverCF()
    if not cf then return end
    SkyHoverEnabled = true
    skyHoverCF = cf
    lastSkyRoot = nil
    lastSkyTargetSeen = os.clock()
    lastSkyRefresh = 0

    if skyHoverConn then skyHoverConn:Disconnect() end
    skyHoverConn = RunService.Heartbeat:Connect(function()
        if not SkyHoverEnabled or not skyHoverCF then return end
        -- Đang chạy cổng vào/ra Underwater City → nhường
        if _underwaterGate then return end

        -- Mình và bãi quái đang khác phía cửa Underwater City (mình ngoài / bãi trong,
        -- hoặc ngược lại) → KHÔNG snap hay tween thẳng tới bãi, để vòng farm tự đi qua cổng
        local rootNow = ensurePart()
        if rootNow and inUnderwaterRegion(rootNow.Position) ~= inUnderwaterRegion(skyHoverCF.Position) then
            return
        end

        -- Đang bay du lịch (Tween To Island) → nhường chỗ
        if AutoTweenEnabled then return end
        -- Đang bám đánh quái → nhường vị trí cho farm
        if attackTarget and attackTarget.Parent then
            lastSkyTargetSeen = os.clock()
            return
        end
        -- Vừa mất mục tiêu < 1.5s (giữa 2 lần đánh) → chưa kéo về bãi, tránh giật
        if AttackEnabled and os.clock() - lastSkyTargetSeen < 1.5 then return end
        -- Đang có tween bay → để tween chạy xong
        if tweening then return end

        -- Cập nhật bãi theo level mỗi 1s, đổi bãi xa thì bay theo
        if os.clock() - lastSkyRefresh > 1 then
            lastSkyRefresh = os.clock()
            local newCF = getSkyHoverCF()
            if newCF then
                if (newCF.Position - skyHoverCF.Position).Magnitude > 50 then
                    skyHoverCF = newCF
                    -- Bãi mới nằm khác phía cửa UC với mình (vd. vừa lên 375, bãi chuyển sang Fishman)
                    -- → không tween xuyên, để vòng farm tự đi qua cổng
                    local r = ensurePart()
                    if r and inUnderwaterRegion(r.Position) ~= inUnderwaterRegion(newCF.Position) then
                        return
                    end
                    StopTween()
                    TweenTo(newCF, SpeedTween)
                    return
                end
                skyHoverCF = newCF
            end
        end

        local root = ensurePart()
        if not root then return end

        -- Nhân vật mới (hồi sinh) → bay mượt tới bãi thay vì snap
        if root ~= lastSkyRoot then
            lastSkyRoot = root
            if (root.Position - skyHoverCF.Position).Magnitude > 15 then
                StopTween()
                TweenTo(skyHoverCF, SpeedTween)
                return
            end
        end

        -- Giữ lơ lửng đúng điểm, chống trọng lực
        root.CFrame = skyHoverCF
        root.AssemblyLinearVelocity = Vector3.zero
        root.AssemblyAngularVelocity = Vector3.zero
    end)
end

-- ============================================
-- UNDERWATER CITY: VÔ / RA (dùng chung cho Travel + Farm Level + Farm Boss)
-- ============================================
--[[
  TweenWithUnderwaterGate(targetCF, isActiveFn, arriveAfterFn)

  Tự xử lý 4 trường hợp, dựa trên vị trí (X > 50000 = trong UC):
    1) Đích và mình cùng phía (cùng trong UC hoặc cùng ngoài UC) → tween thẳng tới đích
    2) Đích trong UC, mình ở ngoài:
       - zone đã là "Underwater City" → tween tới điểm trung chuyển EXIT_CF → chờ 2s → tới đích
       - zone chưa là → chạm cổng → chờ server đổi zone (tối đa PORTAL_RETRIES lần chạm)
                       → chờ 0.3s → EXIT_CF → chờ 2s → tới đích
    3) Đích ở ngoài, mình trong UC:
       - zone không còn là "Underwater City" → tween thẳng tới đích
       - zone còn là → tới EXIT_CF → chờ server đổi zone → tới đích

  Trong lúc chạy cổng, cờ _underwaterGate = true để Sky Hover không giật người về bãi.
]]
local function TweenWithUnderwaterGate(targetCF, isActiveFn, arriveAfterFn)
    -- Tính năng đã bị tắt giữa chừng (vd. vừa bật Travel khi đang farm) → không tween gì nữa
    if not isActiveFn() then return end

    local hrpNow = ensurePart()
    local myPos  = hrpNow and hrpNow.Position or Vector3.zero
    local targetInUC = inUnderwaterRegion(targetCF.Position)
    local meInUC     = inUnderwaterRegion(myPos)

    -- 1) Cùng phía → không cần cổng
    if targetInUC == meInUC then
        StopTween()
        local dur = TweenTo(targetCF, SpeedTween)
        if arriveAfterFn then arriveAfterFn(dur) end
        return
    end

    local function notify(content, duration)
        Fluent:Notify({ Title = "Negen Hub", Content = content, Duration = duration or 3 })
    end

    -- Tween tới cf rồi chờ tới nơi (≤ 10 studs) hoặc hết thời gian.
    -- breakFn trả về true (zone vừa đổi, vừa bị portal dịch chuyển...) → dừng tween luôn,
    -- tránh tween kéo người ngược về sau khi server đã teleport.
    local function step(cf, waitAfter, breakFn)
        if not isActiveFn() then return false end
        StopTween()
        local dur = TweenTo(cf, SpeedTween)
        local t0 = os.clock()
        while isActiveFn() and os.clock() - t0 < dur + 2 do
            task.wait(0.1)
            local h = ensurePart()
            if not h then break end
            if (h.Position - cf.Position).Magnitude <= 10 then break end
            if breakFn and breakFn() then
                StopTween()
                break
            end
        end
        if not isActiveFn() then return false end
        if waitAfter and waitAfter > 0 then task.wait(waitAfter) end
        return isActiveFn()
    end

    -- Chờ server đổi zone, tối đa timeout giây
    local function waitFor(doneFn, timeout)
        local t0 = os.clock()
        while isActiveFn() and os.clock() - t0 < (timeout or ZONE_TIMEOUT) do
            if doneFn() then return true end
            task.wait(0.2)
        end
        return false
    end

    -- "Đã vào / đã ra" tính theo zone HOẶC vị trí:
    -- nếu portal tự dịch chuyển mình mà zone cập nhật trễ vẫn nhận ra được
    local function enteredUC()
        return zoneIsUnderwater() or positionInUnderwater()
    end
    local function leftUC()
        return not zoneIsUnderwater() or not positionInUnderwater()
    end

    -- 2) Vào UC
    local function enterUnderwater()
        if zoneIsUnderwater() then
            -- Server đã coi mình ở UC (vừa chạm cổng / vừa ra khỏi UC) → khỏi đi cổng nữa
            notify("Zone đã là Underwater City — tween tới điểm trung chuyển trong UC...")
            return step(UNDERWATER_EXIT_CF, 2)
        end

        notify("Đang ở ngoài Underwater City — đi tới cổng để vào...")
        local entered = false
        for attempt = 1, PORTAL_RETRIES do
            if not step(UNDERWATER_CITY_PORTAL, 0, enteredUC) then return false end
            entered = waitFor(enteredUC)
            if entered then break end
            if attempt < PORTAL_RETRIES then
                notify(("Chạm cổng mà zone chưa đổi (%d/%d) — lùi ra rồi chạm lại..."):format(attempt, PORTAL_RETRIES))
                if not step(PORTAL_BACKOFF_CF, 0.3) then return false end
            end
        end
        if not entered then
            notify(("Zone vẫn chưa đổi sau %d lần chạm cổng — vẫn tween vào UC theo vị trí."):format(PORTAL_RETRIES), 5)
            return step(UNDERWATER_EXIT_CF, 2)
        end

        task.wait(0.3) -- chờ server xử lý xong portal rồi mới tween tiếp
        return step(UNDERWATER_EXIT_CF, 2)
    end

    -- 3) Ra UC
    local function exitUnderwater()
        if not zoneIsUnderwater() then
            return true -- server không còn coi mình ở UC → đi thẳng
        end
        notify("Đang trong Underwater City — đi tới điểm exit để ra trước...")
        if not step(UNDERWATER_EXIT_CF, 0, leftUC) then return false end
        if waitFor(leftUC, EXIT_ZONE_TIMEOUT) then
            notify("Đã ra khỏi Underwater City — tween tới đích...")
            return true
        end
        if not isActiveFn() then return false end
        notify("Đã tới exit mà zone chưa cập nhật — vẫn tween thẳng tới đích.", 4)
        return true
    end

    underwaterGateToken += 1
    local gateToken = underwaterGateToken
    _underwaterGate = true
    local ok
    if targetInUC then
        ok = enterUnderwater()
    else
        ok = exitUnderwater()
    end
    -- Chỉ cổng mới nhất mới được tắt cờ (tránh cổng cũ, vừa bị tắt farm, dập cờ của cổng vừa khởi động lại)
    if underwaterGateToken == gateToken then
        _underwaterGate = false
    end
    if not ok then return end

    -- 4) Tới đích
    StopTween()
    local dur2 = TweenTo(targetCF, SpeedTween)
    if arriveAfterFn then arriveAfterFn(dur2) end
end

local function StartAttack()
    if AttackEnabled then return end
    AttackEnabled = true
    AttackToken += 1
    local token = AttackToken
    warnedNoRemote = false
    local warnedQuest = false
    local triedAbandonNoQuest = false
    StopTween()
    StartSkyHover()

    -- Giữ trên đầu quái mỗi frame
    if hoverConn then hoverConn:Disconnect() end
    hoverConn = RunService.Heartbeat:Connect(function()
        if not AttackEnabled then return end
        local t = attackTarget
        if not (t and t.Parent) then attackTarget = nil; return end
        local hum = t:FindFirstChildOfClass("Humanoid")
        if not hum or hum.Health <= 0 then attackTarget = nil; return end
        hoverAboveTarget(t)
    end)

    task.spawn(function()
        -- Bay tới bãi quái MỘT LẦN lúc bật (nếu đang ở xa)
        local quest = checklv()
        if quest then
            local hrp = ensurePart()
            local campPos = quest.mobcf.Position
            if hrp and (hrp.Position - campPos).Magnitude > 40 then
                local targetCF = CFrame.new(campPos + Vector3.new(0, CampHeight(), 0))
                TweenWithUnderwaterGate(
                    targetCF,
                    function() return AttackEnabled and token == AttackToken end,
                    function(dur) farmWaitArrive(dur, token, campPos) end
                )
            end
        end

        local noMobSince = nil
        local backAtCamp = false

        while AttackEnabled and token == AttackToken do
            pcall(function()
                if not SkyHoverEnabled then StartSkyHover() end
                local quest = checklv()
                local mobName = (quest and quest.mob) or AttackConfig.DefaultMob

                -- 1) QUEST
                if quest and quest.NoQuest then
                    -- Chế độ farm chay: không nhận quest.
                    -- Còn quest cũ (Bandit/Monkey/Gorilla) thì thử bỏ 1 lần, bỏ không được cũng kệ, vẫn farm.
                    if not triedAbandonNoQuest then
                        triedAbandonNoQuest = true
                        if hasQuest() then
                            abandonQuest()
                        end
                    end
                elseif quest and not hasRightQuest(quest) then
                    attackTarget = nil
                    if hasQuest() then
                        if warnedQuest then return end
                        abandonQuest()
                        task.wait(0.4)
                        if hasQuest() and not hasRightQuest(quest) then
                            warnedQuest = true
                            Fluent:Notify({
                                Title = "Negen Hub",
                                Content = "Đang có quest khác không bỏ được. Tự bỏ quest trong game rồi bật lại farm.",
                                Duration = 6
                            })
                            return
                        end
                    end
                    startQuest(quest)
                    local t0 = os.clock()
                    repeat
                        task.wait(0.2)
                    until hasQuest() or os.clock() - t0 > 3 or not AttackEnabled or token ~= AttackToken
                end

                -- 2) Tìm quái gần nhất từ chỗ đang đứng
                local target = findNearestMob(mobName)

                if target then
                    -- CÓ QUÁI: bám đánh, KHÔNG đụng tới mobcf
                    noMobSince = nil
                    backAtCamp = false
                    attackTarget = target

                    -- Luôn tự cầm vũ khí theo loại đã chọn (mặc định Melee)
                    equipWeaponOfType(WeaponType)

                    local remote = getCombatRemote()
                    if remote then
                        hoverAboveTarget(target)
                        local args = WeaponAttackArgs[WeaponType] or WeaponAttackArgs["Melee"]
                        remote:FireServer(unpack(args))
                    elseif not warnedNoRemote then
                        warnedNoRemote = true
                        Fluent:Notify({
                            Title = "Negen Hub",
                            Content = "Không tìm thấy RemoteEvent trong vũ khí đang cầm!",
                            Duration = 5
                        })
                    end
                else
                    -- HẾT QUÁI: chờ respawn, chỉ bay về bãi 1 lần rồi đứng yên
                    attackTarget = nil
                    -- Farm vừa bị tắt trong lúc vòng lặp đang chạy → không bay về bãi nữa
                    if not AttackEnabled or token ~= AttackToken then return end
                    if not noMobSince then noMobSince = os.clock() end
                    if os.clock() - noMobSince > 2 and quest then
                        local hrp = ensurePart()
                        local campPos = quest.mobcf.Position
                        local farFromCamp = hrp ~= nil and (hrp.Position - campPos).Magnitude > 40
                        -- Bị văng sai phía cửa Underwater City (chết hồi sinh ở đảo khác, bị game dịch chuyển...)
                        -- → phải đi lại qua cổng dù đã từng về bãi rồi
                        local wrongSide = hrp ~= nil
                            and inUnderwaterRegion(hrp.Position) ~= inUnderwaterRegion(campPos)

                        if (farFromCamp or wrongSide) and (not backAtCamp or wrongSide) then
                            local targetCF = CFrame.new(campPos + Vector3.new(0, CampHeight(), 0))
                            TweenWithUnderwaterGate(
                                targetCF,
                                function() return AttackEnabled and token == AttackToken end,
                                function(dur) farmWaitArrive(dur, token, campPos) end
                            )
                        end
                        backAtCamp = true
                    end
                end
            end)
            task.wait(AttackConfig.Cooldown)
        end
    end)
end

local function StopAttack()
    AttackEnabled = false
    AttackToken += 1
    attackTarget = nil
    StopSkyHover()
    if hoverConn then
        hoverConn:Disconnect()
        hoverConn = nil
    end
    StopTween()
    local hrp = ensurePart()
    if hrp then
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end
end

-- ============================================
-- AUTO STATS: TỰ CỘNG ĐIỂM XOAY VÒNG CÁC STAT ĐÃ CHỌN
-- ============================================
local AddStatRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("RequestAddStat")

local STAT_LIST = {"Melee","Defense","Sword","Gun","Blox Fruits"}
-- Tên gửi lên server. Nếu cộng Blox Fruit không ăn: bắt Cobalt tên chính xác rồi sửa.
local StatRemoteNames = {
    ["Melee"]       = "Melee",
    ["Defense"]     = "Defense",
    ["Sword"]       = "Sword",
    ["Gun"]         = "Gun",
    ["Blox Fruits"] = "Blox Fruit",
}

local SelectedStats = {}
local AutoStatsEnabled = false
local AutoStatsToken = 0
local statRoundIndex = 0
local AutoStatsToggle

local function getAvailablePoints()
    local obj = player:FindFirstChild("AvailablePoints")
    if not obj then
        local ls = player:FindFirstChild("leaderstats")
        obj = ls and ls:FindFirstChild("AvailablePoints")
    end
    if not obj then
        local data = player:FindFirstChild("Data")
        obj = data and data:FindFirstChild("AvailablePoints")
    end
    return (obj and tonumber(obj.Value)) or 0
end

local function StartAutoStats()
    if AutoStatsEnabled then return end
    AutoStatsEnabled = true
    AutoStatsToken += 1
    local token = AutoStatsToken

    task.spawn(function()
        local stall, warnedNoStat = 0, false
        while AutoStatsEnabled and token == AutoStatsToken do
            pcall(function()
                if #SelectedStats == 0 then
                    if not warnedNoStat then
                        warnedNoStat = true
                        Fluent:Notify({
                            Title = "Negen Hub",
                            Content = "Auto Stats: chưa chọn stat nào trong Select Stats.",
                            Duration = 4
                        })
                    end
                    return
                end
                warnedNoStat = false

                local before = getAvailablePoints()
                if before <= 0 then stall = 0; return end

                local fired = 0
                while fired < before and fired < 100 and AutoStatsEnabled and token == AutoStatsToken do
                    statRoundIndex += 1
                    local statName = SelectedStats[((statRoundIndex - 1) % #SelectedStats) + 1]
                    AddStatRemote:FireServer(StatRemoteNames[statName] or statName, 1)
                    fired += 1
                    task.wait(0.05)
                end

                task.wait(0.3) -- chờ server replicate điểm về
                local after = getAvailablePoints()
                if fired >= 5 and after >= before then
                    stall += 1
                    if stall >= 3 then
                        Fluent:Notify({
                            Title = "Negen Hub",
                            Content = "Điểm không giảm — server từ chối cộng (kiểm tra tên stat, nhất là Blox Fruit). Tự tắt Auto Stats.",
                            Duration = 7
                        })
                        AutoStatsEnabled = false
                        if AutoStatsToggle then AutoStatsToggle:SetValue(false) end
                    end
                else
                    stall = 0
                end
            end)
            task.wait(0.5)
        end
    end)
end

local function StopAutoStats()
    AutoStatsEnabled = false
    AutoStatsToken += 1
end

-- ============================================
-- TABS SHOP: AUTO BUY MELEE
-- ============================================
local MeleeToBuy = nil
local AutoBuyEnabled = false
local AutoBuyToken = 0
local BuyMeleeToggle -- khai báo trước để loop tự tắt được

-- Bảng data melee: giá + hàm mua. Thêm melee mới thì thêm entry ở đây.
-- ⚠️ BuyFunc CHƯA CÓ REMOTE THẬT → bắt Cobalt lúc bấm mua trong shop rồi điền vào.
local MeleeShopData = {
    ["Dark Step"] = {
        Price = 150000,
        BuyFunc = function()
            -- Điền remote thật vào đây sau khi bắt Cobalt, ví dụ:
            -- ReplicatedStorage.Remotes.XXX:InvokeServer("BuyDarkStep")
            -- rồi đổi return false → return true
            return false -- false = chưa cài remote
        end,
    },
}

local function getBeli()
    local data = player:FindFirstChild("Data")
    local obj = data and data:FindFirstChild("Beli")
    if not obj then obj = player:FindFirstChild("Beli") end
    if not obj then
        local ls = player:FindFirstChild("leaderstats")
        obj = ls and (ls:FindFirstChild("Beli") or ls:FindFirstChild("Money") or ls:FindFirstChild("Cash"))
    end
    return (obj and tonumber(obj.Value)) or 0
end

-- Đã sở hữu melee chưa (tool nằm trong Character hoặc Backpack)
local function ownsMelee(name)
    local char = player.Character
    if char and char:FindFirstChild(name) then return true end
    local bp = player:FindFirstChildOfClass("Backpack")
    if bp and bp:FindFirstChild(name) then return true end
    return false
end

local ShopMeleeDropdown = Tabs.Shop:AddDropdown("Shop Melee Dropdown", {
    Title = "Select Melee",
    Values = {"Dark Step"},
    Multi = false,
    Default = 1, -- chỉ có 1 món thì chọn sẵn luôn
})
ShopMeleeDropdown:OnChanged(function(Value)
    MeleeToBuy = (type(Value) == "table") and Value[1] or Value
end)

local function StartAutoBuy()
    if AutoBuyEnabled then return end
    local name = MeleeToBuy
    local info = name and MeleeShopData[name]
    if not info then
        Fluent:Notify({ Title = "Negen Hub", Content = "Chọn melee trong dropdown trước.", Duration = 4 })
        if BuyMeleeToggle then BuyMeleeToggle:SetValue(false) end
        return
    end
    AutoBuyEnabled = true
    AutoBuyToken += 1
    local token = AutoBuyToken

    task.spawn(function()
        local tries = 0
        while AutoBuyEnabled and token == AutoBuyToken do
            -- Đã có món này rồi → khỏi mua, tự tắt
            if ownsMelee(name) then
                Fluent:Notify({ Title = "Negen Hub", Content = "Đã sở hữu " .. name .. "!", Duration = 5 })
                break
            end

            local beli = getBeli()
            if beli >= info.Price then
                local ok = info.BuyFunc()
                if not ok then
                    Fluent:Notify({
                        Title = "Negen Hub",
                        Content = "Chưa cài remote mua " .. name .. ". Bắt Cobalt lúc mua trong shop rồi gửi mình.",
                        Duration = 7
                    })
                    break
                end
                tries += 1
                task.wait(1.5) -- chờ server giao tool
                if ownsMelee(name) then
                    Fluent:Notify({ Title = "Negen Hub", Content = "Mua " .. name .. " thành công!", Duration = 5 })
                    break
                end
                if tries >= 3 then
                    Fluent:Notify({
                        Title = "Negen Hub",
                        Content = "Đã gửi lệnh mua 3 lần mà chưa thấy tool — remote sai hoặc giá không đúng. Gửi mình bản bắt Cobalt.",
                        Duration = 7
                    })
                    break
                end
            end
            task.wait(2) -- chưa đủ tiền → chờ farm tích thêm rồi thử lại
        end
        if token == AutoBuyToken then
            AutoBuyEnabled = false
            if BuyMeleeToggle then BuyMeleeToggle:SetValue(false) end
        end
    end)
end

local function StopAutoBuy()
    AutoBuyEnabled = false
    AutoBuyToken += 1
end

BuyMeleeToggle = Tabs.Shop:AddToggle("Buy Melee Toggle", {
    Title = "Auto Buy Melee",
    Default = false,
    Callback = function(state)
        if state then
            StartAutoBuy()
        else
            StopAutoBuy()
        end
    end
})

-- ============================================
-- SHOP: MUA ABILITY (Skyjump / Buso / FlashStep)
-- Check đủ Beli mới mua
-- ============================================
local AbilityTeacherRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("AbilityTeacherRequest")

local AbilityShopList = {
    { Title = "Buy Skyjump (10k)",    Key = "Geppo",     Price = 10000 },
    { Title = "Buy Buso (25k)",       Key = "Buso",      Price = 25000 },
    { Title = "Buy FlashStep (100k)", Key = "FlashStep", Price = 100000 },
}

local function buyAbility(info)
    local beli = getBeli()
    if beli < info.Price then
        Fluent:Notify({
            Title = "Negen Hub",
            Content = ("Không đủ Beli: %d/%d — còn thiếu %d."):format(beli, info.Price, info.Price - beli),
            Duration = 5
        })
        return
    end

    local ok, result = pcall(function()
        return AbilityTeacherRemote:InvokeServer("Buy", info.Key)
    end)

    if ok then
        Fluent:Notify({
            Title = "Negen Hub",
            Content = "Đã gửi lệnh mua " .. info.Key .. " (-" .. info.Price .. " Beli)."
                .. (result ~= nil and (" Server: " .. tostring(result)) or ""),
            Duration = 5
        })
    else
        Fluent:Notify({
            Title = "Negen Hub",
            Content = "Lỗi mua " .. info.Key .. ": " .. tostring(result),
            Duration = 6
        })
    end
end

for _, info in ipairs(AbilityShopList) do
    Tabs.Shop:AddButton({
        Title = info.Title,
        Callback = function()
            buyAbility(info)
        end
    })
end

-- ============================================
-- TABS FARMING: AUTO FARM LEVEL + AUTO FARM BOSS
-- ============================================
local BossFarmEnabled = false
local BossFarmToken = 0
local SelectedBosses = {}
local HopEnabled = false
local AutoFarmBossToggle -- gán bên dưới
local HopServerToggle

-- Data boss (CFrame điểm spawn từ ảnh)
local BossData = {
    ["Bobby"]         = CFrame.new(-1132.91626, 30.6077156, 4105.25488, 0.965929627, 0, -0.258804798, 0, 1, 0, 0.258804798, 0, 0.965929627),
    ["Chief Warden"]  = CFrame.new(5206.92676, 4.3914094, 814.97583, 0.342042685, 0, 0.939684391, 0, 1, 0, -0.939684391, 0, 0.342042685),
    ["Fishman Lord"]  = CFrame.new(61352.9023, 32.3590508, 1029.11133, -0.999912024, 0, -0.0132932998, 0, 1, 0, 0.0132932998, 0, -0.999912024),
    ["Gorilla"]       = CFrame.new(-1249.18982, 12.2300129, -549.679993, -1, 0, 0, 0, 1, 0, 0, 0, -1),
    ["Saber Expert"]  = CFrame.new(-1484.35132, 22.934948, -89.5001984, -0.866007447, 0, -0.500031412, 0, 1, 0, 0.500031412, 0, -0.866007447),
    ["Swan"]          = CFrame.new(5327.88867, 8.37175751, 705.852905, 0.499959469, 0, -0.866048813, 0, 1, 0, 0.866048813, 0, 0.499959469),
    ["The Saw"]       = CFrame.new(-763.457886, 8.2025013, 1600.15173, 0.499959469, 0, 0.866048813, 0, 1, 0, -0.866048813, 0, 0.499959469),
}
local BossNames = {"Bobby", "Chief Warden", "Fishman Lord", "Gorilla", "Saber Expert", "Swan", "The Saw"}

-- Tìm boss ĐÃ CHỌN còn sống (ưu tiên con gần nhất)
local function findLiveBoss()
    local enemies = Workspace:FindFirstChild("Enemies")
    local myRoot = ensurePart()
    if not enemies or not myRoot or #SelectedBosses == 0 then return nil end
    local best, bestDist
    for _, name in ipairs(SelectedBosses) do
        local boss = enemies:FindFirstChild(name)
        if boss then
            local root = boss:FindFirstChild("HumanoidRootPart")
            local hum = boss:FindFirstChildOfClass("Humanoid")
            if root and hum and hum.Health > 0 then
                local d = (myRoot.Position - root.Position).Magnitude
                if not bestDist or d < bestDist then best, bestDist = boss, d end
            end
        end
    end
    return best
end

-- Điểm spawn của boss đã chọn gần nhất (để đứng chờ)
local function nearestBossSpawnPos()
    local myRoot = ensurePart()
    local bestPos, bestDist
    for _, name in ipairs(SelectedBosses) do
        local cf = BossData[name]
        if cf then
            local d = myRoot and (myRoot.Position - cf.Position).Magnitude or 0
            if not bestDist or d < bestDist then bestPos, bestDist = cf.Position, d end
        end
    end
    return bestPos
end

local function bossWaitArrive(duration, token, targetPos)
    local t0 = os.clock()
    while BossFarmEnabled and token == BossFarmToken and os.clock() - t0 < duration + 1.5 do
        local hrp = ensurePart()
        if not hrp then break end
        if (hrp.Position - targetPos).Magnitude <= 10 then break end
        task.wait(0.1)
    end
end

-- Đổi server tìm boss (lưu config trước khi hop)
local function ServerHop()
    SaveConfig()
    Fluent:Notify({ Title = "Negen Hub", Content = "Không thấy boss — đang hop server...", Duration = 5 })
    local ok = pcall(function()
        local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100"):format(game.PlaceId)
        local data = HttpService:JSONDecode(game:HttpGet(url))
        local servers = {}
        for _, s in ipairs(data.data or {}) do
            if type(s) == "table" and s.playing < s.maxPlayers and s.id ~= game.JobId then
                table.insert(servers, s.id)
            end
        end
        if #servers > 0 then
            TeleportService:TeleportToPlaceInstance(game.PlaceId, servers[math.random(1, #servers)], player)
        else
            TeleportService:Teleport(game.PlaceId, player)
        end
    end)
    if not ok then
        pcall(function() TeleportService:Teleport(game.PlaceId, player) end)
    end
    task.wait(10) -- teleport chưa xong thì chờ, tránh hop dồn dập
end

local function StopBossFarm()
    BossFarmEnabled = false
    BossFarmToken += 1
    attackTarget = nil -- dùng chung biến hover với farm level
    if not AttackEnabled then
        StopTween()
        local hrp = ensurePart()
        if hrp then
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end
    end
end

local function StartBossFarm()
    if BossFarmEnabled then return end
    if #SelectedBosses == 0 then
        Fluent:Notify({ Title = "Negen Hub", Content = "Chọn ít nhất 1 boss trong Select Boss.", Duration = 4 })
        if AutoFarmBossToggle then AutoFarmBossToggle:SetValue(false) end
        return
    end
    BossFarmEnabled = true
    BossFarmToken += 1
    local token = BossFarmToken

    task.spawn(function()
        local hopFails = 0
        local warnedNoDamage = false
        local stallTime, lastHealth = 0, nil

        while BossFarmEnabled and token == BossFarmToken do
            pcall(function()
                local boss = findLiveBoss()

                if boss then
                    hopFails = 0
                    attackTarget = nil -- nhả hover cũ của farm level, boss farm tự quản vị trí
                    equipWeaponOfType(WeaponType)

                    local bossRoot = boss:FindFirstChild("HumanoidRootPart")
                    local myRoot = ensurePart()

                    -- Còn xa → TWEEN mượt tới gần boss (không teleport)
                    if bossRoot and myRoot and (myRoot.Position - bossRoot.Position).Magnitude > BossOrbit.Radius + 10 then
                        local dest = bossRoot.Position + Vector3.new(0, BossOrbit.Height, BossOrbit.Radius)
                        TweenWithUnderwaterGate(
                            CFrame.new(dest),
                            function() return BossFarmEnabled and token == BossFarmToken end,
                            function(dur) bossWaitArrive(dur, token, bossRoot.Position) end
                        )
                    else
                        -- Đã gần → bay vòng tròn quanh đầu boss + đánh
                        orbitAroundBoss(boss, AttackConfig.Cooldown)
                        local remote = getCombatRemote()
                        if remote then
                            local args = WeaponAttackArgs[WeaponType] or WeaponAttackArgs["Melee"]
                            remote:FireServer(unpack(args))
                        end

                        -- Cảnh báo nếu đánh mãi máu không giảm
                        local hum = boss:FindFirstChildOfClass("Humanoid")
                        if hum then
                            if lastHealth and hum.Health < lastHealth then
                                stallTime = 0
                            else
                                stallTime += AttackConfig.Cooldown
                            end
                            lastHealth = hum.Health
                            if stallTime > 20 and not warnedNoDamage then
                                warnedNoDamage = true
                                Fluent:Notify({ Title = "Negen Hub", Content = "Đánh 20s máu boss không giảm — kiểm tra args vũ khí hoặc level quá thấp.", Duration = 7 })
                            end
                        end
                    end
                else
                    -- Không có boss nào đã chọn đang spawn
                    attackTarget = nil
                    stallTime, lastHealth = 0, nil

                    if HopEnabled then
                        ServerHop()
                        hopFails += 1
                        if hopFails >= 3 then
                            Fluent:Notify({ Title = "Negen Hub", Content = "Hop 3 lần không được — executor chặn teleport. Tự tắt hop.", Duration = 7 })
                            HopEnabled = false
                            if HopServerToggle then HopServerToggle:SetValue(false) end
                        end
                    else
                        -- Bay tới điểm spawn boss gần nhất, treo +10 chờ respawn
                        local waitPos = nearestBossSpawnPos()
                        local hrp = ensurePart()
                        if waitPos and hrp then
                            local target = waitPos + Vector3.new(0, 10, 0)
                            if (hrp.Position - target).Magnitude > 25 then
                                TweenWithUnderwaterGate(
                                    CFrame.new(target),
                                    function() return BossFarmEnabled and token == BossFarmToken end,
                                    function(dur) bossWaitArrive(dur, token, waitPos) end
                                )
                            elseif not tweening then
                                hrp.CFrame = CFrame.new(target)
                                hrp.AssemblyLinearVelocity = Vector3.zero
                                hrp.AssemblyAngularVelocity = Vector3.zero
                            end
                        end
                    end
                end
            end)
            task.wait(AttackConfig.Cooldown)
        end
    end)
end

local AutoFarmlvToggle = Tabs.Farming:AddToggle("Farm Level MyToggle", {
    Title = "Auto Farm Level",
    Default = false,
    Callback = function(state)
        if state then
            if AutoTweenEnabled and TweenToggle then TweenToggle:SetValue(false) end
            if BossFarmEnabled and AutoFarmBossToggle then AutoFarmBossToggle:SetValue(false) end
            StartAttack()
            Fluent:Notify({
                Title = "Negen Hub",
                Content = "Auto Farm: ON — farm từng quái, không giật về bãi.",
                Duration = 3
            })
        else
            StopAttack()
        end
        Config.AutoFarmLevel = state
        QueueSave()
    end
})

local AutoFarmBossSection = Tabs.Farming:AddSection("Auto Farm Boss")

local AutoFarmBossMultiDropdown = AutoFarmBossSection:AddDropdown("Select Boss MultiDropdown", {
    Title = "Select Boss",
    Values = BossNames,
    Multi = true,
    Default = cfg("Bosses", {}),
    AllowNull = true,
})
AutoFarmBossMultiDropdown:OnChanged(function(Value)
    local chosen = {}
    if type(Value) == "table" then
        for _, name in ipairs(BossNames) do
            if Value[name] == true then table.insert(chosen, name) end
        end
    end
    SelectedBosses = chosen
    Config.Bosses = chosen
    QueueSave()
end)

AutoFarmBossSection:AddButton({
    Title = "Refresh boss list",
    Callback = function()
        local enemies = Workspace:FindFirstChild("Enemies")
        local alive = {}
        if enemies then
            for _, name in ipairs(BossNames) do
                local boss = enemies:FindFirstChild(name)
                local hum = boss and boss:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then table.insert(alive, name) end
            end
        end
        Fluent:Notify({
            Title = "Negen Hub",
            Content = (#alive > 0) and ("Đang spawn: " .. table.concat(alive, ", ")) or "Không có boss nào đang spawn.",
            Duration = 6
        })
    end
})

HopServerToggle = AutoFarmBossSection:AddToggle("Hop Server to find BossToggle", {
    Title = "Hop server to find boss",
    Default = false,
    Callback = function(state)
        HopEnabled = state
        Config.HopServer = state
        QueueSave()
    end
})

AutoFarmBossToggle = AutoFarmBossSection:AddToggle("Auto Farm Boss Toggle", {
    Title = "Auto Farm Boss",
    Default = false,
    Callback = function(state)
        if state then
            if AttackEnabled and AutoFarmlvToggle then AutoFarmlvToggle:SetValue(false) end
            if AutoTweenEnabled and TweenToggle then TweenToggle:SetValue(false) end
            StartBossFarm()
        else
            StopBossFarm()
        end
        Config.AutoFarmBoss = state
        QueueSave()
    end
})

-- ============================================
-- AUTO CHEST — Dùng firetouchinterest (không teleport)
-- ============================================
local AutoChestSection = Tabs.Farming:AddSection("Auto Chest")
local AutoChestEnabled = false
local AutoChestToken   = 0
local AutoChestToggle  -- gán bên dưới
local warnedNoFTI      = false

-- Liệt kê chest còn TouchInterest (chưa mở)
local function getChestList()
    local chests = Workspace:FindFirstChild("Chests")
    if not chests then return {} end
    local list = {}
    for _, child in ipairs(chests:GetChildren()) do
        local part = child:IsA("BasePart") and child or child:FindFirstChildWhichIsA("BasePart")
        if part and part:FindFirstChild("TouchInterest") then
            table.insert(list, part)
        end
    end
    return list
end

-- Fire touch trực tiếp, không di chuyển nhân vật
local function touchChest(part)
    if not part or not part.Parent then return end
    if not part:FindFirstChild("TouchInterest") then return end -- chest đã mở

    local hrp = ensurePart()
    if not hrp then return end

    if type(firetouchinterest) == "function" then
        pcall(function()
            -- fire touch: HRP chạm chest
            firetouchinterest(hrp, part, 0)
            task.wait(0.05)
            -- unfire (tránh kẹt touch state)
            firetouchinterest(hrp, part, 1)
        end)
    else
        if not warnedNoFTI then
            warnedNoFTI = true
            Fluent:Notify({
                Title = "Negen Hub",
                Content = "Executor không hỗ trợ firetouchinterest — không mở được chest.",
                Duration = 6
            })
        end
    end
end

local function StartAutoChest()
    if AutoChestEnabled then return end
    AutoChestEnabled = true
    AutoChestToken += 1
    local token = AutoChestToken

    task.spawn(function()
        while AutoChestEnabled and token == AutoChestToken do
            pcall(function()
                local list = getChestList()
                for _, part in ipairs(list) do
                    if not AutoChestEnabled or token ~= AutoChestToken then break end
                    touchChest(part)
                    task.wait(0.2)
                end
            end)
            task.wait(0.5)
        end
    end)
end

local function StopAutoChest()
    AutoChestEnabled = false
    AutoChestToken += 1
end

AutoChestToggle = AutoChestSection:AddToggle("Auto Chest Toggle", {
    Title = "Auto Chest",
    Default = cfg("AutoChest", false),
    Callback = function(state)
        if state then
            StartAutoChest()
        else
            StopAutoChest()
        end
        Config.AutoChest = state
        QueueSave()
    end
})

-- ============================================
-- TABS SETTINGS FARM
-- ============================================
local WeaponDrop = Tabs.SettingsFarm:AddDropdown("Weapon Type Dropdown", {
    Title = "Weapon Type",
    Values = {"Melee","Sword","Gun","Blox Fruit"},
    Multi = false,
    Default = cfg("WeaponType", 1),
})
WeaponDrop:OnChanged(function(Value)
    WeaponType = (type(Value) == "table") and Value[1] or Value
    weaponWarned = nil
    Config.WeaponType = Value
    QueueSave()
end)
Tabs.SettingsFarm:AddSlider("Attack Cooldown Slider", {
    Title = "Attack Cooldown (s)",
    Default = cfg("AttackCooldown", AttackConfig.Cooldown),
    Min = 0.25,
    Max = 1,
    Rounding = 2,
    Callback = function(Value)
        AttackConfig.Cooldown = tonumber(Value) or 0.25
        Config.AttackCooldown = AttackConfig.Cooldown
        QueueSave()
    end
})

-- ============================================
-- AUTO BUSO — Tự bật Buso khi không có BusoLayer1
-- ============================================
local EquipBusoRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("EquipBuso")

local AutoBusoEnabled = false
local AutoBusoToken   = 0
local AutoBusoToggle  -- gán bên dưới

-- Lấy model nhân vật của mình: ưu tiên workspace.Characters[player.Name], fallback player.Character
local function getMyCharacter()
    local chars = Workspace:FindFirstChild("Characters")
    if chars then
        local c = chars:FindFirstChild(player.Name)
        if c then return c end
    end
    return player.Character
end

-- Buso đang bật nếu BẤT KỲ bộ phận nào có layer BusoLayer1
local function isBusoActive(char)
    -- check 2 chân trước (nhanh + phổ biến nhất)
    local rll = char:FindFirstChild("RightLowerLeg")
    if rll and rll:FindFirstChild("RightLowerLeg_BusoLayer1") then return true end

    local lll = char:FindFirstChild("LeftLowerLeg")
    if lll and lll:FindFirstChild("LeftLowerLeg_BusoLayer1") then return true end

    -- fallback: quét toàn char tìm bất kỳ child nào có tên chứa "BusoLayer"
    for _, d in ipairs(char:GetDescendants()) do
        if d.Name:find("BusoLayer", 1, true) then
            return true
        end
    end
    return false
end

local function StartAutoBuso()
    if AutoBusoEnabled then return end
    AutoBusoEnabled = true
    AutoBusoToken += 1
    local token = AutoBusoToken

    task.spawn(function()
        while AutoBusoEnabled and token == AutoBusoToken do
            pcall(function()
                local char = getMyCharacter()
                if not char then return end

                -- Đã có BusoLayer ở bất kỳ đâu → không cần fire
                if isBusoActive(char) then return end

                EquipBusoRemote:FireServer()
            end)
            task.wait(0.1)
        end
    end)
end

local function StopAutoBuso()
    AutoBusoEnabled = false
    AutoBusoToken += 1
end

AutoBusoToggle = Tabs.SettingsFarm:AddToggle("Auto Buso Toggle", {
    Title = "Auto Buso",
    Default = cfg("AutoBuso", true),
    Callback = function(state)
        if state then
            StartAutoBuso()
        else
            StopAutoBuso()
        end
        Config.AutoBuso = state
        QueueSave()
    end
})

-- ============================================
-- TABS LOCALPLAYER
-- ============================================
local SpeedTweenSlider = Tabs.LocalPlayertabs:AddSlider("Speed Tween Slider", {
    Title = "Tween Speed",
    Default = cfg("TweenSpeed", SpeedTween),
    Min = 100,
    Max = 3000,
    Rounding = 1,
    Callback = function(Value)
        SpeedTween = tonumber(Value) or 3000
        Config.TweenSpeed = SpeedTween
        QueueSave()
    end
})

local MultiStatsDrop = Tabs.LocalPlayertabs:AddDropdown("Stats MultiDropdown", {
    Title = "Select Stats",
    Values = STAT_LIST,
    Multi = true,
    Default = cfg("Stats", {}),
    AllowNull = true,
})
MultiStatsDrop:OnChanged(function(Value)
    local chosen = {}
    if type(Value) == "table" then
        for _, name in ipairs(STAT_LIST) do
            if Value[name] == true then table.insert(chosen, name) end
        end
        if #chosen == 0 then
            for _, v in pairs(Value) do
                if type(v) == "string" then table.insert(chosen, v) end
            end
        end
    end
    SelectedStats = chosen
    Config.Stats = chosen
    QueueSave()
end)

AutoStatsToggle = Tabs.LocalPlayertabs:AddToggle("Auto Stats Toggle", {
    Title = "Auto Stats",
    Default = false,
    Callback = function(state)
        if state then StartAutoStats() else StopAutoStats() end
        Config.AutoStats = state
        QueueSave()
    end
})

-- ============================================
-- TABS TRAVEL
-- ============================================
-- Tween tới đảo: tự đi qua cổng vào/ra Underwater City khi cần (xem TweenWithUnderwaterGate)
local function PerformIslandTween(targetCF, token)
    local function isActive()
        return AutoTweenEnabled and token == TweenToken
    end

    local function waitArrive(dur)
        local t0 = os.clock()
        while isActive() and os.clock() - t0 < dur + 2 do
            task.wait(0.1)
            local hrp = ensurePart()
            if not hrp then return end
            if (hrp.Position - targetCF.Position).Magnitude <= 10 then return end
        end
    end

    TweenWithUnderwaterGate(targetCF, isActive, waitArrive)

    if isActive() then
        StopTween()
        if TweenToggle then TweenToggle:SetValue(false) end
    end
end

local TravelDrop = Tabs.Travel:AddDropdown("Island Dropdown", {
    Title = "Island",
    Values = IslandNames,
    Multi = false,
})

TravelDrop:OnChanged(function(Value)
    if type(Value) == "table" then
        SelectedIsland = Value[1]
    else
        SelectedIsland = Value
    end
    Config.Island = SelectedIsland
    QueueSave()

    if AutoTweenEnabled and SelectedIsland and IslandPos[SelectedIsland] then
        local hrp = ensurePart()
        if hrp then
            TweenToken += 1
            local token = TweenToken
            local targetCF = IslandPos[SelectedIsland]
            task.spawn(function()
                PerformIslandTween(targetCF, token)
            end)
        end
    end
end)

TweenToggle = Tabs.Travel:AddToggle("Tween MyToggle", {
    Title = "Tween To Island",
    Default = false,
    Callback = function(state)
        AutoTweenEnabled = state
        Config.AutoTween = state
        QueueSave()
        TweenToken += 1
        local token = TweenToken

        if not state then
            StopTween()
            return
        end

        if AttackEnabled and AutoFarmlvToggle then AutoFarmlvToggle:SetValue(false) end
        if BossFarmEnabled and AutoFarmBossToggle then AutoFarmBossToggle:SetValue(false) end

        local targetCF = SelectedIsland and IslandPos[SelectedIsland]
        if not targetCF then
            Fluent:Notify({ Title = "Negen Hub", Content = "Chưa chọn đảo hợp lệ.", Duration = 3 })
            AutoTweenEnabled = false
            TweenToggle:SetValue(false)
            return
        end

        local hrp = ensurePart()
        if not hrp then
            Fluent:Notify({ Title = "Negen Hub", Content = "Không tìm thấy HumanoidRootPart.", Duration = 3 })
            AutoTweenEnabled = false
            TweenToggle:SetValue(false)
            return
        end

        task.spawn(function()
            PerformIslandTween(targetCF, token)
        end)
    end
})

-- ============================================
-- TABS SETTINGS: NÚT CONFIG
-- ============================================
Tabs.Settings:AddButton({
    Title = "Save Config Now",
    Callback = function()
        SaveConfig()
        Fluent:Notify({ Title = "Negen Hub", Content = "Đã lưu: " .. CONFIG_PATH, Duration = 4 })
    end
})

Tabs.Settings:AddButton({
    Title = "Reset Config",
    Callback = function()
        pcall(function()
            if delfile and isfile and isfile(CONFIG_PATH) then delfile(CONFIG_PATH) end
        end)
        Fluent:Notify({ Title = "Negen Hub", Content = "Đã xóa config. Chạy lại script để về mặc định.", Duration = 5 })
    end
})

-- ============================================
-- ON MOD JOIN — Cảnh báo & hành động khi Mod/Admin vào server
-- ============================================
-- ⚠️ THÊM USERNAME MOD/ADMIN VÀO ĐÂY (chữ thường hay hoa đều được)
-- Ví dụ: "roblox", "SomeMod123", "AdminName", ...
local MOD_LIST = {
    "Jujujutv17_1",
    "EliasSantosZ",
    -- "ten_admin_3",
}

-- Chuyển về lowercase để so sánh không phân biệt hoa thường
local MOD_LIST_SET = {}
for _, n in ipairs(MOD_LIST) do
    MOD_LIST_SET[tostring(n):lower()] = true
end

local function isModName(name)
    if not name then return false end
    return MOD_LIST_SET[tostring(name):lower()] == true
end

-- Track những mod đã trigger rồi → tránh spam khi join/hop nhiều lần
local modTriggered = {}

-- Action hiện tại từ dropdown
local OnModJoinAction = "Hop server"

-- Dừng mọi tính năng farm (dùng cho nhánh "Stop Farm")
local function StopAllFeatures()
    pcall(function() if StopAttack then StopAttack() end end)
    pcall(function() if StopBossFarm then StopBossFarm() end end)
    pcall(function() if StopAutoChest then StopAutoChest() end end)
    pcall(function() if StopAutoStats then StopAutoStats() end end)
    pcall(function() if StopAutoBuy then StopAutoBuy() end end)
    pcall(function() if StopAutoBuso then StopAutoBuso() end end)
    pcall(function() if StopTween then StopTween() end end)
    -- Tắt các toggle UI để đồng bộ trạng thái
    pcall(function() if AutoFarmlvToggle then AutoFarmlvToggle:SetValue(false) end end)
    pcall(function() if AutoFarmBossToggle then AutoFarmBossToggle:SetValue(false) end end)
    pcall(function() if AutoChestToggle then AutoChestToggle:SetValue(false) end end)
    pcall(function() if AutoStatsToggle then AutoStatsToggle:SetValue(false) end end)
    pcall(function() if BuyMeleeToggle then BuyMeleeToggle:SetValue(false) end end)
    pcall(function() if AutoBusoToggle then AutoBusoToggle:SetValue(false) end end)
    pcall(function() if TweenToggle then TweenToggle:SetValue(false) end end)
end

-- Khi phát hiện mod vào server
local function OnModDetected(modName)
    if modTriggered[modName] then return end
    modTriggered[modName] = true

    local action = OnModJoinAction or "Hop server"
    print(("[Negen Hub] Mod detected: %s | Action: %s"):format(tostring(modName), tostring(action)))

    Fluent:Notify({
        Title = "⚠️ MOD JOINED",
        Content = ("%s vừa vào server! Hành động: %s"):format(tostring(modName), tostring(action)),
        Duration = 8,
    })

    -- Delay ngắn để user kịp thấy thông báo
    task.wait(1)

    if action == "Hop server" then
        -- Gọi ServerHop có sẵn ở khối Farming
        pcall(function() ServerHop() end)
    elseif action == "Leave Game" then
        -- Kick khỏi game (một số executor block Kick → fallback log)
        local ok = pcall(function() player:Kick("Mod joined: " .. tostring(modName)) end)
        if not ok then
            pcall(function() game:Shutdown() end)
        end
    elseif action == "Stop Farm(Can Banned)" then
        StopAllFeatures()
        Fluent:Notify({
            Title = "Negen Hub",
            Content = "Đã dừng tất cả tính năng để tránh bị ban.",
            Duration = 5,
        })
    else
        -- Fallback: mặc định dừng farm (an toàn nhất)
        StopAllFeatures()
    end
end

-- 1) Lắng nghe mod join mới
Players.PlayerAdded:Connect(function(plr)
    if plr == player then return end
    if isModName(plr.Name) then
        task.spawn(function() OnModDetected(plr.Name) end)
    end
    -- Cũng check DisplayName (đề phòng mod đổi tên hiển thị)
    if plr.DisplayName and plr.DisplayName ~= plr.Name and isModName(plr.DisplayName) then
        task.spawn(function() OnModDetected(plr.DisplayName) end)
    end
end)

-- 2) Check mod ĐÃ CÓ SẴN trong server lúc script load
task.spawn(function()
    task.wait(2)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= player then
            if isModName(plr.Name) then
                OnModDetected(plr.Name)
            elseif plr.DisplayName and isModName(plr.DisplayName) then
                OnModDetected(plr.DisplayName)
            end
        end
    end
end)

-- 3) Dropdown chọn hành động
local OnModJoinDropdown = Tabs.Settings:AddDropdown("On Mod Join Dropdown", {
    Title = "On Mod Join",
    Values = {"Hop server", "Leave Game", "Stop Farm(Can Banned)"},
    Multi = false,
    Default = 1,
})

OnModJoinDropdown:OnChanged(function(Value)
    if type(Value) == "table" then
        OnModJoinAction = Value[1]
    else
        OnModJoinAction = Value
    end
    Config.OnModJoin = OnModJoinAction
    QueueSave()
end)
-- ============================================
-- KHÔI PHỤC CONFIG ĐÃ LƯU (chạy sau khi tạo xong UI)
-- ============================================
task.spawn(function()
    task.wait(0.5)
    if Config.Island and Options["Island Dropdown"] then
        Options["Island Dropdown"]:SetValue(Config.Island)
    end
    if Config.AutoStats == true and AutoStatsToggle then
        AutoStatsToggle:SetValue(true)
    end
    if Config.HopServer == true and HopServerToggle then
        HopServerToggle:SetValue(true)
    end
    -- Bật lại farm như trước khi tắt script / hop server
    if Config.AutoFarmBoss == true and AutoFarmBossToggle then
        AutoFarmBossToggle:SetValue(true)
    elseif Config.AutoFarmLevel == true and AutoFarmlvToggle then
        AutoFarmlvToggle:SetValue(true)
    end
    if Config.AutoTween == true and TweenToggle then
        TweenToggle:SetValue(true)
    end
    -- Auto Chest & Auto Buso
    if Config.AutoChest == true and AutoChestToggle then
        AutoChestToggle:SetValue(true)
    end
    if Config.AutoBuso == true and AutoBusoToggle then
        AutoBusoToggle:SetValue(true)
    end
end)
