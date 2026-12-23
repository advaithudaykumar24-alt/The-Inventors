--!strict
-- The loading screen for portal trips: the portal's purple swirl closes over the whole screen, and
-- opens again once the other side is ready. SenzTenBoi asked for it, because the ground is drawn a
-- moment after everything that stands on it, so players landed on nothing.
--
-- Town moves the player once the screen has closed. The screen waits for the ground and everything
-- else to load. Roblox can take a few seconds more to draw the ground, and no script can see when
-- it has, so Land.backup puts a picture of it underneath. PortalPull and PortalSounds wait for
-- the screen (isUp), so nobody misses the landing. Starts the first time that a script requires it.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local UiStyle = require(Shared:WaitForChild("UiStyle"))

local TAG = "PortalSurface"
local TIPS = {
	"Place heroes in your house to earn Yen every second!",
	"The faster you deliver, the better your modifier chance!",
	"A bigger stack pays more, but it slows you down!",
	`Up to {Config.MaxPets} heroes can follow you around!`,
	"Relics make a hero earn more Yen!",
	"Higher levels have better heroes!",
}

-- The swirl: circles inside each other, from the edge to the dark hole in the middle.
local CIRCLES = 16
local HOLE = 0.16 -- size of the smallest circle, as a share of the biggest
local EDGE, BRIGHT, DARK = Color3.fromRGB(58, 22, 122), Color3.fromRGB(158, 74, 246), Color3.fromRGB(15, 6, 34)
local WOBBLE = 0.035 -- how far the circles are from the middle
local TURN, TWIST = 1.7, 0.62 -- radians a second, and from one circle to the next
local CLOSE_TIME, OPEN_TIME = 0.28, 0.4 -- seconds. Town waits a little longer than CLOSE_TIME.

local GONE = 100 -- studs. Only a trip moves the player this far.
local REFUSED = 1.5 -- seconds without an answer. Then the server refused the trip.
local LONGEST_TRIP = 10 -- seconds until the player arrives, at most
local SHORTEST, LONGEST = 1, 8 -- seconds after arriving
local QUIET = 0.8 -- seconds in which hardly anything new may arrive close by
local CLOSE = 90 -- studs
local FAR_TIME = 3 -- seconds in which the far end of the player's own course counts too. It can trickle in for 10.
local COUNT_TIME = 0.25 -- seconds. New parts are counted for this long at a time.
local FEW = 25 -- parts. Fewer than this is hardly anything, such as other players' pets.
local STUCK = 0.25 -- seconds. A frame this long means that the device is still busy.
local RINGS = { 0, 24, 60, 140, 260 } -- studs from the player, where there must be ground or sea
local SPOKES = 8
local ABOVE, BELOW = 90, 260 -- studs that the check for ground looks up and down

local player = Players.LocalPlayer
local random = Random.new()
local isUp = false
local trips = 0

local TravelScreen = {}

-- True from the start of a trip until the screen starts to open.
function TravelScreen.isUp(): boolean
	return isUp
end

local gui = Instance.new("ScreenGui")
gui.Name = "TravelScreen"
gui.DisplayOrder = 1000
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Enabled = false

local shield = Instance.new("Frame") -- nothing behind the screen can be tapped
shield.Name = "Shield"
shield.Size = UDim2.fromScale(1, 1)
shield.BackgroundTransparency = 1
shield.Active = true
shield.Parent = gui

local swirl = Instance.new("Frame")
swirl.Name = "Swirl"
swirl.AnchorPoint = Vector2.new(0.5, 0.5)
swirl.Position = UDim2.fromScale(0.5, 0.5)
swirl.BackgroundTransparency = 1
swirl.Parent = gui
local swirlScale = Instance.new("UIScale")
swirlScale.Scale = 0
swirlScale.Parent = swirl

local circles: { Frame } = {}
for index = 1, CIRCLES do
	local way = (index - 1) / (CIRCLES - 1)
	local size = 1 - (1 - HOLE) * way
	local circle = Instance.new("Frame")
	circle.Name = "Circle"
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.Position = UDim2.fromScale(0.5, 0.5)
	circle.Size = UDim2.fromScale(size, size)
	circle.BorderSizePixel = 0
	-- Brightest a little way in, and every other circle is deeper, so the turning shows.
	local color = if way < 0.45 then EDGE:Lerp(BRIGHT, way / 0.45) else BRIGHT:Lerp(DARK, (way - 0.45) / 0.55)
	circle.BackgroundColor3 = if index % 2 == 0 then color:Lerp(DARK, 0.28) else color
	circle.ZIndex = index
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = circle
	circle.Parent = swirl
	table.insert(circles, circle)
end

local words = Instance.new("CanvasGroup")
words.Name = "Words"
words.Size = UDim2.fromScale(1, 1)
words.BackgroundTransparency = 1
words.GroupTransparency = 1
words.ZIndex = 2 -- in front of the swirl
words.Parent = gui

local function addText(name: string, middle: number, height: number, thickness: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, middle)
	label.Size = UDim2.fromScale(0.86, height)
	label.BackgroundTransparency = 1
	label.TextScaled = true
	UiStyle.text(label, thickness)
	label.Parent = words
	return label
end
local goal = addText("Goal", 0.48, 0.12, 4)
local tip = addText("Tip", 0.86, 0.05, 2.5)

gui.Parent = player:WaitForChild("PlayerGui")

local function turnSwirl(time: number)
	for index, circle in circles do
		local angle = time * TURN + index * TWIST
		local reach = WOBBLE * math.min((index - 1) / 4, 1) -- the outside stays where it is
		circle.Position = UDim2.fromScale(0.5 + math.cos(angle) * reach, 0.5 + math.sin(angle) * reach)
	end
end

-- The gui doesn't know its size until the first time it is on, and a phone can be turned.
local function fitSwirl()
	local camera = Workspace.CurrentCamera
	local screen = math.max(gui.AbsoluteSize.Magnitude, if camera then camera.ViewportSize.Magnitude else 0)
	swirl.Size = UDim2.fromOffset(screen * 1.12, screen * 1.12) -- from corner to corner, and a bit
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitSwirl)

-- The players' own controls, so nobody walks off an edge that they can't see.
local function setControls(isOn: boolean)
	local contexts = player:FindFirstChild("InputContexts")
	local context = contexts and contexts:FindFirstChild("CharacterContext")
	if context and context:IsA("InputContext") then
		context.Enabled = isOn
	end
end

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
-- Other players' islands aren't waited for.
local function waitUntilLoaded()
	local start = os.clock()
	local new, countedAt, quietSince = 0, start, start
	local root = getRoot()
	local middle = if root then root.Position else Vector3.zero
	local island = player:GetAttribute("Island") -- the name of its folder
	local link = Workspace.DescendantAdded:Connect(function(item)
		if item:IsA("BasePart") then
			local isOwn = os.clock() - start < FAR_TIME - QUIET and type(island) == "string" and item:FindFirstAncestor(island) ~= nil
			if isOwn or (item.Position - middle).Magnitude < CLOSE then
				new += 1
			end
		end
	end)
	while os.clock() - start < LONGEST do
		local delta = RunService.Heartbeat:Wait()
		local now = os.clock()
		if new >= FEW or delta > STUCK then
			new, countedAt, quietSince = 0, now, now
		elseif now - countedAt > COUNT_TIME then
			new, countedAt = 0, now
		end
		if now - start > SHORTEST and now - quietSince > QUIET then
			if hasPortal(middle) and hasGround(middle) then
				break
			end
		end
	end
	link:Disconnect()
end

-- Waits for the server to move the player. False if it refused the trip.
local function waitForTrip(from: Vector3): boolean
	local start = os.clock()
	while os.clock() - start < LONGEST_TRIP do
		RunService.Heartbeat:Wait()
		local root = getRoot()
		if root and (root.Position - from).Magnitude > GONE then
			return true
		end
		if os.clock() - start > REFUSED and not player:GetAttribute("Travelling") then
			return false
		end
	end
	return false
end

local function travel(from: Vector3)
	trips += 1
	local trip = trips
	isUp = true
	setControls(false)
	goal.Text = if player:GetAttribute("InTown") then "Going to your island..." else "Going to Town..."
	tip.Text = TIPS[random:NextInteger(1, #TIPS)]
	local isCalm = GuiService.ReducedMotionEnabled
	turnSwirl(0)
	gui.Enabled = true
	fitSwirl()
	local turning = RunService.RenderStepped:Connect(function()
		if not isCalm then
			turnSwirl(os.clock() % 1000)
		end
	end)
	swirlScale.Scale = if isCalm then 1 else 0
	TweenService:Create(swirlScale, TweenInfo.new(CLOSE_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 1 }):Play()
	TweenService:Create(words, TweenInfo.new(0.2, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, CLOSE_TIME * 0.6), { GroupTransparency = 0 }):Play()

	-- Whatever goes wrong, the screen has to open again.
	local success, problem = pcall(function()
		if waitForTrip(from) then
			waitUntilLoaded()
		end
	end)
	if not success then
		warn(`TravelScreen: {problem}`)
	end

	setControls(true)
	isUp = false
	TweenService:Create(words, TweenInfo.new(0.12), { GroupTransparency = 1 }):Play()
	local opening = TweenService:Create(swirlScale, TweenInfo.new(if isCalm then 0.01 else OPEN_TIME, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = 0 })
	opening:Play()
	opening.Completed:Wait()
	turning:Disconnect()
	if trip == trips then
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
