--!strict
-- The loading screen, for portal trips and for joining. It covers the whole screen while the world
-- loads. SenzTenBoi asked for it, because the ground is drawn a moment after everything that stands
-- on it, so players landed on nothing. ReplicatedFirst.Loading has what it looks like.
--
-- When someone joins, BootScreen already shows it before this script arrives.
--
-- On a trip, Town moves the player once the screen is covered. The screen waits for the ground and
-- everything else to load. Roblox takes a few seconds more to draw the ground. No script can see
-- when it has, but the graphics memory of the ground grows until then, so the screen waits for that
-- to stop. If that ever isn't enough, Land.backup has a picture of the ground underneath. PortalPull
-- and PortalSounds wait for the screen (isUp), so nobody misses the landing. Starts the first time
-- that a script requires it.
--
-- Trips to a race and back start with Shared.Race.RaceEvent instead of a portal. The race waits until
-- everyone's screen is open, so this script tells the server (RaceReady).

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local TravelLook = require(ReplicatedFirst:WaitForChild("Loading"):WaitForChild("TravelLook"))

local TAG = "PortalSurface"
local FADE_IN, FADE_OUT = 0.25, 0.4 -- seconds. Town waits a little longer than FADE_IN.
local TRAVELLING = "Teleporting to..."
local TOWN, TOWN_PLACE = "Town", "Festival Plaza"

local GONE = 100 -- studs. Only a trip moves the player this far.
local REFUSED = 1.5 -- seconds without an answer. Then the server refused the trip.
local LONGEST_TRIP = 10 -- seconds until the player arrives, at most
-- Seconds after arriving, at least and at most. Drawing the ground takes this long (SenzTenBoi's
-- request). In town it goes on for much longer, for mountains far away, so that isn't waited for.
local HOME_TIME, HOME_LONGEST = 5, 10
local TOWN_TIME, TOWN_LONGEST = 4, 6
local BLIND_TIME = 7 -- HOME_TIME, on a device that doesn't tell how much memory it uses
local DRAWN = 2.5 -- seconds in which the memory of the ground may not grow. It grows in bursts, with breaks of up to 2.
local GROWTH = 1 -- megabytes. Less than this isn't new ground.
local RACE_TIME, RACE_LONGEST = 2, 9 -- seconds after arriving at a race track, at least and at most
local LONGEST_JOIN = 25 -- seconds until the character and the save are there, at most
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
local screen = TravelLook.getScreen()
local isUp = screen.IsBooting

local TravelScreen = {}

-- True from joining, or from the start of a trip, until the screen starts to fade away.
function TravelScreen.isUp(): boolean
	return isUp
end

-- The world and stage that wait at home.
local function getHomeWorld(): string
	local level = player:GetAttribute("PlayLevel")
	local entry = if type(level) == "number" then Config.Levels[level] else nil
	return if entry then `{entry.World}, Stage {player:GetAttribute("PlayStage") or 1}` else ""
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

-- In megabytes. 0 if the device doesn't tell.
local function getGroundMemory(): number
	return Stats:GetMemoryUsageMbForTag(Enum.DeveloperMemoryTag.GraphicsTerrain)
end

-- Waits until everything around the player is there and drawn. It always ends, so nobody gets stuck.
-- Other players' islands aren't waited for.
local function waitUntilLoaded(isHome: boolean)
	local shortest = if not isHome then TOWN_TIME elseif getGroundMemory() > 0 then HOME_TIME else BLIND_TIME
	local longest = if isHome then HOME_LONGEST else TOWN_LONGEST
	local start = os.clock()
	local new, countedAt, quietSince = 0, start, start
	local least, drawnSince = math.huge, start -- the memory of the ground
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
	while os.clock() - start < longest do
		local delta = RunService.Heartbeat:Wait()
		local now = os.clock()
		if new >= FEW or delta > STUCK then
			new, countedAt, quietSince = 0, now, now
		elseif now - countedAt > COUNT_TIME then
			new, countedAt = 0, now
		end
		local memory = getGroundMemory()
		if memory > least + GROWTH then
			least, drawnSince = memory, now
		end
		least = math.min(least, memory) -- it shrinks when the place that the player left is taken away
		if now - start > shortest and now - quietSince > QUIET and now - drawnSince > DRAWN then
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

-- Runs something behind the screen, then opens it. Whatever goes wrong, it has to open again.
local function openAfter(wait: () -> ())
	local success, problem = pcall(wait)
	if not success then
		warn(`TravelScreen: {problem}`)
	end
	setControls(true)
	isUp = false
	screen.IsBooting = false
	screen.Hide(FADE_OUT)
end

-- Waits until the track and what stands around it are there (RaceScenes).
local function waitForTrack()
	local start = os.clock()
	local races = Workspace:FindFirstChild("Race")
	while os.clock() - start < RACE_LONGEST do
		RunService.Heartbeat:Wait()
		local track = races and races:FindFirstChild("Track")
		local scene = Workspace:FindFirstChild("RaceScene1")
		if track and scene and scene:GetAttribute("IsDone") and os.clock() - start > RACE_TIME then
			break
		end
	end
end

-- To a race track, or back to town.
local function travelToRace(kind: string, name: string)
	local root = getRoot()
	while isUp do -- never two trips at once
		RunService.Heartbeat:Wait()
	end
	isUp = true
	setControls(false)
	screen.Show(if kind == "Race" then "Get ready to race!" else TRAVELLING, if kind == "Race" then name else TOWN, if kind == "Race" then "Race" else name, FADE_IN)
	local from = if root then root.Position else Vector3.zero
	openAfter(function()
		if waitForTrip(from) then
			if kind == "Race" then
				waitForTrack()
			else
				waitUntilLoaded(false)
			end
		end
	end)
	if kind == "Race" then
		(Shared:WaitForChild("Request") :: RemoteEvent):FireServer("RaceReady")
	end
end

local function travel(from: Vector3)
	isUp = true
	setControls(false)
	local isGoingHome = player:GetAttribute("InTown") == true
	if isGoingHome then
		screen.Show(TRAVELLING, "Your Island", getHomeWorld(), FADE_IN)
	else
		screen.Show(TRAVELLING, TOWN, TOWN_PLACE, FADE_IN)
	end
	openAfter(function()
		if waitForTrip(from) then
			waitUntilLoaded(isGoingHome)
		end
	end)
end

-- BootScreen shows the screen. It opens once the character and the save are there, and the town
-- around them.
local function join()
	openAfter(function()
		local start = os.clock()
		while os.clock() - start < LONGEST_JOIN and not (getRoot() and player:GetAttribute("Yen") ~= nil) do
			RunService.Heartbeat:Wait()
		end
		setControls(false)
		waitUntilLoaded(false)
	end)
end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local marker = prompt:FindFirstAncestorWhichIsA("BasePart")
	local root = getRoot()
	-- The server refuses the trip while the player carries fighters.
	if not isUp and root and marker and marker:HasTag(TAG) and not player:GetAttribute("Carrying") then
		travel(root.Position)
	end
end)

local raceEvent = Shared:WaitForChild("Race"):WaitForChild("RaceEvent") :: RemoteEvent
raceEvent.OnClientEvent:Connect(function(message: string, kind: string, name: string)
	if message == "Travel" then
		travelToRace(kind, name)
	end
end)

if isUp then
	task.spawn(join)
end

return TravelScreen
