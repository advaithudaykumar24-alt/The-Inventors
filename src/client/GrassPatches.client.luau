--!strict
-- Little patches of 3D grass in town and on the islands, for show only. They sway in the wind, and
-- bend away from anyone who walks through them. Grass only grows where the ground is grass, and
-- never in, under or against anything, so all of it can be seen. It is only drawn near the camera,
-- on this device. Off in low graphics, and it stands still with reduced motion. The tufts were made
-- in Blender and are in ReplicatedStorage.GrassModels.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Settings = require(script.Parent:WaitForChild("Settings"))

-- The world is divided into squares, and each has one patch or none. All of these are in studs.
local SQUARE = 14
local CHANCE = 0.75 -- that a square may have a patch
local TRIES = 6 -- how many spots in a square are looked at, until there is room on one
local NEAR, GONE = 84, 98 -- from the camera: where a patch grows, and where it is taken away
local TUFTS_LEAST, TUFTS_MOST = 9, 15
local REACH_LEAST, REACH_MOST = 1.1, 2.1 -- from the middle of a patch to its edge
local HEIGHT_REACH = 40 -- how much higher or lower than the camera the ground can be
local ROOM = 0.6 -- that stays free around a tuft
local HEADROOM = 5 -- that stays free above it
local LEVEL = 0.8 -- how level the ground has to be: 1 is flat, and 0 is a wall
local WIDEST = 200 -- parts that are wider, such as mist, don't count as something in the way

-- Colours of the tips, for each material that grass grows on. The model's picture is
-- see-through at the tips, and makes the bottom darker.
local COLORS: { [Enum.Material]: { Color3 } } = {
	[Enum.Material.Grass] = { Color3.fromRGB(138, 232, 66), Color3.fromRGB(112, 218, 62), Color3.fromRGB(170, 240, 80) },
	[Enum.Material.LeafyGrass] = { Color3.fromRGB(240, 190, 84), Color3.fromRGB(226, 168, 66), Color3.fromRGB(246, 206, 110) },
}

local WIND = Vector3.new(0.93, 0, 0.37) -- the same way as the petals in SkyLife
local CALM, GUST, FLUTTER = 0.05, 0.3, 0.05 -- radians that it leans: always, in a gust, and trembling
local SWAY = 60 -- studs from the camera where grass still moves
local CLOSE = 30 -- studs. Farther away it only moves every second frame.

local PUSH_REACH = 2.7 -- studs around a player where grass bends
local PUSH = 1.1 -- radians right next to them
local STIFF, DAMP = 110, 9 -- how strongly it springs back, and how soon it stops wobbling
local GROW_TIME = 0.5 -- seconds

type Tuft = {
	Part: MeshPart,
	Size: Vector3, -- when it has grown
	Spot: Vector3, -- on the ground
	Rest: CFrame, -- how it stands without wind
	Phase: number,
	BendX: number,
	BendZ: number,
	SpeedX: number,
	SpeedZ: number,
}
type Patch = { Middle: Vector3, Reach: number, Tufts: { Tuft }, Grown: number, IsStill: boolean, Turn: number }

local holder = Instance.new("Folder")
holder.Name = "GrassPatches"
holder.Parent = Workspace

local models = ReplicatedStorage:WaitForChild("GrassModels")
local shapes: { MeshPart } = {}
for _, name in { "TuftTall", "TuftRound", "TuftSmall" } do -- always in this order, so everyone gets the same
	table.insert(shapes, models:WaitForChild(name) :: MeshPart)
end

local function keyOf(squareX: number, squareZ: number): number
	return squareX * 65536 + squareZ
end

-- What stands where --------------------------------------------------------------------------
-- Raycasts and overlap checks don't find most of the scenery, because its CanQuery is off. So this
-- remembers which parts are in each square.

local scenery: { [number]: { [BasePart]: boolean } } = {}
local squaresOf: { [BasePart]: { number } } = {}
local patches: { [number]: Patch } = {}

local function narrow(enter: number, leave: number, at: number, rise: number, half: number): (number, number)
	if math.abs(rise) < 0.0001 then
		return enter, if math.abs(at) < half then leave else -1
	end
	local one, other = (-half - at) / rise, (half - at) / rise
	return math.max(enter, math.min(one, other)), math.min(leave, math.max(one, other))
end

-- Does this part touch the room that a tuft needs? That is a line up from the ground.
local function isInTheWay(part: BasePart, spot: Vector3): boolean
	local at, half = part.CFrame:PointToObjectSpace(spot), part.Size / 2 + Vector3.one * ROOM
	local rise = part.CFrame:VectorToObjectSpace(Vector3.yAxis * HEADROOM)
	local enter, leave = narrow(0, 1, at.X, rise.X, half.X)
	enter, leave = narrow(enter, leave, at.Y, rise.Y, half.Y)
	enter, leave = narrow(enter, leave, at.Z, rise.Z, half.Z)
	return enter <= leave
end

local spare: { [string]: { MeshPart } } = {}
local function putAway(part: MeshPart)
	part.Parent = nil
	local list = spare[part.Name] or {}
	spare[part.Name] = list
	table.insert(list, part)
end

local function remember(item: Instance)
	if not item:IsA("BasePart") or not item.Anchored or item.Transparency > 0.95 or squaresOf[item] then
		return
	end
	local at, half = item.CFrame, item.Size / 2
	local x = math.abs(at.RightVector.X) * half.X + math.abs(at.UpVector.X) * half.Y + math.abs(at.LookVector.X) * half.Z + ROOM
	local z = math.abs(at.RightVector.Z) * half.X + math.abs(at.UpVector.Z) * half.Y + math.abs(at.LookVector.Z) * half.Z + ROOM
	if math.max(x, z) * 2 > WIDEST then
		return
	end
	local keys = {}
	for squareX = (at.X - x) // SQUARE, (at.X + x) // SQUARE do
		for squareZ = (at.Z - z) // SQUARE, (at.Z + z) // SQUARE do
			local key = keyOf(squareX, squareZ)
			local list = scenery[key] or {}
			scenery[key] = list
			list[item] = true
			table.insert(keys, key)
			-- Something new, such as a bigger house, takes away the grass where it stands.
			local patch = patches[key]
			if patch then
				for index = #patch.Tufts, 1, -1 do
					if isInTheWay(item, patch.Tufts[index].Spot) then
						putAway(patch.Tufts[index].Part)
						table.remove(patch.Tufts, index)
					end
				end
			end
		end
	end
	squaresOf[item] = keys
end

local function forget(item: Instance)
	local keys = squaresOf[item :: BasePart]
	if keys then
		squaresOf[item :: BasePart] = nil
		for _, key in keys do
			local list = scenery[key]
			list[item :: BasePart] = nil
			if not next(list) then
				scenery[key] = nil
			end
		end
	end
end

for _, name in { "Town", "Map" } do
	task.spawn(function()
		local place = Workspace:WaitForChild(name)
		place.DescendantAdded:Connect(remember)
		place.DescendantRemoving:Connect(forget)
		for index, item in place:GetDescendants() do
			remember(item)
			if index % 1000 == 0 then
				task.wait()
			end
		end
	end)
end

-- Growing patches ----------------------------------------------------------------------------

local onlyGround = RaycastParams.new()
onlyGround.FilterType = Enum.RaycastFilterType.Include
onlyGround.FilterDescendantsInstances = { Workspace.Terrain }
onlyGround.IgnoreWater = false

local function findGround(x: number, z: number, from: Vector3): RaycastResult?
	return Workspace:Raycast(Vector3.new(x, from.Y + HEIGHT_REACH, z), Vector3.new(0, -2 * HEIGHT_REACH, 0), onlyGround)
end

local function isFree(key: number, spot: Vector3): boolean
	for part in scenery[key] or {} do
		if isInTheWay(part, spot) then
			return false
		end
	end
	return true
end

local function takePart(shape: MeshPart): MeshPart
	local part = table.remove(spare[shape.Name] or {})
	if part then
		return part
	end
	local new = shape:Clone()
	new.Anchored = true
	new.CanCollide, new.CanTouch, new.CanQuery = false, false, false
	new.CastShadow = false
	return new
end

-- Returns no patch if nothing can grow there, and nothing at all if the ground hasn't loaded yet.
local function grow(squareX: number, squareZ: number, from: Vector3): (Patch?, boolean)
	local key = keyOf(squareX, squareZ)
	local random = Random.new(key) -- the same patches every time, and for everyone
	if random:NextNumber() > CHANCE then
		return nil, true
	end
	local reach = random:NextNumber(REACH_LEAST, REACH_MOST)
	local x, z = 0, 0
	local middle: RaycastResult? = nil
	for _ = 1, TRIES do
		x = squareX * SQUARE + random:NextNumber(reach, SQUARE - reach)
		z = squareZ * SQUARE + random:NextNumber(reach, SQUARE - reach)
		local ground = findGround(x, z, from)
		if not ground then
			return nil, false
		end
		if COLORS[ground.Material] and isFree(key, ground.Position) then
			middle = ground
			break
		end
	end
	if not middle then
		return nil, true
	end
	local colors = COLORS[middle.Material]
	local color = colors[random:NextInteger(1, #colors)]
	local tufts: { Tuft } = {}
	for _ = 1, random:NextInteger(TUFTS_LEAST, TUFTS_MOST) do
		local way, share = random:NextNumber(0, 2 * math.pi), math.sqrt(random:NextNumber())
		local shape = shapes[random:NextInteger(1, #shapes)]
		local size = random:NextNumber(0.8, 1.15) * (1 - 0.4 * share) -- lower at the edge
		local turn, phase, shade = random:NextNumber(0, 2 * math.pi), random:NextNumber(0, 6), random:NextNumber(0.9, 1.06)
		local ground = findGround(x + math.cos(way) * share * reach, z + math.sin(way) * share * reach, from)
		if ground and COLORS[ground.Material] and ground.Normal.Y > LEVEL and isFree(key, ground.Position) then
			local part = takePart(shape)
			part.Color = Color3.new(math.min(1, color.R * shade), math.min(1, color.G * shade), color.B * shade)
			-- Halfway between straight up and straight out of the ground.
			local up = (ground.Normal + Vector3.yAxis).Unit
			local rest = CFrame.fromRotationBetweenVectors(Vector3.yAxis, up) * CFrame.Angles(0, turn, 0)
			table.insert(tufts, {
				Part = part,
				Size = shape.Size * size,
				Spot = ground.Position,
				Rest = rest,
				Phase = phase,
				BendX = 0,
				BendZ = 0,
				SpeedX = 0,
				SpeedZ = 0,
			})
		end
	end
	if #tufts < 3 then
		for _, tuft in tufts do
			putAway(tuft.Part)
		end
		return nil, true
	end
	return { Middle = middle.Position, Reach = reach, Tufts = tufts, Grown = 0, IsStill = false, Turn = random:NextInteger(0, 1) }, true
end

local function takeAway(key: number)
	local patch = patches[key]
	if patch then
		patches[key] = nil
		for _, tuft in patch.Tufts do
			putAway(tuft.Part)
		end
	end
end

-- Squares that were looked at, and the ones to look at again because their ground wasn't loaded.
local known: { [number]: boolean } = {}
local waiting: { { X: number, Z: number, Away: number } } = {}

local function lookAround(from: Vector3)
	table.clear(waiting)
	local middleX, middleZ, reach = from.X // SQUARE, from.Z // SQUARE, math.ceil(NEAR / SQUARE)
	for squareX = middleX - reach, middleX + reach do
		for squareZ = middleZ - reach, middleZ + reach do
			local away = (Vector3.new((squareX + 0.5) * SQUARE - from.X, 0, (squareZ + 0.5) * SQUARE - from.Z)).Magnitude
			if away < NEAR and not known[keyOf(squareX, squareZ)] then
				table.insert(waiting, { X = squareX, Z = squareZ, Away = away })
			end
		end
	end
	table.sort(waiting, function(a, b)
		return a.Away > b.Away -- the nearest is last, and goes first
	end)
	for key in known do
		local squareX = (key + 32768) // 65536
		local squareZ = key - squareX * 65536
		local across, along = (squareX + 0.5) * SQUARE - from.X, (squareZ + 0.5) * SQUARE - from.Z
		if across * across + along * along > GONE * GONE then
			known[key] = nil
			takeAway(key)
		end
	end
end

-- Moving -------------------------------------------------------------------------------------

local parts: { BasePart } = {}
local places: { CFrame } = {}

local function put(tuft: Tuft, leanX: number, leanZ: number, grown: number)
	local lean = math.sqrt(leanX * leanX + leanZ * leanZ)
	local tilt = if lean > 0.001 then CFrame.fromAxisAngle(Vector3.new(leanZ, 0, -leanX) / lean, math.min(lean, 1.35)) else CFrame.identity
	table.insert(parts, tuft.Part)
	table.insert(places, CFrame.new(tuft.Spot) * tilt * tuft.Rest * CFrame.new(0, tuft.Size.Y * (grown - 0.16) / 2, 0))
end

-- Where the feet of the players nearby are.
local function findFeet(from: Vector3): { Vector3 }
	local feet = {}
	for _, player in Players:GetPlayers() do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if root and (root.Position - from).Magnitude < SWAY then
			table.insert(feet, root.Position - Vector3.new(0, 3, 0))
		end
	end
	return feet
end

local function bend(tuft: Tuft, feet: { Vector3 }, step: number)
	local goalX, goalZ = 0, 0
	for _, foot in feet do
		local x, z = tuft.Spot.X - foot.X, tuft.Spot.Z - foot.Z
		local away = math.sqrt(x * x + z * z)
		if away < PUSH_REACH and math.abs(foot.Y - tuft.Spot.Y) < 1.6 then
			local push = PUSH * (1 - away / PUSH_REACH) ^ 0.6 / math.max(away, 0.05)
			goalX += x * push
			goalZ += z * push
		end
	end
	tuft.SpeedX += ((goalX - tuft.BendX) * STIFF - tuft.SpeedX * DAMP) * step
	tuft.SpeedZ += ((goalZ - tuft.BendZ) * STIFF - tuft.SpeedZ * DAMP) * step
	tuft.BendX += tuft.SpeedX * step
	tuft.BendZ += tuft.SpeedZ * step
end

local isOn, nextLook, frame = false, 0, 0

RunService.PreRender:Connect(function(passed)
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	if isOn == Settings.get("LowGraphics") then
		isOn = not isOn
		nextLook = 0
		if not isOn then
			for key in patches do
				takeAway(key)
			end
			table.clear(known)
			table.clear(waiting)
		end
	end
	if not isOn then
		return
	end

	local from, now = camera.CFrame.Position, os.clock()
	if now >= nextLook then
		nextLook = now + 0.5
		lookAround(from)
	end
	local square = table.remove(waiting)
	if square then
		local patch, isLoaded = grow(square.X, square.Z, from)
		local key = keyOf(square.X, square.Z)
		known[key] = if isLoaded then true else nil
		if patch then
			patches[key] = patch
		end
	end

	frame += 1
	local step = math.min(passed, 0.04)
	local isStill = GuiService.ReducedMotionEnabled
	local feet = if isStill then {} else findFeet(from)
	table.clear(parts)
	table.clear(places)
	for _, patch in patches do
		local away = (patch.Middle - from).Magnitude
		if patch.Grown < 1 then
			patch.Grown = math.min(1, patch.Grown + passed / GROW_TIME)
			local grown = 1 - (1 - patch.Grown) ^ 3
			for _, tuft in patch.Tufts do
				tuft.Part.Size = tuft.Size * math.max(grown, 0.05)
				tuft.Part.Parent = holder
				put(tuft, 0, 0, grown)
			end
		elseif isStill or away > SWAY then
			if not patch.IsStill then
				patch.IsStill = true
				for _, tuft in patch.Tufts do
					put(tuft, WIND.X * CALM, WIND.Z * CALM, 1)
				end
			end
		else
			patch.IsStill = false
			local isNearFeet = false
			for _, foot in feet do
				isNearFeet = isNearFeet or (foot - patch.Middle).Magnitude < patch.Reach + PUSH_REACH + 1
			end
			if isNearFeet or away < CLOSE or frame % 2 == patch.Turn then
				-- A gust is a slow wave that travels over the ground, so patches bend one after another.
				local along = patch.Middle:Dot(WIND)
				local gust = math.clamp(math.noise(along * 0.035 - now * 0.55, patch.Middle.X * 0.012, 4.7) + 0.5, 0, 1)
				for _, tuft in patch.Tufts do
					if isNearFeet or math.abs(tuft.BendX) + math.abs(tuft.BendZ) + math.abs(tuft.SpeedX) + math.abs(tuft.SpeedZ) > 0.01 then
						bend(tuft, feet, step)
					end
					local lean = CALM + GUST * gust * gust + FLUTTER * math.sin(now * (3 + 4 * gust) + tuft.Phase)
					put(tuft, WIND.X * lean + tuft.BendX, WIND.Z * lean + tuft.BendZ, 1)
				end
			end
		end
	end
	if #parts > 0 then
		Workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
