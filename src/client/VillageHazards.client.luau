--!strict
-- What players see of the trap doors and wet spots on the rooftop course of World 1, by Crisp1237.
-- For show only. Shared/Simulation/Trips decides when a player trips or is caught by a trap door, and
-- this draws the puddles, the doors, the slip, and the fall into the house. While they fall, the real
-- character stands still on the roof. CarryService drops the heroes and sends players home.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local R15Pose = require(script.Parent:WaitForChild("R15Pose"))
local Settings = require(script.Parent:WaitForChild("Settings"))
local Shared = ReplicatedStorage:WaitForChild("Shared")
local VillageData = require(Shared:WaitForChild("VillageData"))
local VillageRoutes = require(Shared:WaitForChild("VillageRoutes"))
local Trips = require(Shared:WaitForChild("Simulation"):WaitForChild("Trips"))

local WORLD = 1
local HALF = Trips.TRAP_HALF
local LEAVES = 6.4 -- how wide the two leaves are together in the model
local FRAME = Color3.fromRGB(74, 44, 30)
local OPEN_TIME = 0.12 -- seconds
local BOX_ROOM = 0.7 -- studs
local DEPTH = 11 -- studs that a player falls until they are completely inside, with a full stack
local OPEN_ANGLE = math.rad(-96)
local WATER, WATER_EDGE, SHINE = Color3.fromRGB(70, 170, 236), Color3.fromRGB(24, 74, 148), Color3.fromRGB(222, 246, 255)
local MARK = Color3.fromRGB(255, 214, 64) -- the outline of dropped heroes
local DROPPED = "DroppedFighter" -- CarryService names them

local player = Players.LocalPlayer
local map = Workspace:WaitForChild("Map")
local models = ReplicatedStorage:WaitForChild("NinjaVillageModels", 600)
if not models then
	return
end

type Door = { At: Vector3, Leaves: { { Part: BasePart, Hinge: CFrame, Middle: CFrame } }, Share: number }
local doors: { Door } = {}
local folder: Folder? = nil
local builtFor = ""

local function flatPart(name: string, wide: number, long: number, height: number, at: CFrame, color: Color3): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Shape = Enum.PartType.Cylinder
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
	part.Size = Vector3.new(height, wide, long)
	part.CFrame = at * CFrame.new(0, height / 2, 0) * CFrame.Angles(0, 0, math.pi / 2)
	return part
end

-- A comic puddle: a dark rim, blue water, and two bright glints.
local function addPuddle(parent: Instance, at: Vector3, reach: number)
	local base = CFrame.new(at)
	local blobs = { { 0, 0, 1 }, { 0.62, 0.36, 0.5 }, { -0.58, 0.44, 0.46 }, { -0.36, -0.62, 0.42 }, { 0.5, -0.56, 0.38 } }
	for index, blob in blobs do
		local place = base * CFrame.new(blob[1] * reach, 0, blob[2] * reach)
		local wide = blob[3] * reach * 1.62
		flatPart("PuddleEdge", wide + 0.4, wide + 0.4, 0.1 + index * 0.004, place, WATER_EDGE).Parent = parent
		local water = flatPart("Puddle", wide, wide, 0.16 + index * 0.004, place, WATER)
		water.Reflectance = 0.18
		water.Parent = parent
	end
	for _, glint in { { -0.3, -0.24, 0.42 }, { 0.16, 0.3, 0.2 } } do
		local shine = flatPart("Shine", glint[3] * reach, glint[3] * reach * 0.42, 0.21, base * CFrame.new(glint[1] * reach, 0, glint[2] * reach) * CFrame.Angles(0, 0.5, 0), SHINE)
		shine.Material = Enum.Material.Neon
		shine.Parent = parent
	end
end

-- A trap door lies on the slope of a normal roof: a wooden frame, a dark hole, and two leaves over it.
local function addDoor(parent: Instance, at: Vector3, riseX: number, riseAlong: number)
	local up = Vector3.new(-riseX, 1, riseAlong).Unit
	local right = Vector3.new(1, riseX, 0).Unit
	local place = CFrame.fromMatrix(at, right, up)
	local wide, long = HALF * 2 / right.X, HALF * 2 / math.abs(right:Cross(up).Z)
	local function add(name: string, x: number, y: number, z: number, size: Vector3, color: Color3, material: Enum.Material)
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.CastShadow = false
		part.Material = material
		part.Color = color
		part.Size = size
		part.CFrame = place * CFrame.new(x, y, z)
		part.Parent = parent
	end
	add("TrapHole", 0, -0.06, 0, Vector3.new(wide, 0.12, long), Color3.new(0, 0, 0), Enum.Material.Neon)
	for side = -1, 1, 2 do
		add("TrapFrame", side * (wide / 2 + 0.17), -0.1, 0, Vector3.new(0.34, 1.1, long + 0.68), FRAME, Enum.Material.Wood)
		add("TrapFrame", 0, -0.1, side * (long / 2 + 0.17), Vector3.new(wide, 1.1, 0.34), FRAME, Enum.Material.Wood)
	end

	local info = VillageData.Models.TrapLeaf
	local scale = Vector3.new(wide / LEAVES, 1, long / LEAVES)
	local door: Door = { At = at, Leaves = {}, Share = 0 }
	for side = -1, 1, 2 do
		local leaf = (models :: any).TrapLeaf:Clone() :: BasePart
		leaf.Name = "TrapDoor"
		leaf.Anchored = true
		leaf.CanCollide, leaf.CanQuery, leaf.CanTouch = false, false, false
		leaf.Size = info.Size * scale
		leaf.Parent = parent
		-- The hinge is at the side of the hole, and each leaf reaches to its middle.
		local hinge = place * CFrame.new(side * wide / 2, 0.36, 0) * CFrame.Angles(0, if side < 0 then 0 else math.pi, 0)
		table.insert(door.Leaves, { Part = leaf, Hinge = hinge, Middle = CFrame.new(info.Middle * scale) * CFrame.Angles(0, math.pi, 0) })
	end
	table.insert(doors, door)
end

local function swing(door: Door)
	for _, leaf in door.Leaves do
		leaf.Part.CFrame = leaf.Hinge * CFrame.Angles(0, 0, OPEN_ANGLE * door.Share) * leaf.Middle
	end
end

local function build(middle: number, stage: number)
	table.clear(doors)
	local new = Instance.new("Folder")
	new.Name = "VillageHazards"
	local start = Vector3.new(middle, VillageData.Start.Y, VillageData.Start.Z)
	for _, trap in VillageRoutes.getTraps(stage) do
		addDoor(new, start + Vector3.new(trap[1], trap[3], -trap[2]), trap[4], trap[5])
	end
	for _, spot in VillageRoutes.getWet(stage) do
		addPuddle(new, start + Vector3.new(spot[1], spot[3], -spot[2]), spot[4])
	end
	for _, door in doors do
		swing(door)
	end
	new.Parent = Workspace
	folder = new
end

local function update()
	local island = map:FindFirstChild(player:GetAttribute("Island") or "")
	local middle = island and island:GetAttribute("Middle")
	local stage = player:GetAttribute("PlayStage")
	local isThere = island ~= nil and island:GetAttribute("Village") == true and player:GetAttribute("PlayLevel") == WORLD
	local wanted = if isThere then `{middle} {stage}` else ""
	if wanted == builtFor then
		return
	end
	builtFor = wanted
	if folder then
		folder:Destroy()
		folder = nil
		table.clear(doors)
	end
	if isThere and type(middle) == "number" and type(stage) == "number" and VillageData.Stages[stage] then
		build(middle, stage)
	end
end

-- The trip ---------------------------------------------------------------------------------

-- Dust that shoots out of the hole when they crash inside.
local function createDust(): (Part, ParticleEmitter)
	local part = Instance.new("Part")
	part.Name = "TrapDust"
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(HALF * 1.4, 0.2, HALF * 1.4)
	local dust = Instance.new("ParticleEmitter")
	dust.Name = "Dust"
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Color = ColorSequence.new(Color3.fromRGB(236, 216, 184), Color3.fromRGB(150, 122, 96))
	dust.Lifetime = NumberRange.new(0.5, 0.9)
	dust.Speed = NumberRange.new(7, 14)
	dust.SpreadAngle = Vector2.new(24, 24)
	dust.Drag = 3
	dust.Rotation = NumberRange.new(0, 360)
	dust.Size = NumberSequence.new(1.6, 4)
	dust.Transparency = NumberSequence.new(0.25, 1)
	dust.Enabled = false
	dust.Parent = part
	part.Parent = Workspace
	return part, dust
end
local dustPart, dust = createDust()

local splash = Instance.new("Part")
splash.Name = "TripSplash"
splash.Anchored = true
splash.CanCollide, splash.CanQuery, splash.CanTouch = false, false, false
splash.Transparency = 1
splash.Size = Vector3.one * 0.2
local drops = Instance.new("ParticleEmitter")
drops.Name = "Debris"
drops.Texture = "rbxasset://textures/particles/sparkles_main.dds"
drops.Color = ColorSequence.new(SHINE, WATER)
drops.LightEmission = 0.3
drops.Lifetime = NumberRange.new(0.45, 0.8)
drops.Speed = NumberRange.new(10, 19)
drops.SpreadAngle = Vector2.new(55, 55)
drops.Acceleration = Vector3.new(0, -52, 0)
drops.Size = NumberSequence.new(0.7, 0.2)
drops.Enabled = false
drops.Parent = splash
splash.Parent = Workspace
local ring = flatPart("TripRing", 1, 1, 0.12, CFrame.identity, SHINE)
ring.Transparency = 1
ring.Parent = Workspace

local limb, turned, bend, knee = R15Pose.limb, R15Pose.body, R15Pose.bend, R15Pose.knee
local mix, smooth = R15Pose.mix, R15Pose.smooth
local LYING = 1.45 -- studs that the hips are lower when someone lies on their back

-- The feet fly up, the player lands on their back, and gets up again.
local function getPose(now: number): R15Pose.Pose
	local fall, rise = smooth(now / 0.3), smooth((now - 0.78) / 0.32)
	local down = fall * (1 - rise)
	local hop = math.sin(math.clamp(now / 0.32, 0, 1) * math.pi) * 1.2
	local kick = down * (1 - smooth((now - 0.3) / 0.2))
	return {
		LowerTorso = turned(-86 * down, 0, 6 * kick, 0, hop - LYING * down),
		UpperTorso = turned(-4 * down + 14 * kick),
		Head = turned(mix(0, 20, down)),
		RightUpperArm = limb(1, mix(0, 24, down) + 60 * kick, mix(6, 72, down)),
		LeftUpperArm = limb(-1, mix(0, 24, down) + 60 * kick, mix(6, 72, down)),
		RightLowerArm = bend(12 + 24 * kick),
		LeftLowerArm = bend(12 + 34 * kick),
		RightHand = CFrame.identity,
		LeftHand = CFrame.identity,
		RightUpperLeg = limb(1, 72 * kick + 26 * down, 8 * down),
		LeftUpperLeg = limb(-1, 44 * kick + 8 * down, 8 * down),
		RightLowerLeg = knee(18 * kick + 34 * down),
		LeftLowerLeg = knee(34 * kick + 6 * down),
		RightFoot = bend(10 * down),
		LeftFoot = bend(10 * down),
	}
end

-- They hang in the air for a moment, then drop straight down with their arms up and legs kicking.
local function getFall(now: number): R15Pose.Pose
	local isCalm = GuiService.ReducedMotionEnabled
	local arms = if isCalm then 0 else smooth(now / 0.16)
	local kick = if isCalm then 0 else math.sin(now * 26) * arms
	return {
		UpperTorso = turned(-8 * arms),
		Head = turned(-20 * arms),
		RightUpperLeg = limb(1, 16 * arms + 36 * kick, 6),
		LeftUpperLeg = limb(-1, 16 * arms - 36 * kick, 6),
		RightLowerLeg = knee(30 * arms - 20 * kick),
		LeftLowerLeg = knee(30 * arms + 20 * kick),
		RightUpperArm = limb(1, 160 * arms, 14 + 12 * kick),
		LeftUpperArm = limb(-1, 160 * arms, 14 - 12 * kick),
		RightLowerArm = bend(18),
		LeftLowerArm = bend(18),
	}
end

-- How far they have fallen, seen from the player. way is from them to the middle of the hole.
local function getDrop(now: number, way: Vector3): Vector3
	local share = math.clamp((now - Trips.TRAP_OPEN) / (Trips.TRAP_INSIDE - Trips.TRAP_OPEN), 0, 1)
	return way * smooth(now / 0.2) - Vector3.new(0, DEPTH * share * share, 0)
end

-- PlayerAnimator moves the joints of every player just before this. Here the slip or the fall goes on
-- top of its pose. It is only there while a frame is drawn, so it never changes what a player bumps into.
local posed: R15Pose.Body? = nil
local function clear()
	if posed then
		R15Pose.putBack(posed)
		posed = nil
	end
end
RunService.PreSimulation:Connect(clear)

local lastTrip, tripAge = 0, math.huge
local lastTrap, trapAge, hasCrashed = 0, 0, false

-- share is how much of the pose shows, from 0 to 1.
local function draw(character: Model, pose: R15Pose.Pose, share: number, drop: Vector3)
	local person = R15Pose.getBody(character)
	if not person then
		return
	end
	local whole = table.clone(person.Shown or R15Pose.read(person))
	R15Pose.blend(whole, pose, share)
	whole.LowerTorso = CFrame.new(drop / person.Scale) * whole.LowerTorso
	R15Pose.put(person, whole)
	posed = person
end

-- The heroes and their box fall with the player. Those outside the box go up over their head, or they would
-- stick out of the hole. CarryPose puts them all back in place in every frame.
local OVERHEAD = { [1] = CFrame.new(0, 3.5, 0), [4] = CFrame.new(0, 4.9, 0), [5] = CFrame.new(0, 6, 0) }
local function dropHeroes(character: Model, root: BasePart, drop: Vector3, lift: number)
	local before, after = CFrame.identity, CFrame.identity -- where the last hero was, and is now
	for index = 1, 5 do
		local hero = character:FindFirstChild(`CarriedFighter{index}`) :: Model?
		local joint = hero and hero.PrimaryPart and hero.PrimaryPart:FindFirstChild("StackJoint") :: Weld?
		if not joint then
			break
		end
		before *= joint.C0
		local over = OVERHEAD[index]
		local now = CFrame.new(drop) * (if over then before:Lerp(over, lift) else before)
		joint.C0 = after:Inverse() * now
		after = now
	end
	local over = root.CFrame:VectorToWorldSpace(drop)
	for _, box in Workspace:GetChildren() do
		if box.Name == "CarryBox" and box:IsA("Model") and (box:GetPivot().Position - root.Position).Magnitude < 5 then
			box:PivotTo(box:GetPivot() + over)
		end
	end
end

RunService:BindToRenderStep("VillageHazards", Enum.RenderPriority.Character.Value + 1, function(deltaTime)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not character or not root then
		return
	end

	-- The trap door that caught the player opens, and shuts again once they are home.
	local trapStart, trapIndex = Trips.getTrap(root)
	local caughtBy = if trapStart > 0 then doors[trapIndex] else nil
	if trapStart ~= lastTrap then
		lastTrap = trapStart
		trapAge, hasCrashed = 0, false
	end
	trapAge += deltaTime
	for _, door in doors do
		local share = math.clamp(door.Share + (if door == caughtBy then deltaTime / OPEN_TIME else -deltaTime / 0.35), 0, 1)
		if share ~= door.Share then
			door.Share = share
			swing(door)
		end
	end
	if caughtBy then
		local way = root.CFrame:VectorToObjectSpace((caughtBy.At - root.Position) * Vector3.new(1, 0, 1))
		local heroes = player:GetAttribute("StackCount") or 0
		if heroes >= 2 then
			way -= Vector3.new(0, 0, BOX_ROOM) -- the box on their back has to fit too
		end
		local drop = getDrop(trapAge, way)
		draw(character, getFall(trapAge), smooth(trapAge / 0.06), drop)
		dropHeroes(character, root, drop, smooth(trapAge / 0.2))
		if trapAge >= Trips.TRAP_INSIDE and not hasCrashed then
			hasCrashed = true
			if not Settings.get("LowGraphics") then
				dustPart.Position = caughtBy.At
				dust:Emit(14)
			end
		end
		return
	end

	local trips = Trips.getCount(root)
	if trips ~= lastTrip then
		if trips > lastTrip then
			tripAge = 0
			splash.Position = root.Position - Vector3.new(0, 2.7, 0)
			if not Settings.get("LowGraphics") then
				drops:Emit(26)
			end
		end
		lastTrip = trips
	end
	tripAge += deltaTime
	local spread = math.clamp(tripAge / 0.4, 0, 1)
	ring.Transparency = if spread < 1 then 0.35 + 0.65 * spread else 1
	if spread < 1 then
		ring.Size = Vector3.new(0.12, 2 + 8 * spread, 2 + 8 * spread)
		ring.CFrame = CFrame.new(splash.Position) * CFrame.Angles(0, 0, math.pi / 2)
	end
	if tripAge < Trips.TIME and not GuiService.ReducedMotionEnabled then
		local pose = getPose(tripAge)
		draw(character, pose, smooth(tripAge / 0.06) * (1 - smooth((tripAge - Trips.TIME + 0.12) / 0.12)), Vector3.zero)
	end
end)

-- Dropped heroes get a bright outline, so players see where to go.
Workspace.ChildAdded:Connect(function(item)
	if item.Name == DROPPED and item:GetAttribute("Owner") == player.UserId then
		local mark = Instance.new("Highlight")
		mark.FillTransparency = 1
		mark.OutlineColor = MARK
		mark.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		mark.Parent = item
	end
end)

while true do
	update()
	task.wait(0.25)
end
