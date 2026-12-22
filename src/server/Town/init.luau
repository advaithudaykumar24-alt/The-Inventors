--!strict
-- The shared festival island, with the upgrade shop and the relic crate shop, and the portals
-- that take players there and back. The shops' screens open on the player's device.
--
-- The town is so far away that devices don't load it until someone travels there, so it can't
-- be seen from the players' own islands. The other end is loaded while a portal is held.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Fighters = require(ReplicatedStorage.Shared.Fighters)
local RelicModels = require(ReplicatedStorage.Shared.RelicModels)
local Studs = require(ReplicatedStorage.Shared.Studs)
local UiStyle = require(ReplicatedStorage.Shared.UiStyle)
local FighterModels = require(script.Parent.FighterModels)
local HouseService = require(script.Parent.HouseService)
local IslandService = require(script.Parent.IslandService)
local MapBuilder = require(script.Parent.MapBuilder)
local GrandPortal = require(script.GrandPortal)
local Ground = require(script.Ground)
local Mountains = require(script.Mountains)
local Ruins = require(script.Ruins)
local Scenery = require(script.Scenery)
local addSign = require(script.addSign)

local notify = ReplicatedStorage.Shared:WaitForChild("Notify") :: RemoteEvent

local TOWN_Z = 6000 -- far past Workspace.StreamingTargetRadius from every island
local TOWN_RADIUS = 1000 -- anyone this close to the middle is in town
local RESCUE_DEPTH = 9 -- studs below the ground. CarryService sends players home at Config.FallHeight.
local PRELOAD_COOLDOWN = 1
local PORTAL_OFFSET = Vector3.new(-22, 0, -4) -- from an island's spawn
local PORTAL_HOLD = 1.2 -- seconds to hold the prompt
local PORTAL_BLOCK = 1.8 -- studs. Client/PortalWorlds is made for these three numbers.
local PORTAL_COLUMNS, PORTAL_ROWS = 6, 8 -- blocks, with the frame
local PORTAL_LAYERS = 3 -- blocks from front to back
local LAYOUT_SEED = 7 -- change this to move the trees and flowers around
local TELEPORT_COOLDOWN = 1
local SPAWN_BACK = 15 -- studs from the middle of the plaza, towards the portal
local ARRIVE_BACK = 18 -- the same. Any closer to the portal, and it blocks the camera.
local TELEPORT_REACH = 18 -- studs from the portal, with room for lag

local STONE = Color3.fromRGB(190, 185, 210)
local WOOD = Color3.fromRGB(150, 95, 60)
local PORTAL = Color3.fromRGB(190, 110, 255)
local DEEP = Color3.fromRGB(38, 10, 84)
local OBSIDIAN = Color3.fromRGB(40, 30, 62)
local OBSIDIAN_LIGHT = Color3.fromRGB(58, 43, 88)

local Town = {}

local lastTeleport: { [Player]: number } = {}
local lastPreload: { [Player]: number } = {}

local function addPart(parent: Instance, name: string, size: Vector3, place: CFrame, color: Color3, material: Enum.Material?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.Size = size
	part.CFrame = place
	part.Color = color
	Studs.apply(part)
	if material then
		part.Material = material
	end
	part.Parent = parent
	return part
end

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

-- A deep gateway of dark blocks that faces the front of its place. On each player's device,
-- Portals paints the swirl inside it wherever it finds the tag, and PortalWorlds decorates it.
local function addPortal(parent: Instance, place: CFrame, text: string, action: string): ProximityPrompt
	local portal = Instance.new("Model")
	portal.Name = "Portal"
	local wide, high = PORTAL_COLUMNS * PORTAL_BLOCK, PORTAL_ROWS * PORTAL_BLOCK
	local middle = place * CFrame.new(0, high / 2, 0)
	addPart(portal, "Base", Vector3.new(wide + 3.2, 0.6, 10.4), place * CFrame.new(0, 0.3, -1.2), STONE)
	addPart(portal, "Step", Vector3.new(wide - 1.2, 0.6, 8.2), place * CFrame.new(0, 0.9, -0.7), STONE)
	for column = 1, PORTAL_COLUMNS do
		for row = 1, PORTAL_ROWS do
			if column == 1 or column == PORTAL_COLUMNS or row == 1 or row == PORTAL_ROWS then
				for layer = 1, PORTAL_LAYERS do
					local spot = Vector3.new(column - (PORTAL_COLUMNS + 1) / 2, row - (PORTAL_ROWS + 1) / 2, layer - (PORTAL_LAYERS + 1) / 2)
					local shade = if (column + row + layer) % 2 == 0 then OBSIDIAN else OBSIDIAN_LIGHT
					addPart(portal, "FrameBlock", Vector3.one * PORTAL_BLOCK, middle * CFrame.new(spot * PORTAL_BLOCK), shade)
				end
			end
		end
	end
	addSign(addPart(portal, "Top", Vector3.new(10.5, 2.4, 4.4), middle * CFrame.new(0, high / 2 + 1.2, 0), UiStyle.Colors.Purple), text)

	-- The dark sheet behind the swirl, a little thinner than the part the swirl is painted on.
	local opening = Vector3.new(wide - PORTAL_BLOCK * 2, high - PORTAL_BLOCK * 2, 0.4)
	local water = addPart(portal, "Water", opening - Vector3.new(0, 0, 0.1), middle, DEEP, Enum.Material.SmoothPlastic)
	water.CanCollide = false

	local surface = addPart(portal, "Surface", opening, middle, PORTAL)
	surface.Transparency = 1
	surface.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color = PORTAL
	light.Range = 18
	light.Parent = surface
	CollectionService:AddTag(surface, "PortalSurface")
	portal.Parent = parent

	local prompt = addPrompt(surface, Vector3.new(0, 4 - high / 2, -3.2), action, text)
	prompt.HoldDuration = PORTAL_HOLD
	return prompt
end

-- A stall with a counter, striped roof and shopkeeper. Returns the counter.
local function addStall(parent: Instance, name: string, place: CFrame, color: Color3, text: string, keeper: Fighters.Fighter): (Model, BasePart)
	local stall = Instance.new("Model")
	stall.Name = name
	addPart(stall, "Floor", Vector3.new(24, 0.6, 14), place * CFrame.new(0, 0.3, 0), WOOD)
	addPart(stall, "BackWall", Vector3.new(24, 12, 1), place * CFrame.new(0, 6, 6.5), color)
	local counter = addPart(stall, "Counter", Vector3.new(18, 3.4, 2.5), place * CFrame.new(0, 2, -2.5), WOOD)
	addPart(stall, "CounterTop", Vector3.new(19, 0.5, 3.2), place * CFrame.new(0, 3.9, -2.5), STONE)
	for _, side in { -11.3, 11.3 } do
		addPart(stall, "Post", Vector3.new(1, 12, 1), place * CFrame.new(side, 6, -6), WOOD)
	end
	for stripe = 0, 7 do
		local stripeColor = if stripe % 2 == 0 then color else UiStyle.Colors.White
		addPart(stall, "Roof", Vector3.new(3.2, 0.5, 15.5), place * CFrame.new(stripe * 3.2 - 11.2, 12.4, -0.6) * CFrame.Angles(math.rad(-6), 0, 0), stripeColor)
	end
	addSign(addPart(stall, "SignBoard", Vector3.new(18, 3.6, 0.6), place * CFrame.new(0, 15, -7.4), color), text)

	local model = FighterModels.create(keeper, true)
	model.Name = "Shopkeeper"
	-- On a box between the things on the counter, so everyone can see them.
	addPart(stall, "Box", Vector3.new(3, 2, 2.5), place * CFrame.new(3, 1.6, 1), STONE)
	model:PivotTo(place * CFrame.new(3, 5.6, 1))
	model.Parent = stall
	stall.Parent = parent
	return stall, counter
end

local function buildUpgradeShop(parent: Instance, place: CFrame): ProximityPrompt
	local stall, counter = addStall(parent, "UpgradeShop", place, UiStyle.Colors.Blue, "UPGRADES", Fighters.GearGuardian)
	-- A little house, and an arrow for the boosts.
	addPart(stall, "HouseWalls", Vector3.new(2.6, 2, 2), place * CFrame.new(-6, 5.1, -2.5), UiStyle.Colors.White)
	for _, side in { -1, 1 } do
		addPart(stall, "HouseRoof", Vector3.new(2.2, 0.4, 2.5), place * CFrame.new(-6 + side * 0.8, 6.6, -2.5) * CFrame.Angles(0, 0, side * -0.7), UiStyle.Colors.Red)
	end
	addPart(stall, "HouseDoor", Vector3.new(0.7, 1.2, 0.2), place * CFrame.new(-6, 4.7, -3.55), WOOD)
	addPart(stall, "Arrow", Vector3.new(0.9, 2.2, 0.6), place * CFrame.new(6, 5.2, -2.5), UiStyle.Colors.Green, Enum.Material.Neon)
	for _, side in { -1, 1 } do
		addPart(stall, "Arrow", Vector3.new(2, 0.8, 0.6), place * CFrame.new(6 + side * 0.6, 6.3, -2.5) * CFrame.Angles(0, 0, side * -0.8), UiStyle.Colors.Green, Enum.Material.Neon)
	end
	return addPrompt(counter, Vector3.new(0, 2.5, -3), "Shop", "Upgrades")
end

local function buildRelicShop(parent: Instance, place: CFrame): ProximityPrompt
	local stall, counter = addStall(parent, "RelicShop", place, UiStyle.Colors.Purple, "RELIC CRATES", Fighters.InkWitch)
	for index, name in { "Wooden Crate", "Golden Crate", "Silver Crate" } do
		local crate = RelicModels.create(name)
		crate:PivotTo(place * CFrame.new((index - 2) * 6, 5.5, -2.5))
		crate.Parent = stall
	end
	local crown = RelicModels.create("Phoenix Crown")
	crown:ScaleTo(1.8)
	crown:PivotTo(place * CFrame.new(0, 19, -7.4))
	crown.Parent = stall
	return addPrompt(counter, Vector3.new(0, 2.5, -3), "Open crates", "Relic shop")
end

local function teleport(player: Player, prompt: ProximityPrompt, goal: CFrame?)
	local now = os.clock()
	if now - (lastTeleport[player] or 0) < TELEPORT_COOLDOWN then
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
	lastTeleport[player] = now
	if goal then
		character:PivotTo(goal)
		root.AssemblyLinearVelocity = Vector3.zero
	else
		IslandService.sendHome(player)
	end
end

-- Loads the other end as soon as a player starts to hold a portal's prompt, so they don't
-- have to wait when they arrive.
local function preload(player: Player, position: Vector3)
	local now = os.clock()
	if now - (lastPreload[player] or 0) >= PRELOAD_COOLDOWN then
		lastPreload[player] = now
		player:RequestStreamAroundAsync(position)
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
	local upgrades = buildUpgradeShop(town, floor * CFrame.new(-26, 0, -5) * CFrame.Angles(0, math.rad(205), 0))
	upgrades:SetAttribute("Menu", "Upgrades")
	local relics = buildRelicShop(town, floor * CFrame.new(26, 0, -5) * CFrame.Angles(0, math.rad(155), 0))
	relics:SetAttribute("Menu", "Crates")

	-- Behind the arrival spot, with a way home on every side.
	for _, marker in GrandPortal.build(town, floor * CFrame.new(0, 0, 47), "MY ISLAND") do
		local home = addPrompt(marker, Vector3.new(0, 4 - marker.Size.Y / 2, -3), "Go home", "MY ISLAND")
		home.HoldDuration = PORTAL_HOLD
		home.PromptButtonHoldBegan:Connect(function(player)
			local plot = HouseService.getPlot(player)
			if plot then
				preload(player, plot.Spawn.Position)
			end
		end)
		home.Triggered:Connect(function(player)
			teleport(player, home, nil)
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

	-- Side by side, so friends arriving together don't land on each other.
	local arrivals: { [MapBuilder.Plot]: CFrame } = {}
	for index, plot in map.Plots do
		local arrival = floor * CFrame.new((index - (#map.Plots + 1) / 2) * 6, 4, ARRIVE_BACK)
		arrivals[plot] = arrival
		local place = CFrame.new(plot.X, ground, plot.Spawn.Position.Z) * CFrame.new(PORTAL_OFFSET) * CFrame.Angles(0, math.rad(-90), 0)
		local portal = addPortal(plot.Folder, place, "TOWN", "Go to town")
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
			if inTown and root.Position.Y < ground - RESCUE_DEPTH then
				character:PivotTo(arrivals[plot])
				root.AssemblyLinearVelocity = Vector3.zero
			end
		end
	end)

	Players.PlayerRemoving:Connect(function(player)
		lastTeleport[player] = nil
		lastPreload[player] = nil
	end)
	return spawnPad
end

return Town
