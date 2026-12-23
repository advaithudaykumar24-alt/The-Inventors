--!strict
-- Picking up, stacking, delivering and dropping fighters. All decided by the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local CafeService = require(script.Parent.CafeService)
local EventService = require(script.Parent.EventService)
local FighterModels = require(script.Parent.FighterModels)
local HeroRolls = require(script.Parent.HeroRolls)
local HouseService = require(script.Parent.HouseService)
local IslandService = require(script.Parent.IslandService)
local MapBuilder = require(script.Parent.MapBuilder)
local PlayerData = require(script.Parent.PlayerData)

local notify = ReplicatedStorage.Shared:WaitForChild("Notify") :: RemoteEvent
local reveal = ReplicatedStorage.Shared:WaitForChild("Reveal") :: RemoteEvent -- Client/HeroReveal shows it

type Delivery = {
	Stack: { Fighters.Fighter },
	Models: { Model },
	Character: Model,
	EarliestFinish: number,
	EndsAt: number, -- when the run times out, in server time
}

local CHECK_INTERVAL = 0.1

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

local function getReward(player: Player, delivery: Delivery): number
	local total = 0
	for _, fighter in delivery.Stack do
		total += fighter.Reward * Config.Levels[fighter.Level].Income
	end
	local bonus = Config.DeliveryBonuses[PlayerData.getUpgrades(player).DeliveryBonus]
	local multiplier = (if bonus then bonus.Multiplier else 1) * EventService.getReward() * (1 + CafeService.getBonus(player, "Yen"))
	return math.floor(total * Config.StackMultipliers[#delivery.Stack] * multiplier)
end

-- Walking speed with the player's speed boost and food, before any slowdown from carrying.
local function getWalkSpeed(player: Player): number
	local boost = Config.SpeedBoosts[PlayerData.getUpgrades(player).Speed]
	return Config.BaseWalkSpeed * (1 + (if boost then boost.Bonus else 0) + CafeService.getBonus(player, "Speed"))
end

local function getCarrySpeed(player: Player, delivery: Delivery): number
	local slow = 0
	for index, fighter in delivery.Stack do
		slow += if index == 1 then fighter.Slow else fighter.Slow * Config.ExtraSlowShare
	end
	local first = delivery.Stack[1]
	if first and first.Class == "Robot" then
		slow *= 1 - Config.Abilities.Robot.Strength * Config.AbilityPower[first.Rarity]
	end
	return math.max(getWalkSpeed(player) * (1 - slow), Config.MinCarrySpeed)
end

-- The chance of a modifier if the run ended now.
local function getLuck(player: Player, delivery: Delivery): number
	local left = delivery.EndsAt - Workspace:GetServerTimeNow()
	return math.min(HeroRolls.modifierChance(1 - left / Config.RunTime) * EventService.getLuck() * (1 + CafeService.getBonus(player, "Luck")), 1)
end

-- Attributes are display copies for the client. The delivery table is the truth.
local function showStack(player: Player, delivery: Delivery?)
	player:SetAttribute("StackCount", if delivery then #delivery.Stack else 0)
	player:SetAttribute("StackReward", if delivery then getReward(player, delivery) else 0)
	player:SetAttribute("ModifierChance", if delivery then getLuck(player, delivery) else nil)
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
	showStack(player, nil)
	delivery.Character:SetAttribute("Ability", nil)

	local humanoid = delivery.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = getWalkSpeed(player)
	end
	return delivery
end

local function describe(delivery: Delivery): string
	local count = #delivery.Stack
	return if count == 1 then "a mystery hero" else `{count} mystery heroes`
end

local function fail(player: Player)
	local delivery = stopCarrying(player)
	if delivery then
		notify:FireClient(player, "Fail", `You dropped {describe(delivery)}! Try again.`)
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
	if delivery and (delivery.Character ~= character or #delivery.Stack >= Config.MaxStack) then
		return
	end

	-- Checked before every pickup, so a delivery always fits in the inventory.
	if not PlayerData.isLoaded(player) then
		notify:FireClient(player, "Fail", "Your save is still loading. Try again in a moment.")
		return
	end
	if not PlayerData.canHold(player, (if delivery then #delivery.Stack else 0) + 1) then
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
			Models = {},
			Character = character,
			EarliestFinish = 0,
			EndsAt = Workspace:GetServerTimeNow() + Config.RunTime, -- later pickups don't extend it
		}

	local below = current.Models[#current.Models]
	local support = if below then below.PrimaryPart :: BasePart else root
	local offset = if below then NEXT_OFFSET else FIRST_OFFSET

	local fighter = plot.Fighter
	local model = FighterModels.createMystery(false) -- a secret until the safe zone
	model.Name = `CarriedFighter{#current.Stack + 1}`
	local body = model.PrimaryPart :: BasePart
	model:PivotTo(support.CFrame * offset)

	local joint = Instance.new("Weld")
	joint.Name = "StackJoint"
	joint.Part0 = support
	joint.Part1 = body
	joint.C0 = offset
	joint.Parent = body
	model.Parent = character

	table.insert(current.Stack, fighter)
	table.insert(current.Models, model)
	deliveries[player] = current

	local speed = getCarrySpeed(player, current)
	humanoid.WalkSpeed = speed
	-- Only the first fighter's ability works. Simulation/PlayerMovement reads these.
	local first = current.Stack[1]
	character:SetAttribute("AbilityPower", Config.AbilityPower[first.Rarity])
	character:SetAttribute("Ability", first.Class)

	-- Reaching the zone faster than an honest run from here earns nothing until enough
	-- time has passed. This leaves room for lag, dashing and the shortcut.
	local allowance = 1.3 * Config.Shortcut.Speed
	current.EarliestFinish = now + distanceTo(plot.SafeZone, root.Position) / (speed * allowance)
	showStack(player, current)
	IslandService.nextFighter(plot)
end

local function checkPlayer(player: Player)
	local character, humanoid, root = getLivingCharacter(player)
	local delivery = deliveries[player]

	if not character or not humanoid or not root or (delivery and delivery.Character ~= character) then
		fail(player) -- died, reset or respawned
		return
	end

	if root.Position.Y < Config.FallHeight or MapBuilder.isBesideCourse(root.Position) then
		fail(player)
		IslandService.sendHome(player)
		return
	end

	local plot = HouseService.getPlot(player)
	if not delivery or not plot then
		return
	end

	if os.clock() >= delivery.EarliestFinish and isInside(plot.SafeZone, root.Position) then
		local count = #delivery.Stack
		local reward = getReward(player, delivery)
		local delivered: { PlayerData.NewFighter } = {}
		local luck = getLuck(player, delivery)
		local shown: { { Id: string, Modifier: string?, New: boolean } } = {}
		local index = PlayerData.getIndex(player)
		for _, fighter in delivery.Stack do
			local modifier = HeroRolls.modifier(luck)
			table.insert(delivered, { Id = fighter.Id, Modifier = modifier })
			table.insert(shown, { Id = fighter.Id, Modifier = modifier, New = not index[fighter.Id] })
			index[fighter.Id] = true
		end

		stopCarrying(player) -- cleared first, so one delivery can never pay twice
		IslandService.sendHome(player)
		IslandService.nextParkour(player)
		-- No waiting between these two, so the Yen and the fighters are saved together.
		if PlayerData.addYen(player, reward) then
			if PlayerData.addFighters(player, delivered) then
				reveal:FireClient(player, shown)
			else
				warn(`Paid {player.UserId}, but the delivered fighters could not be added`)
			end
			local text = if count == 1
				then `Delivered! +¥{reward}`
				else `{count} heroes delivered! x{Config.StackMultipliers[count]} bonus! +¥{reward}`
			notify:FireClient(player, "Success", text)
		end
		return
	end

	player:SetAttribute("ModifierChance", getLuck(player, delivery))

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
		humanoid.JumpHeight = Config.BaseJumpHeight * (1 + (if jump then jump.Bonus else 0) + CafeService.getBonus(player, "Jump"))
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
	-- These change when the save loads and when a boost is bought.
	for _, boost in { "SpeedLevel", "JumpLevel" } do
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
