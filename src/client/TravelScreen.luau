--!strict
-- The loading screen for portal trips. It covers the whole screen while the other side loads.
-- SenzTenBoi asked for it, because the ground is drawn a moment after everything that stands on it,
-- so players landed on nothing. TravelLook has what it looks like.
--
-- Town moves the player once the screen is covered. The screen waits for the ground and everything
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
local TravelLook = require(script.Parent:WaitForChild("TravelLook"))

local TAG = "PortalSurface"
local FADE_IN, FADE_OUT = 0.25, 0.4 -- seconds. Town waits a little longer than FADE_IN.
local TOWN, TOWN_PLACE = "Town", "Festival Plaza"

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
local isUp = false
local trips = 0

local TravelScreen = {}

-- True from the start of a trip until the screen starts to fade away.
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

local look = TravelLook.create(gui)
gui.Parent = player:WaitForChild("PlayerGui")
TravelLook.keepLogo(gui.Parent :: Instance)

local function fade(goal: number, duration: number): Tween
	local tween = TweenService:Create(look.Group, TweenInfo.new(duration, Enum.EasingStyle.Linear), { GroupTransparency = goal })
	tween:Play()
	return tween
end

-- The world of the level that waits at home.
local function getHomeWorld(): string
	local level = player:GetAttribute("PlayLevel")
	local entry = if type(level) == "number" then Config.Levels[level] else nil
	return if entry then entry.World else ""
end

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
	if player:GetAttribute("InTown") then
		look.SetGoal("Your Island", getHomeWorld())
	else
		look.SetGoal(TOWN, TOWN_PLACE)
	end
	local start = os.clock()
	local isCalm = GuiService.ReducedMotionEnabled
	look.Animate(0)
	gui.Enabled = true
	local moving = RunService.RenderStepped:Connect(function()
		look.Animate(if isCalm then 0 else os.clock() - start)
	end)
	fade(0, FADE_IN)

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
	fade(1, FADE_OUT).Completed:Wait()
	moving:Disconnect()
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
