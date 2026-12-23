--!strict
-- A full loading screen for portal trips, like the one Roblox shows between two games: the game's
-- picture, its name, who made it, and a turning circle. SenzTenBoi asked for that look, so this is
-- the one screen that isn't cartoony.
--
-- It opens when a trip starts, and goes away once the ground and everything else on the other side
-- has loaded. PortalPull and PortalSounds wait for it, so nobody misses the landing.
-- Starts by itself the first time that a script requires it.

local CollectionService = game:GetService("CollectionService")
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local HeroCards = require(script.Parent:WaitForChild("HeroCards"))

local TAG = "PortalSurface"
local SPARE_HERO = "RookieNinja" -- the picture in a test place, which has no icon
local BACK = Color3.fromRGB(17, 18, 22)
local GREY = Color3.fromRGB(190, 192, 198)
local ICON = 0.34 -- of the screen's height
local FADE_IN, FADE_OUT = 0.15, 0.4 -- seconds
local SPIN = 300 -- degrees a second

local GONE = 100 -- studs. Only a trip moves the player this far.
local REFUSED = 2.5 -- seconds without moving. Then the server refused the trip.
local SHORTEST, LONGEST = 1.3, 12 -- seconds after arriving
local QUIET = 0.5 -- seconds in which hardly anything new may arrive
local FEW = 25 -- parts. Fewer than this is hardly anything, such as other players' pets.
local SMOOTH = 1 / 25 -- seconds. Slower frames mean that the device is still busy.
local RINGS = { 0, 24, 60, 140, 260 } -- studs from the player, where there must be ground or sea
local SPOKES = 8
local ABOVE, BELOW = 90, 260 -- studs that the check for ground looks up and down

local player = Players.LocalPlayer
local isUp = false

local TravelScreen = {}

-- True until the screen starts to fade away.
function TravelScreen.isUp(): boolean
	return isUp
end

local gui = Instance.new("ScreenGui")
gui.Name = "TravelScreen"
gui.DisplayOrder = 1000
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ResetOnSpawn = false
gui.Enabled = false

local group = Instance.new("CanvasGroup")
group.Size = UDim2.fromScale(1, 1)
group.BackgroundColor3 = BACK
group.BorderSizePixel = 0
group.GroupTransparency = 1
group.Active = true -- nothing behind it can be tapped
group.Parent = gui

local hasIcon = game.GameId > 0
local icon = `rbxthumb://type=GameIcon&id={game.GameId}&w=512&h=512`

-- Far too big and nearly dark, so only its colours show.
local backdrop = Instance.new("ImageLabel")
backdrop.Name = "Backdrop"
backdrop.AnchorPoint = Vector2.new(0.5, 0.5)
backdrop.Position = UDim2.fromScale(0.5, 0.5)
backdrop.Size = UDim2.fromScale(1.3, 1.3)
backdrop.ScaleType = Enum.ScaleType.Crop
backdrop.BackgroundTransparency = 1
backdrop.ImageTransparency = 0.86
backdrop.Image = if hasIcon then icon else ""
backdrop.Parent = group

local column = Instance.new("Frame")
column.Name = "Column"
column.AnchorPoint = Vector2.new(0.5, 0.5)
column.Position = UDim2.fromScale(0.5, 0.46)
column.Size = UDim2.fromScale(0.9, 0.7)
column.BackgroundTransparency = 1
column.Parent = group
local list = Instance.new("UIListLayout")
list.HorizontalAlignment = Enum.HorizontalAlignment.Center
list.VerticalAlignment = Enum.VerticalAlignment.Center
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Padding = UDim.new(0.025, 0)
list.Parent = column

local picture = Instance.new("ImageLabel")
picture.Name = "GameIcon"
picture.Size = UDim2.fromScale(ICON / 0.7, ICON / 0.7)
picture.SizeConstraint = Enum.SizeConstraint.RelativeYY
picture.BackgroundColor3 = Color3.fromRGB(96, 70, 170)
picture.BorderSizePixel = 0
picture.Image = if hasIcon then icon else ""
picture.LayoutOrder = 1
picture.Parent = column
local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0.09, 0)
corner.Parent = picture

local function addText(name: string, order: number, height: number, weight: Enum.FontWeight, color: Color3): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = UDim2.fromScale(1, height / 0.7)
	label.BackgroundTransparency = 1
	label.FontFace = Font.new("rbxasset://fonts/families/BuilderSans.json", weight)
	label.TextColor3 = color
	label.TextScaled = true
	label.LayoutOrder = order
	label.Parent = column
	return label
end
local title = addText("GameName", 2, 0.075, Enum.FontWeight.Bold, Color3.new(1, 1, 1))
title.Text = Config.GameName
local maker = addText("Creator", 3, 0.042, Enum.FontWeight.Medium, GREY)
maker.Text = "By our team" -- until Roblox says who

local circle = Instance.new("ImageLabel")
circle.Name = "Loading"
circle.AnchorPoint = Vector2.new(1, 1)
circle.Position = UDim2.fromScale(0.96, 0.93)
circle.Size = UDim2.fromScale(0.09, 0.09)
circle.SizeConstraint = Enum.SizeConstraint.RelativeYY
circle.BackgroundTransparency = 1
circle.Image = "rbxasset://textures/loading/loadingCircle.png"
circle.Parent = group
local place = addText("Goal", 4, 0.036, Enum.FontWeight.Medium, GREY)
place.AnchorPoint = Vector2.new(1, 1)
place.Position = UDim2.new(0.945, 0, 0.905, 0)
place.Size = UDim2.fromScale(0.5, 0.04)
place.TextXAlignment = Enum.TextXAlignment.Right
place.Parent = group

gui.Parent = player:WaitForChild("PlayerGui")
if not hasIcon then
	HeroCards.createPicture(picture, SPARE_HERO, nil, UDim2.fromScale(1, 1), UDim2.new())
end

task.spawn(function()
	if game.PlaceId == 0 then
		return
	end
	local success, info = pcall(function()
		return MarketplaceService:GetProductInfoAsync(game.PlaceId)
	end)
	if success and info then
		title.Text = info.Name or title.Text
		if info.Creator and info.Creator.Name then
			maker.Text = `By {info.Creator.Name}`
		end
	end
end)

local function getRoot(): BasePart?
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Whether there is ground or sea everywhere around a place.
local onlyTerrain = RaycastParams.new()
onlyTerrain.FilterType = Enum.RaycastFilterType.Include
onlyTerrain.FilterDescendantsInstances = { Workspace.Terrain }
onlyTerrain.IgnoreWater = false
local function hasGround(middle: Vector3): boolean
	for _, reach in RINGS do
		for spoke = 1, if reach == 0 then 1 else SPOKES do
			local angle = spoke / SPOKES * 2 * math.pi
			local from = middle + Vector3.new(math.cos(angle) * reach, ABOVE, math.sin(angle) * reach)
			if not Workspace:Raycast(from, Vector3.new(0, -ABOVE - BELOW, 0), onlyTerrain) then
				return false
			end
		end
	end
	return true
end

local function hasPortal(middle: Vector3): boolean
	for _, marker in CollectionService:GetTagged(TAG) do
		if marker:IsA("BasePart") and marker:IsDescendantOf(Workspace) and (marker.Position - middle).Magnitude < GONE then
			return true
		end
	end
	return false
end

-- Waits until everything around the player is there. Gives up after LONGEST, so nobody gets stuck.
local function waitUntilLoaded()
	local start = os.clock()
	local new, quietSince, slowest = 0, start, 0
	local link = Workspace.DescendantAdded:Connect(function(item)
		if item:IsA("BasePart") then
			new += 1
		end
	end)
	while os.clock() - start < LONGEST do
		local delta = RunService.Heartbeat:Wait()
		local now = os.clock()
		slowest = math.max(slowest, delta)
		if new >= FEW or slowest > SMOOTH then
			new, quietSince, slowest = 0, now, 0
		end
		local root = getRoot()
		if now - start > SHORTEST and now - quietSince > QUIET then
			if root and hasPortal(root.Position) and hasGround(root.Position) then
				break
			end
			new, quietSince, slowest = 0, now, 0
		end
	end
	link:Disconnect()
end

local function fade(goal: number, duration: number): Tween
	local tween = TweenService:Create(group, TweenInfo.new(duration), { GroupTransparency = goal })
	tween:Play()
	return tween
end

local function travel(from: Vector3)
	isUp = true
	gui.Enabled = true
	place.Text = if player:GetAttribute("InTown") then "Going to your island" else "Going to town"
	fade(0, FADE_IN)
	local turning = RunService.RenderStepped:Connect(function(delta)
		circle.Rotation = (circle.Rotation + SPIN * delta) % 360
	end)

	local start = os.clock()
	local arrived = false
	while not arrived and os.clock() - start < REFUSED do
		RunService.Heartbeat:Wait()
		local root = getRoot()
		arrived = root ~= nil and (root.Position - from).Magnitude > GONE
	end
	if arrived then
		waitUntilLoaded()
	end

	isUp = false
	fade(1, FADE_OUT).Completed:Wait()
	turning:Disconnect()
	if not isUp then
		gui.Enabled = false
	end
end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local marker = prompt:FindFirstAncestorWhichIsA("BasePart")
	local root = getRoot()
	-- The server refuses the trip while the player carries fighters.
	if not isUp and root and marker and marker:HasTag(TAG) and not player:GetAttribute("Carrying") then
		travel(root.Position)
	end
end)

return TravelScreen
