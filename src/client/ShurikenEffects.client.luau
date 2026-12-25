--!strict
-- The smoke and the shurikens on the rooftop course of World 1, by Crisp1237. For show only: when they
-- come and what they hit is decided in Shared/Simulation/Shurikens, and this draws it from the
-- attributes on the player's HumanoidRootPart.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))
local Shurikens = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Simulation"):WaitForChild("Shurikens"))

local SMOKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local INK = Color3.fromRGB(24, 20, 34)
local STEEL, EDGE = Color3.fromRGB(70, 76, 96), Color3.fromRGB(214, 222, 236)
local SMOKE = { Color3.fromRGB(255, 255, 255), Color3.fromRGB(232, 233, 242), Color3.fromRGB(196, 198, 216) }
local PUFFS, LOW_PUFFS = 11, 6 -- balls in one cloud
local CLOUD = 3.4 -- studs from the middle of a cloud to its outer puffs
local GROW, SHRINK = 0.16, 0.55 -- seconds
local SPIN = 22 -- radians per second
local BLADE = 1.9 -- studs from the middle of a shuriken to a point

local player = Players.LocalPlayer
local random = Random.new()
local folder = Instance.new("Folder")
folder.Name = "ShurikenEffects"
folder.Parent = Workspace

local function setUp(part: BasePart, color: Color3)
	part.Anchored = true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
	part.CastShadow = false
	part.Material = Enum.Material.SmoothPlastic
	part.Color = color
end

local function outline(target: Instance)
	local ink = Instance.new("Highlight")
	ink.FillTransparency = 1
	ink.OutlineColor = INK
	ink.DepthMode = Enum.HighlightDepthMode.Occluded
	ink.Parent = target
end

-- Four blades, each made of two wedges, around a dark ring.
local function createShuriken(): Model
	local model = Instance.new("Model")
	model.Name = "Shuriken"
	local middle = Instance.new("Part")
	middle.Shape = Enum.PartType.Cylinder
	middle.Size = Vector3.new(0.34, 1, 1)
	middle.CFrame = CFrame.Angles(0, 0, math.pi / 2)
	setUp(middle, INK)
	middle.Parent = model
	for index = 0, 3 do
		for _, side in { -1, 1 } do
			local wedge = Instance.new("WedgePart")
			wedge.Size = Vector3.new(0.22, 0.62, BLADE)
			setUp(wedge, if side == 1 then EDGE else STEEL)
			-- The wedge lies flat, with its thin end pointing out.
			wedge.CFrame = CFrame.Angles(0, index * math.pi / 2, 0) * CFrame.new(side * 0.31, 0, -BLADE / 2) * CFrame.Angles(0, 0, -side * math.pi / 2)
			wedge.Parent = model
		end
	end
	model.PrimaryPart = middle
	outline(model)
	return model
end

local shuriken = createShuriken()
local flat = shuriken:GetPivot().Rotation
local trail = Instance.new("Trail")
do
	local top, bottom = Instance.new("Attachment"), Instance.new("Attachment")
	-- The middle lies on its side, so its Y axis points along the course.
	top.Position, bottom.Position = Vector3.new(0, 0, 0.9), Vector3.new(0, 0, -0.9)
	local anchor = Instance.new("Part") -- doesn't spin, so the trail stays flat
	anchor.Name = "Anchor"
	anchor.Size = Vector3.one * 0.1
	anchor.Transparency = 1
	setUp(anchor, EDGE)
	top.Parent, bottom.Parent = anchor, anchor
	trail.Attachment0, trail.Attachment1 = top, bottom
	trail.Lifetime = 0.16
	trail.LightInfluence = 0.4
	trail.Color = ColorSequence.new(Color3.new(1, 1, 1))
	trail.Transparency = NumberSequence.new(0.35, 1)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Enabled = false
	trail.Parent = anchor
	anchor.Parent = folder
end
local anchor = trail.Parent :: BasePart

type Ball = { Part: BasePart, Wide: number, Offset: Vector3, Leaves: number }
type Cloud = { Born: number, At: Vector3, Balls: { Ball } }
local clouds: { Cloud } = {}

-- Every puff pops up a little too big, stays, and then shrinks while it drifts outwards and up.
local function drawClouds()
	for index = #clouds, 1, -1 do
		local cloud = clouds[index]
		local age = os.clock() - cloud.Born
		local isGone = true
		for _, ball in cloud.Balls do
			local left = 1 - math.clamp((age - ball.Leaves) / SHRINK, 0, 1)
			local grown = math.min(age / GROW, 1) - 1
			grown = 1 + 2.7 * grown ^ 3 + 1.7 * grown ^ 2
			local away = 1 - left * left
			ball.Part.Size = Vector3.one * math.max(ball.Wide * grown * (1 - away), 0.05)
			ball.Part.Position = cloud.At + ball.Offset * (math.min(grown, 1) + away * 0.7) + Vector3.new(0, away * 1.6, 0)
			ball.Part.Transparency = if left > 0 then 0 else 1
			isGone = isGone and left == 0
		end
		if isGone then
			table.remove(clouds, index)
		end
	end
end

-- A round comic cloud that pops up, and shrinks away while wisps drift off.
local function puff(position: Vector3, size: number, stay: number)
	local isLow = Settings.get("LowGraphics")
	local cloud = Instance.new("Model")
	cloud.Name = "Smoke"
	local count = if isLow then LOW_PUFFS else PUFFS
	local balls: { Ball } = {}
	for index = 1, count do
		-- Spread evenly over a ball, with one big puff in the middle.
		local height = 1 - 2 * (index - 0.5) / count
		local turn = index * 2.4
		local flatness = math.sqrt(1 - height * height)
		local place = if index == 1 then Vector3.zero else Vector3.new(math.cos(turn) * flatness, height * 0.8, math.sin(turn) * flatness) * CLOUD * 0.62
		local wide = (if index == 1 then CLOUD * 1.5 else CLOUD * random:NextNumber(0.75, 1.1)) * size
		local ball = Instance.new("Part")
		ball.Shape = Enum.PartType.Ball
		ball.Size = Vector3.one * 0.3
		ball.Position = position
		setUp(ball, SMOKE[index % #SMOKE + 1])
		ball.Parent = cloud
		table.insert(balls, { Part = ball, Wide = wide, Offset = place * size, Leaves = stay + index * 0.02 })
	end
	if not isLow then
		outline(cloud)
		local source = Instance.new("Part")
		source.Size = Vector3.one * 0.1
		source.Position = position
		source.Transparency = 1
		setUp(source, INK)
		local wisps = Instance.new("ParticleEmitter")
		wisps.Name = "Tail"
		wisps.Texture = SMOKE_TEXTURE
		wisps.Color = ColorSequence.new(SMOKE[2], SMOKE[3])
		wisps.LightInfluence = 0.6
		wisps.Lifetime = NumberRange.new(0.9, 1.5)
		wisps.Speed = NumberRange.new(4, 9)
		wisps.SpreadAngle = Vector2.new(180, 180)
		wisps.Drag = 3
		wisps.Acceleration = Vector3.new(0, 3, 0)
		wisps.Rotation = NumberRange.new(0, 360)
		wisps.Size = NumberSequence.new(1.5 * size, 4.5 * size)
		wisps.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
		wisps.Enabled = false
		wisps.Parent = source
		source.Parent = cloud
		wisps:Emit(math.floor(12 * size))
	end
	cloud.Parent = folder
	table.insert(clouds, { Born = os.clock(), At = position, Balls = balls })
	Debris:AddItem(cloud, stay + SHRINK + 1.6)
end

type Throw = { Start: number, Count: number, At: number, From: Vector3, Way: number, IsHit: boolean }
local throw: Throw? = nil

RunService.RenderStepped:Connect(function()
	drawClouds()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local start = root and root:GetAttribute("ShurikenStart")
	local count = root and root:GetAttribute("ShurikenCount")
	local way = root and root:GetAttribute("ShurikenWay")
	local from = root and root:GetAttribute("ShurikenFrom")
	local now = time()

	if Shurikens.getMiddle(player) and type(start) == "number" and start > 0 and type(count) == "number" and count > 0 and type(way) == "number" and way ~= 0 and typeof(from) == "Vector3" then
		local current = throw
		if not current or current.Start ~= start or current.Count ~= count then
			throw = { Start = start, Count = count, At = Shurikens.getTime(start, count, Shurikens.getPeriod(player)), From = from, Way = way, IsHit = false }
			puff(from, 1, Shurikens.WARNING)
		end
	end

	local current = throw
	local flown = if current then (now - current.At - Shurikens.WARNING) * Shurikens.SPEED else -1
	local isFlying = current ~= nil and not current.IsHit and flown >= 0 and flown < Shurikens.REACH
	if current and isFlying then
		local position = current.From + Vector3.new(current.Way * flown, 0, 0)
		if root and current.Start == start and root:GetAttribute("ShurikenHit") == current.Count then
			current.IsHit = true -- it bursts on the player
			isFlying = false
			puff(position, 0.5, 0.05)
		else
			-- Tilted a little towards the camera, so its shape shows.
			shuriken:PivotTo(CFrame.new(position) * CFrame.Angles(0.45, 0, 0) * CFrame.Angles(0, -current.Way * now * SPIN, 0) * flat)
			anchor.Position = position
		end
	end
	if isFlying and not shuriken.Parent then
		trail:Clear()
		shuriken.Parent = folder
	elseif not isFlying and shuriken.Parent then
		shuriken.Parent = nil
	end
	trail.Enabled = isFlying
end)
