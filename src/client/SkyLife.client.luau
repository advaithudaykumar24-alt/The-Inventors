--!strict
-- Life in the sky over the town, for show only: paper lanterns that float up, petals that drift past
-- the player, and swallows that circle. Drawn on this device only, and off in low graphics or with
-- reduced motion. The models were made in Blender and are in ReplicatedStorage.SkyModels.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))

local TOWN_DISTANCE = 2000 -- studs. The same as in WorldSky.
local TOWN = Vector3.new(0, 60, 6030)

local LANTERNS, LANTERN_SCALE = 14, 3.5
local LANTERN_REACH = 150 -- studs from the middle of town
local LANTERN_LOW, LANTERN_HIGH, LANTERN_RISE = 30, 230, 5 -- studs, studs, and studs a second

local PETALS, PETAL_SCALE = 20, 0.55
local PETAL_BOX = Vector3.new(80, 40, 80) -- around the camera
local PETAL_WIND = Vector3.new(5, -2.6, 2)

local FLOCKS = {
	{ Count = 6, Radius = 95, Height = 62, Speed = 26, Phase = 0 },
	{ Count = 5, Radius = 150, Height = 95, Speed = -30, Phase = 2 },
}
local BIRD_SCALE = 2.4
local FLAP_SPEED = 13

local random = Random.new()
local models = ReplicatedStorage:WaitForChild("SkyModels")
local holder = Instance.new("Folder")
holder.Name = "SkyLife"

local parts: { BasePart } = {}
local places: { CFrame } = {}

local function find(name: string): BasePart
	return models:WaitForChild(name .. "_Node"):WaitForChild(name) :: BasePart
end

-- Adds a copy of a model, and returns its number in parts and places.
local function add(name: string, scale: number): number
	local part = find(name):Clone()
	part.Size *= scale
	part.Parent = holder
	table.insert(parts, part)
	table.insert(places, CFrame.identity)
	return #parts
end

-- Where one model is, seen from another.
local function offsetOf(name: string, from: string, scale: number): Vector3
	return find(from).CFrame:PointToObjectSpace(find(name).Position) * scale
end

local lanterns = {}
for index = 1, LANTERNS do
	local turn, reach = random:NextNumber(0, 2 * math.pi), LANTERN_REACH * math.sqrt(random:NextNumber(0.1, 1))
	table.insert(lanterns, {
		Paper = add("LanternPaper", LANTERN_SCALE),
		Rim = add("LanternRim", LANTERN_SCALE),
		Flame = add("LanternFlame", LANTERN_SCALE),
		Spot = Vector3.new(math.cos(turn) * reach, 0, math.sin(turn) * reach),
		Start = index / LANTERNS * (LANTERN_HIGH - LANTERN_LOW),
		Phase = random:NextNumber(0, 10),
	})
end
local RIM = offsetOf("LanternRim", "LanternPaper", LANTERN_SCALE)
local FLAME = offsetOf("LanternFlame", "LanternPaper", LANTERN_SCALE)

local petals = {}
for _ = 1, PETALS do
	table.insert(petals, {
		Part = add("Petal", PETAL_SCALE),
		Spot = Vector3.new(random:NextNumber(), random:NextNumber(), random:NextNumber()) * PETAL_BOX,
		Phase = random:NextNumber(0, 10),
		Spin = random:NextNumber(0.6, 1.6),
	})
end

local birds = {}
for _, flock in FLOCKS do
	for index = 1, flock.Count do
		table.insert(birds, {
			Body = add("BirdBody", BIRD_SCALE),
			Wings = { add("BirdWingLeft", BIRD_SCALE), add("BirdWingRight", BIRD_SCALE) },
			Flock = flock,
			Behind = index * 0.07 + random:NextNumber(0, 0.03), -- part of a turn, in radians
			Side = (index % 2 * 2 - 1) * index * 1.6,
			Phase = random:NextNumber(0, 6),
		})
	end
end
local WINGS = { offsetOf("BirdWingLeft", "BirdBody", BIRD_SCALE), offsetOf("BirdWingRight", "BirdBody", BIRD_SCALE) }
local WING_ROOT = 0.08 * BIRD_SCALE -- studs from the middle of the body to where a wing turns

local function moveLanterns(now: number)
	local climb = LANTERN_HIGH - LANTERN_LOW
	for _, lantern in lanterns do
		local height = (now * LANTERN_RISE + lantern.Start) % climb
		local time = now * 0.35 + lantern.Phase
		local at = CFrame.new(TOWN + lantern.Spot + Vector3.new(math.sin(time) * 7, LANTERN_LOW + height, math.cos(time * 0.8) * 7))
			* CFrame.Angles(math.sin(time * 1.7) * 0.09, time * 0.4, math.cos(time * 1.4) * 0.09)
		places[lantern.Paper] = at
		places[lantern.Rim] = at * CFrame.new(RIM)
		places[lantern.Flame] = at * CFrame.new(FLAME)
		-- Fades in at the bottom and out at the top.
		local clear = 1 - math.clamp(math.min(height, climb - height) / 25, 0, 1)
		parts[lantern.Paper].Transparency = math.lerp(0.12, 1, clear)
		parts[lantern.Rim].Transparency = clear
		parts[lantern.Flame].Transparency = clear
	end
end

local function movePetals(now: number, from: Vector3)
	local low = from - PETAL_BOX / 2
	for _, petal in petals do
		-- The box repeats, so a petal that leaves it on one side comes back on the other.
		local spot = petal.Spot + PETAL_WIND * now - low
		spot = Vector3.new(spot.X % PETAL_BOX.X, spot.Y % PETAL_BOX.Y, spot.Z % PETAL_BOX.Z)
		local time = now * petal.Spin + petal.Phase
		places[petal.Part] = CFrame.new(low + spot + Vector3.new(math.sin(time) * 1.5, 0, math.cos(time) * 1.5))
			* CFrame.Angles(time * 1.3, time, math.sin(time) * 0.8)
	end
end

local function moveBirds(now: number)
	for _, bird in birds do
		local flock = bird.Flock
		local way = math.sign(flock.Speed)
		local turn = now * flock.Speed / flock.Radius + flock.Phase - bird.Behind * way
		local radius = flock.Radius + bird.Side
		local height = flock.Height + math.sin(turn * 3) * 9 + math.sin(now * 1.1 + bird.Phase) * 1.5
		local at = TOWN + Vector3.new(math.cos(turn) * radius, height, math.sin(turn) * radius)
		local ahead = Vector3.new(-math.sin(turn), math.cos(turn * 3) * 27 / radius * way, math.cos(turn)) * way
		local body = CFrame.lookAt(at, at + ahead) * CFrame.Angles(0, 0, -0.35 * way)
		-- Swallows flap for a while and then glide.
		local effort = math.clamp(math.sin(now * 0.9 + bird.Phase) * 2 + 1, 0.12, 1)
		local flap = math.sin(now * FLAP_SPEED + bird.Phase) * 0.75 * effort + 0.15
		places[bird.Body] = body
		for index, wing in bird.Wings do
			local offset = WINGS[index]
			local side = math.sign(offset.X)
			places[wing] = body
				* CFrame.new(side * WING_ROOT, offset.Y, offset.Z)
				* CFrame.Angles(0, 0, side * flap)
				* CFrame.new(offset.X - side * WING_ROOT, 0, 0)
		end
	end
end

RunService.PreRender:Connect(function()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local from = camera.CFrame.Position
	local isInTown = (from * Vector3.new(1, 0, 1)).Magnitude >= TOWN_DISTANCE and from.Z > 0 -- race tracks are on the other side
	local isOn = isInTown and not Settings.get("LowGraphics") and not GuiService.ReducedMotionEnabled
	if isOn ~= (holder.Parent ~= nil) then
		holder.Parent = if isOn then Workspace else nil
	end
	if not isOn then
		return
	end
	local now = os.clock()
	moveLanterns(now)
	movePetals(now, from)
	moveBirds(now)
	Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end)
