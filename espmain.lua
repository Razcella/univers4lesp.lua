-- Services
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

--------------------------------------------------
-- SETTINGS
--------------------------------------------------
local VISIBLE_COLOR = Color3.fromRGB(0, 255, 0)
local HIDDEN_COLOR = Color3.fromRGB(255, 0, 0)

local BASE_FILL_TRANSPARENCY = 0.75
local BASE_OUTLINE_TRANSPARENCY = 0.4

local TOGGLE_KEY = Enum.KeyCode.Z

-- Update rates (optimized)
local VISIBILITY_CHECK_RATE = 0.2 -- seconds (5x/sec)
local UPDATE_RATE = 1 / 15        -- 15 FPS

--------------------------------------------------
-- State
--------------------------------------------------
local espEnabled = true
local highlights = {}
local nameTags = {}
local visibilityCache = {}
local lastVisibilityCheck = 0
local lastUpdate = 0

--------------------------------------------------
-- Create Highlight
--------------------------------------------------
local function createHighlight(character)
	if highlights[character] then return end

	local h = Instance.new("Highlight")
	h.Adornee = character
	h.OutlineColor = Color3.new(0, 0, 0)
	h.Parent = character

	highlights[character] = h
end

--------------------------------------------------
-- Create NameTag (Username + Distance)
--------------------------------------------------
local function createNameTag(player, character)
	if nameTags[character] then return end

	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end

	local gui = Instance.new("BillboardGui")
	gui.Name = "ESP_NameTag"
	gui.Adornee = hrp
	gui.Size = UDim2.new(0, 110, 0, 30)
	gui.StudsOffset = Vector3.new(0, 2.8, 0)
	gui.AlwaysOnTop = true
	gui.Parent = character

	-- Username
	local nameLabel = Instance.new("TextLabel")
	nameLabel.Name = "Name"
	nameLabel.Size = UDim2.new(1, 0, 0.5, 0)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = player.Name
	nameLabel.TextScaled = true
	nameLabel.Font = Enum.Font.SourceSansBold
	nameLabel.TextColor3 = Color3.new(1, 1, 1)
	nameLabel.TextTransparency = 0.35
	nameLabel.TextStrokeTransparency = 0.8
	nameLabel.Parent = gui

	-- Distance
	local distLabel = Instance.new("TextLabel")
	distLabel.Name = "Distance"
	distLabel.Position = UDim2.new(0, 0, 0.5, 0)
	distLabel.Size = UDim2.new(1, 0, 0.5, 0)
	distLabel.BackgroundTransparency = 1
	distLabel.Text = "0 studs"
	distLabel.TextScaled = true
	distLabel.Font = Enum.Font.SourceSans
	distLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
	distLabel.TextTransparency = 0.45
	distLabel.TextStrokeTransparency = 0.9
	distLabel.Parent = gui

	nameTags[character] = gui
end

--------------------------------------------------
-- Clear ESP
--------------------------------------------------
local function clearESP()
	for _, v in pairs(highlights) do v:Destroy() end
	for _, v in pairs(nameTags) do v:Destroy() end
	table.clear(highlights)
	table.clear(nameTags)
	table.clear(visibilityCache)
end

--------------------------------------------------
-- Visibility Check (Throttled)
--------------------------------------------------
local function checkVisibility(character)
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end

	local origin = Camera.CFrame.Position
	local direction = hrp.Position - origin

	local params = RaycastParams.new()
	params.FilterDescendantsInstances = {LocalPlayer.Character, character}
	params.FilterType = Enum.RaycastFilterType.Blacklist

	local result = Workspace:Raycast(origin, direction, params)
	return not result or result.Instance:IsDescendantOf(character)
end

--------------------------------------------------
-- Toggle ESP
--------------------------------------------------
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.KeyCode == TOGGLE_KEY then
		espEnabled = not espEnabled
		if not espEnabled then
			clearESP()
		end
	end
end)

--------------------------------------------------
-- Update Loop (Optimized)
--------------------------------------------------
RunService.RenderStepped:Connect(function(dt)
	if not espEnabled then return end

	lastUpdate += dt
	lastVisibilityCheck += dt

	if lastUpdate < UPDATE_RATE then return end
	lastUpdate = 0

	local camPos = Camera.CFrame.Position
	local doVisibilityCheck = false

	if lastVisibilityCheck >= VISIBILITY_CHECK_RATE then
		lastVisibilityCheck = 0
		doVisibilityCheck = true
	end

	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer and player.Character then
			local char = player.Character
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if not hrp then continue end

			createHighlight(char)
			createNameTag(player, char)

			if doVisibilityCheck then
				visibilityCache[char] = checkVisibility(char)
			end

			local visible = visibilityCache[char]
			local distance = math.floor((camPos - hrp.Position).Magnitude)

			local h = highlights[char]
			local tag = nameTags[char]

			if h then
				h.FillColor = visible and VISIBLE_COLOR or HIDDEN_COLOR
				h.FillTransparency = BASE_FILL_TRANSPARENCY
				h.OutlineTransparency = BASE_OUTLINE_TRANSPARENCY
			end

			if tag then
				local nameLabel = tag:FindFirstChild("Name")
				local distLabel = tag:FindFirstChild("Distance")

				if nameLabel then
					nameLabel.TextTransparency = 0.35
				end

				if distLabel then
					distLabel.Text = distance .. " studs"
					distLabel.TextTransparency = 0.45
				end
			end
		end
	end
end)
