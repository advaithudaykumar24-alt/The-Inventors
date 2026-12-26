--!strict
-- For show only: the braided roots of Deep Forest Emergence. Simulation/Powers/Roots has the invisible pieces that
-- players run on. These grow with them, on every device. Low graphics leaves out the leaves and flowers, but never
-- the roots, or players would run on nothing.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Powers = ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Simulation"):WaitForChild("Powers")
local Numbers = require(Powers:WaitForChild("Numbers")).DeepForest
local Roots = require(Powers:WaitForChild("Roots"))
local Settings = require(script.Parent:WaitForChild("Settings"))

local STRANDS = 5
local HALF = Numbers.Long / 2 + 0.25 -- studs from the middle of a piece to where the next one begins
local BARK = { Color3.fromRGB(104, 72, 48), Color3.fromRGB(122, 88, 58), Color3.fromRGB(88, 62, 44) }
local LEAVES = { Color3.fromRGB(96, 178, 74), Color3.fromRGB(128, 204, 88), Color3.fromRGB(70, 150, 72) }
local PETALS = { Color3.fromRGB(255, 150, 200), Color3.fromRGB(255, 226, 140) }
local FAR = CFrame.new(0, -420, 0)

type Drawn = { Part: BasePart, Place: CFrame, Size: Vector3, IsExtra: boolean }

local folder = Instance.new("Folder")
folder.Name = "PowerRoots"
folder.Parent = Workspace

local function create(size: Vector3, color: Color3, material: Enum.Material, shape: Enum.PartType): BasePart
	local part = Instance.new("Part")
	part.Shape = shape
	part.Size = size
	part.Color = color
	part.Material = material
	part.Anchored = true
	part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
	part.CastShadow = false
	part.CFrame = FAR
	if material == Enum.Material.Grass then -- leaves: a soft, flat ball
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
	end
	return part
end

-- Where a strand is at the beginning of a piece. The next piece goes on from there.
local function getKnot(strand: number, joint: number, thick: number): Vector3
	local angle = strand * 2 * math.pi / STRANDS + joint * 0.8
	return Vector3.new(math.sin(angle) * (Numbers.Wide / 2 - 0.7), Numbers.Thick / 2 - thick / 2 + math.cos(angle) * 0.22 - 0.16, 0)
end

local function draw(index: number): { Drawn }
	local random = Random.new(index * 97)
	local drawn: { Drawn } = {}
	local function add(size: Vector3, place: CFrame, color: Color3, material: Enum.Material, shape: Enum.PartType, isExtra: boolean)
		table.insert(drawn, { Part = create(size, color, material, shape), Place = place, Size = size, IsExtra = isExtra })
	end
	local function lay(from: Vector3, to: Vector3, thick: number, color: Color3) -- a cylinder lies along its X
		local long = (to - from).Magnitude
		add(Vector3.new(long + thick * 0.3, thick, thick), CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, math.pi / 2, 0), color, Enum.Material.Wood, Enum.PartType.Cylinder, false)
	end
	for strand = 1, STRANDS do
		local thick = 1.35 + 0.35 * ((strand * 7) % 3) / 2
		lay(getKnot(strand, index - 1, thick) + Vector3.new(0, 0, HALF), getKnot(strand, index, thick) - Vector3.new(0, 0, HALF), thick, BARK[strand % #BARK + 1])
	end
	-- Now and then a huge one bends down into the deep, and a thin one curls up beside the way.
	local side = if index % 2 == 0 then 1 else -1
	if index % 3 == 0 then
		local knee = Vector3.new(side * 4.6, -4.5, 1.5)
		lay(Vector3.new(side * 1.2, -0.8, 0), knee, 2.3, BARK[1])
		lay(knee, knee + Vector3.new(side * 1.4, -10, 2), 1.7, BARK[3])
	elseif index % 3 == 1 then
		local top = Vector3.new(side * 3.9, 1.6, -0.6)
		lay(Vector3.new(side * 2.2, -0.4, 0.6), top, 0.7, BARK[2])
		lay(top, top + Vector3.new(-side * 0.5, 1.3, -1), 0.42, BARK[2])
		add(Vector3.one * 1.5, CFrame.new(top + Vector3.new(-side * 0.5, 1.6, -1)), LEAVES[index % #LEAVES + 1], Enum.Material.Grass, Enum.PartType.Ball, true)
	end
	for _ = 1, 3 do
		local out = if random:NextNumber() < 0.5 then -1 else 1
		local place = Vector3.new(out * random:NextNumber(2.2, 3), random:NextNumber(0.2, 0.6), random:NextNumber(-2.6, 2.6))
		add(Vector3.new(1.9, 0.6, 1.3) * random:NextNumber(0.8, 1.4), CFrame.new(place) * CFrame.Angles(random:NextNumber(-0.5, 0.5), random:NextNumber(0, 6), 0), LEAVES[random:NextInteger(1, #LEAVES)], Enum.Material.Grass, Enum.PartType.Block, true)
	end
	if index % 2 == 1 then
		add(Vector3.one * 0.55, CFrame.new(-side * 2.7, 0.85, 1.2), PETALS[index % #PETALS + 1], Enum.Material.Neon, Enum.PartType.Ball, true)
	end
	return drawn
end

type Shown = { Drawn: { Drawn }, IsOut: boolean }
local shown: { [BasePart]: Shown } = {}

local function forget(piece: Instance)
	local one = shown[piece :: any]
	if one then
		for _, drawn in one.Drawn do
			drawn.Part:Destroy()
		end
		shown[piece :: any] = nil
	end
end
CollectionService:GetInstanceRemovedSignal("RootStep"):Connect(forget)

RunService.PreRender:Connect(function()
	local isLow = Settings.get("LowGraphics")
	local parts, places = {}, {}
	for _, piece in CollectionService:GetTagged("RootStep") do
		local spot, share = piece:GetAttribute("Spot"), Roots.getShare(piece)
		local one = shown[piece :: any]
		if share > 0 and typeof(spot) == "CFrame" and piece:IsA("BasePart") then
			if not one then
				one = { Drawn = draw(tonumber(string.match(piece.Name, "%d+")) or 1), IsOut = false }
				shown[piece] = one
			end
			local lower = spot - Vector3.yAxis * 7 * (1 - share)
			for _, drawn in one.Drawn do
				local isHere = not (drawn.IsExtra and isLow)
				if (drawn.Part.Parent ~= nil) ~= isHere then
					drawn.Part.Parent = if isHere then folder else nil
				end
				if share < 1 or not one.IsOut then
					local size = drawn.Size * (0.35 + 0.65 * share)
					drawn.Part.Size = if drawn.IsExtra then size else Vector3.new(drawn.Size.X, size.Y, size.Z)
				end
				table.insert(parts, drawn.Part)
				table.insert(places, lower * drawn.Place)
			end
			one.IsOut = share >= 1
		elseif one and one.Drawn[1].Part.Parent then
			for _, drawn in one.Drawn do
				drawn.Part.Parent = nil
			end
			one.IsOut = false
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
