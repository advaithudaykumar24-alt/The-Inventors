--!strict
-- For show only: the last step before a pose is put on a player. It takes the jerks out of it, such as when one move
-- cuts into another.
--
-- A body has weight: it can't start or stop turning at once. So each joint goes on the way it was going, and eases
-- into the new pose from there. That also makes hits follow through, and stops swing a little too far and come back.
-- Everything calmer than LIMIT stays exactly as it was drawn, without any delay.

local R15Pose = require(script.Parent:WaitForChild("R15Pose"))

type Pose = R15Pose.Pose
-- One joint, or one number.
type Turn = { Last: CFrame, Speed: Vector3, Away: Vector3, Drift: Vector3 }
type Move = { Last: Vector3, Speed: Vector3, Away: Vector3, Drift: Vector3 }
export type Glide = { Turns: { [string]: Turn }, Moves: { [string]: Move } }

local LIMIT = 620 -- how fast a joint may speed up or slow down, in radians a second a second. Less is softer.
local MOVE_LIMIT = 230 -- the same for the hips going up, down or to a side, in studs
-- What is left over eases out like a spring: how fast, and how much of it doesn't swing back.
local PULL, CALM = 25, 0.78
local SWING = PULL * math.sqrt(1 - CALM * CALM)
local lastSeconds = 0
local fades: number = 1
local cos: number = 1
local sin: number = 0

-- Elbows and knees only bend one way, and not further than this.
local HINGES: { [string]: number } = { RightLowerArm = 1, LeftLowerArm = 1, RightLowerLeg = -1, LeftLowerLeg = -1 }
local MIDDLE = math.rad(152) / 2

local PoseGlide = {}

function PoseGlide.create(): Glide
	return { Turns = {}, Moves = {} }
end

-- Forgets what was before, for a body that wasn't drawn for a while.
function PoseGlide.reset(glide: Glide)
	table.clear(glide.Turns)
	table.clear(glide.Moves)
end

local function getTurn(place: CFrame): Vector3
	local axis, angle = place:ToAxisAngle()
	return if angle < 1e-5 or angle ~= angle then Vector3.zero else axis * angle
end

local function limit(value: Vector3, most: number): Vector3
	local size = value.Magnitude
	return if size > most then value * (most / size) else value
end

-- Where something is after a moment, and how fast it goes, while a spring pulls it to zero.
local function settle(away: Vector3, drift: Vector3, seconds: number): (Vector3, Vector3)
	if seconds ~= lastSeconds then -- the same for all joints in a frame
		lastSeconds = seconds
		fades = math.exp(-CALM * PULL * seconds)
		cos = math.cos(SWING * seconds)
		sin = math.sin(SWING * seconds)
	end
	return (away * cos + (drift + away * (CALM * PULL)) * (sin / SWING)) * fades,
		(drift * cos - (drift * (CALM * PULL) + away * (PULL * PULL)) * (sin / SWING)) * fades
end

-- Smooths a place, such as how high the body is. Give each its own name.
function PoseGlide.move(glide: Glide, name: string, place: Vector3, deltaTime: number): Vector3
	local move = glide.Moves[name]
	if not move or deltaTime <= 0 then
		glide.Moves[name] = move or { Last = place, Speed = Vector3.zero, Away = Vector3.zero, Drift = Vector3.zero }
		return place
	end
	local wanted = (place - move.Last) / deltaTime
	local speed = move.Speed + limit(wanted - move.Speed, MOVE_LIMIT * deltaTime)
	move.Away, move.Drift = settle(move.Away + (speed - wanted) * deltaTime, move.Drift, deltaTime)
	move.Last, move.Speed = place, speed
	return place + move.Away
end

-- Smooths a whole pose.
function PoseGlide.apply(glide: Glide, pose: Pose, deltaTime: number)
	if deltaTime <= 0 then
		return
	end
	for name, place in pose do
		local at = place.Position
		local turn = glide.Turns[name]
		if not turn then
			glide.Turns[name] = { Last = place.Rotation, Speed = Vector3.zero, Away = Vector3.zero, Drift = Vector3.zero }
			continue
		end
		local rotation = place.Rotation
		local wanted = getTurn(turn.Last:Inverse() * rotation) / deltaTime
		local speed = turn.Speed + limit(wanted - turn.Speed, LIMIT * deltaTime)
		turn.Away, turn.Drift = settle(turn.Away + (speed - wanted) * deltaTime, turn.Drift, deltaTime)
		turn.Last, turn.Speed = rotation, speed
		local size = turn.Away.Magnitude
		if size > 1e-4 then
			rotation *= CFrame.fromAxisAngle(turn.Away / size, size)
			local way = HINGES[name]
			if way then
				-- Counted from the middle of what it can do, so a bend that is too far never comes out on the other side.
				local up = rotation.YVector
				local bent = math.atan2(up.Z, up.Y) * way
				local past = (bent - MIDDLE + math.pi) % (2 * math.pi) - math.pi
				local over = past - math.clamp(past, -MIDDLE, MIDDLE)
				if over ~= 0 then
					rotation = CFrame.Angles(-over * way, 0, 0) * rotation
					turn.Away, turn.Drift = getTurn(place.Rotation:Inverse() * rotation), Vector3.zero
				end
			end
		end
		if name == "LowerTorso" then
			at = PoseGlide.move(glide, name, at, deltaTime)
		end
		pose[name] = rotation + at
	end
end

return PoseGlide
