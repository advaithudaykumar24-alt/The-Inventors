--!strict
-- Finds places for the hero abilities: a ledge for the wire, a way for the roots, and safe ground for the crows.
-- Nothing here changes anything.

local Workspace = game:GetService("Workspace")

local Shared = script.Parent.Parent.Parent
local VillageData = require(Shared.VillageData)
local VillageRoutes = require(Shared.VillageRoutes)
local VillageSize = require(Shared.VillageSize)
local Probe = require(script.Parent.Parent.Parkour.Probe)
local Shurikens = require(script.Parent.Parent.Shurikens)
local Numbers = require(script.Parent.Numbers)

local UP = Vector3.yAxis
local FEET = 3.3 -- from the middle of a player to the floor
local START_EDGE = VillageData.Start.Z -- every course begins here
local LONGEST = 900 -- studs

local Places = {}

Places.Feet = FEET

-- The middle of the player's own course, in every world, or nil when they aren't on it.
function Places.getCourse(player: Player, place: Vector3): number?
	local map = Workspace:FindFirstChild("Map")
	local name = player:GetAttribute("Island")
	local island = map and type(name) == "string" and map:FindFirstChild(name)
	local middle = island and island:GetAttribute("Middle")
	local along = START_EDGE - place.Z
	if type(middle) ~= "number" or math.abs(place.X - middle) > VillageSize.Wall + 4 or along < -8 or along > LONGEST then
		return nil
	end
	return middle
end

local function isPlace(hit: RaycastResult?): boolean
	if not hit or hit.Normal.Y < 0.72 then
		return false
	end
	local part = hit.Instance
	return part:IsA("BasePart") and part.Name ~= "Barrier" and not part:HasTag("MovingPart") and not part:HasTag("RootStep") and not part:HasTag("Bounce")
end

-- Whether there is floor on all sides, and room to stand.
local function isRoomy(top: Vector3, ahead: Vector3, inside: number, sees: RaycastParams): boolean
	local side = ahead:Cross(UP)
	for _, corner in { ahead, -ahead, side, -side } do
		local hit = Workspace:Raycast(top + corner * inside + UP * 1.5, -UP * 3, sees)
		if not hit or not isPlace(hit) then
			return false
		end
	end
	local stands = CFrame.lookAlong(top + UP * 0.8, ahead)
	return Workspace:Blockcast(stands, Vector3.new(1.4, 0.1, 0.9), UP * 4.4, sees) == nil
end

function Places.getCurve(from: Vector3, by: Vector3, to: Vector3, share: number): Vector3
	return from:Lerp(by, share):Lerp(by:Lerp(to, share), share)
end

local function isFree(from: Vector3, by: Vector3, to: Vector3, sees: RaycastParams): boolean
	local before = from
	for step = 1, 7 do
		local place = Places.getCurve(from, by, to, step / 7)
		if not Probe.isFree(before, place, sees) then
			return false
		end
		before = place
	end
	return true
end

-- Where the wire can pull a player: the place, and a point that the way there bends to.
function Places.getLedge(place: Vector3, toward: Vector3, inAir: boolean, more: number, sees: RaycastParams): (Vector3?, Vector3)
	local numbers = Numbers.WireShuriken
	local far = numbers.Far * more
	local floor = if inAir then nil else Probe.floor(place, FEET + 1.5, sees)
	local found: { { To: Vector3, Cost: number } } = {}
	for _, angle in numbers.Angles do
		local way = CFrame.Angles(0, math.rad(angle), 0):VectorToWorldSpace(toward)
		local least = if inAir then numbers.Near else numbers.FromRoof
		for ahead = least, far, 3 do
			local hit = Workspace:Raycast(place + way * ahead + UP * numbers.Above, -UP * (numbers.Above + numbers.Below), sees)
			if hit and isPlace(hit) and not (floor and floor.Instance == hit.Instance) then
				-- In the air the closest one is the best. From a roof it is the farthest.
				local away = if inAir then ahead else far - ahead
				local below = math.max(place.Y - FEET - hit.Position.Y, 0)
				table.insert(found, { To = hit.Position, Cost = away + math.abs(angle) * 0.3 + below * 0.6 })
			end
		end
	end
	table.sort(found, function(a: { To: Vector3, Cost: number }, b: { To: Vector3, Cost: number })
		return a.Cost < b.Cost
	end)
	local tried = 0
	for _, one in found do
		if not isRoomy(one.To, toward, numbers.Inside, sees) then
			continue
		end
		tried += 1
		if tried > 6 then
			break
		end
		local to = one.To + UP * (FEET + 0.1)
		local high = math.max(place.Y, to.Y)
		for _, bend in { Vector2.new(0.6, 3), Vector2.new(0.3, 6), Vector2.new(0.1, 9) } do
			local by = place:Lerp(to, bend.X)
			by = Vector3.new(by.X, high + bend.Y, by.Z)
			if isFree(place, by, to, sees) then
				return to, by
			end
		end
	end
	return nil, Vector3.zero
end

-- The player's place, if they stand safely: on something that stays, not at its edge.
function Places.getSafe(place: Vector3, look: Vector3, sees: RaycastParams): Vector3?
	local floor = Probe.floor(place, FEET + 1, sees)
	if not floor or not isPlace(floor) or floor.Instance:GetAttribute("Falls") ~= nil then
		return nil
	end
	return if isRoomy(floor.Position, look, 1.5, sees) then floor.Position + UP * (FEET + 0.1) else nil
end

-- The next roof that all routes share, or the finish. Where feet stand on it.
local function getNextRoof(player: Player, place: Vector3): Vector3?
	local middle, stage = Shurikens.getMiddle(player), player:GetAttribute("PlayStage")
	if not middle or type(stage) ~= "number" or not VillageRoutes.On then
		return nil
	end
	local start = VillageData.Start
	local along, side = start.Z - place.Z, place.X - middle
	local best, high = VillageSize.Finish.Along, VillageSize.Finish.Up
	local wide = 14
	for _, piece in VillageRoutes.get(stage).Pieces do
		if piece.Route == nil and (piece.Kind == "Terrace" or piece.Kind == "Market") and piece.Along > along + Numbers.DeepForest.Ahead and piece.Along < best then
			best, high, wide = piece.Along, piece.Up, piece.Wide / 2 - 5
		end
	end
	return Vector3.new(middle + math.clamp(side, -wide, wide), start.Y + high, start.Z - best - 4)
end

-- In the other worlds: something far ahead that stays where it is.
local function getFarStep(place: Vector3, sees: RaycastParams): Vector3?
	for ahead = 96, Numbers.DeepForest.Ahead, -5 do
		for _, side in { 0, 6, -6, 12, -12, 18, -18, 24, -24 } do
			local hit = Workspace:Raycast(place + Vector3.new(side, 40, -ahead), -UP * 80, sees)
			if hit and isPlace(hit) and hit.Instance:GetAttribute("Falls") == nil and isRoomy(hit.Position, -Vector3.zAxis, 1.5, sees) then
				return hit.Position
			end
		end
	end
	return nil
end

-- The places that the roots go through, from the feet of the player to the next roof.
function Places.getPath(player: Player, place: Vector3, sees: RaycastParams): { Vector3 }?
	local numbers = Numbers.DeepForest
	local target = getNextRoof(player, place) or getFarStep(place, sees)
	if not target then
		return nil
	end
	local from = place - UP * FEET
	local best: { Vector3 }? = nil
	local least = math.huge
	for _, bend in numbers.Bends do
		local by = (from + target) / 2 + Vector3.xAxis * bend
		local long = (by - from).Magnitude + (target - by).Magnitude
		local count = math.min(math.ceil(long / numbers.Long), numbers.Pieces)
		local spots: { Vector3 } = {}
		local highs: { number }, tops: { number } = {}, {}
		for index = 0, count do
			local spot = Places.getCurve(from, by, target, math.min(index * numbers.Long / long, 1))
			local rise = math.min(index / 3, math.max(count - index, 0) / 3, 1) * numbers.High
			local high, top = spot.Y + rise, -math.huge
			if index > 0 and index < count then
				local sky = Vector3.new(spot.X, math.max(from.Y, target.Y) + 34, spot.Z)
				local hit = Workspace:Blockcast(CFrame.new(sky), Vector3.new(numbers.Wide, 0.2, numbers.Long), -UP * 64, sees)
				if hit then
					top = hit.Position.Y
					high = math.max(high, top + numbers.Clear)
				end
			end
			spots[index + 1], highs[index + 1], tops[index + 1] = spot, high, top
		end
		for index = 2, count + 1 do
			highs[index] = math.min(highs[index], highs[index - 1] + numbers.Steep)
		end
		for index = count, 2, -1 do
			highs[index] = math.min(highs[index], highs[index + 1] + numbers.Steep)
		end
		local cost = math.abs(bend) * 0.05
		for index = 1, count + 1 do
			cost += math.max(tops[index] + 1 - highs[index], 0)
			spots[index] = Vector3.new(spots[index].X, highs[index], spots[index].Z)
		end
		if cost < least then
			best, least = spots, cost
		end
	end
	return best
end

return Places
