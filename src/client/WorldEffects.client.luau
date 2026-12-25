--!strict
-- For show only: moves the swinging, floating and turning parts of the course worlds, and
-- plays a burst when the player lands on a platform. WorldVfx on the server marks the parts.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))

local TAG = "WorldMotion"
local RANGE = 170 -- studs from the camera
local TEXTURES = "rbxasset://textures/particles/"

type Mover = { Rest: CFrame, Kind: string, Pivot: CFrame, Offset: CFrame, Axis: Vector3, Speed: number, Amount: number, Phase: number }
local movers: { [BasePart]: Mover } = {}

local function add(part: Instance)
	local rest = part:GetAttribute("Rest")
	if part:IsA("BasePart") and typeof(rest) == "CFrame" then
		local pivot = CFrame.new(part:GetAttribute("Pivot") :: Vector3)
		movers[part] = {
			Rest = rest,
			Kind = part:GetAttribute("Kind") :: string,
			Pivot = pivot,
			Offset = pivot:Inverse() * rest,
			Axis = part:GetAttribute("Axis") :: Vector3,
			Speed = part:GetAttribute("Speed") :: number,
			Amount = part:GetAttribute("Amount") :: number,
			Phase = part:GetAttribute("Phase") :: number,
		}
	end
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(part)
	movers[part :: BasePart] = nil
end)
for _, part in CollectionService:GetTagged(TAG) do
	add(part)
end

-- The burst: a ring and a few crumbs in the platform's own colour.
local feet = Instance.new("Attachment")
feet.Name = "LandingBurst"
feet.Parent = Workspace.Terrain

local function burst(name: string, texture: string, size: NumberSequence, life: number, speed: number, flat: boolean): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name = name
	emitter.Texture = TEXTURES .. texture
	emitter.Size = size
	emitter.Transparency = NumberSequence.new(0.2, 1)
	emitter.Lifetime = NumberRange.new(life * 0.7, life)
	emitter.Speed = NumberRange.new(speed * 0.5, speed)
	emitter.LightEmission = 0.5
	emitter.Rate = 0
	if flat then
		emitter.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	else
		emitter.SpreadAngle = Vector2.new(70, 70)
		emitter.Acceleration = Vector3.new(0, -25, 0)
		emitter.RotSpeed = NumberRange.new(-200, 200)
	end
	emitter.Parent = feet
	return emitter
end
local ring = burst("Ring", "explosion01_shockwave_main.dds", NumberSequence.new(1, 7), 0.45, 0.02, true)
local crumbs = burst("Crumbs", "SquareParticle.png", NumberSequence.new(0.4, 0.1), 0.7, 11, false)
local sparks = burst("Sparks", "sparkles_main.dds", NumberSequence.new(0.8, 0), 0.6, 9, false)

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local wasInAir, fallSpeed = false, 0
local function checkLanding()
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not character or not humanoid or not root or not root:IsA("BasePart") then
		return
	end
	local inAir = humanoid.FloorMaterial == Enum.Material.Air
	if inAir then
		fallSpeed = math.max(fallSpeed, -root.AssemblyLinearVelocity.Y)
	elseif wasInAir and fallSpeed > 12 then
		params.FilterDescendantsInstances = { character }
		local hit = Workspace:Raycast(root.Position, Vector3.new(0, -6, 0), params)
		if hit and (string.match(hit.Instance.Name, "^Step%d") or CollectionService:HasTag(hit.Instance, "Rooftop")) then
			local color = ColorSequence.new(hit.Instance.Color:Lerp(Color3.new(1, 1, 1), 0.35))
			feet.WorldPosition = hit.Position + Vector3.new(0, 0.15, 0)
			for _, emitter in { ring, crumbs, sparks } do
				emitter.Color = color
			end
			ring:Emit(1)
			crumbs:Emit(9)
			sparks:Emit(5)
		end
	end
	if not inAir then
		fallSpeed = 0
	end
	wasInAir = inAir
end

RunService.RenderStepped:Connect(function()
	if Settings.get("LowGraphics") then
		return
	end
	checkLanding()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local eye, now = camera.CFrame.Position, Workspace:GetServerTimeNow() % 100000
	local parts: { BasePart }, places: { CFrame } = {}, {}
	for part, mover in movers do
		if (mover.Rest.Position - eye).Magnitude < RANGE then
			local turn = now * mover.Speed + mover.Phase
			local place
			if mover.Kind == "Float" then
				place = mover.Rest + Vector3.new(0, math.sin(turn) * mover.Amount, 0)
			else
				local angle = if mover.Kind == "Spin" then turn % (2 * math.pi) else math.sin(turn) * mover.Amount
				place = mover.Pivot * CFrame.fromAxisAngle(mover.Axis, angle) * mover.Offset
			end
			table.insert(parts, part)
			table.insert(places, place)
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
