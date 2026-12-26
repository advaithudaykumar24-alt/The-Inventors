--!strict
-- Looks for walls, edges, bars and lines around a player. Nothing here changes anything.
--
-- Everything solid can be used, on every map. What can't be: terrain, invisible "Barrier" parts, platforms that
-- move, and parts with the attribute NoParkour.

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Numbers = require(script.Parent.Numbers)

export type Wall = { Normal: Vector3, Distance: number }
export type Ledge = {
	Top: Vector3, -- a point on top, close to the edge
	Normal: Vector3, -- of the wall below it
	Distance: number, -- from the middle of the player to that wall
}
export type Line = { From: Vector3, To: Vector3 }

local UP = Vector3.yAxis
local INSIDE = 0.45 -- studs behind an edge, to look for its top
local ROOM = 4.7 -- studs above a top that have to be free

local Probe = {}

-- Only a cache: what is in it never depends on what a player did.
local params: { [BasePart]: RaycastParams } = setmetatable({}, { __mode = "k" }) :: any

-- Sees everything that is solid for this player. Not themselves, what they carry, or other players.
function Probe.getParams(root: BasePart): RaycastParams
	local found = params[root]
	if not found then
		found = RaycastParams.new()
		found.FilterType = Enum.RaycastFilterType.Exclude
		found.FilterDescendantsInstances = { root.Parent :: Instance }
		found.RespectCanCollide = true
		params[root] = found
	end
	found.CollisionGroup = root.CollisionGroup
	return found
end

local function isUsable(part: Instance): boolean
	return not part:IsA("Terrain")
		and part.Name ~= "Barrier"
		and part:GetAttribute("NoParkour") == nil
		and not CollectionService:HasTag(part, "MovingPart")
end

function Probe.flat(vector: Vector3): Vector3
	return Vector3.new(vector.X, 0, vector.Z)
end

-- A wall in this direction that is tall enough for a whole player.
function Probe.wall(place: Vector3, direction: Vector3, reach: number, sees: RaycastParams): Wall?
	local hit = Workspace:Raycast(place + UP * 0.3, direction * reach, sees)
	if not hit or math.abs(hit.Normal.Y) > Numbers.SteepestWall or not isUsable(hit.Instance) then
		return nil
	end
	local normal = Probe.flat(hit.Normal).Unit
	local low = Workspace:Raycast(place - UP * 1.5, -normal * (reach + 0.4), sees)
	if not low or low.Normal:Dot(normal) < 0.8 then
		return nil
	end
	return { Normal = normal, Distance = (place - hit.Position):Dot(normal) }
end

-- The top of what is ahead, if it is between two heights (seen from the middle of the player), flat enough, and
-- there is room on it.
function Probe.ledge(place: Vector3, toward: Vector3, reach: number, low: number, high: number, sees: RaycastParams): Ledge?
	local tall = high - low
	local start = CFrame.lookAlong(place + UP * (low + tall / 2), toward)
	local face = Workspace:Blockcast(start, Vector3.new(1.1, tall, 0.1), toward * reach, sees)
	if not face or not isUsable(face.Instance) then
		return nil
	end
	local inside = face.Distance + 0.05 + INSIDE
	local above = place + UP * (high + 0.15)
	if Workspace:Raycast(above, toward * inside, sees) then
		return nil -- it goes on higher up
	end
	local top = Workspace:Raycast(above + toward * inside, -UP * (tall + 0.3), sees)
	if not top or top.Normal.Y < Numbers.FlattestTop or not isUsable(top.Instance) then
		return nil
	end
	local stands = CFrame.lookAlong(top.Position + toward * 0.3 + UP * 0.45, toward)
	if Workspace:Blockcast(stands, Vector3.new(1.4, 0.1, 0.7), UP * ROOM, sees) then
		return nil
	end
	local normal = Probe.flat(face.Normal)
	return {
		Top = top.Position,
		Normal = if normal.Magnitude > 0.5 then normal.Unit else -toward,
		Distance = face.Distance + 0.05,
	}
end

-- How far a top goes on, or nil if that is farther than most.
function Probe.depth(top: Vector3, toward: Vector3, most: number, sees: RaycastParams): number?
	for step = 1, 4 do
		local ahead = 0.5 + (most - 0.5) * step / 4
		local hit = Workspace:Raycast(top + toward * ahead + UP * 0.8, -UP * 2.1, sees)
		if not hit then
			return ahead
		end
	end
	return nil
end

-- Whether the body can move from one place to another. Low makes it as small as in a slide.
function Probe.isFree(from: Vector3, to: Vector3, sees: RaycastParams): boolean
	local way = to - from
	if way.Magnitude < 0.01 then
		return true
	end
	local flat = Probe.flat(way)
	local start = CFrame.lookAlong(from + UP * 0.45, if flat.Magnitude > 0.01 then flat.Unit else Vector3.xAxis)
	return Workspace:Blockcast(start, Vector3.new(1.5, 3, 0.6), way, sees) == nil
end

-- What is below, up to some studs.
function Probe.floor(place: Vector3, deep: number, sees: RaycastParams): RaycastResult?
	return Workspace:Raycast(place, -UP * deep, sees)
end

-- Whether something is so low above the floor that a player can't stand up here.
function Probe.isLow(floor: Vector3, way: Vector3, sees: RaycastParams): boolean
	local start = CFrame.lookAlong(floor + UP * 1.2, way)
	return Workspace:Blockcast(start, Vector3.new(1.7, 0.1, 0.9), UP * 4.4, sees) ~= nil
end

----------------------------------------------------------------------
-- Bars to swing on, and lines to slide along
----------------------------------------------------------------------
-- They are long parts with a tag, and never move. Both ends are remembered here, because looking them up again
-- in every step would be slow.
local function watch(tag: string): { [Instance]: Line }
	local lines: { [Instance]: Line } = {}
	local function add(part: Instance)
		if part:IsA("BasePart") then
			local size, at = part.Size, part.CFrame
			local long = math.max(size.X, size.Y, size.Z)
			local along = if long == size.X then at.RightVector elseif long == size.Y then at.UpVector else at.LookVector
			lines[part] = { From = at.Position - along * long / 2, To = at.Position + along * long / 2 }
		end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(part)
		lines[part] = nil
	end)
	for _, part in CollectionService:GetTagged(tag) do
		add(part)
	end
	return lines
end
local bars, zips = watch("SwingBar"), watch("Zipline")

-- The chains of seals. Server/VillageRoofs writes all of this on one invisible part.
export type Chain = {
	Spots: { Vector3 }, -- where the middle of a player is at each seal
	Exit: Vector3, -- and at the end
	Way: Vector3, -- level
	Seconds: number, -- from one to the next
	Kinds: number, -- of keys
}
local chains: { [Instance]: Chain } = {}
do
	local function add(part: Instance)
		local exit, seconds, kinds = part:GetAttribute("Exit"), part:GetAttribute("Seconds"), part:GetAttribute("Keys")
		local spots: { Vector3 } = {}
		while typeof(part:GetAttribute(`Spot{#spots + 1}`)) == "Vector3" do
			table.insert(spots, part:GetAttribute(`Spot{#spots + 1}`) :: any)
		end
		if typeof(exit) == "Vector3" and type(seconds) == "number" and type(kinds) == "number" and #spots >= 3 then
			chains[part] = { Spots = spots, Exit = exit, Way = Probe.flat(spots[3] - spots[1]).Unit, Seconds = seconds, Kinds = kinds }
		end
	end
	CollectionService:GetInstanceAddedSignal("SealChain"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("SealChain"):Connect(function(part)
		chains[part] = nil
	end)
	for _, part in CollectionService:GetTagged("SealChain") do
		add(part)
	end
end

-- The chain whose first seal is this close, and still ahead.
function Probe.chainAhead(place: Vector3, reach: number): Chain?
	for _, chain in chains do
		local away = chain.Spots[1] - place
		if away.Magnitude < reach and away:Dot(chain.Way) > 0 then
			return chain
		end
	end
	return nil
end

-- The chain that someone on the roof before it is about to jump into. far is how far ahead its first seal can be, and
-- side how far beside its middle they can stand.
function Probe.chainBefore(place: Vector3, far: number, side: number): Chain?
	for _, chain in chains do
		local away = chain.Spots[1] - place
		local ahead = away:Dot(chain.Way)
		if ahead > 0 and ahead < far and math.abs(away.Y) < 7 and math.abs((chain.Exit - place):Dot(chain.Way:Cross(UP))) < side then
			return chain
		end
	end
	return nil
end

-- The chain that has this place in it.
function Probe.chainWith(place: Vector3): Chain?
	for _, chain in chains do
		if (chain.Exit - place).Magnitude < 0.5 then
			return chain
		end
		for _, spot in chain.Spots do
			if (spot - place).Magnitude < 0.5 then
				return chain
			end
		end
	end
	return nil
end

-- The gates of the big leaps. Server/VillageRoofs writes all of this on one invisible part.
export type Gate = {
	From: Vector3, -- where the middle of a player is in the gate
	To: Vector3, -- and where they land
	Way: Vector3, -- level
	High: number, -- how far the leap goes up
	Seconds: number,
	Wide: number,
	Kinds: number, -- of keys
}
local gates: { [Instance]: Gate } = {}
do
	local function add(part: Instance)
		local from, to = part:GetAttribute("From"), part:GetAttribute("To")
		local high, seconds, wide, kinds = part:GetAttribute("High"), part:GetAttribute("Seconds"), part:GetAttribute("Wide"), part:GetAttribute("Keys")
		if typeof(from) == "Vector3" and typeof(to) == "Vector3" and type(high) == "number" and type(seconds) == "number" and type(wide) == "number" and type(kinds) == "number" then
			gates[part] = { From = from, To = to, Way = Probe.flat(to - from).Unit, High = high, Seconds = seconds, Wide = wide, Kinds = kinds }
		end
	end
	CollectionService:GetInstanceAddedSignal("GreatLeap"):Connect(add)
	CollectionService:GetInstanceRemovedSignal("GreatLeap"):Connect(function(part)
		gates[part] = nil
	end)
	for _, part in CollectionService:GetTagged("GreatLeap") do
		add(part)
	end
end

-- The gate that this place is in. before and after are studs along the way, and low and high are heights.
function Probe.gate(place: Vector3, before: number, after: number, low: number, high: number): Gate?
	for _, gate in gates do
		local away = place - gate.From
		local ahead = away:Dot(gate.Way)
		if ahead > -before and ahead < after and away.Y > low and away.Y < high and math.abs(away:Dot(gate.Way:Cross(Vector3.yAxis))) < gate.Wide / 2 then
			return gate
		end
	end
	return nil
end

-- Whether this map has any pads at all, so nobody looks for them where there are none.
local pads = #CollectionService:GetTagged("Bounce")
CollectionService:GetInstanceAddedSignal("Bounce"):Connect(function()
	pads += 1
end)
CollectionService:GetInstanceRemovedSignal("Bounce"):Connect(function()
	pads -= 1
end)
function Probe.hasPads(): boolean
	return pads > 0
end

local function getClosest(lines: { [Instance]: Line }, place: Vector3, reach: number): (Line?, Vector3?)
	local best, bestPoint, least = nil, nil, reach
	for _, line in lines do
		local along = line.To - line.From
		local share = math.clamp((place - line.From):Dot(along) / along:Dot(along), 0, 1)
		local point = line.From + along * share
		local away = (point - place).Magnitude
		if away < least then
			best, bestPoint, least = line, point, away
		end
	end
	return best, bestPoint
end

-- The closest one, and the closest place on it.
function Probe.bar(hands: Vector3, reach: number): (Line?, Vector3?)
	return getClosest(bars, hands, reach)
end

-- The next bar that someone flies towards: the place on it that they will cross, and how far ahead that is. Side is how
-- far beside its ends it still counts.
function Probe.barAhead(place: Vector3, way: Vector3, far: number, side: number): (Vector3?, number)
	local best, least = nil, far
	local right = way:Cross(UP)
	for _, line in bars do
		local along = line.To - line.From
		local across = along:Dot(right)
		if math.abs(across) > along.Magnitude * 0.6 then
			local share = (place - line.From):Dot(right) / across
			local beside = side / along.Magnitude
			if share > -beside and share < 1 + beside then
				local point = line.From + along * math.clamp(share, 0, 1)
				local ahead = (point - place):Dot(way)
				if ahead > 0.5 and ahead < least then
					best, least = point, ahead
				end
			end
		end
	end
	return best, least
end
function Probe.zip(hands: Vector3, reach: number): (Line?, Vector3?)
	return getClosest(zips, hands, reach)
end

return Probe
