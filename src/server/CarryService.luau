--!strict
-- Picking up, carrying, delivering and dropping fighters. All decided by the server.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Fighters = require(ReplicatedStorage.Shared.Fighters)
local FighterModels = require(script.Parent.FighterModels)
local MapBuilder = require(script.Parent.MapBuilder)
local PlayerData = require(script.Parent.PlayerData)

local notify = ReplicatedStorage.Shared:WaitForChild("Notify") :: RemoteEvent

type Delivery = {
	Fighter: Fighters.Fighter,
	Model: Model,
	Character: Model,
	EarliestFinish: number,
}

local CHECK_INTERVAL = 0.1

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

local function stopCarrying(player: Player): Delivery?
	local delivery = deliveries[player]
	if not delivery then
		return nil
	end
	deliveries[player] = nil
	delivery.Model:Destroy()
	player:SetAttribute("Carrying", nil)

	local humanoid = delivery.Character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.WalkSpeed = Config.BaseWalkSpeed
	end
	return delivery
end

local function fail(player: Player)
	local delivery = stopCarrying(player)
	if delivery then
		notify:FireClient(player, "Fail", `You dropped {delivery.Fighter.Name}! Try again.`)
	end
end

local function pickUp(player: Player, fighter: Fighters.Fighter, map: MapBuilder.Map)
	local now = os.clock()
	if now - (lastPickup[player] or 0) < Config.PickupCooldown then
		return
	end
	lastPickup[player] = now

	local character, humanoid, root = getLivingCharacter(player)
	if deliveries[player] or not character or not humanoid or not root then
		return
	end
	-- A few extra studs allow for network delay.
	local stand = map.Prompt:FindFirstAncestorWhichIsA("BasePart")
	if not stand or (root.Position - stand.Position).Magnitude > Config.PickupDistance + 6 then
		return
	end

	local model = FighterModels.create(fighter, false)
	model.Name = "CarriedFighter"
	local body = model.PrimaryPart :: BasePart
	local overhead = CFrame.new(0, 3.6, 0) * CFrame.Angles(0, 0, math.rad(90))
	model:PivotTo(root.CFrame * overhead)

	local weld = Instance.new("Weld")
	weld.Name = "CarryWeld"
	weld.Part0 = root
	weld.Part1 = body
	weld.C0 = overhead
	weld.Parent = body
	model.Parent = character

	local speed = math.max(Config.BaseWalkSpeed * (1 - fighter.Slow), Config.MinCarrySpeed)
	humanoid.WalkSpeed = speed

	deliveries[player] = {
		Fighter = fighter,
		Model = model,
		Character = character,
		-- Teleporting or speed-hacking to the zone earns nothing until an honest
		-- run could have got there. The 1.3 leaves room for lag.
		EarliestFinish = now + distanceTo(map.SafeZone, root.Position) / (speed * 1.3),
	}
	player:SetAttribute("Carrying", fighter.Id)
end

local function checkPlayer(player: Player, map: MapBuilder.Map)
	local character, _, root = getLivingCharacter(player)
	local delivery = deliveries[player]

	if not character or not root or (delivery and delivery.Character ~= character) then
		fail(player) -- died, reset or respawned
		return
	end

	if root.Position.Y < Config.FallHeight then
		fail(player)
		character:PivotTo(map.Spawn.CFrame + Vector3.new(0, 4, 0))
		root.AssemblyLinearVelocity = Vector3.zero
		return
	end

	if delivery and os.clock() >= delivery.EarliestFinish and isInside(map.SafeZone, root.Position) then
		stopCarrying(player) -- cleared first, so one delivery can never pay twice
		if PlayerData.addYen(player, delivery.Fighter.Reward) then
			notify:FireClient(player, "Success", `{delivery.Fighter.Name} delivered! +¥{delivery.Fighter.Reward}`)
		end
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
		while true do
			for _, player in Players:GetPlayers() do
				checkPlayer(player, map)
			end
			task.wait(CHECK_INTERVAL)
		end
	end)
end

return CarryService
