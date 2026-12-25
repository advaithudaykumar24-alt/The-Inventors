--!strict
-- For show only: moves the body of every player, on every device. It is the only script that does, because two
-- of them would fight over the joints. In every frame it puts these on top of each other:
--   1. Locomotion: standing, walking, running, jumping and landing
--   2. PlayerMoves: a double jump, a dash, a glide and the other abilities
--   3. ParkourPoses: vaults, wall runs, slides, tricks and the rest of the parkour
--   4. CarryPose: the crouch of someone who carries heroes, and where the heroes and their box are
-- AbilityEffects and ParkourEffects add light and dust to the moves, and CameraKick moves the player's own
-- camera.
--
-- A pose only exists while a frame is drawn. It goes on just before that, and comes off before the next physics
-- step, so it never changes what a player bumps into.
--
-- Roblox's own animations still show for players who swim, sit or do an emote, for players far away, and in a
-- place without ReplicatedStorage.PlayerClips.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Parkour = require(Shared:WaitForChild("Simulation"):WaitForChild("Parkour")) :: any
local AbilityEffects = require(script.Parent:WaitForChild("AbilityEffects"))
local CameraKick = require(script.Parent:WaitForChild("CameraKick"))
local CarryPose = require(script.Parent:WaitForChild("CarryPose"))
local Locomotion = require(script.Parent:WaitForChild("Locomotion"))
local ParkourEffects = require(script.Parent:WaitForChild("ParkourEffects"))
local ParkourPoses = require(script.Parent:WaitForChild("ParkourPoses"))
local PlayerMoves = require(script.Parent:WaitForChild("PlayerMoves"))
local R15Pose = require(script.Parent:WaitForChild("R15Pose"))

local DRAW_DISTANCE = 200 -- studs
local LONGEST_FRAME = 1 / 20 -- a slow frame moves a pose this many seconds at most
local FLOOR = 6 -- studs below the middle of a player to look for what they stand on
local STUMBLE, SUDDEN = 0.07, 12 -- seconds in the air that don't count, and the speed upwards or down that does at once
local OWN_TIME = 0.15 -- seconds to change between these animations and Roblox's
local RUSH_TIME = 0.18 -- seconds to get into the run of a Speed Rush, and out of it
local FLOW_ON, FLOW_OFF = 75, 55 -- with this much flow players run like that too, until it falls below the second
local LEAPS_FROM = 25 -- studs a second upwards. Slower is no jump.
local DASH_TURN = 0.05 -- seconds for the body to follow another direction in a dash
local WATER = 4 -- studs above the middle of a player to look for the surface

local player = Players.LocalPlayer
local flat = Vector3.new(1, 0, 1)

-- Attributes on the HumanoidRootPart that go up when something starts, and by how much at least. The server can
-- correct a time a little, and that isn't a new start.
local SIGNALS = { AirJumpAt = 0.1, DashReady = 1, NinjaReady = 1, SwordsmanReady = 1, SorcererReady = 1 }
local DASHES = { Dash = true, Slide = true, AirDash = true }

type Someone = {
	Character: Model,
	Root: BasePart,
	Humanoid: Humanoid,
	Body: R15Pose.Body,
	Walker: Locomotion.Walker,
	Moves: { PlayerMoves.Playing },
	Parkour: ParkourPoses.Showing,
	Flows: boolean, -- has a lot of flow
	Seen: { [string]: number }, -- the signals
	Stack: number, -- heroes they carry
	Side: number, -- of the next dash
	Own: number, -- how much of these animations shows instead of Roblox's, from 0 to 1
	Air: number, -- seconds since they stood on something
	Leaps: boolean, -- already saw this jump
	Rush: number, -- how much of a Speed Rush shows, from 0 to 1
	RushUntil: number, -- in os.clock()
	HighUntil: number,
}

local people: { [Model]: Someone } = {}
local posed: { [Someone]: boolean } = {}
local hasClips = Locomotion.load()

local overGround = RaycastParams.new()
overGround.RespectCanCollide = true
local onlyTerrain = RaycastParams.new()
onlyTerrain.FilterType = Enum.RaycastFilterType.Include
onlyTerrain.FilterDescendantsInstances = { Workspace.Terrain }
onlyTerrain.IgnoreWater = false

local function getNumber(item: Instance, name: string): number
	local value = item:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

local function meet(owner: Player, character: Model): Someone?
	local root, humanoid = character:FindFirstChild("HumanoidRootPart"), character:FindFirstChildOfClass("Humanoid")
	if not root or not root:IsA("BasePart") or not humanoid or humanoid.Health <= 0 then
		return nil
	end
	local body = R15Pose.getBody(character)
	if not body then
		return nil -- still arriving
	end
	local seen: { [string]: number } = {}
	for name in SIGNALS do
		seen[name] = getNumber(root, name)
	end
	return {
		Character = character,
		Root = root,
		Humanoid = humanoid,
		Body = body,
		Walker = Locomotion.create(),
		Moves = {},
		Parkour = ParkourPoses.create(),
		Flows = false,
		Seen = seen,
		Stack = getNumber(owner, "StackCount"),
		Side = 1,
		Own = if hasClips then 1 else 0,
		Air = 0,
		Leaps = false,
		Rush = 0,
		RushUntil = 0,
		HighUntil = 0,
	}
end

local function leave(someone: Someone)
	someone.RushUntil, someone.HighUntil = 0, 0 -- ends their effects
	PlayerMoves.clear(someone.Moves)
	R15Pose.putBack(someone.Body)
	R15Pose.forget(someone.Character)
	CarryPose.drop(someone.Character)
	posed[someone] = nil
	people[someone.Character] = nil
end

-- True once for every start.
local function hasStarted(someone: Someone, name: string): boolean
	local value, seen = getNumber(someone.Root, name), someone.Seen[name]
	if math.abs(value - seen) < SIGNALS[name] then
		return false
	end
	someone.Seen[name] = value
	return value > seen -- it goes down when the server refuses it after all
end

local function hasRobot(owner: Player): boolean
	for slot = 1, Config.AbilitySlots do
		if owner:GetAttribute(`Ability{slot}`) == "Robot" then
			return true
		end
	end
	return false
end

local function start(someone: Someone, move: string, effect: string, side: number?, isOn: (() -> boolean)?)
	local playing = PlayerMoves.start(someone.Moves, move, side)
	AbilityEffects.play(effect, someone.Character, someone.Root, isOn or function()
		return not playing.Over and not playing.Stopped
	end)
end

-- How far to the left someone goes, in degrees, seen from where they look.
local function getTurn(root: BasePart, over: Vector3): number
	local ahead = root.CFrame:VectorToObjectSpace(over)
	return math.deg(math.atan2(-ahead.X, -ahead.Z))
end

-- Starts a move for everything new that this player does.
local function listen(owner: Player, someone: Someone, isShown: boolean)
	local root, now, abilities = someone.Root, os.clock(), Config.Abilities
	local jumps, dashes = hasStarted(someone, "AirJumpAt"), hasStarted(someone, "DashReady")
	local high, rush = hasStarted(someone, "NinjaReady"), hasStarted(someone, "SwordsmanReady")
	local glides = hasStarted(someone, "SorcererReady")
	local stack = getNumber(owner, "StackCount")
	local lifts = stack > someone.Stack and hasRobot(owner)
	someone.Stack = stack
	if high then
		someone.HighUntil = now + abilities.Ninja.Time
	end
	if rush then
		someone.RushUntil = now + abilities.Swordsman.Time
	end
	if not isShown then
		return
	end

	local inAir = root:GetAttribute("InAir") == true
	if high then
		start(someone, "Ninja", "Ninja", nil, function()
			return os.clock() < someone.HighUntil
		end)
	end
	if rush then
		start(someone, "Swordsman", "Swordsman", nil, function()
			return os.clock() < someone.RushUntil
		end)
	end
	if glides then
		start(someone, "Sorcerer", "Sorcerer")
	elseif getNumber(root, "GlideEnds") == 0 then
		PlayerMoves.stop(someone.Moves, "Sorcerer") -- they landed, or jumped again
	end
	if lifts then
		start(someone, "Robot", "Robot")
	end
	if jumps then
		local move, side = PlayerMoves.pickJump(someone.Seen.AirJumpAt)
		start(someone, move, "DoubleJump", side)
		if owner == player then
			CameraKick.play("DoubleJump", 0)
		end
	end
	if dashes then
		local runsOn = someone.Humanoid.MoveDirection.Magnitude > 0.1
		start(someone, if inAir then "AirDash" elseif runsOn then "Slide" else "Dash", "Dash", someone.Side)
		someone.Side = -someone.Side
		local camera = Workspace.CurrentCamera
		if owner == player and camera then
			local over = root.AssemblyLinearVelocity * flat
			CameraKick.play("Dash", if over.Magnitude > 1 then -camera.CFrame.RightVector:Dot(over.Unit) else 0)
		end
	end
end

local function sense(someone: Someone, deltaTime: number, isShown: boolean): Locomotion.Senses
	local root = someone.Root
	local velocity = root.AssemblyLinearVelocity
	local inAir = root:GetAttribute("InAir") == true
	someone.Air = if inAir then someone.Air + deltaTime else 0
	if someone.Air < STUMBLE and math.abs(velocity.Y) < SUDDEN then
		inAir = false -- a small step down
	end

	-- A High Jump throws up light with every jump.
	if not inAir then
		someone.Leaps = false
	elseif not someone.Leaps then
		someone.Leaps = true
		if isShown and velocity.Y > LEAPS_FROM and os.clock() < someone.HighUntil then
			AbilityEffects.play("Leap", someone.Character, root, function()
				return false
			end)
		end
	end

	-- Someone who stands on a moving platform doesn't walk.
	local over = velocity
	if not inAir then
		overGround.CollisionGroup = root.CollisionGroup -- players pass through each other
		local hit = Workspace:Raycast(root.Position, Vector3.new(0, -FLOOR, 0), overGround)
		if hit then
			over -= (hit.Instance :: BasePart):GetVelocityAtPosition(hit.Position)
		end
	end
	local flow = Parkour.getFlow(someone.Humanoid)
	someone.Flows = flow >= (if someone.Flows then FLOW_OFF else FLOW_ON)
	local rushes = if someone.Flows or os.clock() < someone.RushUntil then deltaTime else -deltaTime
	someone.Rush = math.clamp(someone.Rush + rushes / RUSH_TIME, 0, 1)
	return { Velocity = over, Facing = root.CFrame, InAir = inAir, Rise = velocity.Y, Rush = someone.Rush }
end

local function isBusy(someone: Someone): boolean
	local root, humanoid = someone.Root, someone.Humanoid
	if humanoid.Sit or root:GetAttribute("currentlyPlayingEmote") then
		return true
	end
	if someone.Air == 0 then
		return false
	end
	local hit = Workspace:Raycast(root.Position + Vector3.new(0, WATER, 0), Vector3.new(0, -WATER, 0), onlyTerrain)
	return humanoid:GetState() == Enum.HumanoidStateType.Swimming or (hit ~= nil and hit.Material == Enum.Material.Water)
end

local function animate(owner: Player, someone: Someone, deltaTime: number, isNear: boolean, isShown: boolean)
	local root, body, moves = someone.Root, someone.Body, someone.Moves
	listen(owner, someone, isShown)
	if not isShown then
		PlayerMoves.clear(moves)
	end
	local senses = sense(someone, deltaTime, isShown)
	local usesOwn = hasClips and isNear and not isBusy(someone)
	someone.Own = math.clamp(someone.Own + (if usesOwn then deltaTime else -deltaTime) / OWN_TIME, 0, 1)
	if someone.Own == 0 and #moves == 0 and not CarryPose.isCarrying(someone.Character) then
		CarryPose.drop(someone.Character)
		body.Shown = nil
		return
	end

	local pose: R15Pose.Pose
	if someone.Own > 0 then
		pose = Locomotion.step(someone.Walker, senses, deltaTime)
	end
	if someone.Own < 1 then
		local theirs = R15Pose.read(body)
		if someone.Own > 0 then
			R15Pose.blend(theirs, pose, R15Pose.smooth(someone.Own))
		end
		pose = theirs
	end

	-- The whole body points to where a dash goes, until the player looks there too.
	local over = root.AssemblyLinearVelocity * flat
	for _, playing in moves do
		if DASHES[playing.Name] and not playing.Stopped and over.Magnitude > 8 then
			local turn = getTurn(root, over)
			local away = (turn - playing.Turn + 180) % 360 - 180
			playing.Turn += if playing.Now == 0 then away else away * (1 - math.exp(-deltaTime / DASH_TURN))
		end
	end
	local stands = PlayerMoves.apply(moves, pose, deltaTime, senses.InAir, someone.Walker.Planted * someone.Own)
	local carries = CarryPose.isCarrying(someone.Character)
	local shown = ParkourPoses.apply(someone.Parkour, someone.Humanoid, root, pose, deltaTime, not isShown, carries)
	for _, began in shown.Began do
		if someone.Parkour.Look > 0 then
			for _, playing in moves do
				playing.Stopped = playing.Stopped or playing.Now
			end
		end
		if isShown then
			ParkourEffects.play(began, someone.Character, root, someone.Humanoid)
		end
	end
	if owner == player then
		ParkourEffects.steerCamera(someone.Humanoid)
	end
	stands = R15Pose.mix(stands, if shown.Stands then 1 else 0, shown.Share)
	if stands > 0 then
		R15Pose.plant(body, pose, stands)
	end
	CarryPose.apply(someone.Character, root, body, pose, deltaTime, shown.Share, shown.Hands)
	R15Pose.put(body, pose)
	posed[someone] = true
end

local function putBack()
	for someone in posed do
		R15Pose.putBack(someone.Body)
	end
	table.clear(posed)
end

RunService.PreSimulation:Connect(putBack)
RunService:BindToRenderStep("PlayerAnimator", Enum.RenderPriority.Character.Value, function(frame)
	putBack()
	local deltaTime = math.min(frame, LONGEST_FRAME)
	local camera = Workspace.CurrentCamera
	local isCalm = GuiService.ReducedMotionEnabled
	local here: { [Model]: boolean } = {}
	for _, owner in Players:GetPlayers() do
		local character = owner.Character
		if not character or not character:IsDescendantOf(Workspace) then
			continue
		end
		local someone = people[character] or meet(owner, character)
		if not someone or someone.Humanoid.Health <= 0 or not someone.Root:IsDescendantOf(character) then
			continue
		end
		people[character], here[character] = someone, true
		local isNear = camera ~= nil and (camera.CFrame.Position - someone.Root.Position).Magnitude <= DRAW_DISTANCE
		animate(owner, someone, deltaTime, isNear, isNear and not isCalm)
	end
	for character, someone in people do
		if not here[character] then
			leave(someone)
		end
	end
end)