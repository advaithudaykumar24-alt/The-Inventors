--!strict
-- Small copies of fighters that follow each player. The server says who follows in the
-- attributes Pet1 to Pet5 of the player's folder Display, and every device draws them for itself, so they move
-- smoothly and cost the server nothing. They can't touch, push or block anything.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Display = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Display"))

local SCALE = 0.4
local BODY_HEIGHT = 3 * SCALE -- from a pet's feet to the middle of its body
local FOLLOW_SPEED = 7
local TURN_SPEED = 9
local HOP_HEIGHT = 0.85
local HOP_SPEED = 18 -- radians a second. A hop is a whole turn
local PACE_SPEED = 12 -- how fast the hops grow when it sets off, and fade when it stops
local LEAN, NOD, SWAY = math.rad(9), math.rad(11), math.rad(7)
local LONGEST_FRAME = 1 / 20
local CATCH_UP = 45 -- studs behind before it jumps straight to its place, as after a portal
local DRAW_DISTANCE = 180

-- Places behind the player: studs to the side, and back.
local PLACES = {
	Vector3.new(-1.8, 0, 3.6),
	Vector3.new(1.8, 0, 3.6),
	Vector3.new(0, 0, 5.8),
	Vector3.new(-3.6, 0, 6),
	Vector3.new(3.6, 0, 6),
}

type Pet = {
	Model: Model,
	Position: Vector3?, -- nil until it is first drawn
	Facing: CFrame,
	Phase: number, -- of its hops. They don't all start at the same one, so they don't hop together
	Pace: number, -- how fast it goes, from 0 to 1
}

local Pets = {}

local folder = Instance.new("Folder")
folder.Name = "Pets"

local owned: { [Player]: { Pet } } = {}
local latest: { [Player]: number } = {}

local function clear(player: Player)
	for _, pet in owned[player] or {} do
		pet.Model:Destroy()
	end
	owned[player] = nil
end

local function rebuild(player: Player)
	latest[player] = (latest[player] or 0) + 1
	local mine = latest[player]
	task.wait() -- several can change at once
	if latest[player] ~= mine then
		return
	end
	local display = player:FindFirstChild("Display")
	if not display then
		return -- they left
	end
	local models: { Model } = {}
	local pictures = ReplicatedStorage:WaitForChild("FighterPictures")
	for index = 1, #PLACES do
		local name = display:GetAttribute(`Pet{index}`)
		if type(name) == "string" then
			-- The model of a new modifier can arrive just after the attribute.
			local source = pictures:WaitForChild(name, 10)
			if source and source:IsA("Model") then
				table.insert(models, source)
			end
		end
	end
	if latest[player] ~= mine then
		return -- it changed again, or they left, while this waited
	end

	-- Pets keep their places, so choosing one more doesn't make the others jump.
	local before = owned[player] or {}
	local pets: { Pet } = {}
	for index, source in models do
		local model = source:Clone()
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.Anchored = true
				part.CanCollide = false
				part.CanTouch = false
				part.CanQuery = false
				part.CastShadow = false
			elseif part:IsA("Light") then
				part:Destroy() -- five lights this close together turn the ground white
			end
		end
		model:ScaleTo(SCALE)
		local old = before[index]
		local pet: Pet = {
			Model = model,
			Position = if old then old.Position else nil,
			Facing = if old then old.Facing else CFrame.identity,
			Phase = if old then old.Phase else index * 1.3,
			Pace = if old then old.Pace else 0,
		}
		table.insert(pets, pet)
	end
	clear(player)
	owned[player] = pets
end

local function draw(deltaTime: number)
	local camera = Workspace.CurrentCamera
	for player, pets in owned do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local shown = root ~= nil
			and root:IsA("BasePart")
			and humanoid ~= nil
			and (not camera or (root.Position - camera.CFrame.Position).Magnitude < DRAW_DISTANCE)
		if not shown then
			for _, pet in pets do
				pet.Model.Parent = nil
				pet.Position = nil
			end
			continue
		end

		local body = root :: BasePart
		local person = humanoid :: Humanoid
		local look = body.CFrame.LookVector * Vector3.new(1, 0, 1)
		local facing = if look.Magnitude > 0.01 then CFrame.lookAt(Vector3.zero, look) else CFrame.identity
		local legs = if person.RigType == Enum.HumanoidRigType.R6 then 2 else person.HipHeight
		local feet = body.Position - Vector3.new(0, body.Size.Y / 2 + legs, 0)
		for index, pet in pets do
			local goal = feet + facing * PLACES[index]
			local position = pet.Position
			if not position or (goal - position).Magnitude > CATCH_UP then
				position = goal
				pet.Facing = facing
			end
			local moved = (position :: Vector3):Lerp(goal, 1 - math.exp(-FOLLOW_SPEED * deltaTime))
			local step = (moved - position :: Vector3) * Vector3.new(1, 0, 1)
			local speed = step.Magnitude / math.max(deltaTime, 0.001)

			-- They look where they are going, and the same way as the player when they stop.
			local wanted = if speed > 2 then CFrame.lookAt(Vector3.zero, step) else facing
			pet.Facing = pet.Facing:Lerp(wanted, 1 - math.exp(-TURN_SPEED * deltaTime))
			pet.Position = moved
			-- Round hops: it leans into its run, looks up on the way up and down on the way down, and sways from side to
			-- side. Adding up the frames is smoother than os.clock(), which is read a little earlier or later in each.
			local frame = math.min(deltaTime, LONGEST_FRAME)
			pet.Pace += (math.clamp(speed / 12, 0, 1) - pet.Pace) * (1 - math.exp(-PACE_SPEED * frame))
			pet.Phase = (pet.Phase + HOP_SPEED * frame) % (4 * math.pi)
			local hop = (1 - math.cos(pet.Phase)) / 2 * HOP_HEIGHT * pet.Pace
			local lean = CFrame.Angles((math.sin(pet.Phase) * NOD - LEAN) * pet.Pace, 0, math.sin(pet.Phase / 2) * SWAY * pet.Pace)
			pet.Model:PivotTo(CFrame.new(moved + Vector3.new(0, BODY_HEIGHT + hop, 0)) * pet.Facing * lean)
			if pet.Model.Parent ~= folder then
				pet.Model.Parent = folder
			end
		end
	end
end

local function onPlayerAdded(player: Player)
	local display = Display.of(player)
	if not display then
		return
	end
	for index = 1, #PLACES do
		display:GetAttributeChangedSignal(`Pet{index}`):Connect(function()
			rebuild(player)
		end)
	end
	rebuild(player)
end

function Pets.start()
	folder.Parent = Workspace
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(function(player)
		clear(player)
		latest[player] = nil
	end)
	RunService.RenderStepped:Connect(draw)
end

return Pets
