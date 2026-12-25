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
function Probe.zip(hands: Vector3, reach: number): (Line?, Vector3?)
	return getClosest(zips, hands, reach)
end

return Probe
