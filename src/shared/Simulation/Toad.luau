--!strict
-- The giant toad beside the rooftop course of World 1, by Crisp1237. From Stage 5 one comes out of a cloud of
-- smoke now and then, next to the shared roof after each gorge. It opens its mouth, and lays its tongue across the
-- whole roof for a moment. Players can jump over it, or wait until it is gone. Whoever touches it is pulled into
-- the mouth, swallowed, and spat out at the beginning of the same roof. They keep their heroes: it only costs time.
--
-- Everything comes from time(), so all players see the same toad, and nothing is random. ToadAt on the Humanoid is
-- when the tongue caught them, in time(), and 0 for nothing. ToadFrom is where that was. The player stays where
-- they were caught and later stands where they land, while Client/ToadScene shows them flying to the mouth and back.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VillageData = require(ReplicatedStorage.Shared.VillageData)
local VillageRoutes = require(ReplicatedStorage.Shared.VillageRoutes)
local VillageSize = require(ReplicatedStorage.Shared.VillageSize)
local Shurikens = require(script.Parent.Shurikens)

local group = {}

group.FROM_STAGE = 5
group.PERIOD = 8 -- seconds from one visit to the next
-- What happens in a visit, in seconds after its smoke.
group.OPENS = 0.9 -- the mouth opens: the warning
group.SHOOTS = 1.8 -- the tongue comes out
group.REACHES = 0.35 -- seconds until it lies across the whole roof
group.PULLS = 4.6 -- it goes back in
group.LEAVES = 5.6 -- and it is gone in smoke again

-- And what happens to a player it caught, in seconds after that.
group.PULL_TIME = 0.55 -- until they are in its mouth
group.SPIT = 1.6 -- until it spits them out
group.TIME = 2.35 -- until they have landed and can run again

group.HALF = 56 -- studs from the middle of the course to the ends of the shared roofs
group.AWAY = 119 -- studs from the middle of the course to the toad
group.GROUND = -23.6 -- how high the ground is there, seen from the start roof
group.TONGUE_UP = 0.9 -- how high the middle of the tongue is over the roof
group.LOT = 41 -- studs before and behind the toad where no house can stand

local TONGUE_AT = 19 -- studs from the edge of the gorge to the tongue. Leapers land after 6
local LAND_AT = 6
local WIDE = 2.6 -- studs from the middle of the tongue that catch the middle of a player
local HIGH = 2.1 -- feet that are higher than this over the roof are safe
local DEEP = -1.5
local ACROSS = 48 -- how far to the side players can land

-- One place where a toad comes: which side it is on, how far along its tongue lies, and how high the roof is.
export type Spot = { Side: number, Along: number, Land: number, Up: number, Shift: number }

local spots: { [number]: { Spot } } = {}
function group.getSpots(stage: number): { Spot }
	local known = spots[stage]
	if known then
		return known
	end
	local new: { Spot } = {}
	if VillageRoutes.On and stage >= group.FROM_STAGE and VillageData.Stages[stage] then
		for _, piece in VillageRoutes.get(stage).Pieces do
			if piece.Kind == "Gate" and piece.X == 0 then -- each gorge has one in the middle
				local after = piece.Along + piece.Long
				local index = #new + 1
				table.insert(new, {
					Side = if (stage + index) % 2 == 0 then 1 else -1,
					Along = after + TONGUE_AT,
					Land = after + LAND_AT,
					Up = piece.Up,
					Shift = index * 3.4 + stage * 1.7, -- so they don't all come at once
				})
			end
		end
	end
	spots[stage] = new
	return new
end

-- How long ago this toad came, from 0 to PERIOD.
function group.getAge(spot: Spot, now: number): number
	return (now + spot.Shift) % group.PERIOD
end

-- How much of the way its tongue is out, from 0 to 1.
function group.getReach(age: number): number
	if age < group.SHOOTS then
		return 0
	elseif age < group.PULLS then
		return math.min((age - group.SHOOTS) / group.REACHES, 1)
	end
	return math.max(1 - (age - group.PULLS) / group.REACHES, 0)
end

-- When a toad caught this player, or 0.
function group.getCaught(humanoid: Humanoid): number
	local at = humanoid:GetAttribute("ToadAt")
	return if type(at) == "number" then at else 0
end

-- Which toad caught a player who was here.
function group.getSpot(stage: number, along: number): Spot?
	local best: Spot? = nil
	for _, spot in group.getSpots(stage) do
		if not best or math.abs(spot.Along - along) < math.abs(best.Along - along) then
			best = spot
		end
	end
	return best
end

-- Where a player who was caught here stands when it is over.
function group.getLanding(spot: Spot, middle: number, from: Vector3): Vector3
	local x = math.clamp(from.X - middle, -ACROSS, ACROSS)
	return Vector3.new(middle + x, VillageData.Start.Y + spot.Up + VillageRoutes.Feet, VillageData.Start.Z - spot.Land)
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart)
	local caught = group.getCaught(humanoid)
	local middle = Shurikens.getMiddle(player)
	local stage = player:GetAttribute("PlayStage")
	local along = VillageData.Start.Z - root.Position.Z
	if not middle or type(stage) ~= "number" or stage < group.FROM_STAGE or along <= 0 or along > VillageSize.Finish.Along then
		if caught ~= 0 then
			humanoid:SetAttribute("ToadAt", 0)
		end
		return
	end
	local now = time()

	if caught > 0 then
		local from = humanoid:GetAttribute("ToadFrom")
		local spot = group.getSpot(stage, along)
		local age = now - caught
		if typeof(from) ~= "Vector3" or not spot or age >= group.TIME then
			humanoid:SetAttribute("ToadAt", 0)
			return
		end
		-- Nobody sees them while they are inside, so that is when they move to where they will land.
		local place = if age < group.PULL_TIME + 0.2 then from else group.getLanding(spot, middle, from)
		root.CFrame += place - root.Position
		root.AssemblyLinearVelocity = Vector3.zero
		return
	end

	if root.Anchored or humanoid.Health <= 0 or not ReplicatedStorage:FindFirstChild("ToadModels") then -- nobody is caught by a toad they can't see
		return
	end
	for _, spot in group.getSpots(stage) do
		if math.abs(along - spot.Along) > WIDE then
			continue
		end
		local high = root.Position.Y - VillageRoutes.Feet - VillageData.Start.Y - spot.Up
		local reach = group.getReach(group.getAge(spot, now))
		local x = (root.Position.X - middle) * spot.Side -- from its own side of the roof to the other
		if reach > 0 and high > DEEP and high < HIGH and math.abs(x) < group.HALF + 2 and x > group.HALF - 2 * group.HALF * reach - 1 then
			humanoid:SetAttribute("ToadAt", now)
			humanoid:SetAttribute("ToadFrom", root.Position)
			root.AssemblyLinearVelocity = Vector3.zero
			return
		end
	end
end

return group
