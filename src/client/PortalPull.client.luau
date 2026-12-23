--!strict
-- Takes the player's avatar, and the fighters that follow them, through a portal. While they hold
-- the prompt everyone is sucked into the hole, and they fly back if they let go. After the trip the
-- other portal throws everyone out, so they land on their faces and stand up again.
--
-- For show only, on this device. The server moves the real character, so that one is hidden while a
-- copy of it flies. The followers, which Pets draws, are copied the same way. The camera flies out
-- behind the player's copy. Nothing stops the player from walking: then everyone gets up faster.
-- Off with reduced motion.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))
local TravelScreen = require(script.Parent:WaitForChild("TravelScreen"))

local TAG = "PortalSurface"
local STEP = "PortalPull"
local FLAT = Vector3.new(1, 0, 1)
local FEET = 3 -- studs from the middle of a normal body to its feet
local FIRST_PERSON = 2 -- studs. With the camera this close to the head, the avatar isn't copied.
local SIZE_STEP = 0.07 -- share of the normal size. Copies grow and shrink in steps like this.

-- Going in.
local SMALLEST = 0.05 -- size of a copy in the hole
local TURNS = 1.25 -- round the hole on the way in
local SWING, FOLLOWER_SWING = 1.6, 2.6 -- studs, how wide those turns are
local FOLLOWER_DELAY = 0.07 -- each follower leaves this much of the hold after the one before
local FOLLOWERS = 5 -- the most that Pets shows for each player
local FOLLOW_DISTANCE = 20 -- studs. Followers farther away belong to someone else.
local WIDER_VIEW = 22 -- degrees added to the camera's view, so the world seems to rush past
local BACK_SPEED = 3 -- how much faster they fly back after letting go
local ARRIVE_TIME = 1.5 -- seconds to wait for the server, in case it refuses the trip
local GONE = 100 -- studs from the portal. Only a trip gets the player this far away.

-- Coming out.
local EXIT_DISTANCE = 45 -- studs from the player to the other portal, at most
local EXIT_TIME = 0.5 -- seconds to wait until that portal has loaded
local EXIT_DELAY = 0.06 -- seconds between one and the next
local EXIT_PARTICLES = 3 -- extra ones from each emitter around the ring
local FLY_TIME = 0.85 -- seconds in the air
local ARC = 2.6 -- studs that the throw curves up. Smaller for the followers, so they don't hide the avatar.
local GROW = 0.3 -- share of the flight until they have their normal size
local SLIDE, SLIDE_TIME = 3.5, 0.4 -- studs and seconds on the floor after landing
local AHEAD = 2 -- studs that the camera looks ahead of the avatar at first
local CLOSE = 9 -- studs from the camera to the avatar until it stands up, or less if the player zoomed in
local MOST_TURN = math.rad(60) -- how far the camera turns to look along the throw. If that isn't enough, it looks from the side.
local BUMP = 5 -- degrees that the camera's view jolts on landing
local WALKING = 4 -- studs a second
local HURRY = 4 -- how much faster everyone gets up once the player walks

-- How a body moves after it hits the floor, in seconds and degrees. Pitch is 0 when it stands and
-- -90 when it lies on its face. An arm or leg is 0 when it hangs down, and more is forwards. Turn is
-- how far it faces the way the real character does, from 0 to 1.
type Pose = { At: number, Pitch: number, Arms: number, Left: number, Right: number, Turn: number }
local POSES: { Pose } = {
	{ At = 0, Pitch = -115, Arms = 160, Left = -20, Right = -40, Turn = 0 }, -- face first
	{ At = 0.14, Pitch = -112, Arms = 175, Left = -80, Right = -60, Turn = 0 }, -- the legs swing over the back
	{ At = 0.4, Pitch = -90, Arms = 175, Left = 0, Right = 0, Turn = 0 }, -- flat
	{ At = 0.85, Pitch = -90, Arms = 175, Left = 0, Right = 0, Turn = 0 }, -- stays down for a moment
	{ At = 1.15, Pitch = -73, Arms = 73, Left = 0, Right = 0, Turn = 0 }, -- pushes up
	{ At = 1.45, Pitch = -45, Arms = 35, Left = 95, Right = -15, Turn = 0.5 }, -- one foot under the body
	{ At = 1.8, Pitch = 0, Arms = 0, Left = 0, Right = 0, Turn = 1 }, -- stands
}
local STANDS = POSES[#POSES].At

-- The arms and legs of an R6 body: where they are, how far their joint is above their middle, and
-- when they kick.
type Joint = { Rest: Vector3, Up: number, Kick: number, Arm: boolean }
local JOINTS: { [string]: Joint } = {
	["Left Arm"] = { Rest = Vector3.new(-1.5, 0, 0), Up = 0.5, Kick = 0, Arm = true },
	["Right Arm"] = { Rest = Vector3.new(1.5, 0, 0), Up = 0.5, Kick = math.pi, Arm = true },
	["Left Leg"] = { Rest = Vector3.new(-0.5, -2, 0), Up = 1, Kick = math.pi / 2, Arm = false },
	["Right Leg"] = { Rest = Vector3.new(0.5, -2, 0), Up = 1, Kick = math.pi * 1.5, Arm = false },
}
local KEEP = { "BasePart", "DataModelMesh", "Decal", "Clothing", "ShirtGraphic", "BodyColors", "CharacterMesh", "SurfaceAppearance", "Humanoid" }

type Limb = { Real: BasePart, Start: CFrame, Joint: Joint } -- Start is seen from the root
type Flyer = {
	Place: number, -- 0 for the player, and then 1 to 5
	Root: BasePart?, -- only the player has one
	Real: Model,
	Copy: Model,
	Size: number, -- its normal scale
	Shrink: number, -- its scale now, as a share of that
	Limbs: { [BasePart]: Limb },
	Hidden: { [Instance]: number }, -- the pieces of the real one, with how see-through each was
	Stopped: { Instance }, -- and its effects
	Time: number, -- seconds since the other portal threw it out
}
type Exit = {
	Hole: Vector3,
	Normal: Vector3, -- straight out of the portal
	Turn: number, -- how far the camera turned to look along the throw
	Turned: number, -- how much of that is left
}
type Trip = {
	Marker: BasePart,
	From: Vector3, -- where that portal is
	Root: BasePart,
	Flyers: { Flyer },
	Frame: number,
	View: number, -- the camera's own
	Duration: number, -- of the hold
	Progress: number, -- 0 on the ground, 1 in the hole
	Held: boolean,
	Waited: number, -- seconds in the hole
	Exit: Exit?, -- once they are on the other side
	Time: number, -- seconds on the other side
	Hurry: boolean,
}

local player = Players.LocalPlayer
local current: Trip? = nil

-- Dust that puffs up where somebody lands.
local spot = Instance.new("Attachment")
spot.Name = "PortalLanding"
spot.Parent = Workspace.Terrain
local dust = Instance.new("ParticleEmitter")
dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
dust.Color = ColorSequence.new(Color3.fromRGB(250, 240, 255), Color3.fromRGB(190, 150, 240))
dust.Size = NumberSequence.new(0.9, 2.2)
dust.Transparency = NumberSequence.new(0.4, 1)
dust.Speed = NumberRange.new(6, 15)
dust.SpreadAngle = Vector2.new(80, 80)
dust.Drag = 2
dust.Acceleration = Vector3.new(0, -8, 0)
dust.Lifetime = NumberRange.new(0.4, 0.9)
dust.Rotation = NumberRange.new(0, 360)
dust.RotSpeed = NumberRange.new(-200, 200)
dust.Rate = 0
dust.Parent = spot

local function smooth(way: number): number
	local at = math.clamp(way, 0, 1)
	return at * at * (3 - 2 * at)
end

local function setView(view: number)
	local camera = Workspace.CurrentCamera
	if camera then
		camera.FieldOfView = view
	end
end

-- A copy with only what can be seen: no scripts, joints, sounds or effects.
local function createCopy(character: Model, root: BasePart): (Model, { [BasePart]: Limb })
	local archivable = character.Archivable
	character.Archivable = true
	local clone = character:Clone()
	character.Archivable = archivable

	local copy = Instance.new("Model")
	copy.Name = "PortalCopy"
	local limbs: { [BasePart]: Limb } = {}
	for _, item in clone:GetDescendants() do
		local keep = false
		for _, class in KEEP do
			keep = keep or item:IsA(class)
		end
		if not keep then
			continue
		end
		for _, tag in item:GetTags() do
			item:RemoveTag(tag)
		end
		if item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
			item.LocalTransparencyModifier = 0
			local joint, real = JOINTS[item.Name], character:FindFirstChild(item.Name)
			if joint and real and real:IsA("BasePart") then
				limbs[item] = { Real = real, Start = root.CFrame:ToObjectSpace(real.CFrame), Joint = joint }
			end
			item.Parent = copy
			if item.Name == root.Name then
				copy.PrimaryPart = item
			end
		elseif item:IsA("Humanoid") then
			item.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			item.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
			item.BreakJointsOnDeath = false
			item.RequiresNeck = false
			item.EvaluateStateMachine = false
			item.Parent = copy
		elseif item.Parent == clone then -- clothes and body colours
			item.Parent = copy
		end
	end
	for _, item in copy:GetDescendants() do
		if item:IsA("JointInstance") or item:IsA("Constraint") or item:IsA("ParticleEmitter") or item:IsA("Trail") or item:IsA("Sound") or item:IsA("LayerCollector") then
			item:Destroy()
		end
	end
	clone:Destroy()
	return copy, limbs
end

-- The followers that Pets draws for this player: the nearest one with each of their names.
local function findFollowers(root: BasePart): { Model }
	local found: { Model } = {}
	local pets = Workspace:FindFirstChild("Pets")
	if not pets then
		return found
	end
	for index = 1, FOLLOWERS do
		local name = player:GetAttribute(`Pet{index}`)
		local best: Model?, nearest = nil, FOLLOW_DISTANCE
		for _, model in pets:GetChildren() do
			if model:IsA("Model") and model.Name == name and not table.find(found, model) then
				local distance = (model:GetPivot().Position - root.Position).Magnitude
				if distance < nearest then
					best, nearest = model, distance
				end
			end
		end
		if best then
			table.insert(found, best)
		end
	end
	return found
end

local function createFlyers(character: Model, root: BasePart, eye: Vector3): { Flyer }
	local flyers: { Flyer } = {}
	local head = character:FindFirstChild("Head")
	if not head or not head:IsA("BasePart") or (head.Position - eye).Magnitude > FIRST_PERSON then
		local copy, limbs = createCopy(character, root)
		table.insert(flyers, { Place = 0, Root = root, Real = character, Copy = copy, Size = 1, Shrink = 1, Limbs = limbs, Hidden = {}, Stopped = {}, Time = 0 })
	end
	for index, model in findFollowers(root) do
		local copy = model:Clone() -- already without physics
		copy.Name = "PortalCopy"
		for _, item in copy:GetDescendants() do
			for _, tag in item:GetTags() do
				item:RemoveTag(tag)
			end
		end
		table.insert(flyers, { Place = index, Root = nil, Real = model, Copy = copy, Size = copy:GetScale(), Shrink = 1, Limbs = {}, Hidden = {}, Stopped = {}, Time = 0 })
	end
	return flyers
end

local function hide(flyer: Flyer)
	for _, item in flyer.Real:GetDescendants() do
		if item:IsA("BasePart") or item:IsA("Decal") then
			flyer.Hidden[item] = item.LocalTransparencyModifier
			item.LocalTransparencyModifier = 1
		elseif (item:IsA("ParticleEmitter") or item:IsA("Beam") or item:IsA("Trail")) and item.Enabled then
			item.Enabled = false
			table.insert(flyer.Stopped, item)
		end
	end
end

-- Shows the real one again, instead of its copy.
local function show(flyer: Flyer)
	flyer.Copy:Destroy()
	for item, before in flyer.Hidden do
		(item :: any).LocalTransparencyModifier = before
	end
	for _, item in flyer.Stopped do
		(item :: any).Enabled = true
	end
end

local function finish()
	local trip = current
	if not trip then
		return
	end
	current = nil
	RunService:UnbindFromRenderStep(STEP)
	for _, flyer in trip.Flyers do
		show(flyer)
	end
	setView(trip.View)
end

local function getReal(flyer: Flyer): CFrame
	return if flyer.Root then flyer.Root.CFrame else flyer.Real:GetPivot()
end

-- Resizing is slow, so it goes in steps, and the followers take turns.
local function resize(trip: Trip, flyer: Flyer, shrink: number)
	local change = math.abs(shrink - flyer.Shrink)
	if (change > SIZE_STEP or change > 0 and shrink == 1) and (flyer.Place == 0 or (trip.Frame + flyer.Place) % FOLLOWERS == 0) then
		flyer.Shrink = shrink
		flyer.Copy:ScaleTo(flyer.Size * shrink)
	end
end

local function getLimb(body: CFrame, joint: Joint, turn: number, scale: number): CFrame
	return body * CFrame.new((joint.Rest + Vector3.yAxis * joint.Up) * scale) * CFrame.Angles(turn, 0, 0) * CFrame.new(0, -joint.Up * scale, 0)
end

-- Takes a copy off the ground, round the hole, and in head first.
local function suck(trip: Trip, flyer: Flyer)
	local delay = flyer.Place * FOLLOWER_DELAY
	local progress = math.max(trip.Progress - delay, 0) / (1 - delay)
	local way = progress ^ 2.2
	local base, from = trip.Marker.CFrame, getReal(flyer)
	local side = if base:PointToObjectSpace(from.Position).Z < 0 then -1 else 1
	local into = base:VectorToWorldSpace(Vector3.new(0, 0, -side))
	local hole = base * Vector3.new(0, 0, side * 0.4)

	local angle = way * TURNS * 2 * math.pi
	local around = angle + flyer.Place * 2.4
	local swing = math.sin(way * math.pi) * (if flyer.Root then SWING else FOLLOWER_SWING)
	local lift = math.sin(math.min(progress * 2, 1) * math.pi / 2) * (1 - way) * 0.9
	local at = from.Position:Lerp(hole, way) + base:VectorToWorldSpace(Vector3.new(math.cos(around) * swing, math.sin(around) * swing * 0.7 + lift, 0))
	local flying = CFrame.fromAxisAngle(into, angle) * CFrame.lookAt(Vector3.zero, -Vector3.yAxis, into)
	local place = CFrame.new(at) * from.Rotation:Lerp(flying, math.min(progress * 1.3, 1) ^ 1.5)
	resize(trip, flyer, math.max(1 - way ^ 1.3, SMALLEST))
	flyer.Copy:PivotTo(place)

	-- The arms reach for the hole and the legs kick.
	local reach, scale = math.min(progress * 2.2, 1), flyer.Shrink
	for part, limb in flyer.Limbs do
		local kick = math.sin(os.clock() * 13 + limb.Joint.Kick) * 0.45
		local turn = if limb.Joint.Arm then math.pi * 0.85 + kick * 0.6 else kick
		local start = place * (limb.Start.Rotation + limb.Start.Position * scale)
		part.CFrame = start:Lerp(getLimb(place, limb.Joint, turn * reach, scale), math.min(reach * 3, 1))
	end
end

local function goIn(trip: Trip, deltaTime: number)
	if trip.Held then
		trip.Progress = math.min(trip.Progress + deltaTime / trip.Duration, 1)
	elseif trip.Progress >= 1 and (trip.Waited < ARRIVE_TIME or TravelScreen.isUp()) then
		trip.Waited += deltaTime
	else
		trip.Progress -= deltaTime / trip.Duration * BACK_SPEED
		if trip.Progress <= 0 then
			finish()
			return
		end
	end
	for _, flyer in trip.Flyers do
		suck(trip, flyer)
	end
	setView(trip.View + WIDER_VIEW * trip.Progress ^ 2.2)
end

-- How a body is at a moment after landing: everything in Pose, with the angles in radians.
local function getPose(time: number): (number, number, number, number, number)
	local index = 1
	while index < #POSES - 1 and time >= POSES[index + 1].At do
		index += 1
	end
	local from, to = POSES[index], POSES[index + 1]
	local way = smooth((time - from.At) / (to.At - from.At))
	return math.rad(math.lerp(from.Pitch, to.Pitch, way)),
		math.rad(math.lerp(from.Arms, to.Arms, way)),
		math.rad(math.lerp(from.Left, to.Left, way)),
		math.rad(math.lerp(from.Right, to.Right, way)),
		math.lerp(from.Turn, to.Turn, way)
end

-- How high the middle of a body is when its lowest point touches the floor. Arms don't count.
local function getHeight(pitch: number, left: number, right: number): number
	local function reach(joint: number, length: number, turn: number): number
		return length * math.cos(pitch + turn) + 0.5 * math.abs(math.sin(pitch + turn)) - joint * math.cos(pitch)
	end
	return math.max(reach(0, -2, 0), reach(0, 1, 0), reach(-1, 2, left), reach(-1, 2, right))
end

-- How far to turn left to stop facing one way and face another, the short way round.
local function getTurn(from: Vector3, to: Vector3): number
	return (math.atan2(-to.X, -to.Z) - math.atan2(-from.X, -from.Z) + math.pi) % (2 * math.pi) - math.pi
end

-- Moves the camera with the avatar's copy, which is this far away from the real one. It adds to what
-- the camera script does, so the player can still turn and zoom. Calm goes from 0 to 1, when
-- everything is normal again.
local function follow(exit: Exit, away: Vector3, calm: number)
	local camera = Workspace.CurrentCamera
	if not camera or camera.CameraType ~= Enum.CameraType.Custom then
		return -- a cutscene
	end
	local turned = exit.Turn * (1 - calm)
	local rotation = CFrame.Angles(0, turned - exit.Turned, 0) * camera.CFrame.Rotation
	exit.Turned = turned
	local zoom = (camera.CFrame.Position - camera.Focus.Position).Magnitude
	local distance = math.lerp(math.min(zoom, CLOSE), zoom, smooth(calm * 4 - 3))
	local focus = camera.Focus.Position + away
	local into = -rotation.ZVector:Dot(exit.Normal)
	if into > 0 then -- it can't go back through the portal
		local room = math.max((focus - exit.Hole):Dot(exit.Normal) - 0.4, 0.4) / into
		distance = (distance ^ -4 + ((1 - calm) / room) ^ 4) ^ -0.25
	end
	camera.CFrame = rotation + focus + rotation.ZVector * distance
end

-- Throws a copy out of the other portal, onto its face, and puts it back on its feet.
local function throw(trip: Trip, flyer: Flyer, exit: Exit)
	local real, size = getReal(flyer), flyer.Size
	local direction = ((real.Position - exit.Hole) * FLAT).Unit
	local landed = flyer.Time - FLY_TIME
	local pitch, arms, left, right, turned = getPose(landed)
	local slid = 1 - (1 - math.clamp(landed / SLIDE_TIME, 0, 1)) ^ 2
	local floor = real.Position.Y - FEET * size
	local at = real.Position * FLAT - direction * SLIDE * size * (1 - slid) + Vector3.yAxis * (floor + getHeight(pitch, left, right) * size)
	local away = Vector3.zero -- for the camera
	if landed < 0 then
		-- Head first out of the hole, and then once head over heels.
		local way = flyer.Time / FLY_TIME
		local arc = Vector3.yAxis * ARC * size * 4 * way * (1 - way)
		at = exit.Hole:Lerp(at, way) + arc
		pitch = math.lerp(-math.pi / 2, pitch - 2 * math.pi, way)
		away = arc + (Vector3.yAxis * (exit.Hole.Y - real.Position.Y) + exit.Normal * AHEAD) * (1 - way)
	end
	if flyer.Root then
		follow(exit, away + (at - real.Position) * FLAT, smooth(landed / STANDS))
	end
	local heading = CFrame.lookAt(Vector3.zero, direction) * CFrame.Angles(0, getTurn(direction, real.LookVector) * turned, 0)
	local place = CFrame.new(at) * heading * CFrame.Angles(pitch, 0, 0)
	resize(trip, flyer, math.lerp(SMALLEST, 1, math.min(flyer.Time / FLY_TIME / GROW, 1)))
	flyer.Copy:PivotTo(place)

	for part, limb in flyer.Limbs do
		local joint = limb.Joint
		local turn = if joint.Arm then arms elseif joint.Rest.X < 0 then left else right
		if landed < 0 then
			turn = (if joint.Arm then math.pi * 0.9 else 0) + math.sin(flyer.Time * 16 + joint.Kick) * 0.6
		end
		-- At the end they move like the real ones, so the change back can't be seen.
		part.CFrame = getLimb(place, joint, turn, flyer.Shrink):Lerp(limb.Real.CFrame, math.max(turned * 2 - 1, 0))
	end
end

local function comeOut(trip: Trip, exit: Exit, deltaTime: number)
	trip.Time += deltaTime
	trip.Hurry = trip.Hurry or trip.Time > FLY_TIME and trip.Root.AssemblyLinearVelocity.Magnitude > WALKING
	for index = #trip.Flyers, 1, -1 do
		local flyer = trip.Flyers[index]
		local wasFlying = flyer.Time < FLY_TIME
		flyer.Time += deltaTime * (if trip.Hurry and not wasFlying then HURRY else 1)
		if flyer.Time >= FLY_TIME + STANDS then
			show(flyer)
			table.remove(trip.Flyers, index)
		elseif flyer.Time > 0 then
			throw(trip, flyer, exit)
			if wasFlying and flyer.Time >= FLY_TIME and not Settings.get("LowGraphics") then
				spot.WorldPosition = flyer.Copy:GetPivot().Position - Vector3.yAxis * 0.4 * flyer.Size
				dust:Emit(if flyer.Root then 18 else 6)
			end
		end
	end
	local calm = math.min(trip.Time / FLY_TIME, 1)
	local bump = math.sin(math.clamp((trip.Time - FLY_TIME) / 0.2, 0, 1) * math.pi)
	setView(trip.View + WIDER_VIEW * (1 - calm) ^ 2 - BUMP * bump)
	if #trip.Flyers == 0 and calm >= 1 then
		finish()
	end
end

-- The nearest portal, once the player is on the other side.
local function findExit(root: BasePart): BasePart?
	local best: BasePart?, nearest = nil, EXIT_DISTANCE
	for _, marker in CollectionService:GetTagged(TAG) do
		if marker:IsA("BasePart") and marker:IsDescendantOf(Workspace) then
			local distance = (marker.Position - root.Position).Magnitude
			if distance < nearest then
				best, nearest = marker, distance
			end
		end
	end
	return best
end

local function leave(trip: Trip, marker: BasePart)
	local base = marker.CFrame
	local side = if base:PointToObjectSpace(trip.Root.Position).Z < 0 then -1 else 1
	local hole = base * Vector3.new(0, 0, side * 0.4)
	local camera = Workspace.CurrentCamera
	local turn = if camera then getTurn(camera.CFrame.LookVector, trip.Root.Position - hole) else 0
	if math.abs(turn) > MOST_TURN then
		turn = 0
	end
	trip.Exit = { Hole = hole, Normal = base:VectorToWorldSpace(Vector3.new(0, 0, side)), Turn = turn, Turned = 0 }
	trip.Time = 0
	for _, flyer in trip.Flyers do
		flyer.Time = -flyer.Place * EXIT_DELAY
	end
	if Settings.get("LowGraphics") then
		return
	end
	for _, point in marker:GetChildren() do -- from PortalEffects
		if point:IsA("Attachment") and point.Name == "PortalParticles" and point.Position.Z * side > 0 then
			for _, emitter in point:GetChildren() do
				if emitter:IsA("ParticleEmitter") then
					emitter:Emit(EXIT_PARTICLES)
				end
			end
		end
	end
end

local function step(deltaTime: number)
	local trip = current
	if not trip then
		return
	end
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not trip.Root:IsDescendantOf(character) or not humanoid or humanoid.Health <= 0 then
		finish() -- died or respawned
		return
	end
	trip.Frame += 1
	for _, flyer in trip.Flyers do
		if flyer.Root then -- every frame, because the camera script changes this too
			for item in flyer.Hidden do
				(item :: any).LocalTransparencyModifier = 1
			end
			-- The copied Humanoid makes the torso solid again. Then the camera would jump out of its way,
			-- which can put the prompt off the screen and stop the trip.
			local torso = flyer.Copy:FindFirstChild("Torso")
			if torso and torso:IsA("BasePart") then
				torso.CanCollide = false
			end
		end
	end
	local gone = (trip.Root.Position - trip.From).Magnitude > GONE
	if gone and not trip.Exit and TravelScreen.isUp() then
		return -- everyone stays hidden until the player can see the other side
	end
	if gone and not trip.Exit then
		local marker = findExit(trip.Root)
		trip.Time += deltaTime
		if marker then
			leave(trip, marker)
		elseif trip.Time > EXIT_TIME then
			finish()
		end
	end
	if trip.Exit then
		comeOut(trip, trip.Exit, deltaTime)
	elseif not gone and trip.Marker:IsDescendantOf(Workspace) then
		goIn(trip, deltaTime)
	elseif not gone then
		finish()
	end
end

local function getMarker(prompt: ProximityPrompt): BasePart?
	local marker = prompt:FindFirstAncestorWhichIsA("BasePart")
	return if marker and marker:HasTag(TAG) then marker else nil
end

ProximityPromptService.PromptButtonHoldBegan:Connect(function(prompt)
	local marker = getMarker(prompt)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local camera = Workspace.CurrentCamera
	-- The server refuses the trip while the player carries fighters.
	if not marker or not character or not root or not root:IsA("BasePart") or not camera or player:GetAttribute("Carrying") or GuiService.ReducedMotionEnabled then
		return
	end
	local trip = current
	if trip and not trip.Exit and trip.Marker == marker and trip.Root == root then
		trip.Held, trip.Waited = true, 0 -- grabbed again on the way back
		return
	end
	finish()
	local new: Trip = {
		Marker = marker,
		From = marker.Position,
		Root = root,
		Flyers = createFlyers(character, root, camera.CFrame.Position),
		Frame = 0,
		View = camera.FieldOfView,
		Duration = math.max(prompt.HoldDuration, 0.1),
		Progress = 0,
		Held = true,
		Waited = 0,
		Exit = nil,
		Time = 0,
		Hurry = false,
	}
	current = new
	for _, flyer in new.Flyers do
		hide(flyer)
		suck(new, flyer)
		flyer.Copy.Parent = Workspace
	end
	-- After the camera, which also changes how see-through the character is.
	RunService:BindToRenderStep(STEP, Enum.RenderPriority.Last.Value, step)
end)
ProximityPromptService.PromptButtonHoldEnded:Connect(function(prompt)
	if current and getMarker(prompt) == current.Marker then
		current.Held = false
	end
end)
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if current and getMarker(prompt) == current.Marker then
		current.Held, current.Progress = false, 1
	end
end)
