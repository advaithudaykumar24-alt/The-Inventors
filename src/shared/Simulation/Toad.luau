--!strict
-- The giant toad beside the rooftop course of World 1, by Crisp1237. From Stage 5 one comes out of a cloud of
-- smoke now and then, at another place each time: beside one of the long roofs that all ways share. It opens its mouth, and lays its tongue across the
-- whole roof for a moment. Players can jump over it, or wait until it is gone. Whoever touches it is pulled into
-- the mouth, swallowed, and spat out at the very start of the course. They keep their heroes: it only costs time.
--
-- Where it comes is picked by the number of the visit, and everything else comes from time(). So the server and the
-- device always agree, although it looks random to players. ToadAt on the Humanoid is
-- when the tongue caught them, in time(), and 0 for nothing. ToadFrom is where that was. The player stays where
-- they were caught and later stands where they land, while Client/ToadScene shows them flying to the mouth and back.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VillageData = require(ReplicatedStorage.Shared.VillageData)
local VillageRoutes = require(ReplicatedStorage.Shared.VillageRoutes)
local VillageSize = require(ReplicatedStorage.Shared.VillageSize)
local PowerState = require(script.Parent.PowerState)
local Shurikens = require(script.Parent.Shurikens)

local group = {}

group.FROM_STAGE = 5
group.PERIOD = 9 -- seconds from one visit to the next. Longer than PULLS + REACHES + TIME, so it never moves with a player
-- What happens in a visit, in seconds after its smoke.
group.OPENS = 0.9 -- the mouth opens: the warning
group.SHOOTS = 1.8 -- the tongue comes out
group.REACHES = 0.35 -- seconds until it lies across the whole roof
group.PULLS = 4.6 -- it goes back in
group.LEAVES = 5.6 -- and it is gone in smoke again

-- And what happens to a player it caught, in seconds after that.
group.PULL_TIME = 0.55 -- until they are in its mouth
group.SPIT = 1.6 -- until it spits them out
group.TIME = 3.1 -- until they have landed at the start and can run again

group.HALF = 56 -- studs from the middle of the course to the ends of the shared roofs
group.AWAY = 119 -- studs from the middle of the course to the toad
group.GROUND = -23.6 -- how high the ground is there, seen from the start roof
group.TONGUE_UP = 0.9 -- how high the middle of the tongue is over the roof
-- No house stands here while it is there: studs before and behind it, and from the middle of the course.
group.LOT, group.LOT_FROM, group.LOT_TO = 41, 78, 158

-- Studs from the beginning of a roof to the tongue, on the long ones and on the others. There has to be room to land
-- before it (after a gorge they land after 6), and to jump off behind it.
local LONG_FROM, LONG_TO = 15, 22
local SHORT_FROM, SHORT_TO = 6, 8
local LONG = 20 -- studs that make a long one
local MOST = 2 -- toads in a stage. Each visit they leave out one of the roofs, so nobody knows where they come
local HOME = Vector3.new(0, 0.6, 39) -- where they land, from the middle of the course's front edge: where every run begins
local WIDE = 2.6 -- studs from the middle of the tongue that catch the middle of a player
local HIGH = 2.1 -- feet that are higher than this over the roof are safe
local DEEP = -1.5

type Roof = { Along: number, Long: number, Up: number }
-- One visit: which side the toad is on, how far along its tongue lies, and how high the roof is.
export type Spot = { Visit: number, Side: number, Along: number, Up: number }

-- The flat roofs that go across the whole course. Not the start and the last one, not the ones before a gorge, where
-- players run up for the big leap, and not the market, whose middle is higher and has stalls.
local roofs: { [number]: { Roof } } = {}
local function getRoofs(stage: number): { Roof }
	local known = roofs[stage]
	if known then
		return known
	end
	local new: { Roof } = {}
	if VillageRoutes.On and stage >= group.FROM_STAGE and VillageData.Stages[stage] then
		local gates: { [number]: boolean } = {}
		local pieces = VillageRoutes.get(stage).Pieces
		for _, piece in pieces do
			if piece.Kind == "Gate" then
				gates[math.round(piece.Along)] = true
			end
		end
		local count, last = 0, 0
		for _, piece in pieces do
			if piece.Kind == "Terrace" then
				count += 1
				last = piece.Along
				if count > 1 and not gates[math.round(piece.Along + piece.Long)] then
					table.insert(new, { Along = piece.Along, Long = piece.Long, Up = piece.Up })
				end
			end
		end
		if #new > 0 and new[#new].Along == last then
			table.remove(new)
		end
	end
	roofs[stage] = new
	return new
end

-- How many toads a stage has. They come at the same time, and never beside the same roof.
function group.getCount(stage: number): number
	return math.min(#getRoofs(stage), MOST)
end

-- Where toad number index is on its visit now, and how many seconds ago that began, from 0 to PERIOD.
local spots: { [number]: Spot } = {}
function group.getSpot(stage: number, index: number, now: number): (Spot, number)
	local clock = now + stage * 1.7
	local visit = math.floor(clock / group.PERIOD)
	local key = stage * 10 + index
	local spot = spots[key]
	if not spot or spot.Visit ~= visit then
		local all = getRoofs(stage)
		local skipped = Random.new(visit * 7919 + stage * 104729):NextInteger(1, #all) -- the same for all toads
		local random = Random.new(visit * 7919 + key * 104729)
		local roof = all[if #all > MOST and index >= skipped then index + 1 else index]
		local side = if random:NextNumber() < 0.5 then -1 else 1
		local isLong = roof.Long >= LONG
		local ahead = random:NextNumber(if isLong then LONG_FROM else SHORT_FROM, if isLong then LONG_TO else SHORT_TO)
		spot = { Visit = visit, Side = side, Along = roof.Along + ahead, Up = roof.Up }
		spots[key] = spot
	end
	return spot, clock % group.PERIOD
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

-- Whether an ability has blown this visit's toads away. PwToad on the Humanoid is the number of that visit.
function group.isScared(humanoid: Humanoid, visit: number): boolean
	return humanoid:GetAttribute("PwToad") == visit
end

-- Where a caught player stands when it is over: at the start of their own course.
function group.getLanding(middle: number): Vector3
	return Vector3.new(middle, VillageData.Start.Y + VillageRoutes.Feet, VillageData.Start.Z) + HOME
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart)
	local caught = group.getCaught(humanoid)
	local middle = Shurikens.getMiddle(player)
	local stage = player:GetAttribute("PlayStage")
	if not middle or type(stage) ~= "number" or stage < group.FROM_STAGE then
		if caught ~= 0 then
			humanoid:SetAttribute("ToadAt", 0)
		end
		return
	end
	local along = VillageData.Start.Z - root.Position.Z
	local now = time()

	if caught > 0 then
		local from = humanoid:GetAttribute("ToadFrom")
		local age = now - caught
		if typeof(from) ~= "Vector3" or age >= group.TIME then
			humanoid:SetAttribute("ToadAt", 0)
			return
		end
		-- Nobody sees them while they are inside, so that is when they move to where they will land.
		root.CFrame = if age < group.PULL_TIME + 0.2 then root.CFrame.Rotation + from else CFrame.new(group.getLanding(middle)) -- looking along the course
		root.AssemblyLinearVelocity = Vector3.zero
		return
	end

	if along <= 0 or along > VillageSize.Finish.Along or root.Anchored or humanoid.Health <= 0 or not ReplicatedStorage:FindFirstChild("ToadModels") then -- nobody is caught by a toad they can't see
		return
	end
	for index = 1, group.getCount(stage) do
		local spot, visitAge = group.getSpot(stage, index, now)
		if math.abs(along - spot.Along) > WIDE or group.isScared(humanoid, spot.Visit) then
			continue
		end
		local high = root.Position.Y - VillageRoutes.Feet - VillageData.Start.Y - spot.Up
		local reach = group.getReach(visitAge)
		local x = (root.Position.X - middle) * spot.Side -- from its own side of the roof to the other
		if reach > 0 and high > DEEP and high < HIGH and math.abs(x) < group.HALF + 2 and x > group.HALF - 2 * group.HALF * reach - 1 then
			if PowerState.isGuarded(humanoid) then
				humanoid:SetAttribute("PwToad", spot.Visit) -- it pulls its tongue back and leaves
				PowerState.bounce(humanoid)
				return
			end
			humanoid:SetAttribute("ToadAt", now)
			humanoid:SetAttribute("ToadFrom", root.Position)
			root.AssemblyLinearVelocity = Vector3.zero
			return
		end
	end
end

return group
