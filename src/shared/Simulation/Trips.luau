--!strict
-- The wet spots and trap doors on the rooftop course of World 1, by Crisp1237. From Stage 3.
--
-- A trap door catches a player who walks over it. They are held where they are while Client/VillageHazards
-- shows them falling into the house, and after TRAP_TIME CarryService counts it as a fall and sends
-- them home. TrapStart on the HumanoidRootPart is when it began, in time(), and TrapSpot is which one.
--
-- Some roofs have a wet spot.
-- Running over it trips the player: they slide a little, lie down for a moment, and drop every hero
-- they carry. The heroes stay on that roof, and players pick them up by walking to them
-- (CarryService does that). Each spot trips a player once in a run.
--
-- Where they are is in Shared/VillageRoutes, and nothing is random, so players can learn them.
--
-- Everything on a HumanoidRootPart has to fit in 1,024 bytes, and little is left, so this keeps only two
-- numbers there. TripAt is when the last trip began, in time(). It is below zero for a trap door, and 0
-- for nothing. TripInfo holds a bit for every wet spot that had its turn, which spot or trap door it was,
-- and which way the player slides. Use getTrip, getTrap and getCount to read them.
--
-- This never touches the walking speed, because CarryService, the boosts and sprinting all change it.
-- It takes back whatever a player walks while they are down.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VillageData = require(ReplicatedStorage.Shared.VillageData)
local VillageSize = require(ReplicatedStorage.Shared.VillageSize)
local VillageRoutes = require(ReplicatedStorage.Shared.VillageRoutes)
local Shurikens = require(script.Parent.Shurikens)

local group = {}

group.TIME = 1.1 -- seconds until the player can walk again
group.TRAP_OPEN = 0.12 -- seconds until the doors are open and the player starts to fall
group.TRAP_INSIDE = 0.68 -- seconds until they are completely inside, and crash
group.TRAP_TIME = 1.35 -- seconds until they are sent home
group.TRAP_HALF = 2 -- studs from the middle of a trap door to its side, seen from above

local TRAP_CATCH = 1.5 -- studs from its middle that catch a player, so touching the edge is safe
local TRAP_REACH = 3 -- how far the height may differ

local SLIDE_TIME, SLIDE_SPEED = 0.4, 13
local FASTEST_WALK = 5 -- studs per second. Slower than this is safe.
local FEET = 3 -- studs from the middle of a player to the floor
local REACH = 1.6 -- how far that can differ, on the spot

local SPOTS, SPOT_AT, WAY_AT = 0xFFF, 12, 17 -- where each thing is in TripInfo
local EDGE = 1.4 -- studs from the edge of the roof where a slide stops

local function getNumber(item: Instance, name: string): number
	local value = item:GetAttribute(name)
	return if type(value) == "number" then value else 0
end

-- The wet spots of the stage a player is on.
function group.getSpots(player: Player): { { number } }
	local stage = player:GetAttribute("PlayStage")
	return if type(stage) == "number" then VillageRoutes.getWet(stage) else {}
end

-- The trap doors of the stage a player is on.
function group.getTraps(player: Player): { { number } }
	local stage = player:GetAttribute("PlayStage")
	return if type(stage) == "number" then VillageRoutes.getTraps(stage) else {}
end

local function getSpot(root: BasePart): number
	return bit32.extract(getNumber(root, "TripInfo"), SPOT_AT, 5)
end

-- When the last trip on a wet spot began, and which one it was. 0 for none.
function group.getTrip(root: BasePart): (number, number)
	local at = getNumber(root, "TripAt")
	return if at > 0 then at else 0, getSpot(root)
end

-- When a trap door caught the player, and which one it was. 0 for none.
function group.getTrap(root: BasePart): (number, number)
	local at = getNumber(root, "TripAt")
	return if at < 0 then -at else 0, getSpot(root)
end

-- Changes with every trip, and is 0 before the first one.
function group.getCount(root: BasePart): number
	return bit32.band(getNumber(root, "TripInfo"), SPOTS)
end

-- Whether a player has fallen into a trap door, for CarryService.
function group.isGone(root: BasePart): boolean
	local started = group.getTrap(root)
	return started > 0 and time() >= started + group.TRAP_TIME
end

local function start(root: BasePart, at: number, done: number, spot: number, way: number)
	root:SetAttribute("TripAt", at)
	root:SetAttribute("TripInfo", done + bit32.lshift(spot, SPOT_AT) + bit32.lshift(way, WAY_AT))
end

-- Keeps a player where they are, apart from a slide. Their own steps are taken back from their place,
-- because the character brakes any other speed. They never get farther than reach from the middle.
local function hold(root: BasePart, slide: Vector3, deltaTime: number, x: number, z: number, reach: number)
	local velocity = root.AssemblyLinearVelocity
	local place = root.Position + (slide - velocity * Vector3.new(1, 0, 1)) * deltaTime
	local held = Vector3.new(math.clamp(place.X, x - reach, x + reach), place.Y, math.clamp(place.Z, z - reach, z + reach))
	root.CFrame += held - root.Position
	if velocity.Y > 0 then
		root.AssemblyLinearVelocity = Vector3.new(velocity.X, 0, velocity.Z) -- no jumping
	end
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart, deltaTime: number)
	local now = time()
	local middle = Shurikens.getMiddle(player)
	local along = VillageData.Start.Z - root.Position.Z
	if not middle or along <= 0 or along > VillageSize.Finish.Along then
		for _, name in { "TripAt", "TripInfo" } do
			if getNumber(root, name) ~= 0 then
				root:SetAttribute(name, 0)
			end
		end
		return
	end

	local caught, trapIndex = group.getTrap(root)
	if caught > 0 then
		local trap = group.getTraps(player)[trapIndex]
		if trap then
			hold(root, Vector3.zero, deltaTime, middle + trap[1], VillageData.Start.Z - trap[2], TRAP_CATCH)
		end
		return
	end

	local tripped, spotIndex = group.getTrip(root)
	if tripped > 0 and now < tripped + group.TIME then
		local spot = group.getSpots(player)[spotIndex]
		if spot then
			local turn = math.rad(bit32.extract(getNumber(root, "TripInfo"), WAY_AT, 9))
			local slide = Vector3.new(math.cos(turn), 0, math.sin(turn)) * SLIDE_SPEED * math.max(1 - (now - tripped) / SLIDE_TIME, 0)
			hold(root, slide, deltaTime, middle + spot[1], VillageData.Start.Z - spot[2], spot[5] - EDGE)
		end
		return
	end

	if humanoid.FloorMaterial == Enum.Material.Air then
		return
	end
	local done = group.getCount(root)
	for index, trap in group.getTraps(player) do
		local x, z = root.Position.X - middle - trap[1], along - trap[2]
		local floor = VillageData.Start.Y + trap[3] + x * trap[4] + z * trap[5]
		if math.abs(x) < TRAP_CATCH and math.abs(z) < TRAP_CATCH and math.abs(root.Position.Y - FEET - floor) < TRAP_REACH then
			start(root, -now, done, index, 0)
			return
		end
	end

	local velocity = root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)
	if velocity.Magnitude < FASTEST_WALK then
		return
	end
	for index, spot in group.getSpots(player) do
		local bit = bit32.lshift(1, index - 1)
		local x, z = root.Position.X - middle - spot[1], along - spot[2]
		local height = root.Position.Y - FEET - VillageData.Start.Y - spot[3]
		if x * x + z * z < spot[4] * spot[4] and math.abs(height) < REACH and bit32.band(done, bit) == 0 then
			start(root, now, bit32.bor(done, bit), index, math.floor(math.deg(math.atan2(velocity.Z, velocity.X))) % 360)
			return
		end
	end
end

return group
