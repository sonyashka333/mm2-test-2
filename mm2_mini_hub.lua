-- MM2 Minimal ESP + Camera Aimbot (PC / Mobile / Tablet)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Camera = workspace.CurrentCamera

local LocalPlayer = Players.LocalPlayer

-- Настройки
local Config = {
	ESPEnabled = true,
	AimbotEnabled = false,
	AimSmoothness = 0.18, -- 0.05 (плавно) .. 1 (резко)
	AimFOV = 160,         -- радиус захвата в пикселях от центра экрана
	TargetRole = "All"    -- "All", "Murderer", "Sheriff"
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

-- Управление ESP (Highlight)
local highlights = {}

local function clearESP()
	for plr, hl in pairs(highlights) do
		if hl then hl:Destroy() end
		highlights[plr] = nil
	end
end

local function updateESP()
	if not Config.ESPEnabled then
		clearESP()
		return
	end

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and plr.Character then
			local char = plr.Character
			local hum = char:FindFirstChildOfClass("Humanoid")
			local root = char:FindFirstChild("HumanoidRootPart")

			if hum and hum.Health > 0 and root then
				local role = getPlayerRole(plr)
				local color = RoleColors[role] or RoleColors.Unknown

				local hl = highlights[plr]
				if not hl or hl.Parent ~= char then
					if hl then hl:Destroy() end
					hl = Instance.new("Highlight")
					hl.Name = "MM2_MiniESP"
					hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					hl.FillTransparency = 0.65
					hl.OutlineTransparency = 0.1
					hl.Parent = char
					highlights[plr] = hl
				end

				hl.FillColor = color
				hl.OutlineColor = color
			elseif highlights[plr] then
				highlights[plr]:Destroy()
				highlights[plr] = nil
			end
		elseif highlights[plr] then
			highlights[plr]:Destroy()
			highlights[plr] = nil
		end
	end
end

Players.PlayerRemoving:Connect(function(plr)
	if highlights[plr] then
		highlights[plr]:Destroy()
		highlights[plr] = nil
	end
end)

-- Поиск лучшей цели для Aimbot
local function getBestTarget()
	local viewportSize = Camera.ViewportSize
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
					local screenPos, onScreen = Camera:WorldToViewportPoint(targetPart.Position)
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

-- Минималистичный GUI (ПК / Телефон / Планшет)
local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local oldGui = playerGui:FindFirstChild("MM2_MiniHub")
if oldGui then oldGui:Destroy() end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "MM2_MiniHub"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Name = "Main"
mainFrame.Size = UDim2.fromOffset(176, 118)
mainFrame.Position = UDim2.new(0, 14, 0.35, 0)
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
titleLabel.Text = "MM2 MINI"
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
layout.Padding = UDim.new(0, 6)
layout.FillDirection = Enum.FillDirection.Vertical
layout.Parent = bodyFrame

local function makeToggle(textPrefix, initialState, onToggle)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 24)
	btn.BorderSizePixel = 0
	btn.TextSize = 12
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

makeToggle("ESP", Config.ESPEnabled, function(val)
	Config.ESPEnabled = val
	updateESP()
end)

makeToggle("AIMBOT", Config.AimbotEnabled, function(val)
	Config.AimbotEnabled = val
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

local minimized = false
minimizeBtn.MouseButton1Click:Connect(function()
	minimized = not minimized
	bodyFrame.Visible = not minimized
	minimizeBtn.Text = minimized and "+" or "-"
	mainFrame.Size = minimized and UDim2.fromOffset(176, 30) or UDim2.fromOffset(176, 118)
end)

-- Основной цикл обновления ESP и наведения камеры
local lastEspUpdate = 0
RunService.RenderStepped:Connect(function(dt)
	local now = os.clock()
	if now - lastEspUpdate >= 0.25 then
		lastEspUpdate = now
		updateESP()
	end

	if Config.AimbotEnabled then
		local targetPart = getBestTarget()
		if targetPart then
			local currentCFrame = Camera.CFrame
			local desiredCFrame = CFrame.lookAt(currentCFrame.Position, targetPart.Position)
			local alpha = math.clamp(Config.AimSmoothness * (dt * 60), 0.05, 1)
			Camera.CFrame = currentCFrame:Lerp(desiredCFrame, alpha)
		end
	end
end)
