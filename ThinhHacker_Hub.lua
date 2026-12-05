--[[
=====================================================================
   THỊNH HACKER HUB  v2.0        |  Blox Fruits  |  Menu tiếng Việt
   Tự viết 100% - không loadstring, không key system, không phụ thuộc
   RightShift = ẩn / hiện menu
=====================================================================
]]

local VERSION = "2.0"
local BRAND = "THỊNH HACKER"

---------------------------------------------------------------------
-- 0. DỊCH VỤ
---------------------------------------------------------------------
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")

local LP = Players.LocalPlayer
if not LP then
    repeat task.wait(0.2) until Players.LocalPlayer
    LP = Players.LocalPlayer
end

local Remotes = ReplicatedStorage:FindFirstChild("Remotes")
local CommF = Remotes and Remotes:FindFirstChild("CommF_") or nil

---------------------------------------------------------------------
-- 1. CẤU HÌNH
---------------------------------------------------------------------
local CONFIG_FILE = "ThinhHacker_config.json"

local CFG = {
    -- farm
    farm = false,
    farmRadius = 150,
    farmDelay = 0.15,
    farmLevelFilter = false,
    farmMaxLevel = 2500,
    bringMob = false,
    bringDist = 6,
    killAura = false,
    killAuraRadius = 20,
    autoEquip = true,
    -- quest
    autoQuest = false,
    questGroup = "Biển 1",
    questName = "",
    -- chest / fruit
    autoChest = false,
    chestDelay = 0.7,
    autoFruit = false,
    fruitFilter = "Tất cả",
    fruitNotify = true,
    -- esp
    espEnemy = false,
    espChest = false,
    espFruit = false,
    espPlayer = false,
    espRange = 1500,
    espHealth = true,
    -- char
    walkSpeed = 16,
    jumpPower = 50,
    noclip = false,
    fullbright = false,
    antiAfk = false,
    -- license (bước 2: nối server key)
    licenseOn = false,
    licenseKey = "",
}

local function saveConfig()
    local ok, data = pcall(function() return HttpService:JSONEncode(CFG) end)
    if not ok or type(writefile) ~= "function" then return false end
    local w = pcall(writefile, CONFIG_FILE, data)
    return w
end

local function loadConfig()
    if type(isfile) ~= "function" or type(readfile) ~= "function" then return false end
    if not pcall(isfile, CONFIG_FILE) then return false end
    local ok, raw = pcall(readfile, CONFIG_FILE)
    if not ok or type(raw) ~= "string" then return false end
    local dec = pcall(function()
        local t = HttpService:JSONDecode(raw)
        if type(t) == "table" then
            for k, v in pairs(t) do
                if CFG[k] ~= nil then CFG[k] = v end
            end
        end
    end)
    return dec
end

---------------------------------------------------------------------
-- 2. TIỆN ÍCH CHUNG
---------------------------------------------------------------------
local LOGS = {}

local function log(msg)
    local line = string.format("[%s] %s", os.date("%H:%M:%S"), tostring(msg))
    table.insert(LOGS, line)
    if #LOGS > 300 then table.remove(LOGS, 1) end
    if LOG_BOX and LOG_BOX.Text then
        local txt = table.concat(LOGS, "\n")
        if #txt > 20000 then txt = string.sub(txt, -20000) end
        LOG_BOX.Text = txt
        LOG_BOX.CursorPosition = #LOG_BOX.Text + 1
    end
    pcall(function() warn("[TH] " .. tostring(msg)) end)
end

local function getHWID()
    local ok, hwid = pcall(function()
        if type(gethwid) == "function" then return gethwid() end
        if type(syn) == "table" and type(syn.get_hwid) == "function" then return syn.get_hwid() end
        if type(identifyexecutor) == "function" then
            local n, v = identifyexecutor()
            return tostring(n) .. "-" .. tostring(v)
        end
        return tostring(LP.UserId) .. "-" .. tostring(LP.Name)
    end)
    if ok and hwid then return tostring(hwid) end
    return "UNKNOWN-HWID"
end

local function dist3(a, b)
    if not a or not b then return math.huge end
    return (a - b).Magnitude
end

---------------------------------------------------------------------
-- 3. NHÂN VẬT
---------------------------------------------------------------------
local function getChar()
    return LP.Character
end

local function getHRP()
    local c = getChar()
    if not c then return nil end
    return c:FindFirstChild("HumanoidRootPart")
end

local function getHum()
    local c = getChar()
    if not c then return nil end
    return c:FindFirstChildOfClass("Humanoid")
end

local function alive()
    local h = getHum()
    if not h then return false end
    local hp = h.Health
    if type(hp) ~= "number" then hp = 0 end
    return hp > 0 and getHRP() ~= nil
end

local function checkChar()
    if not alive() then
        pcall(function()
            local c = getChar()
            if c then
                local h = c:FindFirstChildOfClass("Humanoid")
                if h and h.Health <= 0 then
                    LP.Character = c
                end
            end
        end)
        return false
    end
    return true
end

---------------------------------------------------------------------
-- 4. DÒ MỤC TIÊU: QUÁI / RƯƠNG / TRÁI
---------------------------------------------------------------------
local CACHE = { chests = {}, fruits = {}, enemies = {}, players = {}, t = 0 }

local FRUIT_TIER = {
    Mythical = { "Dragon", "Leopard", "Kitsune", "Dough", "Shadow", "Venom", "Control",
                 "Spirit", "T-Rex", "Mammoth", "Gas", "Yeti" },
    Legendary = { "Portal", "Rumble", "Buddha", "Magma", "Quake", "Blizzard", "Gravity",
                  "Love", "Spider", "Sound", "Phoenix" },
    Rare = { "Barrier", "Ghost", "Light", "Rubber", "Ice", "Sand", "Diamond", "Dark",
             "Flame", "Falcon", "Spike", "Smoke", "Bomb", "Spring", "Chop", "Spin", "Rocket" },
}

local function fruitTier(name)
    for tier, list in pairs(FRUIT_TIER) do
        for _, f in ipairs(list) do
            if string.find(name, f, 1, true) then return tier end
        end
    end
    return "Thường"
end

local function isFruitName(name)
    if string.find(name, "Fruit", 1, true) then return true end
    for _, list in pairs(FRUIT_TIER) do
        for _, f in ipairs(list) do
            if name == f or string.find(name, f .. "%-", 1) then return true end
        end
    end
    return false
end

local function getEnemyFolder()
    local f = Workspace:FindFirstChild("Enemies")
    if f then return f end
    for _, v in ipairs(Workspace:GetChildren()) do
        if v:IsA("Folder") and string.find(string.lower(v.Name), "enem") then return v end
    end
    return nil
end

local function getMobLevel(model)
    local attr = model:GetAttribute("Level")
    if type(attr) == "number" then return attr end
    local lv = model:FindFirstChild("Level")
    if lv and (lv:IsA("NumberValue") or lv:IsA("IntValue") or lv:IsA("StringValue")) then
        return tonumber(lv.Value) or 0
    end
    local n = string.match(model.Name, "%[Lv%.?%s*(%d+)%]")
    if n then return tonumber(n) or 0 end
    local n2 = string.match(model.Name, "Lv%.?%s*(%d+)")
    if n2 then return tonumber(n2) or 0 end
    return 0
end

local function isEnemy(model)
    if not model or not model.Parent then return false end
    local myChar = getChar()
    if model == myChar then return false end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum then return false end
    if type(hum.Health) == "number" and hum.Health <= 0 then return false end
    local hrp = model:FindFirstChild("HumanoidRootPart")
    if not hrp then return false end
    local folder = getEnemyFolder()
    if folder and model.Parent == folder then return true end
    if model:GetAttribute("Enemy") == true then return true end
    local nm = string.lower(model.Name)
    if string.find(nm, "enem") or string.find(nm, "bandit") or string.find(nm, "boss") then return true end
    return false
end

local function findNearestEnemy(radius, levelFilter, maxLevel)
    local hrp = getHRP()
    if not hrp then return nil end
    local folder = getEnemyFolder()
    if not folder then return nil end
    local best, bestD = nil, radius or math.huge
    for _, m in ipairs(folder:GetChildren()) do
        local ok = pcall(function()
            if not isEnemy(m) then return end
            local mhrp = m:FindFirstChild("HumanoidRootPart")
            if not mhrp then return end
            local d = dist3(hrp.Position, mhrp.Position)
            if d > bestD then return end
            if levelFilter and getMobLevel(m) > (maxLevel or math.huge) then return end
            best, bestD = m, d
        end)
    end
    return best, bestD
end

local function scanWorld()
    local chests, fruits, plrs = {}, {}, {}
    for _, obj in ipairs(Workspace:GetDescendants()) do
        local ok = pcall(function()
            local nm = obj.Name
            -- rương
            if (obj:IsA("Model") or obj:IsA("MeshPart") or obj:IsA("Part")) then
                if string.find(string.lower(nm), "chest") then
                    local hasPrompt = obj:FindFirstChildOfClass("ProximityPrompt") ~= nil
                    local hasClick = obj:FindFirstChildOfClass("ClickDetector") ~= nil
                    if hasPrompt or hasClick or string.lower(nm) == "chest" then
                        table.insert(chests, obj)
                    end
                end
            end
            -- trái
            if (obj:IsA("Tool") or obj:IsA("Model") or obj:IsA("MeshPart")) and isFruitName(nm) then
                local part = obj:IsA("BasePart") and obj or obj:FindFirstChild("Handle")
                if part and obj.Parent == Workspace then
                    table.insert(fruits, { obj = obj, part = part, tier = fruitTier(nm), name = nm })
                end
            end
        end)
    end
    for _, pl in ipairs(Players:GetPlayers()) do
        if pl ~= LP and pl.Character then
            local h = pl.Character:FindFirstChild("HumanoidRootPart")
            if h then table.insert(plrs, { pl = pl, part = h }) end
        end
    end
    CACHE.chests, CACHE.fruits, CACHE.players = chests, fruits, plrs
end

local function nearestFrom(list, pos, radius, getPos)
    local best, bestD, extra = nil, radius or math.huge
    for _, item in ipairs(list) do
        local p = getPos(item)
        if p then
            local d = dist3(pos, p)
            if d < bestD then best, bestD, extra = item, d, p end
        end
    end
    return best, bestD, extra
end

---------------------------------------------------------------------
-- 5. HÀNH ĐỘNG
---------------------------------------------------------------------
local function equipWeapon()
    local char = getChar()
    local hum = getHum()
    if not char or not hum then return false end
    if char:FindFirstChildOfClass("Tool") then return true end
    local bp = LP:FindFirstChild("Backpack")
    if not bp then return false end
    local tool = bp:FindFirstChildOfClass("Tool")
    if not tool then return false end
    pcall(function() hum:EquipTool(tool) end)
    return true
end

local function attackOnce()
    local char = getChar()
    if not char then return end
    local tool = char:FindFirstChildOfClass("Tool")
    if tool then
        pcall(function() tool:Activate() end)
    end
end

local function teleportTo(part, offsetY)
    local hrp = getHRP()
    if not hrp or not part then return end
    local off = offsetY or 3
    pcall(function()
        hrp.CFrame = CFrame.new(part.Position + Vector3.new(0, off, 0))
    end)
end

local function tweenTo(part, offsetY, dur)
    local hrp = getHRP()
    if not hrp or not part then return end
    local off = offsetY or 3
    local target = CFrame.new(part.Position + Vector3.new(0, off, 0))
    pcall(function()
        local tw = TweenService:Create(hrp, TweenInfo.new(dur or 0.2, Enum.EasingStyle.Linear), { CFrame = target })
        tw:Play()
    end)
end

local function fireChest(chest)
    local prompt = chest:FindFirstChildOfClass("ProximityPrompt")
    if prompt then
        pcall(function() fireproximityprompt(prompt) end)
        return true
    end
    local click = chest:FindFirstChildOfClass("ClickDetector")
    if click then
        pcall(function() fireclickdetector(click) end)
        return true
    end
    local base = chest:IsA("BasePart") and chest or chest:FindFirstChildWhichIsA("BasePart")
    if base then
        pcall(function()
            if type(firetouch) == "function" then
                firetouch(base, getHRP())
            end
        end)
    end
    return false
end

local function takeFruit(part)
    if not part then return end
    teleportTo(part, 1)
    task.wait(0.15)
    pcall(function()
        if type(firetouch) == "function" then
            firetouch(part, getHRP())
        end
    end)
    pcall(function()
        local prompt = part:FindFirstChildOfClass("ProximityPrompt")
        if prompt then fireproximityprompt(prompt) end
    end)
end

local function startQuest(name, level)
    if not CommF then return false, "Không tìm thấy Remotes.CommF_" end
    local ok, res = pcall(function()
        return CommF:InvokeServer("StartQuest", name, level)
    end)
    return ok, res
end

---------------------------------------------------------------------
-- 6. GIAO DIỆN
---------------------------------------------------------------------
local COL = {
    bg      = Color3.fromRGB(16, 16, 22),
    panel   = Color3.fromRGB(24, 24, 33),
    panel2  = Color3.fromRGB(31, 31, 42),
    stroke  = Color3.fromRGB(48, 48, 66),
    text    = Color3.fromRGB(236, 236, 246),
    muted   = Color3.fromRGB(148, 148, 166),
    accent  = Color3.fromRGB(168, 85, 247),
    accent2 = Color3.fromRGB(56, 208, 156),
    danger  = Color3.fromRGB(240, 84, 96),
    warn    = Color3.fromRGB(250, 186, 70),
}

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do
        if k ~= "Parent" then
            pcall(function() o[k] = v end)
        end
    end
    if parent then o.Parent = parent end
    return o
end

local function corner(parent, r)
    new("UICorner", { CornerRadius = UDim.new(0, r or 8) }, parent)
end

local function stroke(parent, c, t)
    new("UIStroke", { Color = c or COL.stroke, Thickness = t or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
end

local function pad(parent, n)
    return new("UIPadding", {
        PaddingTop = UDim.new(0, n), PaddingBottom = UDim.new(0, n),
        PaddingLeft = UDim.new(0, n), PaddingRight = UDim.new(0, n),
    }, parent)
end

local gui = new("ScreenGui", {
    Name = "ThinhHackerUI",
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    IgnoreGuiInset = true,
    DisplayOrder = 999,
})
if not pcall(function() gui.Parent = game:GetService("CoreGui") end) then
    gui.Parent = LP:WaitForChild("PlayerGui")
end

local MAIN = new("Frame", {
    Name = "Main",
    Size = UDim2.fromOffset(640, 440),
    Position = UDim2.new(0.5, -320, 0.5, -220),
    BackgroundColor3 = COL.bg,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Active = true,
}, gui)
corner(MAIN, 14)
stroke(MAIN, COL.stroke, 1)

local topBar = new("Frame", {
    Size = UDim2.new(1, 0, 0, 52),
    BackgroundColor3 = COL.panel,
    BorderSizePixel = 0,
}, MAIN)
corner(topBar, 14)

new("Frame", {
    Size = UDim2.new(1, 0, 0, 14),
    Position = UDim2.new(0, 0, 1, -14),
    BackgroundColor3 = COL.panel,
    BorderSizePixel = 0,
}, topBar)

local logo = new("TextLabel", {
    Size = UDim2.new(0, 300, 0, 22),
    Position = UDim2.fromOffset(18, 9),
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamBold,
    Text = BRAND,
    TextSize = 18,
    TextColor3 = COL.text,
    TextXAlignment = Enum.TextXAlignment.Left,
}, topBar)

new("TextLabel", {
    Size = UDim2.new(0, 300, 0, 14),
    Position = UDim2.fromOffset(18, 30),
    BackgroundTransparency = 1,
    Font = Enum.Font.Gotham,
    Text = "Blox Fruits  ·  v" .. VERSION .. "  ·  RightShift ẩn/hiện",
    TextSize = 11,
    TextColor3 = COL.muted,
    TextXAlignment = Enum.TextXAlignment.Left,
}, topBar)

local function topBtn(text, x, color, cb)
    local b = new("TextButton", {
        Size = UDim2.fromOffset(30, 30),
        Position = UDim2.new(1, x, 0, 11),
        BackgroundColor3 = COL.panel2,
        BorderSizePixel = 0,
        Text = text,
        Font = Enum.Font.GothamBold,
        TextSize = 15,
        TextColor3 = color or COL.muted,
        AutoButtonColor = true,
    }, topBar)
    corner(b, 8)
    b.MouseButton1Click:Connect(cb)
    return b
end

topBtn("—", -78, COL.text, function() MAIN.Visible = false end)
topBtn("×", -42, COL.danger, function() MAIN.Visible = false end)

-- khu vực nội dung
local nav = new("ScrollingFrame", {
    Size = UDim2.new(0, 168, 1, -52),
    Position = UDim2.fromOffset(0, 52),
    BackgroundColor3 = COL.panel,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = COL.accent,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, MAIN)
pad(nav, 10)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, nav)

local content = new("Frame", {
    Size = UDim2.new(1, -168, 1, -52),
    Position = UDim2.fromOffset(168, 52),
    BackgroundTransparency = 1,
}, MAIN)

local PAGES = {}
local TAB_BTNS = {}
local currentTab = nil

local function makePage(name)
    local p = new("ScrollingFrame", {
        Name = name,
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 4,
        ScrollBarImageColor3 = COL.accent,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        Visible = false,
    }, content)
    pad(p, 14)
    new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, p)
    PAGES[name] = p
    return p
end

local function selectTab(name)
    for n, p in pairs(PAGES) do p.Visible = (n == name) end
    for n, b in pairs(TAB_BTNS) do
        b.BackgroundColor3 = (n == name) and COL.accent or COL.panel2
        b.TextColor3 = (n == name) and Color3.new(1, 1, 1) or COL.muted
    end
    currentTab = name
end

local function makeTab(name, label)
    local b = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = COL.panel2,
        BorderSizePixel = 0,
        Text = "  " .. label,
        Font = Enum.Font.GothamMedium,
        TextSize = 13,
        TextColor3 = COL.muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        AutoButtonColor = false,
    }, nav)
    corner(b, 8)
    b.MouseButton1Click:Connect(function() selectTab(name) end)
    TAB_BTNS[name] = b
    makePage(name)
    return PAGES[name]
end

local function section(page, text)
    local box = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundColor3 = COL.panel,
        BorderSizePixel = 0,
        AutomaticSize = Enum.AutomaticSize.Y,
    }, page)
    corner(box, 10)
    stroke(box, COL.stroke, 1)
    pad(box, 10)
    local inner = new("Frame", {
        Size = UDim2.new(1, 0, 0, 0),
        BackgroundTransparency = 1,
        AutomaticSize = Enum.AutomaticSize.Y,
    }, box)
    new("UIListLayout", { Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder }, inner)
    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 16),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        Text = text,
        TextSize = 11,
        TextColor3 = COL.accent,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, inner)
    return inner
end

local function makeLabel(parent, text)
    return new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 16),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = text,
        TextSize = 11,
        TextColor3 = COL.muted,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, parent)
end

local function makeButton(parent, text, cb, color)
    local b = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundColor3 = color or COL.panel2,
        BorderSizePixel = 0,
        Text = text,
        Font = Enum.Font.GothamMedium,
        TextSize = 12,
        TextColor3 = COL.text,
        AutoButtonColor = true,
    }, parent)
    corner(b, 8)
    stroke(b, COL.stroke, 1)
    b.MouseButton1Click:Connect(function()
        local ok, err = pcall(cb)
        if not ok then log("Lỗi nút '" .. text .. "': " .. tostring(err)) end
    end)
    return b
end

local function makeToggle(parent, text, def, cb)
    local row = new("Frame", {
        Size = UDim2.new(1, 0, 0, 26),
        BackgroundTransparency = 1,
    }, parent)
    new("TextLabel", {
        Size = UDim2.new(1, -56, 1, 0),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = text,
        TextSize = 12,
        TextColor3 = COL.text,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
    local bg = new("Frame", {
        Size = UDim2.fromOffset(42, 22),
        Position = UDim2.new(1, -42, 0.5, -11),
        BackgroundColor3 = def and COL.accent2 or Color3.fromRGB(52, 52, 68),
        BorderSizePixel = 0,
    }, row)
    corner(bg, 11)
    local knob = new("Frame", {
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.fromOffset(def and 23 or 3, 3),
        BackgroundColor3 = Color3.fromRGB(255, 255, 255),
        BorderSizePixel = 0,
    }, bg)
    corner(knob, 8)
    local btn = new("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
    }, row)
    local state = def and true or false
    local function render()
        TweenService:Create(bg, TweenInfo.new(0.15), {
            BackgroundColor3 = state and COL.accent2 or Color3.fromRGB(52, 52, 68),
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.15), {
            Position = UDim2.fromOffset(state and 23 or 3, 3),
        }):Play()
    end
    btn.MouseButton1Click:Connect(function()
        state = not state
        render()
        local ok, err = pcall(cb, state)
        if not ok then log("Lỗi toggle '" .. text .. "': " .. tostring(err)) end
    end)
    return row, function(v)
        if v ~= nil then state = v and true or false; render() end
        return state
    end
end

local function makeSlider(parent, text, min, max, def, cb)
    local holder = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, parent)
    local lbl = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 16),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = text .. ": " .. tostring(def),
        TextSize = 12,
        TextColor3 = COL.text,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, holder)
    local bar = new("Frame", {
        Size = UDim2.new(1, 0, 0, 5),
        Position = UDim2.fromOffset(0, 22),
        BackgroundColor3 = Color3.fromRGB(45, 45, 60),
        BorderSizePixel = 0,
    }, holder)
    corner(bar, 3)
    local fill = new("Frame", {
        Size = UDim2.new((def - min) / (max - min), 0, 1, 0),
        BackgroundColor3 = COL.accent,
        BorderSizePixel = 0,
    }, bar)
    corner(fill, 3)
    local value = def
    local dragging = false
    local function setFromX(x)
        local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        value = math.floor(min + (max - min) * rel + 0.5)
        fill.Size = UDim2.new(rel, 0, 1, 0)
        lbl.Text = text .. ": " .. tostring(value)
        local ok, err = pcall(cb, value)
        if not ok then log("Lỗi slider '" .. text .. "': " .. tostring(err)) end
    end
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            setFromX(input.Position.X)
        end
    end)
    bar.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            setFromX(input.Position.X)
        end
    end)
    return holder, function(v)
        if v then
            value = v
            fill.Size = UDim2.new((v - min) / (max - min), 0, 1, 0)
            lbl.Text = text .. ": " .. tostring(v)
        end
        return value
    end
end

local function makeTextBox(parent, placeholder, def, cb)
    local box = new("TextBox", {
        Size = UDim2.new(1, 0, 0, 30),
        BackgroundColor3 = COL.panel2,
        BorderSizePixel = 0,
        Font = Enum.Font.Gotham,
        Text = def or "",
        PlaceholderText = placeholder,
        PlaceholderColor3 = COL.muted,
        TextSize = 12,
        TextColor3 = COL.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
    }, parent)
    corner(box, 8)
    stroke(box, COL.stroke, 1)
    pad(box, 8)
    box.FocusLost:Connect(function()
        local ok, err = pcall(cb, box.Text)
        if not ok then log("Lỗi textbox: " .. tostring(err)) end
    end)
    return box
end

local function makeDropdown(parent, text, options, def, cb)
    local holder = new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1 }, parent)
    local btn = new("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = COL.panel2,
        BorderSizePixel = 0,
        Font = Enum.Font.Gotham,
        Text = "  " .. text .. ":  " .. tostring(def),
        TextSize = 12,
        TextColor3 = COL.text,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, holder)
    corner(btn, 8)
    stroke(btn, COL.stroke, 1)
    local list = new("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, math.min(#options, 5) * 26),
        Position = UDim2.new(0, 0, 1, 4),
        BackgroundColor3 = COL.panel2,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 20,
        ScrollBarThickness = 3,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, holder)
    corner(list, 8)
    stroke(list, COL.stroke, 1)
    new("UIListLayout", { Padding = UDim.new(0, 2) }, list)
    local current = def
    for _, opt in ipairs(options) do
        local o = new("TextButton", {
            Size = UDim2.new(1, -6, 0, 24),
            Position = UDim2.fromOffset(3, 0),
            BackgroundColor3 = COL.panel2,
            BorderSizePixel = 0,
            Font = Enum.Font.Gotham,
            Text = opt,
            TextSize = 12,
            TextColor3 = COL.text,
            ZIndex = 21,
        }, list)
        o.MouseButton1Click:Connect(function()
            current = opt
            btn.Text = "  " .. text .. ":  " .. tostring(opt)
            list.Visible = false
            local ok, err = pcall(cb, opt)
            if not ok then log("Lỗi dropdown '" .. text .. "': " .. tostring(err)) end
        end)
    end
    btn.MouseButton1Click:Connect(function() list.Visible = not list.Visible end)
    return holder, function() return current end
end

---------------------------------------------------------------------
-- 7. THÔNG BÁO NỔI
---------------------------------------------------------------------
local NOTI_HOLDER = new("Frame", {
    Size = UDim2.new(0, 280, 1, -40),
    Position = UDim2.new(1, -300, 0, 20),
    BackgroundTransparency = 1,
}, gui)
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, NOTI_HOLDER)

local function notify(title, text, color)
    local f = new("Frame", {
        Size = UDim2.new(1, 0, 0, 52),
        BackgroundColor3 = COL.panel,
        BorderSizePixel = 0,
    }, NOTI_HOLDER)
    corner(f, 10)
    stroke(f, color or COL.accent, 1)
    new("Frame", {
        Size = UDim2.new(0, 4, 1, -16),
        Position = UDim2.fromOffset(6, 8),
        BackgroundColor3 = color or COL.accent,
        BorderSizePixel = 0,
    }, f)
    new("TextLabel", {
        Size = UDim2.new(1, -24, 0, 18),
        Position = UDim2.fromOffset(18, 8),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        Text = title,
        TextSize = 12,
        TextColor3 = COL.text,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, f)
    new("TextLabel", {
        Size = UDim2.new(1, -24, 0, 16),
        Position = UDim2.fromOffset(18, 26),
        BackgroundTransparency = 1,
        Font = Enum.Font.Gotham,
        Text = text,
        TextSize = 11,
        TextColor3 = COL.muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, f)
    task.delay(3.5, function()
        pcall(function()
            TweenService:Create(f, TweenInfo.new(0.25), { BackgroundTransparency = 1 }):Play()
            task.wait(0.3)
            f:Destroy()
        end)
    end)
end

---------------------------------------------------------------------
-- 8. KÉO THẢ + PHÍM TẮT + TỈ LỆ MÀN HÌNH
---------------------------------------------------------------------
local function makeDraggable(frame, handle)
    local dragging, startPos, startInput = false, nil, nil
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            startInput = input.Position
            startPos = frame.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            local delta = input.Position - startInput
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X,
                                       startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end)
end

makeDraggable(MAIN, topBar)

UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        MAIN.Visible = not MAIN.Visible
    end
end)

local uiScale = new("UIScale", { Scale = 1 }, MAIN)
local function fitScreen()
    local cam = Workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local s = math.min(vp.X / 700, vp.Y / 520)
    uiScale.Scale = math.clamp(s, 0.55, 1)
    MAIN.Size = UDim2.fromOffset(640, 440)
end
pcall(fitScreen)
if Workspace.CurrentCamera then
    Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function() pcall(fitScreen) end)
end

---------------------------------------------------------------------
-- 9. MODULE: ESP
---------------------------------------------------------------------
local ESP = {}

local function espClearOne(obj)
    if ESP[obj] then
        pcall(function() ESP[obj]:Destroy() end)
        ESP[obj] = nil
    end
end

local function espClearAll()
    for obj in pairs(ESP) do espClearOne(obj) end
end

local function espAttach(obj, part, text, color)
    if ESP[obj] then
        local lbl = ESP[obj]:FindFirstChild("Lbl")
        if lbl then lbl.Text = text end
        return
    end
    local bb = new("BillboardGui", {
        Name = "TH_ESP",
        Size = UDim2.fromOffset(190, 26),
        StudsOffset = Vector3.new(0, 3, 0),
        AlwaysOnTop = true,
        Adornee = part,
        MaxDistance = CFG.espRange,
    }, part)
    local lbl = new("TextLabel", {
        Name = "Lbl",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold,
        Text = text,
        TextSize = 13,
        TextColor3 = color,
        TextStrokeTransparency = 0.3,
        TextStrokeColor3 = Color3.new(0, 0, 0),
    }, bb)
    ESP[obj] = bb
end

local function espStepOne(obj, part, label, color)
    local hrp = getHRP()
    if not hrp or not part or not part.Parent then
        espClearOne(obj)
        return
    end
    local d = math.floor(dist3(hrp.Position, part.Position))
    if d > CFG.espRange then
        espClearOne(obj)
        return
    end
    espAttach(obj, part, label .. " [" .. d .. "m]", color)
end

local function espLoop()
    -- dọn cái không còn cần
    if not CFG.espEnemy and not CFG.espChest and not CFG.espFruit and not CFG.espPlayer then
        if next(ESP) then espClearAll() end
        return
    end
    if CFG.espEnemy then
        local folder = getEnemyFolder()
        if folder then
            for _, m in ipairs(folder:GetChildren()) do
                local ok = pcall(function()
                    if not isEnemy(m) then espClearOne(m); return end
                    local h = m:FindFirstChildOfClass("Humanoid")
                    local p = m:FindFirstChild("HumanoidRootPart")
                    if not h or not p then return end
                    local txt = m.Name
                    if CFG.espHealth then
                        txt = txt .. "  " .. math.floor(h.Health) .. "/" .. math.floor(h.MaxHealth)
                    end
                    espStepOne(m, p, txt, Color3.fromRGB(255, 90, 90))
                end)
            end
        end
    end
    if not CFG.espEnemy then
        local folder = getEnemyFolder()
        if folder then
            for _, m in ipairs(folder:GetChildren()) do
                if ESP[m] then espClearOne(m) end
            end
        end
    end
    if CFG.espChest then
        for _, c in ipairs(CACHE.chests) do
            if c.Parent then
                local p = c:IsA("BasePart") and c or c:FindFirstChildWhichIsA("BasePart")
                if p then espStepOne(c, p, "Rương", Color3.fromRGB(255, 200, 70)) end
            end
        end
    end
    if CFG.espFruit then
        for _, f in ipairs(CACHE.fruits) do
            if f.obj.Parent and f.part then
                espStepOne(f.obj, f.part, f.name .. " (" .. f.tier .. ")", Color3.fromRGB(120, 220, 255))
            end
        end
    end
    if CFG.espPlayer then
        for _, p in ipairs(CACHE.players) do
            if p.pl.Character and p.part then
                espStepOne(p.pl, p.part, p.pl.Name, Color3.fromRGB(140, 255, 160))
            end
        end
    end
    if not CFG.espChest then
        for _, c in ipairs(CACHE.chests) do if ESP[c] then espClearOne(c) end end
    end
    if not CFG.espFruit then
        for _, f in ipairs(CACHE.fruits) do if ESP[f.obj] then espClearOne(f.obj) end end
    end
    if not CFG.espPlayer then
        for _, p in ipairs(CACHE.players) do if ESP[p.pl] then espClearOne(p.pl) end end
    end
end

---------------------------------------------------------------------
-- 10. MODULE: FARM
---------------------------------------------------------------------
local killCount = 0
local lastKillTarget = nil

local function doFarm()
    if not checkChar() then return end
    if CFG.autoEquip then equipWeapon() end
    local enemy = findNearestEnemy(CFG.farmRadius, CFG.farmLevelFilter, CFG.farmMaxLevel)
    if not enemy then return end
    local hrp = enemy:FindFirstChild("HumanoidRootPart")
    local myHRP = getHRP()
    if not hrp or not myHRP then return end
    if CFG.bringMob then
        pcall(function()
            local off = Vector3.new(math.random(-2, 2), 0, math.random(-2, 2))
            hrp.CFrame = myHRP.CFrame * CFrame.new(off.X, CFG.bringDist, off.Z)
        end)
    else
        local d = dist3(myHRP.Position, hrp.Position)
        if d > 12 then
            tweenTo(hrp, 3, 0.15)
        end
    end
    attackOnce()
    local h = enemy:FindFirstChildOfClass("Humanoid")
    if h and h.Health <= 0 and lastKillTarget ~= enemy then
        lastKillTarget = enemy
        killCount = killCount + 1
    end
end

local function doKillAura()
    local myHRP = getHRP()
    if not myHRP then return end
    local folder = getEnemyFolder()
    if not folder then return end
    for _, m in ipairs(folder:GetChildren()) do
        pcall(function()
            if not isEnemy(m) then return end
            local h = m:FindFirstChild("HumanoidRootPart")
            if h and dist3(myHRP.Position, h.Position) <= CFG.killAuraRadius then
                attackOnce()
            end
        end)
    end
end

---------------------------------------------------------------------
-- 11. MODULE: RƯƠNG / TRÁI
---------------------------------------------------------------------
local chestCount, fruitCount = 0, 0
local toldFruit = {}
local lastChest, lastChestAt = nil, 0

local function doChest()
    local myHRP = getHRP()
    if not myHRP then return end
    local best, d = nearestFrom(CACHE.chests, myHRP.Position, 300, function(c)
        return (c:IsA("BasePart") and c.Position) or (c:FindFirstChildWhichIsA("BasePart") and c:FindFirstChildWhichIsA("BasePart").Position)
    end)
    if not best then return end
    local part = best:IsA("BasePart") and best or best:FindFirstChildWhichIsA("BasePart")
    if not part then return end
    -- cùng một rương thì nghỉ 1.5 giây, tránh bắn liên tục
    if lastChest == best and (os.clock() - lastChestAt) < 1.5 then return end
    lastChest, lastChestAt = best, os.clock()
    if d > 10 then
        tweenTo(part, 3, 0.15)
        task.wait(0.15)
    end
    if fireChest(best) then
        chestCount = chestCount + 1
        log("Mở rương (" .. chestCount .. ")")
    end
end

local function fruitMatch(tier)
    local f = CFG.fruitFilter
    if f == "Tất cả" then return true end
    if f == "Mythical" then return tier == "Mythical" end
    if f == "Legendary trở lên" then return tier == "Mythical" or tier == "Legendary" end
    return true
end

local function doFruit()
    local myHRP = getHRP()
    if not myHRP then return end
    for _, f in ipairs(CACHE.fruits) do
        if f.obj.Parent and f.part and fruitMatch(f.tier) then
            if CFG.fruitNotify and not toldFruit[f.obj] then
                toldFruit[f.obj] = true
                notify("TRÁI " .. f.tier, f.name, COL.accent2)
                log("Phát hiện trái: " .. f.name .. " (" .. f.tier .. ")")
            end
            if CFG.autoFruit then
                local tookKey = "took_" .. tostring(f.obj)
                local lastTook = toldFruit[tookKey]
                if not lastTook or (os.clock() - lastTook) > 3 then
                    toldFruit[tookKey] = os.clock()
                    takeFruit(f.part)
                    fruitCount = fruitCount + 1
                    log("Nhặt trái: " .. f.name)
                    task.wait(0.3)
                end
            end
        end
    end
end

---------------------------------------------------------------------
-- 12. MODULE: NHÂN VẬT
---------------------------------------------------------------------
local savedLighting = nil

local function applyStats()
    local hum = getHum()
    if not hum then return end
    pcall(function()
        hum.WalkSpeed = CFG.walkSpeed
        hum.JumpPower = CFG.jumpPower
        hum.UseJumpPower = true
    end)
end

local function applyNoclip()
    local char = getChar()
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            pcall(function() p.CanCollide = not CFG.noclip end)
        end
    end
end

local function setFullbright(on)
    if on then
        if not savedLighting then
            savedLighting = {
                Brightness = Lighting.Brightness,
                ClockTime = Lighting.ClockTime,
                FogEnd = Lighting.FogEnd,
                Ambient = Lighting.Ambient,
            }
        end
        pcall(function()
            Lighting.Brightness = 3
            Lighting.ClockTime = 14
            Lighting.FogEnd = 100000
            Lighting.Ambient = Color3.fromRGB(180, 180, 180)
            Lighting.GlobalShadows = false
        end)
    else
        if savedLighting then
            pcall(function()
                Lighting.Brightness = savedLighting.Brightness
                Lighting.ClockTime = savedLighting.ClockTime
                Lighting.FogEnd = savedLighting.FogEnd
                Lighting.Ambient = savedLighting.Ambient
                Lighting.GlobalShadows = true
            end)
            savedLighting = nil
        end
    end
end

local antiAfkConn = nil
local function setAntiAfk(on)
    if on then
        if antiAfkConn then return end
        antiAfkConn = LP.Idled:Connect(function()
            local vu = game:GetService("VirtualUser")
            pcall(function()
                vu:CaptureController()
                vu:ClickButton2(Vector2.new())
            end)
        end)
        log("Bật Anti-AFK")
    else
        if antiAfkConn then
            pcall(function() antiAfkConn:Disconnect() end)
            antiAfkConn = nil
            log("Tắt Anti-AFK")
        end
    end
end

---------------------------------------------------------------------
-- 13. DỮ LIỆU QUEST
---------------------------------------------------------------------
local QUESTS = {
    ["Biển 1"] = {
        { "Bandit [Lv. 5]", 5 }, { "Monkey [Lv. 10]", 10 }, { "Gorilla [Lv. 20]", 20 },
        { "Pirate [Lv. 30]", 30 }, { "Brute [Lv. 45]", 45 }, { "Desert Bandit [Lv. 60]", 60 },
        { "Desert Officer [Lv. 80]", 80 }, { "Snow Bandit [Lv. 90]", 90 },
        { "Snowman [Lv. 100]", 100 }, { "Marine Captain [Lv. 120]", 120 },
        { "Marine Trooper [Lv. 140]", 140 }, { "Sky Bandit [Lv. 150]", 150 },
        { "Dark Master [Lv. 175]", 175 }, { "Demonic Soul [Lv. 200]", 200 },
        { "Combat Warrior [Lv. 250]", 250 },
    },
    ["Biển 2"] = {
        { "Raider [Lv. 375]", 375 }, { "Mercenary [Lv. 425]", 425 },
        { "Ninja [Lv. 500]", 500 }, { "Swordsman [Lv. 600]", 600 },
        { "Elite Pirate [Lv. 700]", 700 }, { "Snow Lurker [Lv. 775]", 775 },
        { "Yeti [Lv. 850]", 850 }, { "Reborn Skeleton [Lv. 900]", 900 },
        { "Living Zombie [Lv. 1000]", 1000 },
    },
    ["Biển 3"] = {
        { "Pirate Millionaire [Lv. 1200]", 1200 }, { "Pistol Billionaire [Lv. 1300]", 1300 },
        { "Dragon Crew Archer [Lv. 1400]", 1400 }, { "Dragon Crew Warrior [Lv. 1500]", 1500 },
        { "Hydra Enforcer [Lv. 1600]", 1600 }, { "Venomous Assailant [Lv. 1700]", 1700 },
        { "Elite Hunter [Lv. 1800]", 1800 },
    },
}

local function questListFor(group)
    local out = {}
    for _, q in ipairs(QUESTS[group] or {}) do
        table.insert(out, q[1])
    end
    return out
end

local function questLevelOf(group, name)
    for _, q in ipairs(QUESTS[group] or {}) do
        if q[1] == name then return q[2] end
    end
    return 1
end

---------------------------------------------------------------------
-- 14. TAB FARM
---------------------------------------------------------------------
local farmPage = makeTab("farm", "⚔️  Farm")
do
    local s = section(farmPage, "Tự động đánh")
    makeToggle(s, "Bật Auto Farm", CFG.farm, function(v) CFG.farm = v; log("Auto Farm: " .. tostring(v)) end)
    makeSlider(s, "Bán kính quét (m)", 20, 500, CFG.farmRadius, function(v) CFG.farmRadius = v end)
    makeSlider(s, "Tốc độ đánh (giây)", 0.05, 1, CFG.farmDelay, function(v) CFG.farmDelay = v end)
    makeToggle(s, "Tự trang bị vũ khí", CFG.autoEquip, function(v) CFG.autoEquip = v end)

    local s2 = section(farmPage, "Lọc mục tiêu")
    makeToggle(s2, "Chỉ đánh quái dưới cấp", CFG.farmLevelFilter, function(v) CFG.farmLevelFilter = v end)
    makeSlider(s2, "Cấp tối đa", 5, 2600, CFG.farmMaxLevel, function(v) CFG.farmMaxLevel = v end)

    local s3 = section(farmPage, "Kéo quái / đánh lan")
    makeToggle(s3, "Kéo quái về chỗ mình", CFG.bringMob, function(v) CFG.bringMob = v end)
    makeSlider(s3, "Khoảng cách kéo", 2, 20, CFG.bringDist, function(v) CFG.bringDist = v end)
    makeToggle(s3, "Kill Aura (đánh mọi quái quanh mình)", CFG.killAura, function(v) CFG.killAura = v end)
    makeSlider(s3, "Bán kính Kill Aura", 5, 80, CFG.killAuraRadius, function(v) CFG.killAuraRadius = v end)

    local s4 = section(farmPage, "Thao tác nhanh")
    makeButton(s4, "TP tới quái gần nhất", function()
        local e = findNearestEnemy(2000)
        if e then
            local h = e:FindFirstChild("HumanoidRootPart")
            if h then teleportTo(h, 3); log("TP tới: " .. e.Name) end
        else
            log("Không thấy quái trong 2000m")
        end
    end)
    makeButton(s4, "Trang bị vũ khí", function()
        if equipWeapon() then log("Đã trang bị vũ khí") else log("Không có vũ khí trong ba lô") end
    end)
    makeLabel(s4, "Nếu quái không hiện cấp: tắt 'Chỉ đánh quái dưới cấp'.")
end

---------------------------------------------------------------------
-- 15. TAB QUEST
---------------------------------------------------------------------
local questPage = makeTab("quest", "📜  Nhiệm vụ")
local questNameSetter = nil
do
    local s = section(questPage, "Nhận nhiệm vụ")
    makeDropdown(s, "Hải trình", { "Biển 1", "Biển 2", "Biển 3" }, CFG.questGroup, function(v)
        CFG.questGroup = v
        log("Chọn " .. v .. " (" .. #questListFor(v) .. " quest)")
    end)
    local _, qset = makeDropdown(s, "Nhiệm vụ", questListFor(CFG.questGroup), "-", function(v)
        CFG.questName = v
        log("Chọn quest: " .. v)
    end)
    questNameSetter = qset
    makeToggle(s, "Tự nhận quest (mỗi 10 giây)", CFG.autoQuest, function(v)
        CFG.autoQuest = v
        log("Auto Quest: " .. tostring(v))
    end)
    makeButton(s, "Nhận quest đang chọn", function()
        local name = CFG.questName
        if name == "" then log("Chưa chọn quest"); return end
        local lv = questLevelOf(CFG.questGroup, name)
        local ok, res = startQuest(name, lv)
        log("StartQuest " .. name .. " -> " .. tostring(ok) .. " " .. tostring(res))
    end)
    makeTextBox(s, "Hoặc gõ tay tên quest (VD: Bandit [Lv. 5])", "", function(t)
        if t ~= "" then CFG.questName = t; log("Quest tự nhập: " .. t) end
    end)
    makeLabel(s, "Tên quest có thể lệch giữa các bản cập nhật game. Gõ tay nếu server báo sai.")
end

---------------------------------------------------------------------
-- 16. TAB RƯƠNG & TRÁI
---------------------------------------------------------------------
local lootPage = makeTab("loot", "🎁  Rương & Trái")
do
    local s = section(lootPage, "Rương")
    makeToggle(s, "Tự mở rương gần nhất", CFG.autoChest, function(v) CFG.autoChest = v; log("Auto Rương: " .. tostring(v)) end)
    makeSlider(s, "Độ trễ mở rương (giây)", 0.2, 3, CFG.chestDelay, function(v) CFG.chestDelay = v end)
    makeButton(s, "Quét rương quanh đây (300m)", function()
        scanWorld()
        log("Thấy " .. #CACHE.chests .. " rương trong vùng quét")
        notify("RƯƠNG", "Tìm thấy " .. #CACHE.chests .. " rương", COL.warn)
    end)

    local s2 = section(lootPage, "Trái (Fruit)")
    makeToggle(s2, "Tự nhặt trái", CFG.autoFruit, function(v) CFG.autoFruit = v; log("Auto Trái: " .. tostring(v)) end)
    makeToggle(s2, "Thông báo khi trái rơi", CFG.fruitNotify, function(v) CFG.fruitNotify = v end)
    makeDropdown(s2, "Lọc theo phẩm", { "Tất cả", "Legendary trở lên", "Mythical" }, CFG.fruitFilter, function(v)
        CFG.fruitFilter = v
        log("Lọc trái: " .. v)
    end)
    makeButton(s2, "Quét trái đang có trên map", function()
        scanWorld()
        if #CACHE.fruits == 0 then
            log("Chưa thấy trái nào trên map")
        else
            for _, f in ipairs(CACHE.fruits) do
                log("Trái: " .. f.name .. "  [" .. f.tier .. "]")
            end
        end
        notify("TRÁI", #CACHE.fruits .. " trái trên map", COL.accent2)
    end)
end

---------------------------------------------------------------------
-- 17. TAB ESP
---------------------------------------------------------------------
local espPage = makeTab("esp", "👁️  ESP")
do
    local s = section(espPage, "Hiển thị")
    makeToggle(s, "ESP quái (tên + máu)", CFG.espEnemy, function(v) CFG.espEnemy = v end)
    makeToggle(s, "ESP rương", CFG.espChest, function(v) CFG.espChest = v end)
    makeToggle(s, "ESP trái", CFG.espFruit, function(v) CFG.espFruit = v end)
    makeToggle(s, "ESP người chơi", CFG.espPlayer, function(v) CFG.espPlayer = v end)
    local s2 = section(espPage, "Tùy chỉnh")
    makeToggle(s2, "Hiện thanh máu quái", CFG.espHealth, function(v) CFG.espHealth = v end)
    makeSlider(s2, "Khoảng cách hiển thị (m)", 100, 5000, CFG.espRange, function(v) CFG.espRange = v end)
    makeButton(s2, "Xoá toàn bộ ESP", function() espClearAll(); log("Đã xoá ESP") end)
end

---------------------------------------------------------------------
-- 18. TAB NHÂN VẬT
---------------------------------------------------------------------
local charPage = makeTab("char", "🧬  Nhân vật")
do
    local s = section(charPage, "Chỉ số")
    makeSlider(s, "Tốc chạy", 16, 300, CFG.walkSpeed, function(v) CFG.walkSpeed = v; applyStats() end)
    makeSlider(s, "Lực nhảy", 50, 300, CFG.jumpPower, function(v) CFG.jumpPower = v; applyStats() end)
    local s2 = section(charPage, "Hỗ trợ")
    makeToggle(s2, "Noclip (xuyên vật thể)", CFG.noclip, function(v) CFG.noclip = v; applyNoclip() end)
    makeToggle(s2, "Fullbright (sáng map)", CFG.fullbright, function(v) CFG.fullbright = v; setFullbright(v) end)
    makeToggle(s2, "Chống kick AFK", CFG.antiAfk, function(v) CFG.antiAfk = v; setAntiAfk(v) end)
    local s3 = section(charPage, "Dịch chuyển")
    makeTextBox(s3, "Tên người chơi cần TP tới", "", function(t)
        local target = Players:FindFirstChild(t)
        if target and target.Character then
            local h = target.Character:FindFirstChild("HumanoidRootPart")
            if h then teleportTo(h, 3); log("TP tới " .. t) end
        else
            log("Không thấy người chơi: " .. t)
        end
    end)
    makeButton(s3, "Về lại spawn", function()
        local hrp = getHRP()
        local sp = Workspace:FindFirstChildOfClass("SpawnLocation")
        if hrp and sp then teleportTo(sp, 3); log("Về spawn") end
    end)
    local s4 = section(charPage, "Server")
    makeButton(s4, "Hop server (đổi server)", function()
        local ok = pcall(function()
            local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) ..
                        "/servers/Public?sortOrder=Asc&limit=100"
            local body = game:HttpGet(url)
            local data = HttpService:JSONDecode(body)
            for _, srv in ipairs(data.data or {}) do
                if srv.id ~= game.JobId and srv.playing < srv.maxPlayers then
                    TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LP)
                    log("Đang hop sang server " .. tostring(srv.id))
                    return
                end
            end
            log("Không tìm được server trống")
        end)
        if not ok then log("Hop server lỗi (thiếu HttpGet?) — thử Rejoin") end
    end)
    makeButton(s4, "Rejoin (vào lại server này)", function()
        pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP) end)
        log("Đang rejoin...")
    end)
end

---------------------------------------------------------------------
-- 19. TAB HỆ THỐNG
---------------------------------------------------------------------
local sysPage = makeTab("sys", "🧾  Nhật ký")
do
    local s = section(sysPage, "Nhật ký hoạt động")
    local box = new("ScrollingFrame", {
        Size = UDim2.new(1, 0, 0, 150),
        BackgroundColor3 = Color3.fromRGB(12, 12, 17),
        BorderSizePixel = 0,
        ScrollBarThickness = 3,
        CanvasSize = UDim2.new(0, 0, 0, 0),
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
    }, s)
    corner(box, 8)
    LOG_BOX = new("TextLabel", {
        Size = UDim2.new(1, -12, 0, 0),
        Position = UDim2.fromOffset(6, 6),
        BackgroundTransparency = 1,
        Font = Enum.Font.Code,
        Text = "",
        TextSize = 11,
        TextColor3 = Color3.fromRGB(190, 190, 205),
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        AutomaticSize = Enum.AutomaticSize.Y,
    }, box)

    local s2 = section(sysPage, "Cấu hình")
    makeButton(s2, "Lưu cấu hình", function()
        if saveConfig() then log("Đã lưu " .. CONFIG_FILE) else log("Không lưu được (executor thiếu writefile)") end
    end)
    makeButton(s2, "Tải cấu hình", function()
        if loadConfig() then log("Đã tải cấu hình") else log("Không có file cấu hình / executor không hỗ trợ") end
    end)
    makeButton(s2, "Chẩn đoán game", function()
        local folder = getEnemyFolder()
        log("Thư mục quái: " .. (folder and folder.Name or "KHÔNG THẤY"))
        log("Số quái: " .. (folder and #folder:GetChildren() or 0))
        log("CommF_ remote: " .. (CommF and "OK" or "KHÔNG THẤY"))
        scanWorld()
        log("Rương: " .. #CACHE.chests .. " | Trái: " .. #CACHE.fruits .. " | Người chơi: " .. #CACHE.players)
        log("Vị trí: " .. tostring(getHRP() and getHRP().Position))
    end)

    local s3 = section(sysPage, "Bản quyền / Key")
    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 16),
        BackgroundTransparency = 1,
        Font = Enum.Font.Code,
        Text = "HWID: " .. getHWID(),
        TextSize = 10,
        TextColor3 = COL.muted,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, s3)
    makeButton(s3, "Copy HWID", function()
        pcall(function() setclipboard(getHWID()) end)
        log("Đã copy HWID")
    end)
    makeTextBox(s3, "Nhập key (bước 2: nối server key)", CFG.licenseKey, function(t)
        CFG.licenseKey = t
        log("Đã lưu key vào bộ nhớ tạm")
    end)
    makeLabel(s3, "v" .. VERSION .. " chưa khoá key — mọi chức năng mở sẵn. Khi nối server key ở bước 2, phần này sẽ thành cổng đăng nhập.")

    local s4 = section(sysPage, "Nguy hiểm")
    makeButton(s4, "DỪNG TẤT CẢ", function()
        CFG.farm, CFG.autoChest, CFG.autoFruit, CFG.killAura = false, false, false, false
        CFG.espEnemy, CFG.espChest, CFG.espFruit, CFG.espPlayer = false, false, false, false
        CFG.noclip, CFG.fullbright, CFG.antiAfk, CFG.autoQuest = false, false, false, false
        espClearAll()
        setFullbright(false)
        setAntiAfk(false)
        applyNoclip()
        log("Đã dừng toàn bộ module")
        notify("DỪNG TẤT CẢ", "Mọi module đã tắt", COL.danger)
    end, COL.danger)
end

---------------------------------------------------------------------
-- 20. VÒNG LẶP CHÍNH
---------------------------------------------------------------------
local function loop(name, interval, fn)
    task.spawn(function()
        while true do
            local ok, err = pcall(fn)
            if not ok then log("Lỗi vòng " .. name .. ": " .. tostring(err)) end
            task.wait(interval)
        end
    end)
end

-- quét thế giới (rương / trái / người chơi)
loop("scan", 2, function()
    scanWorld()
end)

-- farm
loop("farm", 0.05, function()
    if CFG.farm and alive() then
        doFarm()
        task.wait(CFG.farmDelay)
    end
end)

-- kill aura
loop("aura", 0.1, function()
    if CFG.killAura and alive() then doKillAura() end
end)

-- rương
loop("chest", 0.2, function()
    if CFG.autoChest and alive() then
        doChest()
        task.wait(CFG.chestDelay)
    end
end)

-- trái
loop("fruit", 0.5, function()
    if alive() then doFruit() end
end)

-- nhân vật
loop("char", 0.5, function()
    if alive() then
        applyStats()
        if CFG.noclip then applyNoclip() end
    end
end)

-- ESP
loop("esp", 0.35, function()
    espLoop()
end)

-- quest
loop("quest", 10, function()
    if CFG.autoQuest and CFG.questName ~= "" then
        local lv = questLevelOf(CFG.questGroup, CFG.questName)
        startQuest(CFG.questName, lv)
    end
end)

---------------------------------------------------------------------
-- 21. KHỞI ĐỘNG
---------------------------------------------------------------------
selectTab("farm")
pcall(loadConfig)

log("THỊNH HACKER HUB v" .. VERSION .. " đã nạp")
log("Người chơi: " .. LP.Name .. "  |  PlaceId: " .. tostring(game.PlaceId))
log("Quái: " .. (getEnemyFolder() and "thấy thư mục" or "CHƯA thấy thư mục Enemies"))
notify(BRAND, "Đã nạp v" .. VERSION .. " — RightShift để ẩn/hiện", COL.accent)

if CFG.antiAfk then setAntiAfk(true) end
if CFG.fullbright then setFullbright(true) end
