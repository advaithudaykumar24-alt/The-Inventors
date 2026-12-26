--!strict
-- For show only: turns a list of poses into one movement that never stops. PlayerMoves, PowerMoves and ParkourPoses
-- use it for everything with keys.
--
-- What keeps a move from looking stiff:
-- * One curve runs through all keys. The body passes through a pose at full speed, instead of braking at each one.
-- * The same pose in two keys after each other isn't a stop. The body keeps going in the same direction: a wind-up
--   coils a bit deeper, and a hit follows through.
-- * The hips lead. The chest, arms and hands come after them, one by one, so there is never a moment when everything
--   turns around at once.
-- * In a loop the last key flows into the first one.

local R15Pose = require(script.Parent:WaitForChild("R15Pose"))

type Pose = R15Pose.Pose
export type Key = { At: number, Pose: Pose }
-- One part. A hinge is an elbow, wrist, knee or ankle: only an angle. The others are a turn (as a quaternion) and a place.
type Line = {
	Hinge: boolean,
	Times: { number },
	Values: { { number } },
	Slopes: { { number } },
}
type Track = { Lines: { [string]: Line }, Loop: number? }

local NEAR = 0.12 -- of the way that is still left when a pose would have stopped
local PAST = 0.11 -- how much farther than the pose it goes until the next one
local BRAKE = 2.4 -- how much faster than the slower side of a key a curve may go through it. More would make it overshoot
local LATE = 0.05 -- seconds that the hands come after the hips
-- When each part comes, from the hips (0) to the hands (1).
local ORDER: { [string]: number } = {
	LowerTorso = 0, UpperTorso = 0.24, Head = 0.5,
	RightUpperArm = 0.42, LeftUpperArm = 0.42, RightLowerArm = 0.72, LeftLowerArm = 0.72, RightHand = 1, LeftHand = 1,
	RightUpperLeg = 0.1, LeftUpperLeg = 0.1, RightLowerLeg = 0.3, LeftLowerLeg = 0.3, RightFoot = 0.55, LeftFoot = 0.55,
}

local PoseFlow = {}

local function getAngle(place: CFrame): number
	return math.atan2(place.UpVector.Z, place.UpVector.Y)
end

local function getTurn(place: CFrame): { number }
	local axis, angle = place:ToAxisAngle()
	local half = math.sin(angle / 2)
	local at = place.Position
	return { math.cos(angle / 2), axis.X * half, axis.Y * half, axis.Z * half, at.X, at.Y, at.Z }
end

-- Goes from one pose towards another: 1 is the other one, and more is past it.
local function reach(from: CFrame, to: CFrame, share: number): CFrame
	local axis, angle = (from.Rotation:Inverse() * to.Rotation):ToAxisAngle()
	local turn = if math.abs(angle) < 1e-4 then CFrame.identity else CFrame.fromAxisAngle(axis, angle * share)
	return from.Rotation * turn + from.Position:Lerp(to.Position, share)
end

-- Poses that stay become poses that keep moving.
local function loosen(keys: { Key }, loop: number?): { Key }
	local result: { Key } = {}
	local count = #keys
	local index = 1
	while index <= count do
		local first = keys[index]
		local last = index
		while last < count and keys[last + 1].Pose == first.Pose do
			last += 1
		end
		if last == index then
			table.insert(result, first)
		else
			local before = if index > 1 then keys[index - 1].Pose elseif loop then keys[count].Pose else nil
			local after = if last < count then keys[last + 1].Pose elseif loop then keys[1].Pose else nil
			local early: Pose, late: Pose = {}, {}
			for name, place in first.Pose do
				local from, to = before and before[name], after and after[name]
				early[name] = if from then reach(from, place, 1 - NEAR) else place
				-- It goes on where it came from. Without that, it pulls away from what comes next.
				late[name] = if from then reach(from, place, 1 + PAST) elseif to then reach(to, place, 1 + PAST) else place
			end
			table.insert(result, { At = first.At, Pose = early })
			table.insert(result, { At = keys[last].At, Pose = late })
		end
		index = last + 1
	end
	return result
end

local function isHinge(name: string, keys: { Key }): boolean
	if not (string.find(name, "Lower") or string.find(name, "Hand") or string.find(name, "Foot")) or name == "LowerTorso" then
		return false
	end
	for _, key in keys do
		local place = key.Pose[name]
		if place and (place.RightVector.X < 0.9999 or place.Position.Magnitude > 0.001) then
			return false
		end
	end
	return true
end

local function size(values: { number }, first: number, last: number): number
	local sum = 0
	for index = first, last do
		sum += values[index] ^ 2
	end
	return math.sqrt(sum)
end

local function build(name: string, keys: { Key }, loop: number?): Line
	local hinge = isHinge(name, keys)
	local times: { number }, values: { { number } } = {}, {}
	for _, key in keys do
		local place = key.Pose[name]
		if place then
			table.insert(times, key.At)
			table.insert(values, if hinge then { getAngle(place) } else getTurn(place))
		end
	end
	if loop then
		-- The same again on both sides, so the curve has no seam.
		local count = #times
		local allTimes: { number }, allValues: { { number } } = {}, {}
		for round = -1, 1 do
			for index = 1, count do
				table.insert(allTimes, times[index] + round * loop)
				table.insert(allValues, table.clone(values[index]))
			end
		end
		times, values = allTimes, allValues
	end
	local wide = #values[1]
	if not hinge then
		for index = 2, #values do -- the shortest way round
			local dot = 0
			for number = 1, 4 do
				dot += values[index][number] * values[index - 1][number]
			end
			if dot < 0 then
				for number = 1, 4 do
					values[index][number] *= -1
				end
			end
		end
	end
	local steps: { { number } } = {}
	for index = 1, #values - 1 do
		local long = math.max(times[index + 1] - times[index], 1e-3)
		steps[index] = table.create(wide, 0)
		for number = 1, wide do
			steps[index][number] = (values[index + 1][number] - values[index][number]) / long
		end
	end
	local slopes: { { number } } = {}
	for index = 1, #values do
		local before, after = steps[index - 1], steps[index]
		local slope = table.create(wide, 0)
		if before and after then
			local first, second = times[index] - times[index - 1], times[index + 1] - times[index]
			for number = 1, wide do
				slope[number] = (before[number] * second + after[number] * first) / math.max(first + second, 1e-3)
			end
			-- Turning and moving have their own limit, because one is in radians and the other in studs.
			for _, range in (if hinge then { { 1, 1 } } else { { 1, 4 }, { 5, 7 } }) :: { { number } } do
				local from, to = range[1], range[2]
				local most = BRAKE * math.min(size(before, from, to), size(after, from, to))
				local now = size(slope, from, to)
				if now > most then
					for number = from, to do
						slope[number] *= most / now
					end
				end
			end
		elseif after then
			for number = 1, wide do -- it is on its way already
				slope[number] = after[number] * 0.8
			end
		elseif before then
			for number = 1, wide do
				slope[number] = before[number] * 0.5
			end
		end
		slopes[index] = slope
	end
	return { Hinge = hinge, Times = times, Values = values, Slopes = slopes }
end

local function read(line: Line, at: number): { number }
	local times, values, slopes = line.Times, line.Values, line.Slopes
	local count = #times
	if count == 1 or at <= times[1] then
		return values[1]
	elseif at >= times[count] then
		return values[count]
	end
	local index = 1
	while at >= times[index + 1] do
		index += 1
	end
	local long = times[index + 1] - times[index]
	local u = (at - times[index]) / long
	local u2, u3 = u * u, u * u * u
	local a, b, c, d = 2 * u3 - 3 * u2 + 1, (u3 - 2 * u2 + u) * long, 3 * u2 - 2 * u3, (u3 - u2) * long
	local from, out, to, into = values[index], slopes[index], values[index + 1], slopes[index + 1]
	local result = table.create(#from, 0)
	for number = 1, #from do
		result[number] = a * from[number] + b * out[number] + c * to[number] + d * into[number]
	end
	return result
end

local known: { [any]: Track } = setmetatable({}, { __mode = "k" }) :: any

local function getTrack(keys: { Key }, loop: number?): Track
	local track = known[keys]
	if not track then
		local loose = loosen(keys, loop)
		local lines: { [string]: Line } = {}
		for _, key in loose do
			for name in key.Pose do
				if not lines[name] then
					lines[name] = build(name, loose, loop)
				end
			end
		end
		track = { Lines = lines, Loop = loop }
		known[keys] = track
	end
	return track
end

-- The pose at a moment. late is how much later the hands come than the hips. With loop, the keys start again after that
-- many seconds: then a key belongs between 0 and loop.
function PoseFlow.get(keys: { Key }, now: number, late: number?, loop: number?): Pose
	local track = getTrack(keys, loop)
	local pose: Pose = {}
	for name, line in track.Lines do
		local at = now - (late or LATE) * (ORDER[name] or 0)
		local values = read(line, if loop then at % loop else at)
		if line.Hinge then
			local angle = values[1]
			-- Elbows and knees only bend one way.
			if string.find(name, "LowerArm") then
				angle = math.max(angle, 0)
			elseif string.find(name, "LowerLeg") then
				angle = math.min(angle, 0)
			end
			pose[name] = CFrame.Angles(angle, 0, 0)
		else
			local long = size(values, 1, 4)
			pose[name] = CFrame.new(values[5], values[6], values[7], values[2] / long, values[3] / long, values[4] / long, values[1] / long)
		end
	end
	return pose
end

-- Adds what a living body always does to a pose: it breathes, and its weight goes from side to side. Clock is any time in
-- seconds, and much is 1 for a fighter who is out of breath.
function PoseFlow.liven(pose: Pose, clock: number, much: number)
	local function sway(speed: number, late: number, degrees: number): number
		return math.rad(degrees) * much * math.sin(clock * speed - late)
	end
	local function add(name: string, turn: CFrame)
		local place = pose[name]
		if place then
			pose[name] = place * turn
		end
	end
	add("LowerTorso", CFrame.Angles(0, sway(2.6, 0, 3), sway(2.6, 0.4, 2)))
	add("UpperTorso", CFrame.Angles(sway(5.2, 0.5, 3.4), sway(2.6, 0.7, 3.4), 0))
	add("Head", CFrame.Angles(sway(5.2, 1.5, -2.4), sway(2.6, 1.3, -5), 0))
	add("RightUpperArm", CFrame.Angles(sway(5.2, 1, 4), 0, sway(2.6, 1.1, 4)))
	add("LeftUpperArm", CFrame.Angles(sway(5.2, 1.3, 4), 0, sway(2.6, 1.4, 4)))
	add("RightHand", CFrame.Angles(sway(5.2, 2, 9), 0, 0))
	add("LeftHand", CFrame.Angles(sway(5.2, 2.3, 9), 0, 0))
end

return PoseFlow
