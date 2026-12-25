--!strict
-- The shared festival island, with the upgrade shop and the relic crate shop, and the portals
-- that take players there and back. The shops' screens open on the player's device.
--
-- The town is so far away that devices don't load it until someone travels there, so it can't
-- be seen from the players' own islands. The other end starts to load when a player comes near a
-- portal. They travel once it is there, while Client/TravelScreen covers their screen.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Brush = require(script.Parent.Decorations.Brush)
local HouseService = require(script.Parent.HouseService)
local IslandService = require(script.Parent.IslandService)
local CafeService = require(script.Parent.CafeService)
local MapBuilder = require(script.Parent.MapBuilder)
local Cafe = require(script.Cafe)
local GrandPortal = require(script.GrandPortal)
local Ground = require(script.Ground)
local IslandPortal = require(script.IslandPortal)
local Mountains = require(script.Mountains)
local Ruins = require(script.Ruins)
local RaceGate = require(script.RaceGate)
local Scenery = require(script.Scenery)
local Stalls = require(script.Stalls)

local notify = ReplicatedStorage.Shared:WaitForChild("Notify") :: RemoteEvent

local TOWN_Z = 6000 -- far past Workspace.StreamingTargetRadius from every island
local TOWN_RADIUS = 1000 -- anyone this close to the middle is in town
local RESCUE_DEPTH = 9 -- studs below the ground. CarryService sends players home at Config.FallHeight.
local PRELOAD_COOLDOWN = 1
-- Studs. The other end starts to load when a player walks this close, once each time, because devices
-- soon drop it again. Less than from the portal to where players arrive.
local NEAR_HOME_PORTAL, NEAR_TOWN_PORTAL = 19, 27
local SCREEN_TIME = 0.4 -- seconds for Client/TravelScreen to cover the screen
local LONGEST_LOAD = 5 -- seconds. Then the player travels anyway, so nobody gets stuck.
local PORTAL_OFFSET = Vector3.new(-22, 0, -4) -- from an island's spawn
local PORTAL_HOLD = 1.2 -- seconds to hold the prompt
local LAYOUT_SEED = 7 -- change this to move the trees and flowers around
local TELEPORT_COOLDOWN = 1
local PORTAL_BACK = 47 -- studs from the middle of the plaza to the middle of the great portal
local SPAWN_BACK = 15 -- studs from the middle of the plaza, towards the portal
local ARRIVE_BACK = 18 -- the same. Any closer to the portal, and it blocks the camera.
local TELEPORT_REACH = 18 -- studs from the portal, with room for lag

local Town = {}

local lastTeleport: { [Player]: number } = {}
local lastPreload: { [Player]: number } = {}
local travelling: { [Player]: boolean } = {}
local arrivals: { [MapBuilder.Plot]: CFrame } = {}

local function addPrompt(parent: BasePart, offset: Vector3, action: string, object: string): ProximityPrompt
	local point = Instance.new("Attachment")
	point.Name = "PromptPoint"
	point.Position = offset
	point.Parent = parent
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = action
	prompt.ObjectText = object
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = point
	return prompt
end

-- Loads a place far away while Client/TravelScreen covers the screen, then runs move. isAllowed is asked
-- before and after, because a lot can happen in that time. Returns whether the player moved.
function Town.travel(player: Player, place: Vector3, isAllowed: () -> boolean, move: (character: Model, root: BasePart) -> ()): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if travelling[player] or not character or not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 or not isAllowed() then
		return false
	end
	local start = os.clock()
	travelling[player] = true
	player:SetAttribute("Travelling", true) -- Client/TravelScreen waits as long as this is set
	local isLoaded = false
	task.spawn(function()
		pcall(function()
			player:RequestStreamAroundAsync(place, LONGEST_LOAD)
		end)
		isLoaded = true
	end)
	repeat
		task.wait()
		local waited = os.clock() - start
	until (isLoaded and waited > SCREEN_TIME) or waited > LONGEST_LOAD
	travelling[player] = nil
	player:SetAttribute("Travelling", nil)
	if not player.Parent or player.Character ~= character or humanoid.Health <= 0 or not isAllowed() then
		return false
	end
	lastTeleport[player] = os.clock()
	move(character, root)
	root.AssemblyLinearVelocity = Vector3.zero
	return true
end

-- Through a portal. home is their own island's spawn, for trips without a goal.
local function teleport(player: Player, prompt: ProximityPrompt, goal: CFrame?, home: Vector3?)
	local now = os.clock()
	if travelling[player] or now - (lastTeleport[player] or 0) < TELEPORT_COOLDOWN then
		return
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local point = prompt.Parent :: Attachment
	if not character or not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return
	end
	if (root.Position - point.WorldPosition).Magnitude > TELEPORT_REACH then
		return
	end
	if player:GetAttribute("Carrying") then
		notify:FireClient(player, "Fail", "Deliver your fighters first!")
		return
	end
	local function isAllowed(): boolean
		return not player:GetAttribute("Carrying")
	end
	local function move(moved: Model)
		if goal then
			moved:PivotTo(goal)
		else
			IslandService.sendHome(player)
		end
	end
	local place = if goal then goal.Position else home
	if place then
		Town.travel(player, place, isAllowed, move)
	else
		lastTeleport[player] = now
		move(character)
	end
end

-- Where a player arrives in town. Everyone has their own place, so nobody lands on someone else.
function Town.getArrival(player: Player): CFrame?
	local plot = HouseService.getPlot(player)
	return if plot then arrivals[plot] else nil
end

-- Loads the other end when a player comes near a portal, and when they start to hold its prompt,
-- so the trip is short.
local function preload(player: Player, position: Vector3)
	local now = os.clock()
	if now - (lastPreload[player] or 0) >= PRELOAD_COOLDOWN then
		lastPreload[player] = now
		task.spawn(function()
			pcall(function()
				player:RequestStreamAroundAsync(position)
			end)
		end)
	end
end

-- Returns where players join.
function Town.start(map: MapBuilder.Map): SpawnLocation
	local ground = map.Plots[1].Spawn.Position.Y - map.Plots[1].Spawn.Size.Y / 2
	-- Faces the way players look when they arrive.
	local center = CFrame.new(0, ground, TOWN_Z) * CFrame.Angles(0, math.pi, 0)

	local town = Instance.new("Model")
	town.Name = "Town"
	local random = Random.new(LAYOUT_SEED)
	Ground.build(town, center, random)
	Scenery.build(town, center, random)
	Mountains.build(town, center)
	Ruins.build(town, center)

	-- Both shops face the arrival spot.
	local floor = center * CFrame.new(0, Ground.getHeight(0, 0), 0)
	town:SetAttribute("Middle", floor.Position) -- for Client/TownLife
	local upgrades = Stalls.buildUpgrades(town, floor * CFrame.new(-26, 0, -5) * CFrame.Angles(0, math.rad(205), 0))
	addPrompt(upgrades, Vector3.new(0, 2.5, -3), "Shop", "Upgrades"):SetAttribute("Menu", "Upgrades")
	local relics = Stalls.buildRelics(town, floor * CFrame.new(26, 0, -5) * CFrame.Angles(0, math.rad(155), 0))
	addPrompt(relics, Vector3.new(0, 2.5, -3), "Open chests", "Relic shop"):SetAttribute("Menu", "Crates")

	-- The cafe, beside the market street.
	task.wait() -- a short pause, so Roblox doesn't stop the script for running too long
	local cafe = Cafe.build(town, center)
	addPrompt(cafe, Vector3.new(0, 2.5, -2), "Order", "Last Drop Cafe"):SetAttribute("Menu", "Cafe")
	CafeService.start(cafe)
	task.wait()

	-- The race portal, turned to where players join. Server/Race looks for the tag of the prompt.
	local spot = Ground.RacePortal
	local foot = Vector3.new(spot.X, Ground.getHeight(spot.X, spot.Y), -spot.Y)
	local mouth = RaceGate(town, center * CFrame.lookAt(foot, Vector3.new(0, foot.Y, SPAWN_BACK)))
	local race = addPrompt(mouth, Vector3.new(0, -2.6, -2.5), "Race!", "Race portal")
	race.MaxActivationDistance = 14
	race:AddTag("RaceGate")

	-- Behind the arrival spot, with a way home on every side.
	for _, marker in GrandPortal.build(town, floor * CFrame.new(0, 0, PORTAL_BACK), "MY ISLAND") do
		local home = addPrompt(marker, Vector3.new(0, 4 - marker.Size.Y / 2, -3), "Go home", "MY ISLAND")
		home.HoldDuration = PORTAL_HOLD
		home.PromptButtonHoldBegan:Connect(function(player)
			local plot = HouseService.getPlot(player)
			if plot then
				preload(player, plot.Spawn.Position)
			end
		end)
		home.Triggered:Connect(function(player)
			local plot = HouseService.getPlot(player)
			teleport(player, home, nil, if plot then plot.Spawn.Position else nil)
		end)
	end

	-- Players join on the plaza, looking at the great portal.
	local spawnPad = Instance.new("SpawnLocation")
	spawnPad.Name = "TownSpawn"
	spawnPad.Anchored = true
	spawnPad.CanCollide = false
	spawnPad.Transparency = 1
	spawnPad.Size = Vector3.new(20, 0.2, 5)
	spawnPad.CFrame = floor * CFrame.new(0, 0.1, SPAWN_BACK) * CFrame.Angles(0, math.pi, 0)
	spawnPad.Neutral = true
	spawnPad.Duration = 0 -- no spawn shield
	spawnPad.Parent = town

	town.Parent = Workspace
	Brush.settle(town, Ground.getTop(center), 420)
	Ground.backup(town, center)
	local townPortal = (floor * CFrame.new(0, 0, PORTAL_BACK)).Position
	local homePortals: { [MapBuilder.Plot]: Vector3 } = {}

	-- Side by side, so friends arriving together don't land on each other.
	for index, plot in map.Plots do
		local arrival = floor * CFrame.new((index - (#map.Plots + 1) / 2) * 6, 4, ARRIVE_BACK)
		arrivals[plot] = arrival
		local place = CFrame.new(plot.X, ground, plot.Spawn.Position.Z) * CFrame.new(PORTAL_OFFSET) * CFrame.Angles(0, math.rad(-90), 0)
		local surface = IslandPortal(plot.Folder, place, "TOWN")
		homePortals[plot] = place.Position
		MapBuilder.settle(surface.Parent :: Instance, plot.X)
		local portal = addPrompt(surface, Vector3.new(0, 4 - surface.Size.Y / 2 - 1.8, -3.2), "Go to town", "TOWN")
		portal.HoldDuration = PORTAL_HOLD
		portal.PromptButtonHoldBegan:Connect(function(player)
			if HouseService.getPlot(player) == plot then
				preload(player, arrival.Position)
			end
		end)
		portal.Triggered:Connect(function(player)
			if HouseService.getPlot(player) == plot then
				teleport(player, portal, arrival)
			end
		end)
	end

	local wasNear: { [Player]: boolean } = {}
	-- Falling off the town only takes you back to the plaza.
	RunService.Heartbeat:Connect(function()
		for _, player in Players:GetPlayers() do
			local plot = HouseService.getPlot(player)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			if not plot or not character or not root or not root:IsA("BasePart") then
				continue
			end
			local inTown = (root.Position - center.Position).Magnitude < TOWN_RADIUS
			player:SetAttribute("InTown", inTown) -- for the goal at the top of the screen
			local portal = if inTown then townPortal else homePortals[plot]
			local isNear = ((root.Position - portal) * Vector3.new(1, 0, 1)).Magnitude < (if inTown then NEAR_TOWN_PORTAL else NEAR_HOME_PORTAL)
			if isNear and wasNear[player] == false then
				preload(player, if inTown then plot.Spawn.Position else arrivals[plot].Position)
			end
			wasNear[player] = isNear
			if inTown and root.Position.Y < ground - RESCUE_DEPTH then
				character:PivotTo(arrivals[plot])
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastTeleport[player] = nil
		lastPreload[player] = nil
		travelling[player] = nil
		wasNear[player] = nil
	end)
	return spawnPad
end

return Town
