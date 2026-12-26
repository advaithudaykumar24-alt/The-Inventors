--!strict
-- Picking up, stacking, delivering and dropping fighters. All decided by the server.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Display = require(ReplicatedStorage.Shared.Display)
local Economy = require(ReplicatedStorage.Shared.Economy)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local Parkour = require(ReplicatedStorage.Shared.Simulation.Parkour)
local Powers = require(ReplicatedStorage.Shared.Simulation.Powers.Numbers)
local SquadBox = require(ReplicatedStorage.Shared.SquadBox)
local PowerState = require(ReplicatedStorage.Shared.Simulation.PowerState)
local BossChase = require(script.Parent.BossChase)
local EventService = require(script.Parent.EventService)
local FighterModels = require(script.Parent.FighterModels)
local HeroRolls = require(script.Parent.HeroRolls)
local HouseService = require(script.Parent.HouseService)
local IslandService = require(script.Parent.IslandService)
local MapBuilder = require(script.Parent.MapBuilder)
local PlayerData = require(script.Parent.PlayerData)
local Reveals = require(script.Parent.Reveals)
local Shurikens = require(ReplicatedStorage.Shared.Simulation.Shurikens)
local GiantBeams = require(ReplicatedStorage.Shared.Simulation.GiantBeams)
local Trips = require(ReplicatedStorage.Shared.Simulation.Trips)
local VillageData = require(ReplicatedStorage.Shared.VillageData)

local notify = ReplicatedStorage.Shared:WaitForChild("Notify") :: RemoteEvent

type Delivery = {
	Stack: { Fighters.Fighter },
	Models: { Model },
	Dropped: { { Fighter: Fighters.Fighter, Model: Model, At: Vector3 } }, -- after a trip or a bad landing
	LastTrip: number, -- the last trip, from Simulation/Trips
	LastCrash: number, -- when their last bad landing was, from Simulation/Parkour
	Points: number, -- how many style points they had before this run
	Character: Model,
	EarliestFinish: number,
	LastHit: number, -- the last shuriken that hit them, from Simulation/Shurikens
	LastLeap: number?, -- when they last landed after a big leap, from Simulation/Parkour
	Golden: number?, -- golden boxes that they found in this run
	RunTime: number, -- seconds this run lasts, from its level
	TrippedAt: number?, -- or landed badly, in os.clock()
	LastScene: number?, -- when the last cutscene of an ability began, in time()
	EndsAt: number, -- when the run times out, in server time
	PickedAt: number, -- their last pickup at the stand, in os.clock(). Their best time counts from here
	-- Only for a rescue: the player carries the boxes that their squad dropped, not heroes. Called once at the
	-- end, with the number of boxes that reached the safe zone. See SquadService.
	Rescue: ((saved: number) -> ())?,
}

local CHECK_INTERVAL = 0.1
local WARN_INTERVAL = 10 -- seconds between two warnings about the same player
local DASH_ROOM = 6 -- studs per second that dashes can add, on average
local TOP_SPEED = 40 -- of ziplines and swings, however many heroes someone carries
local TRIP_TIME = 1.1 -- seconds after a trip before heroes can be picked up again
local REACH = 3.6 -- studs to a dropped hero to pick it up
local FASTEST = (1 + Config.Abilities.Swordsman.Strength * Config.MaxAbilityPower) * 1.65 -- with the strongest Speed Rush and all the flow

-- Fighters lie sideways overhead, so "up" is each body's own X axis.
local FIRST_OFFSET = CFrame.new(0, 3.75, 0) * CFrame.Angles(0, 0, math.rad(90))
local NEXT_OFFSET = CFrame.new(2.4, 0, 0)

-- What a box in a rescue counts as. Who is inside isn't decided yet.
local BOX: Fighters.Fighter = { Id = "Box", Slow = Config.Squad.BoxSlow, Reward = 0, Level = 1 } :: any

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

local function getReward(player: Player, delivery: Delivery): number
	local total = 0
	if #delivery.Stack == 0 then
		return 0 -- they are all on the floor
	end
	for _, fighter in delivery.Stack do
		total += fighter.Reward * Config.Levels[fighter.Level].Income
	end
	if PlayerData.isDouble(player) then
		total *= 2
	end
	total *= Economy.getLegacyYen(player)
	local bonus = Config.DeliveryBonuses[PlayerData.getUpgrades(player).DeliveryBonus]
	local multiplier = (if bonus then bonus.Multiplier else 1) * EventService.getReward()
	return math.floor(total * Config.StackMultipliers[#delivery.Stack] * multiplier)
end

-- The fastest that the abilities in the hotbar can carry a player who walks this fast, in studs per second.
local function getPowerSpeed(player: Player, speed: number): number
	local fastest = 0
	for slot = 1, 5 do
		local ability = player:GetAttribute(`Ability{slot}`)
		if ability == "NineTailsRampage" then
			fastest = math.max(fastest, speed * Powers.NineTailsRampage.Speed * 1.3)
		elseif ability == "PerfectSusanoo" then
			fastest = math.max(fastest, Powers.PerfectSusanoo.Speed * 1.1)
		end
	end
	return fastest
end

-- The soonest that an honest run from here can arrive.
local function getEarliest(player: Player, plot: MapBuilder.Plot, root: BasePart, speed: number): number
	return os.clock() + distanceTo(plot.SafeZone, root.Position) / math.max(speed * FASTEST + DASH_ROOM, TOP_SPEED, getPowerSpeed(player, speed))
end

-- Walking speed with the player's speed boost, before any slowdown from carrying.
local function getWalkSpeed(player: Player): number
	local boost = Config.SpeedBoosts[PlayerData.getUpgrades(player).Speed]
	return Config.BaseWalkSpeed * (1 + (if boost then boost.Bonus else 0))
end

local function getCarrySpeed(player: Player, delivery: Delivery): number
	local slow = 0
	for index, fighter in delivery.Stack do
		slow += if index == 1 then fighter.Slow else fighter.Slow * Config.ExtraSlowShare
	end
	for slot = 1, Config.AbilitySlots do
		if player:GetAttribute(`Ability{slot}`) == "Robot" then
			local power = player:GetAttribute(`Pow{slot}`)
			slow *= 1 - Config.Abilities.Robot.Strength * (if type(power) == "number" then power else 1)
		end
	end
	return math.max(getWalkSpeed(player) * (1 - slow), Config.MinCarrySpeed)
end

-- The chance of a modifier if the run ended now.
local function getLuck(delivery: Delivery): number
	local left = delivery.EndsAt - Workspace:GetServerTimeNow()
	return math.min(HeroRolls.modifierChance(1 - left / delivery.RunTime) * EventService.getLuck(), 1)
end

-- Attributes are display copies for the client. The delivery table is the truth. An attribute that doesn't fit any more
-- is an error, and that must never stop a run or a fall in the middle.
local function show(player: Player, name: string, value: any)
	local isOk, problem = pcall(player.SetAttribute, player, name, value)
	if not isOk then
		warn(`Could not show {name} of {player.UserId}: {problem}`)
	end
end

local function showStack(player: Player, delivery: Delivery?)
	show(player, "Carrying", if delivery then true else nil) -- never who it is
	show(player, "StackCount", if delivery then #delivery.Stack else 0)
	show(player, "RunEndsAt", if delivery then delivery.EndsAt else nil)
	show(player, "StackReward", if delivery then getReward(player, delivery) else 0)
	show(player, "ModifierChance", if delivery then getLuck(delivery) else nil)
	local isRescue = delivery ~= nil and delivery.Rescue ~= nil
	Display.set(player, "StyleFrom", if delivery and not isRescue then delivery.Points else nil) -- for Client/ParkourHud
	Display.set(player, "RescueTime", if delivery and isRescue then delivery.RunTime else nil) -- for StackClient
end

local function stopCarrying(player: Player): Delivery?
	local delivery = deliveries[player]
	if not delivery then
		return nil
	end
	deliveries[player] = nil
	BossChase.clear(player)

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
	local rescue = delivery.Rescue
	if rescue then
		delivery.Rescue = nil
		rescue(0)
	end
	return delivery
end

-- What they carry, in a message.
local function getWord(delivery: Delivery, count: number): string
	local word = if delivery.Rescue then "box" else "hero"
	return if count == 1 then word else word .. "es"
end

local function describe(delivery: Delivery): string
	local count = #delivery.Stack + #delivery.Dropped
	if delivery.Rescue then
		return if count == 1 then "the box" else `{count} boxes`
	end
	return if count == 1 then "a mystery hero" else `{count} mystery heroes`
end

local function fail(player: Player)
	local delivery = deliveries[player]
	if delivery then
		local what = describe(delivery)
		local after = if delivery.Rescue then "They are gone." else "Try again."
		stopCarrying(player)
		notify:FireClient(player, "Fail", `You dropped {what}! {after}`)
	end
end

local function getHit(root: BasePart): number
	local hit = root:GetAttribute("ShurikenHit")
	return if type(hit) == "number" then hit else 0
end

-- A shuriken knocks one hero away, the last one that was picked up. The run ends with the last hero.
local function knockAway(player: Player, delivery: Delivery, humanoid: Humanoid, root: BasePart, plot: MapBuilder.Plot)
	if #delivery.Stack == 0 then
		return
	end
	table.remove(delivery.Stack)
	local model = table.remove(delivery.Models)
	local body = model and model.PrimaryPart
	local joint = body and body:FindFirstChild("StackJoint")
	if model and body and joint then
		local way = root:GetAttribute("ShurikenWay")
		joint:Destroy()
		model.Name = "KnockedFighter"
		model.Parent = Workspace
		-- It tumbles along beside the player for a moment, so they see it go.
		body.AssemblyLinearVelocity = Vector3.new((if type(way) == "number" then way else 1) * 9, 34, root.AssemblyLinearVelocity.Z)
		body.AssemblyAngularVelocity = Vector3.new(4, 3, 9)
		Debris:AddItem(model, 2)
	end

	local what = "A shuriken"
	local left = #delivery.Stack
	if left == 0 and #delivery.Dropped == 0 then
		local after = if delivery.Rescue then "box away!" else "hero away! Try again."
		stopCarrying(player)
		notify:FireClient(player, "Fail", `{what} knocked your {after}`)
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
	delivery.EarliestFinish = math.min(delivery.EarliestFinish, getEarliest(player, plot, root, speed))
	showStack(player, delivery)
	notify:FireClient(player, "Fail", `{what} knocked a {getWord(delivery, 1)} away! {left} left.`)
end

-- Adds a hero to the top of the stack.
local function addToStack(delivery: Delivery, root: BasePart, fighter: Fighters.Fighter)
	local below = delivery.Models[#delivery.Models]
	local support = if below then below.PrimaryPart :: BasePart else root
	local offset = if below then NEXT_OFFSET else FIRST_OFFSET

	local model = if delivery.Rescue then SquadBox.create(false) else FighterModels.createMystery(false) -- a secret until the safe zone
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

	table.insert(delivery.Stack, fighter)
	table.insert(delivery.Models, model)
end

-- Some heroes, the last ones that were picked up, fall down around a place on the floor. They stay there until
-- the player walks to them, or until the run ends. edge is how far from there they may lie.
local function drop(player: Player, delivery: Delivery, humanoid: Humanoid, root: BasePart, plot: MapBuilder.Plot, count: number, at: Vector3, edge: number)
	local before = #delivery.Dropped
	local apart = 360 / math.max(before + count, 5) -- degrees
	for index = 1, count do
		local fighter = table.remove(delivery.Stack) :: Fighters.Fighter
		local carried = table.remove(delivery.Models)
		if carried then
			carried:Destroy()
		end
		local turn = math.rad(90 + (before + index - 1) * apart)
		local place = at + Vector3.new(math.clamp(math.cos(turn) * edge * 1.3, -edge, edge), 0.9, math.clamp(math.sin(turn) * edge * 1.3, -edge, edge))
		local model = if delivery.Rescue then SquadBox.create(true) else FighterModels.createMystery(true)
		model.Name = "DroppedFighter"
		model:SetAttribute("Owner", player.UserId)
		model:PivotTo(CFrame.new(place) * CFrame.Angles(0, turn, 0) * CFrame.Angles(math.rad(90), 0, 0))
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			end
		end
		model.Parent = Workspace
		table.insert(delivery.Dropped, { Fighter = fighter, Model = model, At = place })
	end
	delivery.TrippedAt = os.clock()
	local speed = getCarrySpeed(player, delivery)
	humanoid.WalkSpeed = speed
	delivery.EarliestFinish = math.min(delivery.EarliestFinish, getEarliest(player, plot, root, speed))
	showStack(player, delivery)
end

-- They slipped on a wet spot, and every hero falls down around it.
local function dropAll(player: Player, delivery: Delivery, humanoid: Humanoid, root: BasePart, plot: MapBuilder.Plot)
	local _, index = Trips.getTrip(root)
	local spot = Trips.getSpots(player)[index]
	local middle = Shurikens.getMiddle(player)
	if #delivery.Stack == 0 or not spot or not middle then
		return
	end
	local start = VillageData.Start
	local at = Vector3.new(middle + spot[1], start.Y + spot[3], start.Z - spot[2])
	drop(player, delivery, humanoid, root, plot, #delivery.Stack, at, spot[5] - 1.6) -- never too close to the edge of the roof
	notify:FireClient(player, "Fail", `You slipped! Walk to your {getWord(delivery, 2)} to pick them up.`)
end

local seesFloor = RaycastParams.new()
seesFloor.RespectCanCollide = true

-- They came down from high up without a roll. One hero falls off, or all of them after a very long fall.
local function crash(player: Player, delivery: Delivery, humanoid: Humanoid, root: BasePart, plot: MapBuilder.Plot, isBail: boolean)
	seesFloor.FilterDescendantsInstances = { delivery.Character }
	local function getFloor(place: Vector3): Vector3?
		local hit = Workspace:Raycast(place, Vector3.new(0, -9, 0), seesFloor)
		return if hit then hit.Position else nil
	end
	local at = getFloor(root.Position)
	if #delivery.Stack == 0 or not at then
		return
	end
	-- As far apart as the floor allows.
	local edge = 3.4
	while edge > 0.5 do
		local isFloor = true
		for _, corner in { Vector3.new(1, 0, 1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, -1) } do
			local floor = getFloor(root.Position + corner * edge)
			isFloor = isFloor and floor ~= nil and math.abs(floor.Y - at.Y) < 1
		end
		if isFloor then
			break
		end
		edge -= 0.7
	end
	drop(player, delivery, humanoid, root, plot, if isBail then #delivery.Stack else 1, at, math.max(edge, 0))
	notify:FireClient(player, "Fail", if isBail then `Hard landing! Pick your {getWord(delivery, 2)} up again.` else `Rough landing! Pick your {getWord(delivery, 1)} up again.`)
end

-- When they last landed badly, and whether that was a very long fall.
local function getCrash(humanoid: Humanoid): (number, boolean)
	local move, at = humanoid:GetAttribute("PkMove"), humanoid:GetAttribute("PkAt")
	local isBail = move == Parkour.Moves.Bail
	-- A trick that went wrong is a stumble as well, but a short one. Those don't drop anyone.
	local how = humanoid:GetAttribute("PkA")
	local isRough = move == Parkour.Moves.Stumble and typeof(how) == "Vector3" and how.X > 0.55
	return if (isBail or isRough) and type(at) == "number" then at else 0, isBail
end

-- A perfect landing after a big leap now and then turns up a golden box. They only get it at the end of the course.
local random = Random.new()
local function lookForBox(player: Player, delivery: Delivery, humanoid: Humanoid)
	local at, answer = humanoid:GetAttribute("PkAt"), humanoid:GetAttribute("PkB")
	if humanoid:GetAttribute("PkMove") ~= Parkour.Moves.HeroLand or type(at) ~= "number" or at == delivery.LastLeap then
		return
	end
	delivery.LastLeap = at
	if typeof(answer) == "Vector3" and answer.X == Parkour.Results.Perfect and #delivery.Stack > 0 and not delivery.Rescue and Config.Squad.On and random:NextNumber() < Config.Leap.BoxChance then
		delivery.Golden = (delivery.Golden or 0) + 1
		notify:FireClient(player, "Success", "RARE FIND! A golden box was under the roof. Bring it to the end!")
	end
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
			addToStack(delivery, root, dropped.Fighter)
			local speed = getCarrySpeed(player, delivery)
			humanoid.WalkSpeed = speed
			delivery.EarliestFinish = getEarliest(player, plot, root, speed)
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
	if delivery and delivery.Rescue then
		notify:FireClient(player, "Fail", "Bring the boxes to the end of the course first!")
		return
	end
	if delivery and (delivery.Character ~= character or #delivery.Stack + #delivery.Dropped >= Config.MaxStack) then
		return
	end

	if Reveals.isUp(player) then
		notify:FireClient(player, "Fail", "Put your cards away first!")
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

	local runTime = Config.Levels[plot.Level].RunTime
	local current: Delivery = delivery
		or {
			Stack = {},
			Models = {},
			Dropped = {},
			LastTrip = Trips.getCount(root),
			LastCrash = getCrash(humanoid),
			Points = Parkour.getPoints(humanoid),
			Character = character,
			EarliestFinish = 0,
			LastHit = getHit(root),
			RunTime = runTime,
			EndsAt = Workspace:GetServerTimeNow() + runTime, -- later pickups don't extend it
			PickedAt = now,
		}

	current.PickedAt = now
	addToStack(current, root, plot.Fighter)
	deliveries[player] = current

	local speed = getCarrySpeed(player, current)
	humanoid.WalkSpeed = speed

	-- Reaching the zone faster than an honest run from here earns nothing until enough
	-- time has passed. This leaves room for lag, dashing, a Speed Rush, flow and ziplines.
	current.EarliestFinish = getEarliest(player, plot, root, speed)
	showStack(player, current)
	IslandService.nextFighter(plot)
end

-- For SquadService: puts the player on a roof of their own course with these boxes in their hands. From then on it
-- is a run like any other, so shurikens, falls, the time limit and the check for impossible speed all count.
-- onEnd is called once, with the number of boxes that they saved.
function CarryService.startRescue(player: Player, roof: Vector3, boxes: number, runTime: number, onEnd: (saved: number) -> ()): boolean
	local plot = HouseService.getPlot(player)
	local character, humanoid, root = getLivingCharacter(player)
	if deliveries[player] or not plot or not character or not humanoid or not root then
		return false
	end
	character:PivotTo(CFrame.new(roof + Vector3.new(0, 4, 0))) -- facing the safe zone
	root.AssemblyLinearVelocity = Vector3.zero
	Parkour.reset(humanoid)

	local delivery: Delivery = {
		Stack = {},
		Models = {},
		Dropped = {},
		LastTrip = Trips.getCount(root),
		LastCrash = getCrash(humanoid),
		Points = Parkour.getPoints(humanoid),
		Character = character,
		EarliestFinish = 0,
		LastHit = getHit(root),
		RunTime = runTime,
		EndsAt = Workspace:GetServerTimeNow() + runTime,
		PickedAt = os.clock(),
		Rescue = onEnd,
	}
	for _ = 1, math.min(boxes, Config.MaxStack) do
		addToStack(delivery, root, BOX)
	end
	deliveries[player] = delivery
	local speed = getCarrySpeed(player, delivery)
	humanoid.WalkSpeed = speed
	delivery.EarliestFinish = getEarliest(player, plot, root, speed)
	showStack(player, delivery)
	return true
end

local function checkPlayer(player: Player)
	local character, humanoid, root = getLivingCharacter(player)
	local delivery = deliveries[player]

	if not character or not humanoid or not root or (delivery and delivery.Character ~= character) then
		fail(player) -- died, reset or respawned
		return
	end

	-- A giant's beam turned them and their heroes to dust, so they start again from the beginning.
	if GiantBeams.getHit(humanoid) > 0 then
		if GiantBeams.isGone(humanoid) then
			if delivery then
				local what = describe(delivery)
				stopCarrying(player)
				notify:FireClient(player, "Fail", `A giant's beam turned you to dust! You lost {what}.`)
			end
			IslandService.sendHome(player)
		end
		return
	end

	if PowerState.getDo(humanoid) == PowerState.Does.Crows then
		return -- the crows are bringing them back up
	end
	if root.Position.Y < Config.FallHeight or Trips.isGone(root) or MapBuilder.isBesideCourse(root.Position) then
		fail(player)
		IslandService.sendHome(player)
		return
	end

	local plot = HouseService.getPlot(player)
	if not delivery or not plot then
		return
	end

	-- The clock stands still during the cutscene of an ability.
	local scene, sceneAt = PowerState.getScene(humanoid), PowerState.getNumber(humanoid, "PwAt")
	if scene > 0 and sceneAt > (delivery.LastScene or 0) + 0.1 then
		delivery.LastScene = sceneAt
		delivery.EndsAt += scene
		delivery.PickedAt += scene
		show(player, "RunEndsAt", delivery.EndsAt)
	end

	-- Not for the boxes of a squad: a rescue starts in the middle of the course.
	if not delivery.Rescue and BossChase.step(player, root, plot.Level, plot.Stage) then
		local what = describe(delivery)
		stopCarrying(player)
		IslandService.sendHome(player)
		notify:FireClient(player, "Fail", `The Lantern Maw caught you! You lost {what}.`)
		return
	end

	local hit = getHit(root)
	if hit ~= delivery.LastHit then
		delivery.LastHit = hit
		if hit > 0 and root:GetAttribute("ShurikenWay") ~= 0 then -- 0 means that they kicked it away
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
	local crashedAt, isBail = getCrash(humanoid)
	if crashedAt > delivery.LastCrash then
		delivery.LastCrash = crashedAt
		crash(player, delivery, humanoid, root, plot, isBail)
		return
	end
	pickUpDropped(player, delivery, humanoid, root, plot)
	lookForBox(player, delivery, humanoid)

	if #delivery.Stack > 0 and os.clock() >= delivery.EarliestFinish and isInside(plot.SafeZone, root.Position) then
		local count = #delivery.Stack
		local rescue = delivery.Rescue
		if rescue then
			delivery.Rescue = nil -- so stopCarrying doesn't count them as lost
			stopCarrying(player)
			IslandService.sendHome(player)
			rescue(count)
			return
		end
		local isDouble = PlayerData.isDouble(player)
		local hasEscaped = BossChase.isOn(player)
		local style = Parkour.Ranks[Parkour.getRank(Parkour.getPoints(humanoid) - delivery.Points)]
		local reward = math.floor(getReward(player, delivery) * (1 + style.Bonus))
		local delivered: { PlayerData.NewFighter } = {}
		local luck = getLuck(delivery)
		local shown: { Reveals.Hero } = {}
		local index = PlayerData.getIndex(player)
		for _, fighter in delivery.Stack do
			local modifier = HeroRolls.modifier(luck)
			table.insert(delivered, { Id = fighter.Id, Modifier = modifier })
			table.insert(shown, { Id = fighter.Id, Modifier = modifier, New = not index[fighter.Id], Level = plot.Level, Stage = plot.Stage })
			index[fighter.Id] = true
		end

		stopCarrying(player) -- cleared first, so one delivery can never pay twice
		IslandService.sendHome(player)
		-- No waiting between these two, so the Yen and the fighters are saved together.
		if PlayerData.addYen(player, reward) then
			PlayerData.addTime(player, Economy.getProgress(plot.Level, plot.Stage), os.clock() - delivery.PickedAt)
			-- These two are before addFighters, which updates the screen.
			local raised = PlayerData.countDelivery(player, count)
			local hasWon = hasEscaped and PlayerData.countBoss(player)
			local golden = delivery.Golden or 0
			local hasFound = golden > 0 and PlayerData.addGolden(player, golden)
			local isAdded, sold = PlayerData.addFighters(player, delivered)
			if isAdded then
				for place, price in sold do
					shown[place].Sold = price
				end
				Reveals.show(player, shown)
			else
				warn(`Paid {player.UserId}, but the delivered fighters could not be added`)
			end
			local text = if count == 1
				then `Delivered! +¥{reward}`
				else `{count} heroes delivered! x{Config.StackMultipliers[count]} bonus! +¥{reward}`
			if style.Bonus > 0 then
				text ..= ` (Style {style.Name}: +{math.round(style.Bonus * 100)}%)`
			end
			if isDouble then
				text ..= " Double Yen!"
			end
			if raised > 0 then
				text ..= if raised == 1 then " A hero leveled up!" else ` {raised} heroes leveled up!`
			end
			if hasWon then
				text ..= " You escaped the Lantern Maw: +1 golden box!"
			end
			if hasFound then
				text ..= ` You found {if golden == 1 then "a golden box" else `{golden} golden boxes`}!`
			end
			notify:FireClient(player, "Success", text)
		end
		return
	end

	player:SetAttribute("ModifierChance", getLuck(delivery))

	-- Checked after the delivery, so arriving at the last moment still counts.
	if Workspace:GetServerTimeNow() >= delivery.EndsAt then
		local what = describe(delivery)
		stopCarrying(player)
		IslandService.sendHome(player)
		notify:FireClient(player, "Fail", `Time's up! You lost {what}.`)
	end
end

-- One mistake for one player must never stop this for everybody: then nobody would be sent home any more. Whatever goes
-- wrong, a fall still ends the run and leads home.
local warnedAt: { [Player]: number } = {}
local function checkSafely(player: Player)
	local isOk, problem = xpcall(checkPlayer, debug.traceback, player)
	if isOk then
		return
	end
	if os.clock() - (warnedAt[player] or -WARN_INTERVAL) >= WARN_INTERVAL then
		warnedAt[player] = os.clock()
		warn(`Checking {player.UserId} went wrong: {problem}`)
	end
	local _, _, root = getLivingCharacter(player)
	if root and (root.Position.Y < Config.FallHeight or MapBuilder.isBesideCourse(root.Position)) then
		pcall(fail, player)
		pcall(IslandService.sendHome, player)
	end
end

local function updateMovement(player: Player)
	local _, humanoid = getLivingCharacter(player)
	if humanoid then
		local jump = Config.JumpBoosts[PlayerData.getUpgrades(player).Jump]
		humanoid.JumpHeight = Config.BaseJumpHeight * (1 + (if jump then jump.Bonus else 0))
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
	-- These change when the save loads, a boost is bought or a hero's ability is equipped.
	local boosts = { "SpeedLevel", "JumpLevel" }
	for slot = 1, Config.AbilitySlots do
		table.insert(boosts, `Ability{slot}`)
		table.insert(boosts, `Pow{slot}`)
	end
	for _, boost in boosts do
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

	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	Players.PlayerRemoving:Connect(function(player)
		stopCarrying(player)
		lastPickup[player] = nil
		warnedAt[player] = nil
	end)

	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				checkSafely(player)
			end
			task.wait(CHECK_INTERVAL)
		end
	end)
end

return CarryService
