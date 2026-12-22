--!strict
-- Picking up, stacking, balancing, delivering and dropping fighters. All decided by the server.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local FighterModels = require(script.Parent.FighterModels)
local MapBuilder = require(script.Parent.MapBuilder)
local PlayerData = require(script.Parent.PlayerData)

local notify = ReplicatedStorage.Shared:WaitForChild("Notify") :: RemoteEvent

type Delivery = {
	Stack: { Fighters.Fighter },
	Models: { Model },
	Character: Model,
	EarliestFinish: number,
	EndsAt: number, -- when the run times out, in server time
	Wobble: number,
	LastDirection: Vector3?,
}

local CHECK_INTERVAL = 0.1
local LOOSE_SECONDS = 3 -- how long toppled fighters stay on the ground

-- Fighters lie sideways overhead, so "up" is each body's own X axis.
local FIRST_OFFSET = CFrame.new(0, 3.6, 0) * CFrame.Angles(0, 0, math.rad(90))
local NEXT_OFFSET = CFrame.new(2.05, 0, 0)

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

local function getReward(delivery: Delivery): number
	local total = 0
	for _, fighter in delivery.Stack do
		total += fighter.Reward
	end
	return math.floor(total * Config.StackMultipliers[#delivery.Stack])
end

local function getCarrySpeed(delivery: Delivery): number
	local slow = 0
	for index, fighter in delivery.Stack do
		slow += if index == 1 then fighter.Slow else fighter.Slow * Config.ExtraSlowShare
	end
	return math.max(Config.BaseWalkSpeed * (1 - slow), Config.MinCarrySpeed)
end

-- Attributes are display copies for the client. The delivery table is the truth.
local function showStack(player: Player, delivery: Delivery?)
	player:SetAttribute("StackCount", if delivery then #delivery.Stack else 0)
	player:SetAttribute("StackReward", if delivery then getReward(delivery) else 0)
	player:SetAttribute("Wobble", if delivery then math.round(delivery.Wobble * 100) / 100 else 0)
	player:SetAttribute("RunEndsAt", if delivery then delivery.EndsAt else nil)
	player:SetAttribute("Carrying", if delivery then delivery.Stack[1].Id else nil)
end

-- Lets the tower tumble apart ahead of the player, where they can see it, then cleans it up.
local function scatter(models: { Model }, character: Model)
	local facing = character:GetPivot().Rotation
	for _, model in models do
		local body = model.PrimaryPart
		if not body then
			model:Destroy()
			continue
		end
		local joint = body:FindFirstChild("StackJoint")
		if joint then
			joint:Destroy()
		end
		for _, part in model:GetChildren() do
			if part:IsA("BasePart") then
				part.Massless = false
			end
		end
		body.CanCollide = true
		model.Name = "LooseFighter"
		model.Parent = Workspace

		local spread = CFrame.Angles(0, math.rad(math.random(-50, 50)), 0)
		body.AssemblyLinearVelocity = (facing * spread):VectorToWorldSpace(Vector3.new(0, 12, -18))
		body.AssemblyAngularVelocity = Vector3.new(math.random(-6, 6), math.random(-6, 6), math.random(-6, 6))
		Debris:AddItem(model, LOOSE_SECONDS)
	end
end

local function stopCarrying(player: Player, topple: boolean?): Delivery?
	local delivery = deliveries[player]
	if not delivery then
		return nil
	end
	deliveries[player] = nil

	if topple then
		scatter(delivery.Models, delivery.Character)
	else
		for _, model in delivery.Models do
			model:Destroy()
		end
	end
	showStack(player, nil)

	local humanoid = delivery.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = Config.BaseWalkSpeed
	end
	return delivery
end

local function describe(delivery: Delivery): string
	local count = #delivery.Stack
	return if count == 1 then delivery.Stack[1].Name else `{count} fighters`
end

local function returnToStart(character: Model, root: BasePart, map: MapBuilder.Map)
	character:PivotTo(map.Spawn.CFrame + Vector3.new(0, 4, 0))
	root.AssemblyLinearVelocity = Vector3.zero
end

local function fail(player: Player, topple: boolean?)
	local delivery = stopCarrying(player, topple)
	if not delivery then
		return
	end
	if topple then
		notify:FireClient(player, "Fail", `Your tower of {#delivery.Stack} fell! Stop to steady it.`)
	else
		notify:FireClient(player, "Fail", `You dropped {describe(delivery)}! Try again.`)
	end
end

local function pickUp(player: Player, fighter: Fighters.Fighter, map: MapBuilder.Map)
	local now = os.clock()
	if now - (lastPickup[player] or 0) < Config.PickupCooldown then
		return
	end
	lastPickup[player] = now

	local character, humanoid, root = getLivingCharacter(player)
	if not character or not humanoid or not root then
		return
	end

	local delivery = deliveries[player]
	if delivery and (delivery.Character ~= character or #delivery.Stack >= Config.MaxStack) then
		return
	end

	-- A few extra studs allow for network delay.
	local stand = map.Prompt:FindFirstAncestorWhichIsA("BasePart")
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
			Wobble = 0,
			LastDirection = nil,
		}

	local below = current.Models[#current.Models]
	local support = if below then below.PrimaryPart :: BasePart else root
	local offset = if below then NEXT_OFFSET else FIRST_OFFSET

	local model = FighterModels.create(fighter, false)
	model.Name = `CarriedFighter{#current.Stack + 1}`
	local body = model.PrimaryPart :: BasePart
	model:PivotTo(support.CFrame * offset)

	-- StackClient sways the tower by moving each joint's C0 on the player's own screen.
	-- The server's copy stays straight.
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

	local speed = getCarrySpeed(current)
	humanoid.WalkSpeed = speed
	-- Reaching the zone faster than an honest run from here earns nothing until enough
	-- time has passed. The 1.3 leaves room for lag.
	current.EarliestFinish = now + distanceTo(map.SafeZone, root.Position) / (speed * 1.3)
	showStack(player, current)
end

-- Returns true when the tower falls.
local function updateWobble(
	player: Player,
	delivery: Delivery,
	humanoid: Humanoid,
	root: BasePart,
	deltaTime: number
): boolean
	local count = #delivery.Stack
	if count < 2 then
		return false
	end

	local velocity = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	local effort = math.clamp(velocity.Magnitude / humanoid.WalkSpeed, 0, 1)
	local airborne = humanoid.FloorMaterial == Enum.Material.Air
	local wobble = delivery.Wobble

	if airborne then
		wobble += Config.AirWobble * (count - 1) * deltaTime
	end

	if effort > 0.2 then
		-- Squared, so walking gently on a thumbstick is much safer than running.
		wobble += Config.WalkWobble[count] * effort * effort * deltaTime

		local direction = velocity.Unit
		if delivery.LastDirection then
			wobble += delivery.LastDirection:Angle(direction) * Config.TurnWobble * (count - 1)
		end
		delivery.LastDirection = direction
	else
		delivery.LastDirection = nil
		if not airborne then
			wobble -= Config.SteadyRate * deltaTime
		end
	end

	delivery.Wobble = math.clamp(wobble, 0, 1)
	player:SetAttribute("Wobble", math.round(delivery.Wobble * 100) / 100)
	return delivery.Wobble >= 1
end

local function checkPlayer(player: Player, map: MapBuilder.Map, deltaTime: number)
	local character, humanoid, root = getLivingCharacter(player)
	local delivery = deliveries[player]

	if not character or not humanoid or not root or (delivery and delivery.Character ~= character) then
		fail(player) -- died, reset or respawned
		return
	end

	if root.Position.Y < Config.FallHeight then
		fail(player)
		returnToStart(character, root, map)
		return
	end

	if not delivery then
		return
	end

	if os.clock() >= delivery.EarliestFinish and isInside(map.SafeZone, root.Position) then
		local count = #delivery.Stack
		local reward = getReward(delivery)
		stopCarrying(player) -- cleared first, so one delivery can never pay twice
		if PlayerData.addYen(player, reward) then
			local text = if count == 1
				then `{delivery.Stack[1].Name} delivered! +¥{reward}`
				else `{count} fighters delivered! x{Config.StackMultipliers[count]} bonus! +¥{reward}`
			notify:FireClient(player, "Success", text)
		end
		return
	end

	-- Checked after the delivery, so arriving at the last moment still counts.
	if Workspace:GetServerTimeNow() >= delivery.EndsAt then
		stopCarrying(player)
		returnToStart(character, root, map)
		notify:FireClient(player, "Fail", `Time's up! You lost {describe(delivery)}.`)
		return
	end

	if updateWobble(player, delivery, humanoid, root, deltaTime) then
		fail(player, true)
	end
end

function CarryService.start(map: MapBuilder.Map, fighter: Fighters.Fighter)
	map.Prompt.Triggered:Connect(function(player)
		pickUp(player, fighter, map)
	end)

	Players.PlayerRemoving:Connect(function(player)
		stopCarrying(player)
		lastPickup[player] = nil
	end)

	task.spawn(function()
		local deltaTime = CHECK_INTERVAL
		while true do
			for _, player in Players:GetPlayers() do
				checkPlayer(player, map, deltaTime)
			end
			deltaTime = task.wait(CHECK_INTERVAL)
		end
	end)
end

return CarryService
