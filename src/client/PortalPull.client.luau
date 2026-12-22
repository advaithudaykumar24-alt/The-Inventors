--!strict
-- Sucks the player's avatar and the fighters that follow them into the portal while they hold its
-- prompt, and lets them fly back if they let go. For show only, on this device: the server moves
-- the real character, so that one stands still and is hidden while a copy of it flies. The
-- followers, which Pets draws, are copied the same way. Off with reduced motion.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local TAG = "PortalSurface"
local STEP = "PortalPull"
local SMALLEST = 0.05 -- size of the copy when it reaches the hole
local TURNS = 1.25 -- round the hole on the way in
local SWING, FOLLOWER_SWING = 1.6, 2.6 -- studs, how wide those turns are
local FOLLOWER_DELAY = 0.07 -- each follower leaves this much of the hold after the one before
local FOLLOWERS = 5 -- the most that Pets shows for each player
local FOLLOW_DISTANCE = 20 -- studs. Followers farther away belong to someone else.
local WIDER_VIEW = 22 -- degrees added to the camera's view, so the world seems to rush past
local BACK_SPEED = 3 -- how much faster it flies back after letting go
local ARRIVE_TIME = 1.5 -- seconds to wait for the server, in case it refuses the trip
local GONE = 100 -- studs from the portal. Only a trip gets the player this far away.
local LIMBS = { ["Left Arm"] = 0, ["Right Arm"] = 2, ["Left Leg"] = 1, ["Right Leg"] = 3 } -- when each one kicks
local KEEP = { "BasePart", "DataModelMesh", "Decal", "Clothing", "ShirtGraphic", "BodyColors", "CharacterMesh", "SurfaceAppearance", "Humanoid" }

type Flyer = {
	Real: Model,
	Copy: Model,
	Size: number, -- its normal scale
	Shrink: number, -- its scale now, as a share of that
	Limbs: { [BasePart]: CFrame }, -- where each one is, seen from the root
	Delay: number, -- share of the hold before it leaves
	Angle: number, -- where on the circle it starts
	Swing: number,
}
type Pull = {
	Marker: BasePart,
	Root: BasePart,
	Flyers: { Flyer }, -- the player first
	Hidden: { [Instance]: number }, -- the real ones, with how see-through each piece was
	Body: { Instance }, -- the pieces of those that are the player's
	Turn: number, -- which flyer is resized next
	Stopped: { Instance }, -- their effects
	View: number,
	Duration: number,
	Progress: number, -- 0 on the ground, 1 in the hole
	Held: boolean,
	Arrived: number, -- seconds spent in the hole
}

local player = Players.LocalPlayer
local current: Pull? = nil

-- A copy with only what can be seen: no scripts, joints, sounds or effects.
local function createCopy(character: Model, root: BasePart): (Model, { [BasePart]: CFrame })
	local archivable = character.Archivable
	character.Archivable = true
	local clone = character:Clone()
	character.Archivable = archivable

	local copy = Instance.new("Model")
	copy.Name = "PortalCopy"
	local limbs: { [BasePart]: CFrame } = {}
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
			item.CastShadow = false
			item.LocalTransparencyModifier = 0
			if LIMBS[item.Name] then
				limbs[item] = root.CFrame:ToObjectSpace(item.CFrame)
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

local function createFlyers(character: Model, root: BasePart): { Flyer }
	local copy, limbs = createCopy(character, root)
	local flyers: { Flyer } = { { Real = character, Copy = copy, Size = copy:GetScale(), Shrink = 1, Limbs = limbs, Delay = 0, Angle = 0, Swing = SWING } }
	for index, model in findFollowers(root) do
		local follower = model:Clone() -- already without physics
		follower.Name = "PortalCopy"
		for _, item in follower:GetDescendants() do
			for _, tag in item:GetTags() do
				item:RemoveTag(tag)
			end
		end
		table.insert(flyers, { Real = model, Copy = follower, Size = follower:GetScale(), Shrink = 1, Limbs = {}, Delay = index * FOLLOWER_DELAY, Angle = index * 2.4, Swing = FOLLOWER_SWING })
	end
	return flyers
end

local function hideAll(pull: Pull)
	for _, flyer in pull.Flyers do
		for _, item in flyer.Real:GetDescendants() do
			if item:IsA("BasePart") or item:IsA("Decal") then
				pull.Hidden[item] = item.LocalTransparencyModifier
				item.LocalTransparencyModifier = 1
				if flyer.Real == player.Character then
					table.insert(pull.Body, item)
				end
			elseif (item:IsA("ParticleEmitter") or item:IsA("Beam") or item:IsA("Trail")) and item.Enabled then
				item.Enabled = false
				table.insert(pull.Stopped, item)
			end
		end
	end
end

-- Every frame, because the camera script changes this too.
local function hideBody(pull: Pull)
	for _, item in pull.Body do
		(item :: any).LocalTransparencyModifier = 1
	end
end

local function finish()
	local pull = current
	if not pull then
		return
	end
	current = nil
	RunService:UnbindFromRenderStep(STEP)
	for _, flyer in pull.Flyers do
		flyer.Copy:Destroy()
	end
	for item, before in pull.Hidden do
		if item:IsA("BasePart") or item:IsA("Decal") then
			item.LocalTransparencyModifier = before
		end
	end
	for _, item in pull.Stopped do
		if item:IsA("ParticleEmitter") or item:IsA("Beam") or item:IsA("Trail") then
			item.Enabled = true
		end
	end
	local camera = Workspace.CurrentCamera
	if camera then
		camera.FieldOfView = pull.View
	end
end

-- Puts a copy where it should be: off the ground, round the hole, and in head first.
local function poseFlyer(pull: Pull, flyer: Flyer, resize: boolean)
	local progress = math.max(pull.Progress - flyer.Delay, 0) / (1 - flyer.Delay)
	local way = progress ^ 2.2
	local base, from = pull.Marker.CFrame, flyer.Real:GetPivot()
	local side = if base:PointToObjectSpace(from.Position).Z < 0 then -1 else 1
	local into = base:VectorToWorldSpace(Vector3.new(0, 0, -side))
	local hole = base * Vector3.new(0, 0, side * 0.4)

	local angle, swing = way * TURNS * 2 * math.pi, math.sin(way * math.pi) * flyer.Swing
	local around = angle + flyer.Angle
	local lift = math.sin(math.min(progress * 2, 1) * math.pi / 2) * (1 - way) * 0.9
	local at = from.Position:Lerp(hole, way) + base:VectorToWorldSpace(Vector3.new(math.cos(around) * swing, math.sin(around) * swing * 0.7 + lift, 0))
	local flying = CFrame.fromAxisAngle(into, angle) * CFrame.lookAt(Vector3.zero, -Vector3.yAxis, into)
	local place = CFrame.new(at) * from.Rotation:Lerp(flying, math.min(progress * 1.3, 1) ^ 1.5)

	if resize then
		local shrink = math.max(1 - way ^ 1.3, SMALLEST)
		if shrink ~= flyer.Shrink then
			flyer.Shrink = shrink
			flyer.Copy:ScaleTo(flyer.Size * shrink)
		end
	end
	local scale = flyer.Shrink
	flyer.Copy:PivotTo(place)
	-- The arms reach for the hole and the legs kick.
	local reach = math.min(progress * 2.2, 1)
	for limb, offset in flyer.Limbs do
		local kick = math.sin(os.clock() * 13 + LIMBS[limb.Name] * math.pi / 2) * 0.45 * reach
		local turn = if string.find(limb.Name, "Arm") then math.pi * 0.85 * reach + kick * 0.6 else kick
		local joint = Vector3.yAxis * 0.5 * scale
		limb.CFrame = place * (offset.Rotation + offset.Position * scale) * CFrame.new(joint) * CFrame.Angles(turn, 0, 0) * CFrame.new(-joint)
	end
end

local function pose(pull: Pull)
	-- Resizing is slow, so only one of them is resized each frame.
	pull.Turn = pull.Turn % #pull.Flyers + 1
	for index, flyer in pull.Flyers do
		poseFlyer(pull, flyer, index == pull.Turn)
	end
	local camera = Workspace.CurrentCamera
	if camera then
		camera.FieldOfView = pull.View + WIDER_VIEW * pull.Progress ^ 2.2
	end
end

local function step(deltaTime: number)
	local pull = current
	if not pull then
		return
	end
	local character = player.Character
	if not character or not pull.Root:IsDescendantOf(character) or not pull.Marker:IsDescendantOf(Workspace) or (pull.Root.Position - pull.Marker.Position).Magnitude > GONE then
		finish() -- on the other side, or respawned
		return
	end
	if pull.Held then
		pull.Progress = math.min(pull.Progress + deltaTime / pull.Duration, 1)
	elseif pull.Progress >= 1 and pull.Arrived < ARRIVE_TIME then
		pull.Arrived += deltaTime
	else
		pull.Progress -= deltaTime / pull.Duration * BACK_SPEED
		if pull.Progress <= 0 then
			finish()
			return
		end
	end
	hideBody(pull)
	pose(pull)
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
	local pull = current
	if pull and pull.Marker == marker and pull.Root == root then
		pull.Held, pull.Arrived = true, 0 -- grabbed again on the way back
		return
	end
	finish()
	local new: Pull = { Marker = marker, Root = root, Flyers = createFlyers(character, root), Hidden = {}, Body = {}, Turn = 0, Stopped = {}, View = camera.FieldOfView, Duration = math.max(prompt.HoldDuration, 0.1), Progress = 0, Held = true, Arrived = 0 }
	current = new
	hideAll(new)
	pose(new)
	for _, flyer in new.Flyers do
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
