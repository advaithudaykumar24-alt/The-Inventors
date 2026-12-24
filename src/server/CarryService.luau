--!strict
-- Picking up, stacking, delivering and dropping fighters. All decided by the server.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local RaceConfig = require(ReplicatedStorage.Shared.Race.RaceConfig)
local CafeService = require(script.Parent.CafeService)
local EventService = require(script.Parent.EventService)
local FighterModels = require(script.Parent.FighterModels)
local HeroRolls = require(script.Parent.HeroRolls)
local HouseService = require(script.Parent.HouseService)
local IslandService = require(script.Parent.IslandService)
local MapBuilder = require(script.Parent.MapBuilder)
local PassService = require(script.Parent.PassService)
local PlayerData = require(script.Parent.PlayerData)
local HeroPowers = require(ReplicatedStorage.Shared.Simulation.HeroPowers)
local Shurikens = require(ReplicatedStorage.Shared.Simulation.Shurikens)
local Trips = require(ReplicatedStorage.Shared.Simulation.Trips)
local VillageData = require(ReplicatedStorage.Shared.VillageData)

local notify = ReplicatedStorage.Shared:WaitForChild("Notify") :: RemoteEvent
local reveal = ReplicatedStorage.Shared:WaitForChild("Reveal") :: RemoteEvent -- Client/HeroReveal shows it

type Delivery = {
	Stack: { Fighters.Fighter },
	Lucky: { boolean }, -- for each hero in Stack, whether it was rolled with the 2x Luck buff
	Models: { Model },
	Dropped: { { Fighter: Fighters.Fighter, Lucky: boolean, Model: Model, At: Vector3 } }, -- after tripping on a wet spot
	LastTrip: number, -- the last trip, from Simulation/Trips
	Character: Model,
	EarliestFinish: number,
	LastHit: number, -- the last shuriken that hit them, from Simulation/Shurikens
	TrippedAt: number?, -- in os.clock()
	EndsAt: number, -- when the run times out, in server time. Every pickup resets it.
}

local CHECK_INTERVAL = 0.1
local DASH_ROOM = 6 -- studs per second that dashes can add, on average
local THROW_ROOM = 60 -- studs that abilities can throw a player forward in one run, for the honest time
local TRIP_TIME = 1.1 -- seconds after a trip before heroes can be picked up again
local REACH = 3.6 -- studs to a dropped hero to pick it up
local FASTEST = 1 + RaceConfig.Limits.Speed -- with every ability that makes players faster

-- Fighters lie sideways overhead, so "up" is each body's own X axis.
local FIRST_OFFSET = CFrame.new(0, 3.75, 0) * CFrame.Angles(0, 0, math.rad(90))
local NEXT_OFFSET = CFrame.new(2.4, 0, 0)

local CarryService = {}

local deliveries: { [Player]: Delivery } = {}
local lastPickup: { [Player]: number } = {}

local function getLivingCharacter(player: Player): (Model?, Humanoid?, BasePart?)
	local character = player.Character
	if not character then
		return nil, nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return character, humanoid, root
	end
	return nil, nil, nil
end

-- Position measured from the middle of the zone, along the zone's own axes.
local function isInside(zone: BasePart, position: Vector3): boolean
	local offset = zone.CFrame:PointToObjectSpace(position)
	return math.abs(offset.X) <= zone.Size.X / 2
		and math.abs(offset.Z) <= zone.Size.Z / 2
		and offset.Y > 0
		and offset.Y < 12
end

local function distanceTo(zone: BasePart, position: Vector3): number
	local offset = zone.CFrame:PointToObjectSpace(position)
	local x = math.max(math.abs(offset.X) - zone.Size.X / 2, 0)
	local z = math.max(math.abs(offset.Z) - zone.Size.Z / 2, 0)
	return math.sqrt(x * x + z * z)
end

-- The soonest that an honest player can be at the safe zone, in os.clock().
local function getEarliest(zone: BasePart, position: Vector3, speed: number): number
	return os.clock() + math.max(distanceTo(zone, position) - THROW_ROOM, 0) / (speed * FASTEST + DASH_ROOM)
end

-- A gamepass allows bigger stacks than the list has. Those pay as much for each hero as the last one.
local function getStackMultiplier(count: number): number
	return Config.StackMultipliers[math.min(count, #Config.StackMultipliers)]
end

local function getReward(player: Player, delivery: Delivery): number
	local total = 0
	if #delivery.Stack == 0 then
		return 0 -- they are all on the floor
	end
	for _, fighter in delivery.Stack do
		total += fighter.Reward * Config.Levels[fighter.Level].Income
	end
	local bonus = Config.DeliveryBonuses[PlayerData.getUpgrades(player).DeliveryBonus]
	local multiplier = (if bonus then bonus.Multiplier else 1) * EventService.getReward() * (1 + CafeService.getBonus(player, "Yen")) * PassService.getYen(player)
	return math.floor(total * getStackMultiplier(#delivery.Stack) * multiplier)
end

-- Walking speed with the player's speed boost and food, before any slowdown from carrying. Nothing that was
-- bought counts in a race.
local function getWalkSpeed(player: Player): number
	if player:GetAttribute("Racing") then
		return Config.BaseWalkSpeed
	end
	local boost = Config.SpeedBoosts[PlayerData.getUpgrades(player).Speed]
	return Config.BaseWalkSpeed * (1 + (if boost then boost.Bonus else 0) + CafeService.getBonus(player, "Speed"))
end

local function getCarrySpeed(player: Player, delivery: Delivery): number
	local slow = 0
	for index, fighter in delivery.Stack do
		if index > Config.MaxStack then
			break -- the extra heroes of a gamepass weigh nothing, or nobody could finish in time
		end
		slow += if index == 1 then fighter.Slow else fighter.Slow * Config.ExtraSlowShare
	end
	return math.max(getWalkSpeed(player) * (1 - slow), Config.MinCarrySpeed)
end

-- Attributes are display copies for the client. The delivery table is the truth.
local function showStack(player: Player, delivery: Delivery?)
	player:SetAttribute("StackCount", if delivery then #delivery.Stack else 0)
	player:SetAttribute("StackReward", if delivery then getReward(player, delivery) else 0)
	player:SetAttribute("RunEndsAt", if delivery then delivery.EndsAt else nil)
	player:SetAttribute("Carrying", if delivery then true else nil) -- never who it is
end

local function stopCarrying(player: Player): Delivery?
	local delivery = deliveries[player]
	if not delivery then
		return nil
	end
	deliveries[player] = nil

	for _, model in delivery.Models do
		model:Destroy()
	end
	for _, dropped in delivery.Dropped do
		dropped.Model:Destroy()
	end
	showStack(player, nil)

	local humanoid = delivery.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = getWalkSpeed(player)
	end
	return delivery
end

local function describe(delivery: Delivery): string
	local count = #delivery.Stack + #delivery.Dropped
	return if count == 1 then "a mystery hero" else `{count} mystery heroes`
end

local function fail(player: Player)
	local delivery = stopCarrying(player)
	if delivery then
		notify:FireClient(player, "Fail", `You dropped {describe(delivery)}! Try again.`)
	end
end

local function getHit(root: BasePart): number
	local hit = root:GetAttribute("ShurikenHit")
	return if type(hit) == "number" then hit else 0
end

-- A carried hero never bumps into anything. The stack is really a tall column over the player's head,
-- whatever CarryPose shows, so a solid one catches on roofs and pushes the player off ledges. Every
-- hero has a Humanoid, which makes its torso solid when it joins the world. So call this after that:
-- it also stops the Humanoid from doing it again.
local function setSolid(model: Model, isSolid: boolean)
	for _, item in model:GetDescendants() do
		if item:IsA("Humanoid") then
			item.EvaluateStateMachine = isSolid
		elseif item:IsA("BasePart") then
			item.CanCollide = isSolid and item.Name == "Torso" and item.Parent == model
		end
	end
end

-- A shuriken knocks one hero away, the last one that was picked up. The run ends with the last hero.
local function knockAway(player: Player, delivery: Delivery, humanoid: Humanoid, root: BasePart, plot: MapBuilder.Plot)
	if #delivery.Stack == 0 then
		return
	end
	table.remove(delivery.Stack)
	table.remove(delivery.Lucky)
	local model = table.remove(delivery.Models)
	local body = model and model.PrimaryPart
	local joint = body and body:FindFirstChild("StackJoint")
	if model and body and joint then
		local way = root:GetAttribute("ShurikenWay")
		joint:Destroy()
		model.Name = "KnockedFighter"
		model.Parent = Workspace
		setSolid(model, true) -- so it bounces on the floor
		-- It tumbles along beside the player for a moment, so they see it go.
		body.AssemblyLinearVelocity = Vector3.new((if type(way) == "number" then way else 1) * 9, 34, root.AssemblyLinearVelocity.Z)
		body.AssemblyAngularVelocity = Vector3.new(4, 3, 9)
		Debris:AddItem(model, 2)
	end

	local left = #delivery.Stack
	if left == 0 and #delivery.Dropped == 0 then
		stopCarrying(player)
		notify:FireClient(player, "Fail", "A shuriken knocked your hero away! Try again.")
		task.delay(1.2, function()
			if not deliveries[player] and player.Character == delivery.Character then
				IslandService.sendHome(player)
			end
		end)
		return
	end
	local speed = getCarrySpeed(player, delivery)
	humanoid.WalkSpeed = speed
	-- They are faster now, so they can honestly arrive sooner.
	delivery.EarliestFinish = math.min(delivery.EarliestFinish, getEarliest(plot.SafeZone, root.Position, speed))
	showStack(player, delivery)
	notify:FireClient(player, "Fail", `A shuriken knocked a hero away! {left} left.`)
end

-- Adds a hero to the top of the stack.
local function addToStack(delivery: Delivery, root: BasePart, fighter: Fighters.Fighter, isLucky: boolean)
	local below = delivery.Models[#delivery.Models]
	local support = if below then below.PrimaryPart :: BasePart else root
	local offset = if below then NEXT_OFFSET else FIRST_OFFSET

	local model = FighterModels.createMystery(false) -- a secret until the safe zone
	model.Name = `CarriedFighter{#delivery.Stack + 1}`
	local body = model.PrimaryPart :: BasePart
	model:PivotTo(support.CFrame * offset)

	local joint = Instance.new("Weld")
	joint.Name = "StackJoint"
	joint.Part0 = support
	joint.Part1 = body
	joint.C0 = offset
	joint.Parent = body
	model.Parent = delivery.Character
	setSolid(model, false)

	table.insert(delivery.Stack, fighter)
	table.insert(delivery.Lucky, isLucky)
	table.insert(delivery.Models, model)
end

-- They slipped on a wet spot: every hero falls down around it, and stays there until the player walks
-- to it, or until the run ends.
local function dropAll(player: Player, delivery: Delivery, humanoid: Humanoid, root: BasePart, plot: MapBuilder.Plot)
	local _, index = Trips.getTrip(root)
	local spot = Trips.getSpots(player)[index]
	local middle = Shurikens.getMiddle(player)
	if #delivery.Stack == 0 or not spot or not middle then
		return
	end
	local start = VillageData.Start
	local at = Vector3.new(middle + spot[1], start.Y + spot[3], start.Z - spot[2])
	local edge = spot[5] - 1.6 -- never too close to the edge of the roof
	local before = #delivery.Dropped
	local apart = 360 / math.max(before + #delivery.Stack, 5) -- degrees
	for index, fighter in delivery.Stack do
		local turn = math.rad(90 + (before + index - 1) * apart)
		local place = at + Vector3.new(math.clamp(math.cos(turn) * edge * 1.3, -edge, edge), 0.9, math.clamp(math.sin(turn) * edge * 1.3, -edge, edge))
		local model = FighterModels.createMystery(true)
		model.Name = "DroppedFighter"
		model:SetAttribute("Owner", player.UserId)
		model:PivotTo(CFrame.new(place) * CFrame.Angles(0, turn, 0) * CFrame.Angles(math.rad(90), 0, 0))
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			end
		end
		model.Parent = Workspace
		table.insert(delivery.Dropped, { Fighter = fighter, Lucky = delivery.Lucky[index], Model = model, At = place })
	end
	for _, model in delivery.Models do
		model:Destroy()
	end
	table.clear(delivery.Stack)
	table.clear(delivery.Lucky)
	table.clear(delivery.Models)
	delivery.TrippedAt = os.clock()
	local speed = getCarrySpeed(player, delivery)
	humanoid.WalkSpeed = speed
	delivery.EarliestFinish = math.min(delivery.EarliestFinish, getEarliest(plot.SafeZone, root.Position, speed))
	showStack(player, delivery)
	notify:FireClient(player, "Fail", "You slipped! Walk to your heroes to pick them up.")
end

-- One at a time, so each gets its own sound.
local function pickUpDropped(player: Player, delivery: Delivery, humanoid: Humanoid, root: BasePart, plot: MapBuilder.Plot)
	if os.clock() - (delivery.TrippedAt or 0) < TRIP_TIME then
		return
	end
	for index, dropped in delivery.Dropped do
		local offset = root.Position - dropped.At
		if math.abs(offset.Y) < 6 and (offset * Vector3.new(1, 0, 1)).Magnitude < REACH then
			dropped.Model:Destroy()
			table.remove(delivery.Dropped, index)
			addToStack(delivery, root, dropped.Fighter, dropped.Lucky)
			local speed = getCarrySpeed(player, delivery)
			humanoid.WalkSpeed = speed
			delivery.EarliestFinish = getEarliest(plot.SafeZone, root.Position, speed)
			showStack(player, delivery)
			return
		end
	end
end

local function pickUp(player: Player, plot: MapBuilder.Plot)
	local now = os.clock()
	if now - (lastPickup[player] or 0) < Config.PickupCooldown then
		return
	end
	lastPickup[player] = now

	if HouseService.getPlot(player) ~= plot then
		notify:FireClient(player, "Fail", "Pick up fighters on your own island!")
		return
	end

	local character, humanoid, root = getLivingCharacter(player)
	if not character or not humanoid or not root then
		return
	end

	local delivery = deliveries[player]
	if delivery and (delivery.Character ~= character or #delivery.Stack + #delivery.Dropped >= PassService.getMaxStack(player)) then
		return
	end

	-- Checked before every pickup, so a delivery always fits in the inventory.
	if not PlayerData.isLoaded(player) then
		notify:FireClient(player, "Fail", "Your save is still loading. Try again in a moment.")
		return
	end
	if not PlayerData.canHold(player, (if delivery then #delivery.Stack + #delivery.Dropped else 0) + 1) then
		notify:FireClient(player, "Fail", "Your inventory is full.")
		return
	end

	-- A few extra studs allow for network delay.
	local stand = plot.Prompt:FindFirstAncestorWhichIsA("BasePart")
	if not stand or (root.Position - stand.Position).Magnitude > Config.PickupDistance + 6 then
		return
	end

	local current: Delivery = delivery
		or {
			Stack = {},
			Lucky = {},
			Models = {},
			Dropped = {},
			LastTrip = Trips.getCount(root),
			Character = character,
			EarliestFinish = 0,
			LastHit = getHit(root),
			EndsAt = 0,
		}

	addToStack(current, root, plot.Fighter, plot.Lucky == true)
	-- The full time again, so building a bigger stack doesn't use up the run.
	current.EndsAt = Workspace:GetServerTimeNow() + Config.Levels[plot.Level].RunTime
	deliveries[player] = current

	local speed = getCarrySpeed(player, current)
	humanoid.WalkSpeed = speed

	-- Reaching the zone faster than an honest run from here earns nothing until enough
	-- time has passed. This leaves room for lag, dashing and abilities.
	current.EarliestFinish = getEarliest(plot.SafeZone, root.Position, speed)
	showStack(player, current)
	IslandService.nextFighter(plot)
end

-- The All-Seeing saw it coming: a fall while his ability is on puts the player back where they last stood.
local lastPlaces: { [Player]: Vector3 } = {}
local function undoFall(player: Player, character: Model, humanoid: Humanoid, root: BasePart): boolean
	local place = lastPlaces[player]
	if not place or not HeroPowers.findActive(player, root, "Undo") then
		return false
	end
	root:SetAttribute("Spent", time())
	root:SetAttribute("TripAt", 0) -- out of a trap door
	character:PivotTo(CFrame.new(place + Vector3.new(0, 1, 0)) * root.CFrame.Rotation)
	root.AssemblyLinearVelocity = Vector3.zero
	return true
end

local function checkPlayer(player: Player)
	local character, humanoid, root = getLivingCharacter(player)
	local delivery = deliveries[player]

	if not character or not humanoid or not root or (delivery and delivery.Character ~= character) then
		fail(player) -- died, reset or respawned
		return
	end

	if player:GetAttribute("Racing") then
		return -- Server/Race looks after them
	end
	if (root.Position.Y < Config.FallHeight or Trips.isGone(root)) and undoFall(player, character, humanoid, root) then
		return
	end
	if root.Position.Y < Config.FallHeight or Trips.isGone(root) or MapBuilder.isBesideCourse(root.Position) then
		fail(player)
		IslandService.sendHome(player)
		return
	end

	if humanoid.FloorMaterial ~= Enum.Material.Air and Trips.getTrap(root) == 0 then
		lastPlaces[player] = root.Position
	end
	local plot = HouseService.getPlot(player)
	if not delivery or not plot then
		return
	end

	local hit = getHit(root)
	if hit ~= delivery.LastHit then
		delivery.LastHit = hit
		if hit > 0 then
			knockAway(player, delivery, humanoid, root, plot)
			return
		end
	end

	local trip = Trips.getCount(root)
	if trip ~= delivery.LastTrip then
		delivery.LastTrip = trip
		if trip > 0 then
			dropAll(player, delivery, humanoid, root, plot)
			return
		end
	end
	pickUpDropped(player, delivery, humanoid, root, plot)

	if #delivery.Stack > 0 and os.clock() >= delivery.EarliestFinish and isInside(plot.SafeZone, root.Position) then
		local count = #delivery.Stack
		local reward = getReward(player, delivery)
		local delivered: { PlayerData.NewFighter } = {}
		local shown: { { Id: string, New: boolean, Level: number, Stage: number, Lucky: boolean } } = {}
		local index = PlayerData.getIndex(player)
		for place, fighter in delivery.Stack do
			table.insert(delivered, { Id = fighter.Id })
			table.insert(shown, { Id = fighter.Id, New = not index[fighter.Id], Level = plot.Level, Stage = plot.Stage, Lucky = delivery.Lucky[place] })
			index[fighter.Id] = true
		end

		stopCarrying(player) -- cleared first, so one delivery can never pay twice
		IslandService.sendHome(player)
		-- No waiting between these two, so the Yen and the fighters are saved together.
		if PlayerData.addYen(player, reward) then
			if PlayerData.addFighters(player, delivered) then
				reveal:FireClient(player, shown)
			else
				warn(`Paid {player.UserId}, but the delivered fighters could not be added`)
			end
			local text = if count == 1
				then `Delivered! +¥{reward}`
				else `{count} heroes delivered! x{getStackMultiplier(count)} bonus! +¥{reward}`
			notify:FireClient(player, "Success", text)
		end
		return
	end

	-- Checked after the delivery, so arriving at the last moment still counts.
	if Workspace:GetServerTimeNow() >= delivery.EndsAt then
		stopCarrying(player)
		IslandService.sendHome(player)
		notify:FireClient(player, "Fail", `Time's up! You lost {describe(delivery)}.`)
	end
end

local function updateMovement(player: Player)
	local _, humanoid = getLivingCharacter(player)
	if humanoid then
		local jump = Config.JumpBoosts[PlayerData.getUpgrades(player).Jump]
		local bonus = if player:GetAttribute("Racing") then 0 else (if jump then jump.Bonus else 0) + CafeService.getBonus(player, "Jump")
		humanoid.JumpHeight = Config.BaseJumpHeight * (1 + bonus)
		local delivery = deliveries[player]
		humanoid.WalkSpeed = if delivery then getCarrySpeed(player, delivery) else getWalkSpeed(player)
	end
end

local function onPlayerAdded(player: Player)
	local function onCharacterAdded(character: Model)
		character:WaitForChild("Humanoid", 10)
		character:WaitForChild("HumanoidRootPart", 10)
		updateMovement(player)
	end
	player.CharacterAdded:Connect(onCharacterAdded)
	player:GetAttributeChangedSignal("DeliveryLevel"):Connect(function()
		showStack(player, deliveries[player]) -- the reward on screen includes the bonus
	end)
	-- These change when the save loads, a boost is bought, or a race starts or ends.
	for _, boost in { "SpeedLevel", "JumpLevel", "Racing" } do
		player:GetAttributeChangedSignal(boost):Connect(function()
			updateMovement(player)
		end)
	end
	if player.Character then
		task.spawn(onCharacterAdded, player.Character)
	end
end

function CarryService.start(map: MapBuilder.Map)
	for _, plot in map.Plots do
		plot.Prompt.Triggered:Connect(function(player)
			pickUp(player, plot)
		end)
	end

	-- An event can change what a stack is worth.
	EventService.onChanged(function()
		for player, delivery in deliveries do
			showStack(player, delivery)
		end
	end)

	-- A gamepass can make a stack worth more.
	PassService.onChanged(function(player)
		showStack(player, deliveries[player])
	end)

	-- Food from the cafe can change all of these.
	CafeService.onChanged(function(player)
		updateMovement(player)
		showStack(player, deliveries[player])
	end)

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	Players.PlayerRemoving:Connect(function(player)
		stopCarrying(player)
		lastPickup[player] = nil
		lastPlaces[player] = nil
	end)

	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				checkPlayer(player)
			end
			task.wait(CHECK_INTERVAL)
		end
	end)
end

return CarryService
