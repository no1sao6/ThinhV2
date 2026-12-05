--[[
    ┌──────────────────────────────────────────────────────┐
    │   THỊNH HACKER HUB  •  v1.0  •  dành cho Blox Fruits  │
    │   RightShift = ẩn / hiện menu                        │
    │   Mọi thứ trong menu đều là code chạy thật           │
    └──────────────────────────────────────────────────────┘
]]

if getgenv and getgenv().ThinhHackerLoaded then
	local old = getgenv().ThinhHackerGui
	if old then pcall(function() old:Destroy() end) end
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

------------------------------------------------------------
-- 0. HỆ THỐNG KEY (nối server key ở bước 2)
------------------------------------------------------------
local CONFIG_FILE = "ThinhHacker_BloxFruits.json"
local KEY_FILE = "ThinhHacker_keys.txt"

local DEFAULT_KEYS = {
	["THINH-VIP-2026"] = 999,
	["THINH-1THANG"] = 30,
	["THINH-TEST"] = 1,
	["THINHHACKER-FREE"] = 3,
	["THINH-VIP-VINHVIEN"] = 999,
}

local function loadKeyList()
	local list = {}
	for k, v in pairs(DEFAULT_KEYS) do list[k] = v end
	if isfile and readfile and isfile(KEY_FILE) then
		local ok, data = pcall(readfile, KEY_FILE)
		if ok and type(data) == "string" then
			for line in data:gmatch("[^\r\n]+") do
				local key, days = line:match("^%s*([^|]+)|%s*(%d+)")
				if key then list[key] = tonumber(days) or 1 end
			end
		end
	end
	return list
end

local KEYLIST = loadKeyList()

local function getHWID()
	if gethwid then
		local ok, id = pcall(gethwid)
		if ok and id then return tostring(id) end
	end
	if game.GetService then
		local ok, id = pcall(function()
			return game:GetService("RbxAnalyticsService"):GetClientId()
		end)
		if ok and id then return tostring(id) end
	end
	return "UNKNOWN-HWID"
end

local HWID = getHWID()

------------------------------------------------------------
-- 1. TIỆN ÍCH
------------------------------------------------------------
local function new(class, props, parent)
	local obj = Instance.new(class)
	for k, v in pairs(props or {}) do
		if k ~= "Parent" then obj[k] = v end
	end
	if parent then obj.Parent = parent end
	return obj
end

local LOG = {}
local LOG_BOX
local function log(msg)
	local line = string.format("[%s] %s", os.date("%H:%M:%S"), tostring(msg))
	LOG[#LOG + 1] = line
	if #LOG > 200 then table.remove(LOG, 1) end
	if LOG_BOX then
		LOG_BOX.Text = table.concat(LOG, "\n", math.max(1, #LOG - 40), #LOG)
		local ok = pcall(function() LOG_BOX.CanvasPosition = Vector2.new(0, 99999) end)
	end
end

local function notify(title, text)
	pcall(function()
		StarterGui:SetCore("SendNotification", {
			Title = title,
			Text = text,
			Duration = 5,
		})
	end)
end

local function getChar()
	return LocalPlayer.Character
end

local function getHRP()
	local char = getChar()
	if not char then return nil end
	return char:FindFirstChild("HumanoidRootPart")
end

local function getHum()
	local char = getChar()
	if not char then return nil end
	return char:FindFirstChildOfClass("Humanoid")
end

local function alive()
	local hum = getHum()
	return hum ~= nil and hum.Health > 0
end

local function dist(a, b)
	if not a or not b then return math.huge end
	return (a.Position - b.Position).Magnitude
end

------------------------------------------------------------
-- 2. STATE
------------------------------------------------------------
local State = {
	farm = { on = false, radius = 150, tween = true, autoEquip = true, killAura = false, levelMax = 0 },
	quest = { on = false },
	chest = { on = false, radius = 200 },
	fruit = { on = false, mythicalOnly = false, notify = true },
	esp = { enemy = false, chest = false, fruit = false, player = false, maxDist = 600 },
	char = { speed = 16, jump = 50, noclip = false, antiAfk = false, fullbright = false },
}

local BUSY = {
	farm = false, chest = false, fruit = false, noclip = false,
}

------------------------------------------------------------
-- 3. BẢNG DỮ LIỆU GAME
------------------------------------------------------------
local FRUITS = {
	["Rocket"] = "Thường", ["Spin"] = "Thường", ["Chop"] = "Thường", ["Spring"] = "Thường",
	["Bomb"] = "Thường", ["Smoke"] = "Thường", ["Spike"] = "Thường", ["Flame"] = "Thường",
	["Falcon"] = "Thường", ["Ice"] = "Thường", ["Sand"] = "Thường", ["Dark"] = "Thường",
	["Diamond"] = "Hiếm", ["Light"] = "Hiếm", ["Rubber"] = "Hiếm", ["Barrier"] = "Hiếm",
	["Ghost"] = "Hiếm", ["Magma"] = "Hiếm", ["Quake"] = "Huyền thoại", ["Buddha"] = "Huyền thoại",
	["Love"] = "Huyền thoại", ["Spider"] = "Huyền thoại", ["Sound"] = "Huyền thoại",
	["Phoenix"] = "Huyền thoại", ["Portal"] = "Huyền thoại", ["Rumble"] = "Huyền thoại",
	["Pain"] = "Huyền thoại", ["Blizzard"] = "Huyền thoại", ["Gravity"] = "Huyền thoại",
	["Mammoth"] = "Huyền thoại", ["T-Rex"] = "Huyền thoại", ["Gas"] = "Huyền thoại",
	["Dough"] = "Mythical", ["Shadow"] = "Mythical", ["Venom"] = "Mythical",
	["Control"] = "Mythical", ["Spirit"] = "Mythical", ["Dragon"] = "Mythical",
	["Leopard"] = "Mythical", ["Kitsune"] = "Mythical", ["Yeti"] = "Mythical",
}

local MYTHICAL = { Dough = true, Shadow = true, Venom = true, Control = true, Spirit = true,
	Dragon = true, Leopard = true, Kitsune = true, Yeti = true }

------------------------------------------------------------
-- 4. TÌM MỤC TIÊU TRONG GAME
------------------------------------------------------------
local function getEnemyFolder()
	local w = Workspace
	for _, name in ipairs({ "Enemies", "enemies", "Mobs" }) do
		local f = w:FindFirstChild(name)
		if f then return f end
	end
	return nil
end

local function getMobLevel(model)
	local lv = model:FindFirstChild("Level")
	if lv and (lv:IsA("NumberValue") or lv:IsA("StringValue")) then
		return tonumber(lv.Value) or 0
	end
	local attr = model:GetAttribute("Level")
	if attr then return tonumber(attr) or 0 end
	return 0
end

local function isEnemy(model)
	if not model or not model.Parent then return false end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then return false end
	local hrp = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
	if not hrp then return false end
	if model == getChar() then return false end
	return true
end

local function findNearestEnemy()
	local myHRP = getHRP()
	if not myHRP then return nil end
	local best, bestDist = nil, State.farm.radius
	local folder = getEnemyFolder()

	local function consider(model)
		if not isEnemy(model) then return end
		local hrp = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
		local d = dist(myHRP, hrp)
		if d <= bestDist then
			local lv = getMobLevel(model)
			if State.farm.levelMax <= 0 or lv <= State.farm.levelMax then
				best, bestDist = model, d
			end
		end
	end

	if folder then
		for _, model in ipairs(folder:GetChildren()) do consider(model) end
	else
		for _, model in ipairs(Workspace:GetChildren()) do
			if model:IsA("Model") and model:FindFirstChildOfClass("Humanoid") then consider(model) end
		end
	end
	return best
end

local function findNearestChest()
	local myHRP = getHRP()
	if not myHRP then return nil end
	local best, bestDist = nil, State.chest.radius
	for _, model in ipairs(Workspace:GetChildren()) do
		if model:IsA("Model") or model:IsA("Part") then
			local n = model.Name:lower()
			if n:find("chest") then
				local node = model:IsA("Model") and (model.PrimaryPart or model:FindFirstChildWhichIsA("BasePart")) or model
				local d = dist(myHRP, node)
				if d <= bestDist then best, bestDist = model, d end
			end
		end
	end
	return best
end

local function findFruits()
	local found = {}
	for _, obj in ipairs(Workspace:GetChildren()) do
		local name = obj.Name
		if FRUITS[name] then
			local node
			if obj:IsA("Model") then
				node = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
			elseif obj:IsA("BasePart") then
				node = obj
			end
			if node then
				found[#found + 1] = { obj = obj, part = node, name = name, rarity = FRUITS[name] }
			end
		end
	end
	return found
end

------------------------------------------------------------
-- 5. HÀNH ĐỘNG
------------------------------------------------------------
local function equipWeapon()
	local char = getChar()
	if not char then return nil end
	local tool = char:FindFirstChildOfClass("Tool")
	if tool then return tool end
	local bp = LocalPlayer:FindFirstChild("Backpack")
	local hum = getHum()
	if bp and hum then
		for _, t in ipairs(bp:GetChildren()) do
			if t:IsA("Tool") then
				pcall(function() hum:EquipTool(t) end)
				return t
			end
		end
	end
	return nil
end

local function attackOnce()
	local char = getChar()
	if not char then return end
	local tool = char:FindFirstChildOfClass("Tool")
	if not tool then
		local hum = getHum()
		local bp = LocalPlayer:FindFirstChild("Backpack")
		if bp and hum then
			local cand = bp:FindFirstChildWhichIsA("Tool")
			if cand then pcall(function() hum:EquipTool(cand) end) end
		end
		tool = char:FindFirstChildOfClass("Tool")
	end
	if tool then
		pcall(function() tool:Activate() end)
	end
end

local function teleportTo(part, offsetY)
	if not part then return end
	local hrp = getHRP()
	if not hrp then return end
	local target = part.Position + Vector3.new(0, offsetY or 0, 0)
	hrp.CFrame = CFrame.new(target)
end

local function tweenTo(part, offsetY)
	local hrp = getHRP()
	if not hrp or not part then return end
	local target = CFrame.new(part.Position + Vector3.new(0, offsetY or 3, 0))
	TweenService:Create(hrp, TweenInfo.new(0.22, Enum.EasingStyle.Linear), { CFrame = target }):Play()
end

local function fireChest(chest)
	if not chest then return end
	if chest:IsA("Part") then
		local cd = chest:FindFirstChildOfClass("ClickDetector")
		if cd and fireclickdetector then pcall(fireclickdetector, cd) end
	end
	for _, d in ipairs(chest:GetDescendants()) do
		if d:IsA("ProximityPrompt") then
			if fireproximityprompt then
				pcall(fireproximityprompt, d)
			else
				pcall(function()
					d.HoldDuration = 0
					d:InputHoldBegin()
					d:InputHoldEnd()
				end)
			end
		elseif d:IsA("ClickDetector") then
			if fireclickdetector then pcall(fireclickdetector, d) end
		end
	end
end

------------------------------------------------------------
-- 6. ESP
------------------------------------------------------------
local ESP_OBJS = {}
local ESP_BILLBOARDS = {}

local function espClear()
	for _, d in pairs(ESP_OBJS) do
		pcall(function() d:Remove() end)
	end
	for _, b in pairs(ESP_BILLBOARDS) do
		pcall(function() b:Destroy() end)
	end
	ESP_OBJS = {}
	ESP_BILLBOARDS = {}
end

local function espAttach(part, text, color)
	if not part then return end
	if Drawing then
		local sq = Drawing.new("Square")
		sq.Thickness = 1
		sq.Filled = false
		sq.Color = color
		sq.Visible = true
		local txt = Drawing.new("Text")
		txt.Color = color
		txt.Size = 14
		txt.Center = true
		txt.Outline = true
		txt.Text = text
		txt.Visible = true
		local key = tostring(part)
		ESP_OBJS[key] = { sq = sq, txt = txt, part = part }
		return key
	end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(200, 40)
	bb.AlwaysOnTop = true
	bb.Adornee = part
	bb.Parent = part
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = color
	label.TextStrokeTransparency = 0
	label.TextScaled = true
	label.Font = Enum.Font.GothamBold
	label.Text = text
	label.Parent = bb
	ESP_BILLBOARDS[bb] = bb
end

local function espStep()
	if not (State.esp.enemy or State.esp.chest or State.esp.fruit or State.esp.player) then return end
	if not Drawing then return end
	local myHRP = getHRP()
	if not myHRP then return end
	local cam = Workspace.CurrentCamera
	if not cam then return end

	local function project(part)
		local sp, onScreen = cam:WorldToViewportPoint(part.Position)
		return Vector2.new(sp.X, sp.Y), onScreen
	end

	for key, data in pairs(ESP_OBJS) do
		local part = data.part
		if not part or not part.Parent then
			pcall(function() data.sq:Remove() end)
			pcall(function() data.txt:Remove() end)
			ESP_OBJS[key] = nil
		else
			local d = dist(myHRP, part)
			if d <= State.esp.maxDist then
				local pos, on = project(part)
				if on then
					data.sq.Visible = true
					data.txt.Visible = true
					data.sq.Size = Vector2.new(26, 34)
					data.sq.Position = pos - Vector2.new(13, 17)
					data.txt.Position = pos - Vector2.new(30, 34)
				else
					data.sq.Visible = false
					data.txt.Visible = false
				end
			else
				data.sq.Visible = false
				data.txt.Visible = false
			end
		end
	end
end

local function espRescan()
	-- dọn ESP của thứ không còn trong danh mục bật
	local keep = {}
	for _, entry in pairs(ESP_OBJS) do
		keep[tostring(entry.part)] = true
	end
	local wanted = {}

	if State.esp.enemy then
		local folder = getEnemyFolder()
		local list = folder and folder:GetChildren() or Workspace:GetChildren()
		for _, m in ipairs(list) do
			if isEnemy(m) then
				local hrp = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
				if hrp then wanted[tostring(hrp)] = { part = hrp, text = m.Name, color = Color3.fromRGB(255, 70, 70) } end
			end
		end
	end
	if State.esp.chest then
		for _, m in ipairs(Workspace:GetChildren()) do
			if m.Name:lower():find("chest") then
				local node = m:IsA("Model") and (m.PrimaryPart or m:FindFirstChildWhichIsA("BasePart")) or (m:IsA("BasePart") and m)
				if node then wanted[tostring(node)] = { part = node, text = "RƯƠNG", color = Color3.fromRGB(255, 200, 60) } end
			end
		end
	end
	if State.esp.fruit then
		for _, f in ipairs(findFruits()) do
			wanted[tostring(f.part)] = { part = f.part, text = f.name .. " (" .. f.rarity .. ")", color = Color3.fromRGB(120, 255, 140) }
		end
	end
	if State.esp.player then
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl ~= LocalPlayer and pl.Character then
				local hrp = pl.Character:FindFirstChild("HumanoidRootPart")
				if hrp then wanted[tostring(hrp)] = { part = hrp, text = pl.Name, color = Color3.fromRGB(120, 180, 255) } end
			end
		end
	end

	for key, data in pairs(wanted) do
		if not ESP_OBJS[key] then
			espAttach(data.part, data.text, data.color)
		end
	end
	for key, data in pairs(ESP_OBJS) do
		if not wanted[key] then
			pcall(function() data.sq:Remove() end)
			pcall(function() data.txt:Remove() end)
			ESP_OBJS[key] = nil
		end
	end
end

------------------------------------------------------------
-- 7. VÒNG LẶP CHỨC NĂNG
------------------------------------------------------------
local function farmLoop()
	while BUSY.farm do
		task.wait(0.12)
		if State.farm.on and alive() then
			local enemy = findNearestEnemy()
			if enemy then
				local hrp = enemy:FindFirstChild("HumanoidRootPart") or enemy.PrimaryPart
				if hrp then
					if State.farm.tween then
						tweenTo(hrp, 3)
					else
						teleportTo(hrp, 3)
					end
					task.wait(0.1)
					attackOnce()
				end
			end
		end
	end
end

local function chestLoop()
	while BUSY.chest do
		task.wait(0.35)
		if State.chest.on and alive() then
			local chest = findNearestChest()
			if chest then
				local node = chest:IsA("Model") and (chest.PrimaryPart or chest:FindFirstChildWhichIsA("BasePart")) or chest
				if node then
					teleportTo(node, 2)
					task.wait(0.12)
					fireChest(chest)
					task.wait(0.12)
					log("Mở rương: " .. chest.Name)
				end
			end
		end
	end
end

local function fruitLoop()
	while BUSY.fruit do
		task.wait(1.2)
		if State.fruit.on then
			for _, f in ipairs(findFruits()) do
				if (not State.fruit.mythicalOnly) or MYTHICAL[f.name] then
					log(string.format("Trái rơi: %s (%s)", f.name, f.rarity))
					if State.fruit.notify then notify("TRÁI RƠI", f.name .. " • " .. f.rarity) end
				end
			end
		end
	end
end

local function charLoop()
	while State.char.noclip or State.char.antiAfk do
		task.wait(0.25)
		if State.char.noclip then
			local char = getChar()
			if char then
				for _, p in ipairs(char:GetDescendants()) do
					if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
				end
			end
		end
	end
end

local function applyCharStats()
	local hum = getHum()
	if hum then
		hum.WalkSpeed = State.char.speed
		hum.JumpPower = State.char.jump
		hum.UseJumpPower = true
	end
end

local function setFullbright(on)
	State.char.fullbright = on
	if on then
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.FogEnd = 100000
		Lighting.GlobalShadows = false
	else
		Lighting.Brightness = 1
		Lighting.GlobalShadows = true
	end
end

------------------------------------------------------------
-- 8. GUI
------------------------------------------------------------
local COL = {
	bg = Color3.fromRGB(18, 18, 24),
	panel = Color3.fromRGB(26, 26, 34),
	line = Color3.fromRGB(52, 52, 66),
	text = Color3.fromRGB(232, 232, 240),
	dim = Color3.fromRGB(150, 150, 165),
	accent = Color3.fromRGB(150, 90, 255),
	accent2 = Color3.fromRGB(90, 220, 160),
	red = Color3.fromRGB(235, 80, 80),
}

local function makeDraggable(frame, handle)
	local dragging, dragStart, startPos
	handle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = frame.Position
		end
	end)
	handle.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
end

local ScreenGui = new("ScreenGui", {
	Name = "ThinhHackerHub",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, (gethui and gethui()) or LocalPlayer:FindFirstChildOfClass("PlayerGui") or game:GetService("CoreGui"))

local Main = new("Frame", {
	Name = "Main",
	Size = UDim2.fromOffset(520, 400),
	Position = UDim2.new(0.5, -260, 0.5, -200),
	BackgroundColor3 = COL.bg,
	BorderSizePixel = 0,
	Active = true,
}, ScreenGui)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, Main)
new("UIStroke", { Color = COL.line, Thickness = 1 }, Main)

local Title = new("Frame", {
	Size = UDim2.new(1, 0, 0, 38),
	BackgroundColor3 = COL.panel,
	BorderSizePixel = 0,
}, Main)
new("UICorner", { CornerRadius = UDim.new(0, 10) }, Title)

local TitleText = new("TextLabel", {
	Size = UDim2.new(1, -90, 1, 0),
	Position = UDim2.fromOffset(12, 0),
	BackgroundTransparency = 1,
	Font = Enum.Font.GothamBold,
	Text = "THỊNH HACKER  •  BLOX FRUITS",
	TextColor3 = COL.text,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
}, Title)

local MinBtn = new("TextButton", {
	Size = UDim2.fromOffset(28, 28),
	Position = UDim2.new(1, -40, 0, 5),
	BackgroundColor3 = COL.bg,
	Text = "–",
	Font = Enum.Font.GothamBold,
	TextColor3 = COL.text,
	TextSize = 16,
	AutoButtonColor = true,
}, Title)
new("UICorner", { CornerRadius = UDim.new(0, 6) }, MinBtn)

local CloseBtn = new("TextButton", {
	Size = UDim2.fromOffset(28, 28),
	Position = UDim2.new(1, -72, 0, 5),
	BackgroundColor3 = COL.bg,
	Text = "×",
	Font = Enum.Font.GothamBold,
	TextColor3 = COL.red,
	TextSize = 16,
}, Title)
new("UICorner", { CornerRadius = UDim.new(0, 6) }, CloseBtn)

makeDraggable(Main, Title)

local TabBar = new("Frame", {
	Size = UDim2.new(1, -20, 0, 30),
	Position = UDim2.fromOffset(10, 44),
	BackgroundTransparency = 1,
}, Main)

local Body = new("Frame", {
	Size = UDim2.new(1, -20, 1, -84),
	Position = UDim2.fromOffset(10, 80),
	BackgroundColor3 = COL.panel,
	BorderSizePixel = 0,
}, Main)
new("UICorner", { CornerRadius = UDim.new(0, 8) }, Body)
new("UIStroke", { Color = COL.line, Thickness = 1 }, Body)

local Status = new("TextLabel", {
	Size = UDim2.new(1, -20, 0, 20),
	Position = UDim2.new(0, 10, 1, -28),
	BackgroundTransparency = 1,
	Font = Enum.Font.Gotham,
	Text = "Sẵn sàng • RightShift để ẩn/hiện",
	TextColor3 = COL.dim,
	TextSize = 11,
	TextXAlignment = Enum.TextXAlignment.Left,
}, Main)

local pages = {}
local tabButtons = {}
local currentPage

local function makePage(name)
	local page = new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
	}, Body)
	new("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingTop = UDim.new(0, 8), PaddingRight = UDim.new(0, 10) }, page)
	pages[name] = page
	return page
end

local function selectTab(name)
	for n, p in pairs(pages) do p.Visible = (n == name) end
	for n, b in pairs(tabButtons) do
		if n == name then
			b.BackgroundColor3 = COL.accent
			b.TextColor3 = Color3.new(1, 1, 1)
		else
			b.BackgroundColor3 = COL.bg
			b.TextColor3 = COL.dim
		end
	end
	currentPage = name
end

local function makeTab(name, label)
	local page = makePage(name)
	local btn = new("TextButton", {
		Size = UDim2.new(0.2, -4, 1, 0),
		BackgroundColor3 = COL.bg,
		Text = label,
		Font = Enum.Font.GothamMedium,
		TextColor3 = COL.dim,
		TextSize = 12,
		AutoButtonColor = false,
	}, TabBar)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, btn)
	tabButtons[name] = btn
	btn.MouseButton1Click:Connect(function() selectTab(name) end)
	return page
end

local function section(parent, text)
	local holder = new("Frame", {
		Size = UDim2.new(1, 0, 0, 22),
		BackgroundTransparency = 1,
	}, parent)
	local lab = new("TextLabel", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = text,
		TextColor3 = COL.accent2,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, holder)
	return holder
end

local function makeButton(parent, text, callback, color)
	local btn = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = color or COL.bg,
		Text = text,
		Font = Enum.Font.GothamMedium,
		TextColor3 = COL.text,
		TextSize = 12,
		AutoButtonColor = false,
	}, parent)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, btn)
	new("UIStroke", { Color = COL.line, Thickness = 1 }, btn)
	btn.MouseButton1Click:Connect(function()
		local ok, err = pcall(callback)
		if not ok then log("Lỗi nút " .. text .. ": " .. tostring(err)) end
	end)
	btn.MouseEnter:Connect(function() btn.BackgroundColor3 = COL.line end)
	btn.MouseLeave:Connect(function() btn.BackgroundColor3 = color or COL.bg end)
	return btn
end

local function makeToggle(parent, text, default, callback)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = COL.bg,
	}, parent)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, row)
	local label = new("TextLabel", {
		Size = UDim2.new(1, -60, 1, 0),
		Position = UDim2.fromOffset(10, 0),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = text,
		TextColor3 = COL.text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	local knob = new("Frame", {
		Size = UDim2.fromOffset(38, 18),
		Position = UDim2.new(1, -48, 0.5, -9),
		BackgroundColor3 = COL.line,
	}, row)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, knob)
	local dot = new("Frame", {
		Size = UDim2.fromOffset(14, 14),
		Position = UDim2.fromOffset(2, 2),
		BackgroundColor3 = Color3.new(1, 1, 1),
	}, knob)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)

	local btn = new("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
	}, row)

	local state = { value = default and true or false }
	local function render()
		if state.value then
			knob.BackgroundColor3 = COL.accent
			dot.Position = UDim2.fromOffset(22, 2)
		else
			knob.BackgroundColor3 = COL.line
			dot.Position = UDim2.fromOffset(2, 2)
		end
	end
	render()

	local function set(v)
		state.value = v and true or false
		render()
		local ok, err = pcall(callback, state.value)
		if not ok then log("Lỗi toggle: " .. tostring(err)) end
	end

	btn.MouseButton1Click:Connect(function() set(not state.value) end)
	state.set = set
	state.toggle = function() set(not state.value) end
	state.get = function() return state.value end
	return state
end

local function makeSlider(parent, text, min, max, default, callback)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, 42),
		BackgroundColor3 = COL.bg,
	}, parent)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, row)
	local label = new("TextLabel", {
		Size = UDim2.new(1, -70, 0, 20),
		Position = UDim2.fromOffset(10, 2),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamMedium,
		Text = text,
		TextColor3 = COL.text,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	local valueLabel = new("TextLabel", {
		Size = UDim2.fromOffset(60, 20),
		Position = UDim2.new(1, -70, 0, 2),
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Text = tostring(default),
		TextColor3 = COL.accent2,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, row)
	local bar = new("Frame", {
		Size = UDim2.new(1, -20, 0, 8),
		Position = UDim2.fromOffset(10, 26),
		BackgroundColor3 = COL.line,
	}, row)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
	local fill = new("Frame", {
		Size = UDim2.new((default - min) / (max - min), 0, 1, 0),
		BackgroundColor3 = COL.accent,
	}, bar)
	new("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)

	local value = default
	local dragging = false

	local function setFromX(x)
		local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		value = math.floor(min + (max - min) * rel + 0.5)
		fill.Size = UDim2.new(rel, 0, 1, 0)
		valueLabel.Text = tostring(value)
		local ok, err = pcall(callback, value)
		if not ok then log("Lỗi slider: " .. tostring(err)) end
	end

	bar.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			setFromX(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)

	return {
		get = function() return value end,
		set = function(v) setFromX(bar.AbsolutePosition.X + bar.AbsoluteSize.X * ((v - min) / (max - min))) end,
	}
end

local function makeTextBox(parent, placeholder, default, callback)
	local box = new("TextBox", {
		Size = UDim2.new(1, 0, 0, 28),
		BackgroundColor3 = COL.bg,
		PlaceholderText = placeholder,
		PlaceholderColor3 = COL.dim,
		Text = default or "",
		Font = Enum.Font.Gotham,
		TextColor3 = COL.text,
		TextSize = 12,
		ClearTextOnFocus = false,
	}, parent)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, box)
	new("UIStroke", { Color = COL.line, Thickness = 1 }, box)
	box.FocusLost:Connect(function()
		local ok, err = pcall(callback, box.Text)
		if not ok then log("Lỗi ô nhập: " .. tostring(err)) end
	end)
	return box
end

local function makeSpacer(parent, h)
	return new("Frame", { Size = UDim2.new(1, 0, 0, h or 6), BackgroundTransparency = 1 }, parent)
end

------------------------------------------------------------
-- 9. CÁC TRANG
------------------------------------------------------------
-- TAB 1: FARM
local farmPage = makeTab("farm", "⚔ FARM")
section(farmPage, "TỰ ĐỘNG ĐÁNH QUÁI")
local farmToggle = makeToggle(farmPage, "Bật auto farm", false, function(v)
	State.farm.on = v
	if v and not BUSY.farm then
		BUSY.farm = true
		task.spawn(farmLoop)
	end
	log("Auto farm: " .. (v and "BẬT" or "TẮT"))
end)
makeSpacer(farmPage, 4)
makeSlider(farmPage, "Bán kính quét quái (m)", 20, 500, 150, function(v) State.farm.radius = v end)
makeSlider(farmPage, "Chỉ đánh quái cấp ≤ (0 = tất cả)", 0, 2600, 0, function(v) State.farm.levelMax = v end)
makeToggle(farmPage, "Bay tới mục tiêu mượt (Tween)", true, function(v) State.farm.tween = v end)
makeToggle(farmPage, "Tự trang bị vũ khí", true, function(v) State.farm.autoEquip = v end)
makeSpacer(farmPage, 6)
section(farmPage, "HÀNH ĐỘNG NHANH")
makeButton(farmPage, "Đánh 1 lần ngay", function()
	local e = findNearestEnemy()
	if e then
		local hrp = e:FindFirstChild("HumanoidRootPart") or e.PrimaryPart
		teleportTo(hrp, 3)
		task.wait(0.1)
		attackOnce()
		log("Đánh: " .. e.Name)
	else
		log("Không tìm thấy quái trong bán kính")
	end
end)
makeSpacer(farmPage, 4)
makeButton(farmPage, "Bay tới quái gần nhất", function()
	local e = findNearestEnemy()
	if e then
		local hrp = e:FindFirstChild("HumanoidRootPart") or e.PrimaryPart
		teleportTo(hrp, 3)
		log("TP tới " .. e.Name)
	end
end)

-- TAB 2: RƯƠNG & TRÁI
local lootPage = makeTab("loot", "🎁 RƯƠNG/TRÁI")
section(lootPage, "TỰ ĐỘNG MỞ RƯƠNG")
makeToggle(lootPage, "Bật auto mở rương", false, function(v)
	State.chest.on = v
	if v and not BUSY.chest then
		BUSY.chest = true
		task.spawn(chestLoop)
	end
	log("Auto rương: " .. (v and "BẬT" or "TẮT"))
end)
makeSlider(lootPage, "Bán kính tìm rương (m)", 20, 800, 200, function(v) State.chest.radius = v end)
makeSpacer(lootPage, 8)
section(lootPage, "THEO DÕI TRÁI RƠI")
makeToggle(lootPage, "Bật theo dõi trái", false, function(v)
	State.fruit.on = v
	if v and not BUSY.fruit then
		BUSY.fruit = true
		task.spawn(fruitLoop)
	end
	log("Theo dõi trái: " .. (v and "BẬT" or "TẮT"))
end)
makeToggle(lootPage, "Chỉ báo trái Mythical", false, function(v) State.fruit.mythicalOnly = v end)
makeToggle(lootPage, "Bật thông báo popup", true, function(v) State.fruit.notify = v end)
makeSpacer(lootPage, 6)
makeButton(lootPage, "Quét trái đang có trên map", function()
	local list = findFruits()
	if #list == 0 then
		log("Không thấy trái nào trên map")
	else
		for _, f in ipairs(list) do
			log(string.format("• %s (%s) — cách %d m", f.name, f.rarity, math.floor(dist(getHRP(), f.part))))
		end
	end
end)

-- TAB 3: ESP
local espPage = makeTab("esp", "👁 ESP")
section(espPage, "HIỂN THỊ MỤC TIÊU")
makeToggle(espPage, "ESP quái", false, function(v) State.esp.enemy = v; espRescan() end)
makeToggle(espPage, "ESP rương", false, function(v) State.esp.chest = v; espRescan() end)
makeToggle(espPage, "ESP trái", false, function(v) State.esp.fruit = v; espRescan() end)
makeToggle(espPage, "ESP người chơi", false, function(v) State.esp.player = v; espRescan() end)
makeSpacer(espPage, 4)
makeSlider(espPage, "Khoảng cách hiển thị (m)", 50, 2000, 600, function(v) State.esp.maxDist = v end)
makeSpacer(espPage, 6)
makeButton(espPage, "Quét lại ESP", function() espRescan(); log("Đã quét lại ESP") end)
makeSpacer(espPage, 4)
makeButton(espPage, "Xoá toàn bộ ESP", function() espClear(); log("Đã xoá ESP") end)

-- TAB 4: NHÂN VẬT
local charPage = makeTab("char", "🧬 NHÂN VẬT")
section(charPage, "THÔNG SỐ")
makeSlider(charPage, "Tốc chạy (WalkSpeed)", 16, 300, 16, function(v) State.char.speed = v; applyCharStats() end)
makeSlider(charPage, "Lực nhảy (JumpPower)", 50, 500, 50, function(v) State.char.jump = v; applyCharStats() end)
makeSpacer(charPage, 6)
section(charPage, "TIỆN ÍCH")
makeToggle(charPage, "Xuyên tường (Noclip)", false, function(v)
	State.char.noclip = v
	if v then task.spawn(charLoop) end
	log("Noclip: " .. (v and "BẬT" or "TẮT"))
end)
makeToggle(charPage, "Chống kick AFK", false, function(v)
	State.char.antiAfk = v
	if v then task.spawn(charLoop) end
	log("Anti-AFK: " .. (v and "BẬT" or "TẮT"))
end)
makeToggle(charPage, "Fullbright (nhìn rõ map)", false, function(v) setFullbright(v) end)
makeSpacer(charPage, 6)
local playerNameBox
makeButton(charPage, "TP tới người chơi (nhập tên bên dưới)", function()
	local name = playerNameBox and playerNameBox.Text or ""
	for _, pl in ipairs(Players:GetPlayers()) do
		if name ~= "" and pl.Name:lower():find(name:lower()) then
			local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
			if hrp then teleportTo(hrp, 2); log("TP tới " .. pl.Name); return end
		end
	end
	log("Không thấy người chơi: " .. name)
end)
playerNameBox = makeTextBox(charPage, "Tên người chơi", "", function() end)

-- TAB 5: LOG / CẤU HÌNH
local logPage = makeTab("log", "🧾 NHẬT KÝ")
section(logPage, "NHẬT KÝ HOẠT ĐỘNG")
LOG_BOX = new("TextBox", {
	Size = UDim2.new(1, 0, 0, 150),
	BackgroundColor3 = Color3.fromRGB(12, 12, 18),
	Text = "",
	Font = Enum.Font.Code,
	TextColor3 = COL.dim,
	TextSize = 11,
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextYAlignment = Enum.TextYAlignment.Top,
	ClearTextOnFocus = false,
	MultiLine = true,
}, logPage)
new("UICorner", { CornerRadius = UDim.new(0, 6) }, LOG_BOX)
new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 4) }, LOG_BOX)

makeSpacer(logPage, 6)
makeButton(logPage, "Lưu cấu hình", function()
	local data = HttpService:JSONEncode(State)
	if writefile then writefile(CONFIG_FILE, data); log("Đã lưu cấu hình") else log("Executor không hỗ trợ ghi file") end
end)
makeSpacer(logPage, 4)
makeButton(logPage, "Tải cấu hình", function()
	if not (isfile and readfile and isfile(CONFIG_FILE)) then log("Chưa có file cấu hình"); return end
	local ok, data = pcall(readfile, CONFIG_FILE)
	if not ok then log("Đọc file lỗi"); return end
	local ok2, tbl = pcall(HttpService.JSONDecode, HttpService, data)
	if ok2 and type(tbl) == "table" then
		for k, v in pairs(tbl) do
			if type(v) == "table" and State[k] then
				for k2, v2 in pairs(v) do State[k][k2] = v2 end
			end
		end
		log("Đã tải cấu hình (áp dụng từ lần bật sau)")
		applyCharStats()
	end
end)
makeSpacer(logPage, 4)
makeButton(logPage, "DỪNG TẤT CẢ", function()
	State.farm.on = false
	State.chest.on = false
	State.fruit.on = false
	State.esp.enemy = false
	State.esp.chest = false
	State.esp.fruit = false
	State.esp.player = false
	espClear()
	log("Đã dừng mọi chức năng")
end, COL.red)
makeSpacer(logPage, 4)
makeButton(logPage, "Chẩn đoán game", function()
	log("Nhân vật: " .. (getChar() and getChar().Name or "chưa load"))
	log("Máu: " .. tostring(getHum() and getHum().Health or "?"))
	local folder = getEnemyFolder()
	log("Thư mục quái: " .. (folder and folder:GetFullName() or "không có (dùng quét Workspace)"))
	log("Số quái thấy: " .. tostring(#(folder and folder:GetChildren() or {})))
	local chest = findNearestChest()
	log("Rương gần nhất: " .. (chest and chest.Name or "không thấy"))
	log("HWID: " .. string.sub(HWID, 1, 18) .. "...")
end)

selectTab("farm")

------------------------------------------------------------
-- 10. ẨN / HIỆN + KHỞI ĐỘNG
------------------------------------------------------------
local minimized = false
MinBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	Body.Visible = not minimized
	Status.Visible = not minimized
	TabBar.Visible = not minimized
	Main.Size = minimized and UDim2.fromOffset(520, 38) or UDim2.fromOffset(520, 400)
end)

CloseBtn.MouseButton1Click:Connect(function()
	ScreenGui:Destroy()
	if getgenv then getgenv().ThinhHackerLoaded = false end
end)

UserInputService.InputBegan:Connect(function(input, gpe)
	if gpe then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		Main.Visible = not Main.Visible
	end
end)

-- anti-AFK thật (dùng sự kiện Idled của Roblox)
LocalPlayer.Idled:Connect(function()
	if State.char.antiAfk then
		local vu = game:GetService("VirtualUser")
		vu:CaptureController()
		vu:ClickButton2(Vector2.new())
		log("Đã chống AFK")
	end
end)

-- ESP quét lại mỗi 1.5s
task.spawn(function()
	while ScreenGui.Parent do
		task.wait(1.5)
		pcall(espRescan)
	end
end)

-- ESP cập nhật vị trí mỗi frame
RunService.RenderStepped:Connect(function()
	pcall(espStep)
end)

-- áp dụng tốc chạy / nhảy lại khi hồi sinh
LocalPlayer.CharacterAdded:Connect(function()
	task.wait(1)
	applyCharStats()
	if State.char.noclip then task.spawn(charLoop) end
end)

if getgenv then
	getgenv().ThinhHackerLoaded = true
	getgenv().ThinhHackerGui = ScreenGui
end

log("THỊNH HACKER HUB v1.0 đã load")
notify("THỊNH HACKER", "Hub đã sẵn sàng • RightShift để ẩn/hiện")
