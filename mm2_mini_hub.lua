-- MM2 Minimal ESP + Aimbot + Silent Aim FOV + Visuals + Movement + Coin Farm (PC / Mobile / Tablet)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")

local LocalPlayer = Players.LocalPlayer

local function getCamera()
	return workspace.CurrentCamera
end

-- Настройки
local Config = {
	ESPEnabled = true,
	VisualsEnabled = true,
	WorldGFXEnabled = false,

	AimbotEnabled = false,
	AimSmoothness = 0.18, -- 0.05 (плавно) .. 1 (резко)
	AimFOV = 160,         -- радиус захвата в пикселях от центра экрана
	FOVValues = { 110, 160, 230, 310 },
	FOVIndex = 2,
	ShowFOVCircle = true,

	SilentAimEnabled = false,
	SilentAimHitChance = 100,

	TargetRole = "All",   -- "All", "Murderer", "Sheriff"

	FlyEnabled = false,
	FlySpeed = 55,

	NoclipEnabled = false,

	SpeedEnabled = false,
	SpeedValues = { 16, 28, 42 },
	SpeedIndex = 2,

	JumpEnabled = false,
	JumpValues = { 50, 75, 105 },
	JumpIndex = 2,

	CoinFarmEnabled = false,
	CoinFarmSpeedValues = { 28, 42, 60 },
	CoinFarmSpeedIndex = 2,
	CoinScanInterval = 1.5
}

-- Цвета ролей
local RoleColors = {
	Murderer = Color3.fromRGB(255, 55, 55),
	Sheriff  = Color3.fromRGB(55, 145, 255),
	Innocent = Color3.fromRGB(80, 220, 120),
	Unknown  = Color3.fromRGB(200, 200, 200)
}

-- Определение роли игрока в MM2 по предметам
local function getPlayerRole(plr)
	if not plr or not plr.Character then return "Unknown" end
	local char = plr.Character
	local backpack = plr:FindFirstChild("Backpack")

	local hasKnife = char:FindFirstChild("Knife") or (backpack and backpack:FindFirstChild("Knife"))
	local hasGun = char:FindFirstChild("Gun") or (backpack and backpack:FindFirstChild("Gun"))

	if hasKnife then
		return "Murderer"
	elseif hasGun then
		return "Sheriff"
	else
		return "Innocent"
	end
end

-- Управление визуалами мира (с сохранением оригинальных настроек)
local originalLighting = {
	Brightness = Lighting.Brightness,
	ExposureCompensation = Lighting.ExposureCompensation,
	Ambient = Lighting.Ambient,
	OutdoorAmbient = Lighting.OutdoorAmbient,
	FogEnd = Lighting.FogEnd
}
local worldEffects = {}

local function applyWorldGFX(enabled)
	for _, obj in ipairs(worldEffects) do
		if obj and obj.Parent then
			obj:Destroy()
		end
	end
	table.clear(worldEffects)

	if not enabled then
		Lighting.Brightness = originalLighting.Brightness
		Lighting.ExposureCompensation = originalLighting.ExposureCompensation
		Lighting.Ambient = originalLighting.Ambient
		Lighting.OutdoorAmbient = originalLighting.OutdoorAmbient
		Lighting.FogEnd = originalLighting.FogEnd
		return
	end

	Lighting.Brightness = math.max(originalLighting.Brightness, 2.2)
	Lighting.ExposureCompensation = 0.15
	Lighting.Ambient = Color3.fromRGB(115, 125, 155)
	Lighting.OutdoorAmbient = Color3.fromRGB(130, 145, 175)

	local colorCorrection = Instance.new("ColorCorrectionEffect")
	colorCorrection.Name = "MM2_Mini_CC"
	colorCorrection.Saturation = 0.18
	colorCorrection.Contrast = 0.12
	colorCorrection.TintColor = Color3.fromRGB(245, 248, 255)
	colorCorrection.Parent = Lighting
	table.insert(worldEffects, colorCorrection)

	local bloom = Instance.new("BloomEffect")
	bloom.Name = "MM2_Mini_Bloom"
	bloom.Intensity = 0.45
	bloom.Threshold = 1.15
	bloom.Size = 18
	bloom.Parent = Lighting
	table.insert(worldEffects, bloom)

	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Name = "MM2_Mini_Atmo"
	atmosphere.Density = 0.18
	atmosphere.Offset = 0.25
	atmosphere.Color = Color3.fromRGB(195, 210, 235)
	atmosphere.Decay = Color3.fromRGB(115, 130, 160)
	atmosphere.Glare = 0.15
	atmosphere.Haze = 1.2
	atmosphere.Parent = Lighting
	table.insert(worldEffects, atmosphere)
end

-- Управление ESP (Highlight + BillboardGui со статусом и дистанцией)
local playerVisuals = {}

local function clearPlayerVisualsFor(plr)
	local data = playerVisuals[plr]
	if data then
		if data.Highlight then data.Highlight:Destroy() end
		if data.Billboard then data.Billboard:Destroy() end
		playerVisuals[plr] = nil
	end
end

local function clearESP()
	for plr in pairs(playerVisuals) do
		clearPlayerVisualsFor(plr)
	end
end

local function updateESP()
	if not Config.ESPEnabled then
		clearESP()
		return
	end

	local myRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			local char = plr.Character
			local hum = char:FindFirstChildOfClass("Humanoid")
			local root = char:FindFirstChild("HumanoidRootPart")
			local head = char:FindFirstChild("Head") or root

			if hum and hum.Health > 0 and root and head then
				local role = getPlayerRole(plr)
				local color = RoleColors[role] or RoleColors.Unknown

				local data = playerVisuals[plr]
				if not data then
					data = {}
					playerVisuals[plr] = data
				end

				local hl = data.Highlight
				if not hl or hl.Parent ~= char then
					if hl then hl:Destroy() end
					hl = Instance.new("Highlight")
					hl.Name = "MM2_MiniESP"
					hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					hl.Parent = char
					data.Highlight = hl
				end

				hl.FillColor = color
				hl.OutlineColor = color
				hl.FillTransparency = Config.VisualsEnabled and 0.52 or 0.68
				hl.OutlineTransparency = Config.VisualsEnabled and 0.05 or 0.15

				if Config.VisualsEnabled then
					local bb = data.Billboard
					if not bb or bb.Parent ~= head then
						if bb then bb:Destroy() end
						bb = Instance.new("BillboardGui")
						bb.Name = "MM2_MiniTag"
						bb.Adornee = head
						bb.Size = UDim2.fromOffset(128, 34)
						bb.StudsOffset = Vector3.new(0, 2.2, 0)
						bb.AlwaysOnTop = true
						bb.Parent = head

						local label = Instance.new("TextLabel")
						label.Name = "Info"
						label.Size = UDim2.fromScale(1, 1)
						label.BackgroundColor3 = Color3.fromRGB(16, 18, 22)
						label.BackgroundTransparency = 0.35
						label.TextColor3 = Color3.fromRGB(245, 247, 250)
						label.TextSize = 11
						label.Font = Enum.Font.GothamBold
						label.TextWrapped = true
						label.Parent = bb

						local corner = Instance.new("UICorner")
						corner.CornerRadius = UDim.new(0, 6)
						corner.Parent = label

						local stroke = Instance.new("UIStroke")
						stroke.Name = "Border"
						stroke.Thickness = 1
						stroke.Transparency = 0.35
						stroke.Parent = label

						data.Billboard = bb
					end

					local label = data.Billboard:FindFirstChild("Info")
					if label then
						local distText = ""
						if myRoot then
							distText = string.format(" [%dm]", math.floor((root.Position - myRoot.Position).Magnitude))
						end
						label.Text = string.format("%s\n%s%s", plr.DisplayName, role, distText)
						label.TextColor3 = color
						local border = label:FindFirstChild("Border")
						if border then
							border.Color = color
						end
					end
				elseif data.Billboard then
					data.Billboard:Destroy()
					data.Billboard = nil
				end
			else
				clearPlayerVisualsFor(plr)
			end
		else
			clearPlayerVisualsFor(plr)
		end
	end
end

Players.PlayerRemoving:Connect(clearPlayerVisualsFor)

-- Поиск лучшей цели в пределах FOV
local function getBestTarget()
	local cam = getCamera()
	if not cam then return nil end

	local viewportSize = cam.ViewportSize
	local screenCenter = Vector2.new(viewportSize.X / 2, viewportSize.Y / 2)

	local closestPart = nil
	local shortestDist = Config.AimFOV

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			local char = plr.Character
			local hum = char:FindFirstChildOfClass("Humanoid")
			local targetPart = char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart")

			if hum and hum.Health > 0 and targetPart then
				local role = getPlayerRole(plr)
				local roleMatch = (Config.TargetRole == "All") or (role == Config.TargetRole)

				if roleMatch then
					local screenPos, onScreen = cam:WorldToViewportPoint(targetPart.Position)
					if onScreen and screenPos.Z > 0 then
						local dist = (Vector2.new(screenPos.X, screenPos.Y) - screenCenter).Magnitude
						if dist < shortestDist then
							shortestDist = dist
							closestPart = targetPart
						end
					end
				end
			end
		end
	end

	return closestPart
end

local function getSilentTarget()
	if not Config.SilentAimEnabled then
		return nil
	end
	if Config.SilentAimHitChance < 100 and math.random(1, 100) > Config.SilentAimHitChance then
		return nil
	end
	return getBestTarget()
end

-- Визуальный круг FOV (Drawing API при поддержке средой)
local fovCircle = nil
if typeof(Drawing) == "table" and typeof(Drawing.new) == "function" then
	pcall(function()
		fovCircle = Drawing.new("Circle")
		fovCircle.Thickness = 1.5
		fovCircle.NumSides = 64
		fovCircle.Filled = false
		fovCircle.Transparency = 0.75
		fovCircle.Color = Color3.fromRGB(255, 255, 255)
		fovCircle.Visible = false
	end)
end

local function updateFOVCircle()
	if not fovCircle then return end

	local cam = getCamera()
	local shouldShow = Config.ShowFOVCircle and cam and (Config.AimbotEnabled or Config.SilentAimEnabled)
	fovCircle.Visible = shouldShow
	if not shouldShow then return end

	local viewportSize = cam.ViewportSize
	fovCircle.Position = Vector2.new(viewportSize.X / 2, viewportSize.Y / 2)
	fovCircle.Radius = Config.AimFOV
	fovCircle.Color = Config.SilentAimEnabled and Color3.fromRGB(90, 220, 255) or Color3.fromRGB(255, 255, 255)
end

-- Перехват лучей и выстрелов для Silent Aim (безопасно при отсутствии хуков)
do
	local hookMetamethod = hookmetamethod or (hookfunction and getrawmetamethod)
	if typeof(hookMetamethod) == "function" and typeof(getnamecallmethod) == "function" then
		pcall(function()
			local oldNamecall
			oldNamecall = hookMetamethod(game, "__namecall", function(self, ...)
				local method = getnamecallmethod()
				local targetPart = getSilentTarget()

				if targetPart and targetPart.Parent then
					local args = { ... }
					if self == workspace and method == "Raycast" and typeof(args[1]) == "Vector3" then
						args[2] = targetPart.Position - args[1]
						return oldNamecall(self, table.unpack(args))
					elseif self == workspace and (method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList") and typeof(args[1]) == "Ray" then
						local origin = args[1].Origin
						local direction = (targetPart.Position - origin).Unit * args[1].Direction.Magnitude
						args[1] = Ray.new(origin, direction)
						return oldNamecall(self, table.unpack(args))
					elseif method == "FireServer" then
						for i, v in ipairs(args) do
							if typeof(v) == "Vector3" then
								args[i] = targetPart.Position
							elseif typeof(v) == "CFrame" then
								args[i] = CFrame.new(targetPart.Position)
							end
						end
						return oldNamecall(self, table.unpack(args))
					end
				end

				return oldNamecall(self, ...)
			end)
		end)
	end
end

-- Логика Noclip, Speed, Jump и Fly
local savedPartCollisions = {}
local noclipDirty = true
local charDescConn = nil

local function restoreNoclipCollisions()
	for part, canCollide in pairs(savedPartCollisions) do
		if part and part.Parent and part:IsA("BasePart") then
			part.CanCollide = canCollide
		end
		savedPartCollisions[part] = nil
	end
	noclipDirty = true
end

local function refreshNoclipState()
	local char = LocalPlayer.Character
	if not char then
		restoreNoclipCollisions()
		return
	end

	local shouldNoclip = Config.NoclipEnabled or Config.CoinFarmEnabled
	if not shouldNoclip then
		restoreNoclipCollisions()
		return
	end

	if not noclipDirty then return end
	noclipDirty = false

	for _, obj in ipairs(char:GetDescendants()) do
		if obj:IsA("BasePart") then
			if savedPartCollisions[obj] == nil then
				savedPartCollisions[obj] = obj.CanCollide
			end
			obj.CanCollide = false
		end
	end
end

local function applyMovementStats(hum)
	if not hum then return end

	local desiredSpeed = Config.SpeedEnabled and (Config.SpeedValues[Config.SpeedIndex] or 28) or 16
	if not Config.FlyEnabled and hum.WalkSpeed ~= desiredSpeed then
		hum.WalkSpeed = desiredSpeed
	end

	local desiredJump = Config.JumpEnabled and (Config.JumpValues[Config.JumpIndex] or 75) or 50
	if not hum.UseJumpPower then
		hum.UseJumpPower = true
	end
	if hum.JumpPower ~= desiredJump then
		hum.JumpPower = desiredJump
	end
end

local function updateFly(dt)
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local cam = getCamera()

	if not Config.FlyEnabled or not hum or not root or not cam or hum.Health <= 0 then
		return
	end

	local moveDir = Vector3.zero
	if UserInputService.TouchEnabled and hum.MoveDirection.Magnitude > 0.05 then
		local camLook = cam.CFrame.LookVector
		local camRight = cam.CFrame.RightVector
		local flatLook = Vector3.new(camLook.X, 0, camLook.Z)
		local flatRight = Vector3.new(camRight.X, 0, camRight.Z)
		if flatLook.Magnitude > 0 then flatLook = flatLook.Unit end
		if flatRight.Magnitude > 0 then flatRight = flatRight.Unit end

		local forwardAmt = hum.MoveDirection:Dot(flatLook)
		local rightAmt = hum.MoveDirection:Dot(flatRight)
		moveDir = (cam.CFrame.LookVector * forwardAmt) + (cam.CFrame.RightVector * rightAmt)
	else
		local camCF = cam.CFrame
		if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) then
			moveDir += camCF.LookVector
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then
			moveDir -= camCF.LookVector
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then
			moveDir += camCF.RightVector
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then
			moveDir -= camCF.RightVector
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.Space) or UserInputService:IsKeyDown(Enum.KeyCode.E) then
			moveDir += Vector3.yAxis
		end
		if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.Q) then
			moveDir -= Vector3.yAxis
		end
	end

	if moveDir.Magnitude > 0 then
		moveDir = moveDir.Unit
	end

	local stepDt = math.min(dt, 0.05)
	root.AssemblyLinearVelocity = moveDir * Config.FlySpeed
	root.CFrame = root.CFrame + (moveDir * Config.FlySpeed * stepDt)
end

-- Автофарм монет (кеширование + поток добавления монет без полного скана всего мира каждый кадр)
local cachedCoins = {}
local lastCoinScan = 0
local currentCoinTarget = nil

local function isCoinPart(obj)
	if not obj or not obj.Parent or not obj:IsA("BasePart") then
		return false
	end
	local ancestorModel = obj:FindFirstAncestorOfClass("Model")
	if ancestorModel and ancestorModel:FindFirstChildOfClass("Humanoid") then
		return false
	end
	local nameLower = string.lower(obj.Name)
	local parentNameLower = obj.Parent and string.lower(obj.Parent.Name) or ""
	if nameLower == "coin_server" or nameLower == "coin" or string.find(nameLower, "coin", 1, true) then
		return true
	end
	if string.find(parentNameLower, "coin", 1, true) and (obj.Name == "Coin_Server" or obj.Name == "Handle" or obj:IsA("MeshPart") or obj:IsA("Part")) then
		return true
	end
	return false
end

workspace.DescendantAdded:Connect(function(desc)
	if isCoinPart(desc) then
		table.insert(cachedCoins, desc)
	end
end)

local function scanCoins()
	table.clear(cachedCoins)
	for _, desc in ipairs(workspace:GetDescendants()) do
		if isCoinPart(desc) then
			table.insert(cachedCoins, desc)
		end
	end
end

local function getClosestCoin(fromPos)
	local now = os.clock()
	if now - lastCoinScan >= Config.CoinScanInterval then
		lastCoinScan = now
		scanCoins()
	elseif #cachedCoins == 0 and now - lastCoinScan >= 0.6 then
		lastCoinScan = now
		scanCoins()
	end

	local bestCoin = nil
	local bestDist = math.huge

	for i = #cachedCoins, 1, -1 do
		local coin = cachedCoins[i]
		if coin and coin.Parent and coin:IsA("BasePart") then
			local dist = (coin.Position - fromPos).Magnitude
			if dist < bestDist then
				bestDist = dist
				bestCoin = coin
			end
		else
			table.remove(cachedCoins, i)
		end
	end

	return bestCoin
end

local function updateCoinFarm(dt)
	if not Config.CoinFarmEnabled then
		currentCoinTarget = nil
		return
	end

	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not hum or not root or hum.Health <= 0 then
		currentCoinTarget = nil
		return
	end

	if not currentCoinTarget or not currentCoinTarget.Parent or not currentCoinTarget:IsA("BasePart") then
		currentCoinTarget = getClosestCoin(root.Position)
	end

	if currentCoinTarget then
		local targetPos = currentCoinTarget.Position
		local delta = targetPos - root.Position
		local dist = delta.Magnitude
		local speed = Config.CoinFarmSpeedValues[Config.CoinFarmSpeedIndex] or 42
		local step = speed * math.min(dt, 0.05)

		if dist > 0.25 then
			local dir = delta.Unit
			local moveDist = math.min(step, dist)
			root.AssemblyLinearVelocity = dir * speed
			root.CFrame = root.CFrame + (dir * moveDist)
		else
			root.AssemblyLinearVelocity = Vector3.zero
			currentCoinTarget = getClosestCoin(root.Position)
		end
	end
end

local function bindCharacter(char)
	table.clear(savedPartCollisions)
	noclipDirty = true
	currentCoinTarget = nil

	if charDescConn then
		charDescConn:Disconnect()
		charDescConn = nil
	end

	charDescConn = char.DescendantAdded:Connect(function(obj)
		if obj:IsA("BasePart") and (Config.NoclipEnabled or Config.CoinFarmEnabled) then
			if savedPartCollisions[obj] == nil then
				savedPartCollisions[obj] = obj.CanCollide
			end
			obj.CanCollide = false
		end
	end)

	local hum = char:WaitForChild("Humanoid", 5)
	if hum then
		applyMovementStats(hum)
	end
end

if LocalPlayer.Character then
	bindCharacter(LocalPlayer.Character)
end
LocalPlayer.CharacterAdded:Connect(bindCharacter)

-- Минималистичный GUI (ПК / Телефон / Планшет)
local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local oldGui = playerGui:FindFirstChild("MM2_MiniHub")
if oldGui then oldGui:Destroy() end

local expandedHeight = 466
local collapsedHeight = 30

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MM2_MiniHub"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Name = "Main"
mainFrame.Size = UDim2.fromOffset(188, expandedHeight)
mainFrame.Position = UDim2.new(0, 14, 0.14, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(20, 22, 27)
mainFrame.BackgroundTransparency = 0.12
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = mainFrame

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(255, 255, 255)
stroke.Transparency = 0.85
stroke.Thickness = 1
stroke.Parent = mainFrame

-- Перетаскивание окна (работает на мыши и тачскрине)
do
	local dragging = false
	local dragInput, dragStart, startPos

	mainFrame.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = mainFrame.Position

			input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					dragging = false
				end
			end)
		end
	end)

	mainFrame.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
			dragInput = input
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if input == dragInput and dragging then
			local delta = input.Position - dragStart
			mainFrame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)
end

-- Заголовок + кнопка сворачивания
local titleLabel = Instance.new("TextLabel")
titleLabel.Size = UDim2.new(1, -34, 0, 26)
titleLabel.Position = UDim2.fromOffset(10, 2)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = "MM2 MINI +"
titleLabel.TextColor3 = Color3.fromRGB(240, 242, 245)
titleLabel.TextSize = 13
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Parent = mainFrame

local minimizeBtn = Instance.new("TextButton")
minimizeBtn.Size = UDim2.fromOffset(22, 22)
minimizeBtn.Position = UDim2.new(1, -26, 0, 4)
minimizeBtn.BackgroundColor3 = Color3.fromRGB(36, 40, 48)
minimizeBtn.Text = "-"
minimizeBtn.TextColor3 = Color3.fromRGB(220, 220, 220)
minimizeBtn.TextSize = 14
minimizeBtn.Font = Enum.Font.GothamBold
minimizeBtn.Parent = mainFrame

local minCorner = Instance.new("UICorner")
minCorner.CornerRadius = UDim.new(0, 6)
minCorner.Parent = minimizeBtn

local bodyFrame = Instance.new("Frame")
bodyFrame.Name = "Body"
bodyFrame.Size = UDim2.new(1, -16, 1, -34)
bodyFrame.Position = UDim2.fromOffset(8, 30)
bodyFrame.BackgroundTransparency = 1
bodyFrame.Parent = mainFrame

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.FillDirection = Enum.FillDirection.Vertical
layout.Parent = bodyFrame

local function makeToggle(textPrefix, initialState, onToggle)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 23)
	btn.BorderSizePixel = 0
	btn.TextSize = 11
	btn.Font = Enum.Font.GothamSemibold
	btn.Parent = bodyFrame

	local bCorner = Instance.new("UICorner")
	bCorner.CornerRadius = UDim.new(0, 7)
	bCorner.Parent = btn

	local state = initialState
	local function refresh()
		btn.Text = textPrefix .. ": " .. (state and "ON" or "OFF")
		btn.BackgroundColor3 = state and Color3.fromRGB(46, 125, 80) or Color3.fromRGB(38, 42, 50)
		btn.TextColor3 = state and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(185, 190, 200)
	end

	refresh()

	btn.MouseButton1Click:Connect(function()
		state = not state
		refresh()
		onToggle(state)
	end)

	return btn
end

local function makeCycleRow(labelText, initialValueText, onCycle)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 22)
	row.BackgroundTransparency = 1
	row.Parent = bodyFrame

	local mainBtn = Instance.new("TextButton")
	mainBtn.Size = UDim2.new(1, -46, 1, 0)
	mainBtn.BackgroundColor3 = Color3.fromRGB(32, 35, 42)
	mainBtn.TextColor3 = Color3.fromRGB(205, 210, 220)
	mainBtn.TextSize = 11
	mainBtn.Font = Enum.Font.Gotham
	mainBtn.Text = labelText .. ": " .. initialValueText
	mainBtn.Parent = row

	local mCorner = Instance.new("UICorner")
	mCorner.CornerRadius = UDim.new(0, 6)
	mCorner.Parent = mainBtn

	local cycleBtn = Instance.new("TextButton")
	cycleBtn.Size = UDim2.fromOffset(42, 22)
	cycleBtn.Position = UDim2.new(1, -42, 0, 0)
	cycleBtn.BackgroundColor3 = Color3.fromRGB(44, 49, 60)
	cycleBtn.TextColor3 = Color3.fromRGB(235, 240, 250)
	cycleBtn.TextSize = 10
	cycleBtn.Font = Enum.Font.GothamBold
	cycleBtn.Text = "SET"
	cycleBtn.Parent = row

	local cCorner = Instance.new("UICorner")
	cCorner.CornerRadius = UDim.new(0, 6)
	cCorner.Parent = cycleBtn

	cycleBtn.MouseButton1Click:Connect(function()
		local nextVal = onCycle()
		mainBtn.Text = labelText .. ": " .. tostring(nextVal)
	end)

	return mainBtn
end

-- Визуалы, Aimbot, Silent Aim + FOV и Coin Farm
makeToggle("ESP", Config.ESPEnabled, function(val)
	Config.ESPEnabled = val
	updateESP()
end)

makeToggle("TAGS / GFX", Config.VisualsEnabled, function(val)
	Config.VisualsEnabled = val
	updateESP()
end)

makeToggle("WORLD GFX", Config.WorldGFXEnabled, function(val)
	Config.WorldGFXEnabled = val
	applyWorldGFX(val)
end)

makeToggle("AIMBOT", Config.AimbotEnabled, function(val)
	Config.AimbotEnabled = val
	updateFOVCircle()
end)

makeToggle("SILENT AIM", Config.SilentAimEnabled, function(val)
	Config.SilentAimEnabled = val
	updateFOVCircle()
end)

makeToggle("FOV RING", Config.ShowFOVCircle, function(val)
	Config.ShowFOVCircle = val
	updateFOVCircle()
end)

makeCycleRow("FOV", tostring(Config.AimFOV), function()
	Config.FOVIndex = (Config.FOVIndex % #Config.FOVValues) + 1
	Config.AimFOV = Config.FOVValues[Config.FOVIndex]
	updateFOVCircle()
	return Config.AimFOV
end)

local roleBtn = Instance.new("TextButton")
roleBtn.Size = UDim2.new(1, 0, 0, 20)
roleBtn.BackgroundColor3 = Color3.fromRGB(32, 35, 42)
roleBtn.TextColor3 = Color3.fromRGB(200, 205, 215)
roleBtn.TextSize = 11
roleBtn.Font = Enum.Font.Gotham
roleBtn.Text = "TARGET: ALL"
roleBtn.Parent = bodyFrame

local rCorner = Instance.new("UICorner")
rCorner.CornerRadius = UDim.new(0, 6)
rCorner.Parent = roleBtn

local roleOrder = { "All", "Murderer", "Sheriff" }
local roleIndex = 1
roleBtn.MouseButton1Click:Connect(function()
	roleIndex = (roleIndex % #roleOrder) + 1
	Config.TargetRole = roleOrder[roleIndex]
	roleBtn.Text = "TARGET: " .. string.upper(Config.TargetRole)
end)

makeToggle("COIN FARM", Config.CoinFarmEnabled, function(val)
	Config.CoinFarmEnabled = val
	currentCoinTarget = nil
	noclipDirty = true
	if val then
		lastCoinScan = os.clock()
		scanCoins()
		refreshNoclipState()
	else
		local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
		if root then
			root.AssemblyLinearVelocity = Vector3.zero
		end
		restoreNoclipCollisions()
	end
end)

makeCycleRow("FARM SPD", tostring(Config.CoinFarmSpeedValues[Config.CoinFarmSpeedIndex]), function()
	Config.CoinFarmSpeedIndex = (Config.CoinFarmSpeedIndex % #Config.CoinFarmSpeedValues) + 1
	return Config.CoinFarmSpeedValues[Config.CoinFarmSpeedIndex]
end)

-- Движение: Fly, Noclip, Speed, Jump
makeToggle("FLY", Config.FlyEnabled, function(val)
	Config.FlyEnabled = val
	local root = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if not val and root then
		root.AssemblyLinearVelocity = Vector3.zero
	end
end)

makeToggle("NOCLIP", Config.NoclipEnabled, function(val)
	Config.NoclipEnabled = val
	noclipDirty = true
	if val then
		refreshNoclipState()
	elseif not Config.CoinFarmEnabled then
		restoreNoclipCollisions()
	end
end)

local speedLabelBtn = makeCycleRow("SPEED", tostring(Config.SpeedValues[Config.SpeedIndex]), function()
	Config.SpeedIndex = (Config.SpeedIndex % #Config.SpeedValues) + 1
	local nextSpeed = Config.SpeedValues[Config.SpeedIndex]
	if Config.SpeedEnabled and LocalPlayer.Character then
		applyMovementStats(LocalPlayer.Character:FindFirstChildOfClass("Humanoid"))
	end
	return nextSpeed
end)

makeToggle("SPEED ON", Config.SpeedEnabled, function(val)
	Config.SpeedEnabled = val
	if LocalPlayer.Character then
		applyMovementStats(LocalPlayer.Character:FindFirstChildOfClass("Humanoid"))
	end
	speedLabelBtn.Text = "SPEED: " .. tostring(Config.SpeedValues[Config.SpeedIndex])
end)

local jumpLabelBtn = makeCycleRow("JUMP", tostring(Config.JumpValues[Config.JumpIndex]), function()
	Config.JumpIndex = (Config.JumpIndex % #Config.JumpValues) + 1
	local nextJump = Config.JumpValues[Config.JumpIndex]
	if Config.JumpEnabled and LocalPlayer.Character then
		applyMovementStats(LocalPlayer.Character:FindFirstChildOfClass("Humanoid"))
	end
	return nextJump
end)

makeToggle("JUMP ON", Config.JumpEnabled, function(val)
	Config.JumpEnabled = val
	if LocalPlayer.Character then
		applyMovementStats(LocalPlayer.Character:FindFirstChildOfClass("Humanoid"))
	end
	jumpLabelBtn.Text = "JUMP: " .. tostring(Config.JumpValues[Config.JumpIndex])
end)

local minimized = false
minimizeBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	bodyFrame.Visible = not minimized
	minimizeBtn.Text = minimized and "+" or "-"
	mainFrame.Size = minimized and UDim2.fromOffset(188, collapsedHeight) or UDim2.fromOffset(188, expandedHeight)
end)

-- Физика движения в Stepped (не конфликтует с камерой в RenderStepped)
RunService.Stepped:Connect(function(_, dt)
	refreshNoclipState()
	if Config.CoinFarmEnabled then
		updateCoinFarm(dt)
	elseif Config.FlyEnabled then
		updateFly(dt)
	end
end)

-- Визуалы и наведение камеры в RenderStepped
local lastEspUpdate = 0
RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	if now - lastEspUpdate >= 0.3 then
		lastEspUpdate = now
		updateESP()
	end

	updateFOVCircle()

	if Config.AimbotEnabled then
		local cam = getCamera()
		local targetPart = getBestTarget()
		if cam and targetPart then
			local currentCFrame = cam.CFrame
			local desiredCFrame = CFrame.lookAt(currentCFrame.Position, targetPart.Position)
			local alpha = math.clamp(Config.AimSmoothness * (dt * 60), 0.05, 1)
			cam.CFrame = currentCFrame:Lerp(desiredCFrame, alpha)
		end
	end
end)
