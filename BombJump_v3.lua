-- ================================================================
--  TürkRP | BombJump v3
--  [Q] Bomb Jump   [E] Shoot
--  • Akıllı hedef: Katil (Knife) → Duel modunda Şerif (Gun)
--  • Ping'e göre pozisyon tahmini
--  • Prediction Shower (neon top — mermi nereye gidecek)
--  • Auto-equip: silah yoksa çantadan al
--  • FakeBomb sürekli kontrol / otomatik alma (her 4 sn)
-- ================================================================

local Players           = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace         = game:GetService("Workspace")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local RunService        = game:GetService("RunService")

local player  = Players.LocalPlayer
local bombCD  = false
local shootCD = false

-- ================================================================
--  AYARLAR
-- ================================================================
local CFG = {
	JumpPower      = 55,
	BombTimeout    = 2,
	ShootCooldown  = 1.2,
	BombKey        = Enum.KeyCode.Q,
	ShootKey       = Enum.KeyCode.E,
	PredictionMult = 1.0,   -- ping carpani; yuksek pingde 1.2-1.5 dene
	ShowPredPart   = true,
	BombCheckRate  = 4,
}

-- ================================================================
--  AKILLI HEDEF BULMA
-- ================================================================
local function HasEquipped(plr, toolName)
	local char = plr.Character
	return char and char:FindFirstChild(toolName) ~= nil
end

local function FindTarget()
	-- Katil: Knife tasiyan
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and HasEquipped(p, "Knife") then
			return p, "killer"
		end
	end
	-- Serf (duel modu): Gun tasiyan
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= player and HasEquipped(p, "Gun") then
			return p, "sheriff"
		end
	end
	return nil, nil
end

local function PredictedPosition(hrp)
	local ping = player:GetNetworkPing()
	return hrp.Position + hrp.AssemblyLinearVelocity * (ping * CFG.PredictionMult)
end

-- ================================================================
--  AUTO-EQUIP
-- ================================================================
local function EquipTool(toolName)
	local char = player.Character
	if not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return false end
	if char:FindFirstChild(toolName) then return true end
	local tool = player.Backpack:FindFirstChild(toolName)
	if tool then
		hum:EquipTool(tool)
		task.wait(0.15)
		return char:FindFirstChild(toolName) ~= nil
	end
	return false
end

-- ================================================================
--  FAKEBOMB KONTROL
-- ================================================================
local function GetBomb()
	if player.Backpack:FindFirstChild("FakeBomb") then return end
	if player.Character and player.Character:FindFirstChild("FakeBomb") then return end
	pcall(function()
		ReplicatedStorage.Remotes.Extras.ReplicateToy:InvokeServer("FakeBomb")
	end)
	task.wait(1)
end

GetBomb()

task.spawn(function()
	while true do
		task.wait(CFG.BombCheckRate)
		GetBomb()
	end
end)

-- ================================================================
--  PREDICTION SHOWER
-- ================================================================
local predPart = Instance.new("Part")
predPart.Name         = "TurkRP_PredPart"
predPart.Size         = Vector3.new(0.65, 0.65, 0.65)
predPart.Shape        = Enum.PartType.Ball
predPart.Material     = Enum.Material.Neon
predPart.Color        = Color3.fromRGB(255, 50, 50)
predPart.CanCollide   = false
predPart.Anchored     = true
predPart.CastShadow   = false
predPart.Transparency = 1
predPart.Parent       = Workspace

local billboard = Instance.new("BillboardGui", predPart)
billboard.Size        = UDim2.new(0, 140, 0, 26)
billboard.StudsOffset = Vector3.new(0, 1.4, 0)
billboard.AlwaysOnTop = true
billboard.Enabled     = false

local infoLbl = Instance.new("TextLabel", billboard)
infoLbl.Size = UDim2.new(1,0,1,0)
infoLbl.BackgroundTransparency = 1
infoLbl.Font = Enum.Font.GothamBold
infoLbl.TextSize = 11
infoLbl.TextColor3 = Color3.fromRGB(255,255,255)
infoLbl.TextStrokeTransparency = 0.35
infoLbl.Text = ""

local currentTarget, currentRole = nil, nil

-- ================================================================
--  GUI
-- ================================================================
local oldGui = game.CoreGui:FindFirstChild("TurkRP_BombJump")
if oldGui then oldGui:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name = "TurkRP_BombJump"
gui.ResetOnSpawn = false
gui.Parent = game.CoreGui

local mainFrame = Instance.new("Frame")
mainFrame.Size                   = UDim2.new(0, 240, 0, 232)
mainFrame.Position               = UDim2.new(0.5, -120, 0.64, 0)
mainFrame.BackgroundColor3       = Color3.fromRGB(10,10,10)
mainFrame.BackgroundTransparency = 0.12
mainFrame.BorderSizePixel        = 0
mainFrame.Active                 = true
mainFrame.ClipsDescendants       = true
mainFrame.Parent                 = gui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0,14)
local mStroke = Instance.new("UIStroke", mainFrame)
mStroke.Color = Color3.fromRGB(255,255,255); mStroke.Transparency = 0.87; mStroke.Thickness = 1

local titleBar = Instance.new("Frame", mainFrame)
titleBar.Size = UDim2.new(1,0,0,36)
titleBar.BackgroundColor3 = Color3.fromRGB(16,16,16)
titleBar.BackgroundTransparency = 0.05
titleBar.BorderSizePixel = 0
Instance.new("UICorner", titleBar).CornerRadius = UDim.new(0,14)

local tbFix = Instance.new("Frame", titleBar)
tbFix.Size = UDim2.new(1,0,0,10); tbFix.Position = UDim2.new(0,0,1,-10)
tbFix.BackgroundColor3 = Color3.fromRGB(16,16,16); tbFix.BorderSizePixel = 0

local titleLbl = Instance.new("TextLabel", titleBar)
titleLbl.Size = UDim2.new(1,-46,1,0); titleLbl.Position = UDim2.new(0,12,0,0)
titleLbl.BackgroundTransparency = 1
titleLbl.Text = "Turk RP | BombJump v3"
titleLbl.TextColor3 = Color3.fromRGB(220,220,220)
titleLbl.Font = Enum.Font.GothamBold; titleLbl.TextSize = 11
titleLbl.TextXAlignment = Enum.TextXAlignment.Left

local minBtn = Instance.new("TextButton", titleBar)
minBtn.Size = UDim2.new(0,26,0,18); minBtn.Position = UDim2.new(1,-32,0.5,-9)
minBtn.BackgroundColor3 = Color3.fromRGB(45,45,45)
minBtn.Text = "-"; minBtn.TextColor3 = Color3.fromRGB(200,200,200)
minBtn.Font = Enum.Font.GothamBold; minBtn.TextSize = 16
minBtn.AutoButtonColor = false
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0,5)

local sep = Instance.new("Frame", mainFrame)
sep.Size = UDim2.new(0.88,0,0,1); sep.Position = UDim2.new(0.06,0,0,37)
sep.BackgroundColor3 = Color3.fromRGB(255,255,255)
sep.BackgroundTransparency = 0.85; sep.BorderSizePixel = 0

local targetPanel = Instance.new("Frame", mainFrame)
targetPanel.Size = UDim2.new(1,-16,0,32); targetPanel.Position = UDim2.new(0,8,0,43)
targetPanel.BackgroundColor3 = Color3.fromRGB(18,18,18)
targetPanel.BackgroundTransparency = 0.25; targetPanel.BorderSizePixel = 0
Instance.new("UICorner", targetPanel).CornerRadius = UDim.new(0,7)

local targetLbl = Instance.new("TextLabel", targetPanel)
targetLbl.Size = UDim2.new(1,-10,1,0); targetLbl.Position = UDim2.new(0,5,0,0)
targetLbl.BackgroundTransparency = 1
targetLbl.Text = "Hedef bulunamadi"
targetLbl.TextColor3 = Color3.fromRGB(130,130,130)
targetLbl.Font = Enum.Font.GothamSemibold; targetLbl.TextSize = 11
targetLbl.TextXAlignment = Enum.TextXAlignment.Left

local kbLbl = Instance.new("TextLabel", mainFrame)
kbLbl.Size = UDim2.new(1,-12,0,16); kbLbl.Position = UDim2.new(0,6,0,79)
kbLbl.BackgroundTransparency = 1
kbLbl.Text = string.format("[%s] Zipla   [%s] Ates", CFG.BombKey.Name, CFG.ShootKey.Name)
kbLbl.TextColor3 = Color3.fromRGB(100,100,100)
kbLbl.Font = Enum.Font.Gotham; kbLbl.TextSize = 10

local tweenFast = TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function MakeBtn(label, yOff, accent)
	local btn = Instance.new("TextButton", mainFrame)
	btn.Size = UDim2.new(0,204,0,42); btn.Position = UDim2.new(0.5,-102,0,yOff)
	btn.BackgroundColor3 = Color3.fromRGB(20,20,20)
	btn.Text = label; btn.TextColor3 = Color3.fromRGB(200,200,200)
	btn.Font = Enum.Font.GothamSemibold; btn.TextSize = 14
	btn.AutoButtonColor = false
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0,9)

	local stroke = Instance.new("UIStroke", btn)
	stroke.Color = accent; stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Transparency = 0.35; stroke.Thickness = 1.5

	local bar = Instance.new("Frame", btn)
	bar.Size = UDim2.new(0,0,0,2); bar.Position = UDim2.new(0,0,1,-2)
	bar.BackgroundColor3 = accent; bar.BorderSizePixel = 0
	Instance.new("UICorner", bar).CornerRadius = UDim.new(0,2)

	btn.MouseEnter:Connect(function()
		TweenService:Create(btn, tweenFast, {BackgroundColor3=accent, TextColor3=Color3.fromRGB(255,255,255)}):Play()
	end)
	btn.MouseLeave:Connect(function()
		TweenService:Create(btn, tweenFast, {BackgroundColor3=Color3.fromRGB(20,20,20), TextColor3=Color3.fromRGB(200,200,200)}):Play()
	end)

	return btn, stroke, bar
end

local bombBtn,  bombStroke,  bombBar  = MakeBtn("Bomb Jump", 99,  Color3.fromRGB(0,170,255))
local shootBtn, shootStroke, shootBar = MakeBtn("Shoot",     151, Color3.fromRGB(255,80,80))

local predBtn = Instance.new("TextButton", mainFrame)
predBtn.Size = UDim2.new(0,204,0,22); predBtn.Position = UDim2.new(0.5,-102,0,203)
predBtn.BackgroundColor3 = Color3.fromRGB(14,14,14)
predBtn.Text = "Prediction Shower: Acik"
predBtn.TextColor3 = Color3.fromRGB(0,200,100)
predBtn.Font = Enum.Font.GothamSemibold; predBtn.TextSize = 11
predBtn.AutoButtonColor = false
Instance.new("UICorner", predBtn).CornerRadius = UDim.new(0,6)
local predBtnStroke = Instance.new("UIStroke", predBtn)
predBtnStroke.Color = Color3.fromRGB(0,200,100); predBtnStroke.Transparency = 0.5; predBtnStroke.Thickness = 1

predBtn.MouseButton1Click:Connect(function()
	CFG.ShowPredPart = not CFG.ShowPredPart
	if CFG.ShowPredPart then
		predBtn.Text = "Prediction Shower: Acik"
		predBtn.TextColor3 = Color3.fromRGB(0,200,100)
		predBtnStroke.Color = Color3.fromRGB(0,200,100)
	else
		predBtn.Text = "Prediction Shower: Kapali"
		predBtn.TextColor3 = Color3.fromRGB(150,150,150)
		predBtnStroke.Color = Color3.fromRGB(80,80,80)
		predPart.Transparency = 1; billboard.Enabled = false
	end
end)

-- ================================================================
--  HEARTBEAT: hedef etiketi + prediction part
-- ================================================================
RunService.Heartbeat:Connect(function()
	currentTarget, currentRole = FindTarget()

	if currentTarget and currentTarget.Character then
		local tHRP  = currentTarget.Character:FindFirstChild("HumanoidRootPart")
		local myHRP = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		local dist  = (tHRP and myHRP) and math.floor((tHRP.Position - myHRP.Position).Magnitude) or 0
		local ping  = math.floor(player:GetNetworkPing() * 1000)
		local icon  = currentRole == "killer" and "[Katil]" or "[Serif]"
		targetLbl.Text = icon .. " " .. currentTarget.Name .. "  |  " .. dist .. " st  |  " .. ping .. " ms"
		targetLbl.TextColor3 = currentRole == "killer"
			and Color3.fromRGB(255,110,110)
			or  Color3.fromRGB(255,215,60)
	else
		targetLbl.Text = "Hedef bulunamadi"
		targetLbl.TextColor3 = Color3.fromRGB(130,130,130)
	end

	if CFG.ShowPredPart and currentTarget and currentTarget.Character then
		local tHRP = currentTarget.Character:FindFirstChild("HumanoidRootPart")
		if tHRP then
			local pred = PredictedPosition(tHRP)
			predPart.CFrame = CFrame.new(pred)
			predPart.Transparency = 0.28
			predPart.Color = currentRole == "killer"
				and Color3.fromRGB(255,50,50)
				or  Color3.fromRGB(255,215,0)
			local myHRP = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			local d2 = myHRP and math.floor((myHRP.Position - pred).Magnitude) or 0
			infoLbl.Text = (currentRole == "killer" and "Katil" or "Serif") .. " " .. currentTarget.Name .. " | " .. d2 .. " st"
			billboard.Enabled = true
			return
		end
	end

	predPart.Transparency = 1; billboard.Enabled = false
end)

-- ================================================================
--  COOLDOWN
-- ================================================================
local function SetBusy(btn, stroke, bar, label, accent, busy)
	if busy then
		TweenService:Create(btn, tweenFast, {
			BackgroundColor3 = Color3.fromRGB(35,13,13),
			TextColor3       = Color3.fromRGB(255,90,90)
		}):Play()
		stroke.Color = Color3.fromRGB(255,50,50)
		btn.Text = label .. " (bekleniyor)"
	else
		TweenService:Create(btn, tweenFast, {
			BackgroundColor3 = Color3.fromRGB(20,20,20),
			TextColor3       = Color3.fromRGB(200,200,200)
		}):Play()
		stroke.Color = accent
		btn.Text = label
		bar.Size = UDim2.new(0,0,0,2)
	end
end

local function AnimBar(bar, dur)
	TweenService:Create(bar, TweenInfo.new(dur, Enum.EasingStyle.Linear), {
		Size = UDim2.new(1,0,0,2)
	}):Play()
end

-- ================================================================
--  BOMB JUMP
-- ================================================================
local function DoBombJump()
	if bombCD then return end

	GetBomb()
	if not EquipTool("FakeBomb") then
		warn("[TurkRP] FakeBomb equip basarisiz!"); return
	end

	local char     = player.Character; if not char then return end
	local hrp      = char:FindFirstChild("HumanoidRootPart")
	local humanoid = char:FindFirstChildOfClass("Humanoid")
	local bomb     = char:FindFirstChild("FakeBomb")
	if not hrp or not humanoid or not bomb then return end

	local snap = {}
	for _, c in ipairs(Workspace:GetChildren()) do
		if c.Name == "Handle" then snap[c] = true end
	end

	local ld  = hrp.CFrame.LookVector
	local pos = hrp.Position + Vector3.new(ld.X * 1.5, -3, ld.Z * 1.5)
	bomb.Remote:FireServer(CFrame.new(pos), 50)

	local myHandle, el = nil, 0
	while el < CFG.BombTimeout do
		for _, c in ipairs(Workspace:GetChildren()) do
			if c.Name == "Handle" and not snap[c] then myHandle = c; break end
		end
		if myHandle then break end
		task.wait(0.05); el += 0.05
	end
	if not myHandle then return end

	humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	task.wait(0.05)
	hrp.AssemblyLinearVelocity = Vector3.new(
		hrp.AssemblyLinearVelocity.X,
		CFG.JumpPower,
		hrp.AssemblyLinearVelocity.Z
	)

	task.spawn(function()
		bombCD = true
		SetBusy(bombBtn, bombStroke, bombBar, "Bomb Jump", Color3.fromRGB(0,170,255), true)

		if myHandle and myHandle.Parent then
			local done = false
			local conn; conn = myHandle.AncestryChanged:Connect(function()
				if not myHandle.Parent then done = true; conn:Disconnect() end
			end)
			while not done and myHandle.Parent do task.wait(0.1) end
		end

		SetBusy(bombBtn, bombStroke, bombBar, "Bomb Jump", Color3.fromRGB(0,170,255), false)
		bombCD = false
	end)
end

-- ================================================================
--  SHOOT
-- ================================================================
local function DoShoot()
	if shootCD then return end

	local target, role = FindTarget()
	if not target then
		local orig = shootBtn.Text
		shootBtn.Text = "Hedef Yok!"
		task.wait(0.9)
		if not shootCD then shootBtn.Text = orig end
		return
	end

	local tChar = target.Character; if not tChar then return end
	local tHRP  = tChar:FindFirstChild("HumanoidRootPart"); if not tHRP then return end

	if not EquipTool("Gun") then
		warn("[TurkRP] Gun equip basarisiz!"); return
	end

	local char = player.Character; if not char then return end
	local gun  = char:FindFirstChild("Gun"); if not gun then return end
	local shootRemote = gun:FindFirstChild("Shoot")
	if not shootRemote then
		warn("[TurkRP] Gun.Shoot remote yok!"); return
	end

	local predPos   = PredictedPosition(tHRP)
	local gunHandle = gun:FindFirstChild("Handle")
	local originPos = gunHandle and gunHandle.Position
		or (char:FindFirstChild("HumanoidRootPart") and char.HumanoidRootPart.Position)
		or predPos

	local dir      = (predPos - originPos)
	local targetCF = CFrame.new(predPos, predPos + dir.Unit)
	local originCF = CFrame.new(originPos)

	shootRemote:FireServer(targetCF, originCF)

	shootCD = true
	SetBusy(shootBtn, shootStroke, shootBar, "Shoot", Color3.fromRGB(255,80,80), true)
	AnimBar(shootBar, CFG.ShootCooldown)
	task.wait(CFG.ShootCooldown)
	SetBusy(shootBtn, shootStroke, shootBar, "Shoot", Color3.fromRGB(255,80,80), false)
	shootCD = false
end

-- ================================================================
--  BUTON + KEYBIND
-- ================================================================
bombBtn.MouseButton1Click:Connect(function()  task.spawn(DoBombJump) end)
shootBtn.MouseButton1Click:Connect(function() task.spawn(DoShoot)    end)

UserInputService.InputBegan:Connect(function(inp, gpe)
	if gpe then return end
	if inp.KeyCode == CFG.BombKey  then task.spawn(DoBombJump) end
	if inp.KeyCode == CFG.ShootKey then task.spawn(DoShoot)    end
end)

-- ================================================================
--  MINIMIZE
-- ================================================================
local minimized   = false
local expandedSz  = UDim2.new(0,240,0,232)
local collapsedSz = UDim2.new(0,240,0,36)

minBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	TweenService:Create(mainFrame,
		TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
		{Size = minimized and collapsedSz or expandedSz}
	):Play()
	minBtn.Text = minimized and "+" or "-"
end)

-- ================================================================
--  DRAG
-- ================================================================
local dragging, dragInput, dragStart, startPos

titleBar.InputBegan:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton1
	or inp.UserInputType == Enum.UserInputType.Touch then
		dragging = true; dragStart = inp.Position; startPos = mainFrame.Position
		inp.Changed:Connect(function()
			if inp.UserInputState == Enum.UserInputState.End then dragging = false end
		end)
	end
end)
titleBar.InputChanged:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseMovement
	or inp.UserInputType == Enum.UserInputType.Touch then
		dragInput = inp
	end
end)
UserInputService.InputChanged:Connect(function(inp)
	if inp == dragInput and dragging then
		local d = inp.Position - dragStart
		mainFrame.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + d.X,
			startPos.Y.Scale, startPos.Y.Offset + d.Y
		)
	end
end)

print("[TurkRP BombJump v3] Yuklendi!")
