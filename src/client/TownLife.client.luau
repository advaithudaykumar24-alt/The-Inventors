--!strict
-- For show only: the floating islands around the town rise and sink slowly, and cranes fly
-- between them. Town/Ruins on the server tags the islands. Everything rests in low graphics,
-- with reduced motion, and while the player is away from the town.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))

local TAG = "FloatingIsle"
local RISE = 1.8 -- studs up and down
local PERIOD = 11 -- seconds for each time up and down
local RANGE = 900 -- studs from the camera
local STEP = 0.4 -- of a pixel. An island only moves once it would move this much on the screen

local FLOCKS = {
	{ Birds = 5, Radius = 168, Height = 50, Speed = 0.075, Start = 3.6 },
	{ Birds = 3, Radius = 205, Height = 92, Speed = -0.055, Start = 0.6 },
}
local WHITE, BLACK, RED = Color3.fromRGB(250, 250, 255), Color3.fromRGB(44, 44, 58), Color3.fromRGB(222, 60, 60)
local SIZE = 1.7 -- of the cranes

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles

-- The islands -----------------------------------------------------------------------------

type Piece = { Rest: CFrame, Share: number } -- how much of the way it goes along with the island
type Isle = { Parts: { [BasePart]: Piece }, Links: { RBXScriptConnection }, Low: Vector3, High: Vector3, Phase: number, Height: number }
local isles: { [Instance]: Isle } = {}

-- A chain with one end on something that doesn't move only goes along at the other end.
local function getShare(part: BasePart): number
	local holder = part.Parent :: Instance
	local fixed, free = holder:GetAttribute("Fixed"), holder:GetAttribute("Free")
	if typeof(fixed) ~= "Vector3" or typeof(free) ~= "Vector3" then
		return 1
	end
	local along = free - fixed
	return math.clamp((part.Position - fixed):Dot(along) / along:Dot(along), 0, 1)
end

local function add(model: Instance)
	if isles[model] or not model:IsDescendantOf(Workspace) then
		return
	end
	local isle: Isle = { Parts = {}, Links = {}, Low = Vector3.one * math.huge, High = -Vector3.one * math.huge, Phase = (model:GetAttribute("Phase") :: number?) or 0, Height = 0 }
	local function addPart(item: Instance)
		-- Players can bump into the end of one chain, so that part stays where the server has it.
		if item:IsA("BasePart") and not item.CanCollide then
			isle.Parts[item] = { Rest = item.CFrame, Share = getShare(item) }
			local half = Vector3.one * item.Size.Magnitude / 2
			isle.Low, isle.High = isle.Low:Min(item.Position - half), isle.High:Max(item.Position + half)
		end
	end
	-- Its parts load and unload as the player travels.
	table.insert(isle.Links, model.DescendantAdded:Connect(addPart))
	table.insert(isle.Links, model.DescendantRemoving:Connect(function(item)
		isle.Parts[item :: BasePart] = nil
	end))
	for _, item in model:GetDescendants() do
		addPart(item)
	end
	isles[model] = isle
end
CollectionService:GetInstanceAddedSignal(TAG):Connect(add)
CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(model)
	local isle = isles[model]
	if isle then
		for _, link in isle.Links do
			link:Disconnect()
		end
		isles[model] = nil
	end
end)
for _, model in CollectionService:GetTagged(TAG) do
	add(model)
end

local function lift(isle: Isle, height: number)
	isle.Height = height
	local parts: { BasePart }, places: { CFrame } = {}, {}
	for part, piece in isle.Parts do
		table.insert(parts, part)
		table.insert(places, piece.Rest + V(0, height * piece.Share, 0))
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- The cranes ------------------------------------------------------------------------------

type Bird = { Parts: { BasePart }, Offsets: { CFrame }, Wings: { number }, Flock: any, Place: CFrame, Beat: number }
local birds: { Bird } = {}
local sky: Folder? = nil

local function addBird(folder: Folder, flock: any, index: number)
	local bird: Bird = { Parts = {}, Offsets = {}, Wings = {}, Flock = flock, Place = C(), Beat = index * 0.7 }
	local side = if index % 2 == 0 then 1 else -1
	local row = math.floor(index / 2)
	bird.Place = C(side * row * 11, row * -1.5, row * 9) -- in a V, behind the first one
	-- wing is -1 or 1 for the part of a wing, and 0 for the body.
	local function put(size: Vector3, offset: CFrame, color: Color3, wing: number)
		local part = Instance.new("Part")
		part.Name = "Crane"
		part.Anchored = true
		part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
		part.CastShadow = false
		part.Material = Enum.Material.SmoothPlastic
		part.Color = color
		part.Size = size * SIZE
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = part
		part.Parent = folder
		table.insert(bird.Parts, part)
		table.insert(bird.Offsets, offset.Rotation + offset.Position * SIZE)
		table.insert(bird.Wings, wing)
	end
	put(V(1, 0.9, 3.8), C(), WHITE, 0)
	put(V(0.4, 0.4, 2.8), C(0, 0.25, -2.2) * A(0.12, 0, 0), WHITE, 0)
	put(V(0.55, 0.5, 0.95), C(0, 0.42, -3.5), WHITE, 0)
	put(V(0.42, 0.28, 0.6), C(0, 0.62, -3.45), RED, 0)
	put(V(0.2, 0.18, 1.3), C(0, 0.36, -4.2), BLACK, 0)
	put(V(0.7, 0.3, 2), C(0, 0, 2), BLACK, 0)
	for _, x in { -1, 1 } do
		put(V(4, 0.24, 1.9), C(x * 1.9, 0, 0), WHITE, x)
		for feather = 0, 2 do -- the tips of the wing are spread
			put(V(2.6, 0.16, 0.6), C(x * (4.2 - feather * 0.25), 0, 0.05 + feather * 0.42) * A(0, x * (0.1 - feather * 0.2), 0), BLACK, x)
		end
	end
	table.insert(birds, bird)
end

local function setBirds(isOn: boolean)
	if isOn and not sky then
		local folder = Instance.new("Folder")
		folder.Name = "Cranes"
		for _, flock in FLOCKS do
			for index = 1, flock.Birds do
				addBird(folder, flock, index)
			end
		end
		folder.Parent = Workspace
		sky = folder
	elseif not isOn and sky then
		sky:Destroy()
		sky = nil
		table.clear(birds)
	end
end

local function fly(now: number, middle: Vector3)
	local parts: { BasePart }, places: { CFrame } = {}, {}
	for _, bird in birds do
		local flock = bird.Flock
		local angle = flock.Start + now * flock.Speed
		local ahead = if flock.Speed > 0 then math.pi else 0
		local lead = C(middle) * A(0, -angle, 0) * C(flock.Radius, flock.Height + math.sin(now * 0.3 + flock.Start) * 6, 0) * A(0, ahead, 0)
		local place = lead * bird.Place * C(0, math.sin(now * 0.9 + bird.Beat) * 0.8, 0) * A(0, 0, if ahead == 0 then 0.16 else -0.16)
		-- A few beats, then a glide.
		local rest = math.clamp(math.sin(now * 0.55 + bird.Beat) * 2 + 0.6, 0, 1)
		local flap = 0.12 + math.sin(now * 6.5 + bird.Beat) * 0.55 * rest
		for index, part in bird.Parts do
			local wing = bird.Wings[index]
			local turn = if wing == 0 then C() else A(0, 0, wing * flap)
			table.insert(parts, part)
			table.insert(places, place * turn * bird.Offsets[index])
		end
	end
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

-- Both ------------------------------------------------------------------------------------

local wasOn = false
RunService.RenderStepped:Connect(function()
	local camera = Workspace.CurrentCamera
	local town = Workspace:FindFirstChild("Town")
	local middle = town and town:GetAttribute("Middle")
	if not camera or typeof(middle) ~= "Vector3" then
		return
	end
	local eye = camera.CFrame.Position
	local isOn = (middle - eye).Magnitude < RANGE and not Settings.get("LowGraphics") and not GuiService.ReducedMotionEnabled
	if isOn ~= wasOn then
		wasOn = isOn
		setBirds(isOn)
		for _, isle in isles do
			lift(isle, 0)
		end
	end
	if not isOn then
		return
	end
	-- Moving thousands of parts is expensive, because Roblox has to draw them one by one while they
	-- move. So islands that aren't on the screen wait, and the others move in steps too small to see.
	local now = Workspace:GetServerTimeNow() % 100000
	local look, corner = camera.CFrame.LookVector, math.rad(camera.DiagonalFieldOfView / 2)
	local pixels = camera.ViewportSize.Y / (2 * math.tan(math.rad(camera.FieldOfView / 2))) -- in a stud, from 1 stud away
	for _, isle in isles do
		if not next(isle.Parts) then
			continue
		end
		local way = (isle.Low + isle.High) / 2 - eye
		local far, wide = math.max(way.Magnitude, 1), (isle.High - isle.Low).Magnitude / 2 + RISE
		if far > wide and math.acos(math.clamp(look:Dot(way) / far, -1, 1)) > corner + math.asin(wide / far) then
			continue
		end
		local height = math.sin(now * 2 * math.pi / PERIOD + isle.Phase) * RISE
		if math.abs(height - isle.Height) * pixels / math.max(far - wide, 1) > STEP then
			lift(isle, height)
		end
	end
	fly(now, middle)
end)
