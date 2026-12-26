--!strict
-- For show only: moves the body of every player, on every device. It is the only script that does, because two
-- of them would fight over the joints. In every frame it puts these on top of each other:
--   1. Locomotion: standing, walking, running, jumping and landing
--   2. PlayerMoves: a double jump, a dash, a glide and the other abilities
--   3. ParkourPoses: vaults, wall runs, slides, tricks and the rest of the parkour
--   4. CarryPose: the crouch of someone who carries heroes, and where the heroes and their box are
-- Someone who died goes down with Faint instead, until they are back.
-- PoseGlide makes the changes between all of these smooth, before the feet are put on the ground.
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
local Faint = require(script.Parent:WaitForChild("Faint"))
local Locomotion = require(script.Parent:WaitForChild("Locomotion"))
local ParkourEffects = require(script.Parent:WaitForChild("ParkourEffects"))
local ParkourPoses = require(script.Parent:WaitForChild("ParkourPoses"))
local PlayerMoves = require(script.Parent:WaitForChild("PlayerMoves"))
local PoseGlide = require(script.Parent:WaitForChild("PoseGlide"))
local PowerState = require(Shared:WaitForChild("Simulation"):WaitForChild("PowerState"))
local R15Pose = require(script.Parent:WaitForChild("R15Pose"))
require(script.Parent:WaitForChild("PowerMoves")) -- these two add the ten hero abilities to PlayerMoves and AbilityEffects
require(script.Parent:WaitForChild("PowerEffects"))

local DRAW_DISTANCE = 200 -- studs
local LONGEST_FRAME = 1 / 20 -- a slow frame moves a pose this many seconds at most
local FLOOR = 6 -- studs below the middle of a player to look for what they stand on
local STUMBLE, SUDDEN = 0.07, 12 -- seconds in the air that don't count, and the speed upwards or down that does at once
local OWN_TIME = 0.15 -- seconds to change between these animations and Roblox's
local RUSH_TIME = 0.18 -- seconds to get into the run of a Speed Rush, and out of it
local FLOW_ON, FLOW_OFF = 75, 55 -- with this much flow players run like that too, until it falls below the second
local DASH_TURN = 0.05 -- seconds for the body to follow another direction in a dash
local WATER = 4 -- studs above the middle of a player to look for the surface

local player = Players.LocalPlayer
local flat = Vector3.new(1, 0, 1)

-- Attributes on the HumanoidRootPart that go up when something starts, and by how much at least. The server can
-- correct a time a little, and that isn't a new start.
local SIGNALS = { AirJumpAt = 0.1, DashReady = 1, NinjaReady = 1, SwordsmanReady = 1, SorcererReady = 1 }
local DASHES = { Dash = true, Slide = true, AirDash = true, Ninja = true }

type Someone = {
	Character: Model,
	Root: BasePart,
	Humanoid: Humanoid,
	Body: R15Pose.Body,
	Walker: Locomotion.Walker,
	Moves: { PlayerMoves.Playing },
	Parkour: ParkourPoses.Showing,
	Glide: PoseGlide.Glide,
	Flows: boolean, -- has a lot of flow
	Seen: { [string]: number }, -- the signals
	Powers: { [string]: number }, -- when they used each of the hero abilities last
	Does: number, -- which of those moved them in the last frame: PowerState.Does
	Bounced: number, -- when something bounced off them last
	Stack: number, -- heroes they carry
	Side: number, -- of the next dash
	Own: number, -- how much of these animations shows instead of Roblox's, from 0 to 1
	Air: number, -- seconds since they stood on something
	Rush: number, -- how much of a Speed Rush shows, from 0 to 1
	RushUntil: number, -- in os.clock()
	Fallen: number, -- seconds since they died
	Facing: Vector3, -- where they looked then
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
	local powers: { [string]: number } = {}
	for id, ability in Config.Abilities :: any do
		if ability.Power then
			powers[id] = PowerState.get(humanoid, id)
		end
	end
	return {
		Character = character,
		Root = root,
		Humanoid = humanoid,
		Body = body,
		Walker = Locomotion.create(),
		Moves = {},
		Parkour = ParkourPoses.create(),
		Glide = PoseGlide.create(),
		Flows = false,
		Seen = seen,
		Powers = powers,
		Does = PowerState.getDo(humanoid),
		Bounced = getNumber(humanoid, "PwHit"),
		Stack = getNumber(owner, "StackCount"),
		Side = 1,
		Own = if hasClips then 1 else 0,
		Air = 0,
		Rush = 0,
		RushUntil = 0,
		Fallen = 0,
		Facing = Vector3.zAxis,
	}
end

local function leave(someone: Someone)
	someone.RushUntil = 0 -- ends its effects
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

-- The hero abilities of Simulation/Powers. Their moves, effects and camera kicks have the same names.
local function listenPowers(owner: Player, someone: Someone, isShown: boolean)
	local humanoid, root = someone.Humanoid, someone.Root
	local function begin(name: string, isOn: (() -> boolean)?)
		start(someone, name, name, nil, isOn)
		if owner == player then
			CameraKick.play(name, 0)
		end
	end
	for id, before in someone.Powers do
		local used, ends = PowerState.get(humanoid, id)
		if used == before then
			continue
		end
		someone.Powers[id] = used
		if used < before + 0.1 or not isShown then -- the server can correct a time a little
			continue
		end
		if id == "NineTailsRampage" then
			someone.RushUntil = os.clock() + ends - time() -- they run low and fast
		end
		local function isOn(): boolean
			if id == "HeavenlyStomp" then
				return PowerState.getDo(humanoid) == PowerState.Does.Stomp
			end
			return humanoid.Health > 0 and root.Parent ~= nil and PowerState.isOn(humanoid, id)
		end
		if PowerState.getScene(humanoid) > 0 then -- the strongest ones begin with a cutscene: PowerScene
			start(someone, id .. "Scene", id, nil, isOn)
		else
			begin(id, isOn)
		end
	end
	local doing = PowerState.getDo(humanoid)
	if doing ~= someone.Does then
		if someone.Does == PowerState.Does.Stomp and isShown then
			begin("StompLaunch")
		elseif someone.Does == PowerState.Does.Crows and isShown then
			PlayerMoves.start(someone.Moves, "CrowsBack")
		elseif someone.Does == PowerState.Does.Wire then
			PlayerMoves.stop(someone.Moves, "WireShuriken")
		elseif someone.Does == PowerState.Does.Fly then
			PlayerMoves.stop(someone.Moves, "PerfectSusanoo")
		elseif doing == PowerState.Does.Fly and isShown then
			PlayerMoves.start(someone.Moves, "PerfectSusanoo") -- after its cutscene
		end
		someone.Does = doing
	end
	if someone.RushUntil > os.clock() and someone.Powers.NineTailsRampage > 0 and not PowerState.isOn(humanoid, "NineTailsRampage") and time() - someone.Powers.NineTailsRampage < 20 then
		someone.RushUntil = 0 -- it ended early
	end
	local bounced = getNumber(humanoid, "PwHit")
	if bounced > someone.Bounced + 0.1 and isShown then
		AbilityEffects.play("Bounced", someone.Character, root, function()
			return false
		end)
	end
	someone.Bounced = bounced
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
	local thunder, rush = hasStarted(someone, "NinjaReady"), hasStarted(someone, "SwordsmanReady")
	local glides = hasStarted(someone, "SorcererReady")
	local stack = getNumber(owner, "StackCount")
	local lifts = stack > someone.Stack and hasRobot(owner)
	someone.Stack = stack
	if rush then
		someone.RushUntil = now + abilities.Swordsman.Time
	end
	if not isShown then
		return
	end

	local inAir = root:GetAttribute("InAir") == true
	if thunder then
		start(someone, "Ninja", "Ninja", someone.Side)
		someone.Side = -someone.Side
		if owner == player then
			CameraKick.play("Thunder", 0)
		end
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

local function sense(someone: Someone, deltaTime: number): Locomotion.Senses
	local root = someone.Root
	local velocity = root.AssemblyLinearVelocity
	local inAir = root:GetAttribute("InAir") == true
	someone.Air = if inAir then someone.Air + deltaTime else 0
	if someone.Air < STUMBLE and math.abs(velocity.Y) < SUDDEN then
		inAir = false -- a small step down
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
	listenPowers(owner, someone, isShown)
	if not isShown then
		PlayerMoves.clear(moves)
	end
	local senses = sense(someone, deltaTime)
	senses.Calm = CarryPose.isCarrying(someone.Character)
	local usesOwn = hasClips and isNear and not isBusy(someone)
	someone.Own = math.clamp(someone.Own + (if usesOwn then deltaTime else -deltaTime) / OWN_TIME, 0, 1)
	if someone.Own == 0 and #moves == 0 and not CarryPose.isCarrying(someone.Character) then
		CarryPose.drop(someone.Character)
		body.Shown = nil
		PoseGlide.reset(someone.Glide)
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
	PoseGlide.apply(someone.Glide, pose, deltaTime)
	local lift = if stands > 0 then R15Pose.getLift(body, pose) * stands else 0
	lift = PoseGlide.move(someone.Glide, "Lift", Vector3.new(0, lift, 0), deltaTime).Y
	pose.LowerTorso = CFrame.new(0, lift, 0) * pose.LowerTorso
	local punches, hands = PlayerMoves.getHands(moves)
	CarryPose.apply(someone.Character, root, body, pose, deltaTime, math.max(shown.Share, punches), if punches > 0 then hands else shown.Hands)
	R15Pose.put(body, pose)
	posed[someone] = true
end

-- They died or reset. Their real character stays up, and the body on it falls over.
local function faint(someone: Someone, deltaTime: number)
	local root, body = someone.Root, someone.Body
	if someone.Fallen == 0 then
		local ahead = root.CFrame.LookVector * flat
		someone.Facing = if ahead.Magnitude > 0.1 then ahead.Unit else Vector3.zAxis
		someone.RushUntil = 0
		PlayerMoves.clear(someone.Moves)
	end
	someone.Fallen += deltaTime
	local still: Locomotion.Senses = { Velocity = Vector3.zero, Facing = root.CFrame, InAir = false, Rise = 0, Rush = 0 }
	local pose = if hasClips then Locomotion.step(someone.Walker, still, deltaTime) else R15Pose.read(body)
	Faint.apply(pose, someone.Fallen)
	PoseGlide.apply(someone.Glide, pose, deltaTime)
	Faint.lay(someone.Character, root, body, pose, Faint.getHome(root, body, someone.Facing))
	CarryPose.apply(someone.Character, root, body, pose, deltaTime, 1, 2)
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
		if not someone or not someone.Root:IsDescendantOf(character) then
			continue
		end
		people[character], here[character] = someone, true
		if someone.Humanoid.Health <= 0 then
			faint(someone, deltaTime)
			continue
		end
		local isNear = camera ~= nil and (camera.CFrame.Position - someone.Root.Position).Magnitude <= DRAW_DISTANCE
		animate(owner, someone, deltaTime, isNear, isNear and not isCalm)
	end
	for character, someone in people do
		if not here[character] then
			leave(someone)
		end
	end
end)