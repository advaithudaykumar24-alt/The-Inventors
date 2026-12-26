--!strict
-- For show only: how players stand, walk, run, jump, fall and land. PlayerAnimator asks for a pose in every
-- frame. Nothing here changes where a player is.
--
-- Standing, walking, running and jumping on the spot are the clips in ReplicatedStorage.PlayerClips, which is
-- only in the live place (see CLAUDE.md). A place without it keeps Roblox's own animations. Steps follow the
-- distance that a player moves, so feet don't slide. Leaning, running jumps and falling are made here.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PoseFlow = require(script.Parent:WaitForChild("PoseFlow"))
local R15Pose = require(script.Parent:WaitForChild("R15Pose"))

local limb, body, bend, knee = R15Pose.limb, R15Pose.body, R15Pose.bend, R15Pose.knee
local smooth, mix = R15Pose.smooth, R15Pose.mix

type Pose = R15Pose.Pose
type Clip = { Samples: { Pose }, Length: number, Loops: boolean }

local FRAMES = 30 -- of a clip in a second
local DETAIL = 2 -- samples for every frame of a clip
local MIRRORED = { 1, -1, -1, -1, 1, 1 } -- what a mirror does to the three turns and the three moves

-- Each way of moving has its own speed, and a distance for one step with each leg, both in studs.
type Gait = { Clip: string, Speed: number, Distance: number }
local GAITS: { Gait } = {
	{ Clip = "Idle", Speed = 0, Distance = 4.4 },
	{ Clip = "Walk", Speed = 5.5, Distance = 4.4 },
	{ Clip = "Run", Speed = 16, Distance = 8.53 },
	{ Clip = "Sprint", Speed = 26, Distance = 10.4 },
}
-- The clips are a bit calm for this game, so the chest and arms swing wider. The legs stay as they are, or
-- the feet would slide.
local WIDER: { [string]: { [string]: number } } = {
	Run = { UpperTorso = 1.3, RightUpperArm = 1.18, LeftUpperArm = 1.18, Head = 1.1 },
	Sprint = { UpperTorso = 1.25, RightUpperArm = 1.2, LeftUpperArm = 1.2, Head = 1.15 },
	Walk = { UpperTorso = 1.2, RightUpperArm = 1.2, LeftUpperArm = 1.2 },
}

local SPEED_TIME = 0.07 -- seconds to get used to another speed
local STANDS = 0.6 -- studs a second. Slower is standing still.
local HIPS_TURN, HIPS_MOST = 0.8, 62 -- how far the hips turn towards where the player goes, for walking sideways
local BACKWARDS = 105 -- degrees. Farther from ahead than this, the steps go backwards.
local BANK, BANK_MOST = 0.0026, 15 -- leaning into turns: for each degree and stud a second, and the most degrees
local PUSH, PUSH_MOST = 0.075, 11 -- leaning when speeding up or stopping: for each stud a second a second
local LEAN_STIFF, LEAN_DAMPING = 170, 17 -- the leaning bounces a little

local JUMP_SPEED = 53 -- studs a second upwards at the start of a normal jump
local AIR_IN, AIR_OUT = 0.07, 0.11 -- seconds to get into the pose in the air, and out of it
local LEAP_FROM = 5 -- studs a second. Slower players hop on the spot.
local HOP_UP, HOP_TOP, HOP_DOWN, HOP_END = 5, 13, 20, 34 -- frames of the Jump clip: leaves, highest, comes down, stands again
local LAND_TIME, LAND_DEPTH = 0.3, 0.46 -- seconds and studs that the legs give way after a jump while running

-- With the hands behind the back, while a hero's Speed Rush is on.
local RUSH_FROM = 9 -- studs a second

-- A running jump, by how fast the player goes up or down: from 1, the start of a normal jump, over 0 at the
-- highest point, to less than -1 in a long fall. The right leg leads here.
type Key = { Rise: number, Pose: Pose }
local LEAP: { Key } = {
	{
		Rise = 1, -- pushes off, with one knee high
		Pose = {
			LowerTorso = body(4, 11, 0, 0, 0.08),
			UpperTorso = body(5, -30),
			Head = body(-9, 17),
			RightUpperLeg = limb(1, 86, 2),
			RightLowerLeg = knee(98),
			RightFoot = bend(-14),
			LeftUpperLeg = limb(-1, -36, 4),
			LeftLowerLeg = knee(14),
			LeftFoot = bend(-46),
			LeftUpperArm = limb(-1, 88, 8, 16),
			LeftLowerArm = bend(78),
			LeftHand = bend(8),
			RightUpperArm = limb(1, -62, 16),
			RightLowerArm = bend(46),
			RightHand = bend(4),
		},
	},
	{
		Rise = 0, -- floats, open and loose
		Pose = {
			LowerTorso = body(-3, 9, 0, 0, 0.08),
			UpperTorso = body(2, -16),
			Head = body(7, 7),
			RightUpperLeg = limb(1, 74, 5),
			RightLowerLeg = knee(94),
			RightFoot = bend(4),
			LeftUpperLeg = limb(-1, -10, 6),
			LeftLowerLeg = knee(82),
			LeftFoot = bend(-30),
			LeftUpperArm = limb(-1, 40, 54),
			LeftLowerArm = bend(42),
			LeftHand = bend(-8),
			RightUpperArm = limb(1, -14, 60),
			RightLowerArm = bend(46),
			RightHand = bend(-8),
		},
	},
	{
		Rise = -0.9, -- reaches for the ground
		Pose = {
			LowerTorso = body(5, 5),
			UpperTorso = body(9, -6),
			Head = body(10, 1),
			RightUpperLeg = limb(1, 52, 4),
			RightLowerLeg = knee(30),
			RightFoot = bend(14),
			LeftUpperLeg = limb(-1, 14, 6),
			LeftLowerLeg = knee(56),
			LeftFoot = bend(-6),
			LeftUpperArm = limb(-1, 24, 86),
			LeftLowerArm = bend(44),
			LeftHand = bend(-14),
			RightUpperArm = limb(1, 8, 90),
			RightLowerArm = bend(48),
			RightHand = bend(-14),
		},
	},
	{
		Rise = -2, -- a long fall
		Pose = {
			LowerTorso = body(12),
			UpperTorso = body(8),
			Head = body(16),
			RightUpperLeg = limb(1, 34, 13),
			RightLowerLeg = knee(54),
			RightFoot = bend(-12),
			LeftUpperLeg = limb(-1, 8, 13),
			LeftLowerLeg = knee(66),
			LeftFoot = bend(-20),
			LeftUpperArm = limb(-1, 24, 132),
			LeftLowerArm = bend(34),
			LeftHand = bend(-16),
			RightUpperArm = limb(1, 24, 132),
			RightLowerArm = bend(34),
			RightHand = bend(-16),
		},
	},
}
local LEAP_LEFT: { Key } = {}
for index, key in LEAP do
	LEAP_LEFT[index] = { Rise = key.Rise, Pose = R15Pose.mirror(key.Pose) }
end

-- Standing still: low, one leg back and both fists up, ready to attack. The legs stay where they are, or the feet
-- would slide. The chest, head and arms roll through these poses without a stop.
local function getReady(chest: Pose): Pose
	local pose: Pose = {
		LowerTorso = body(5, -26, 0, 0, -0.2),
		RightUpperLeg = limb(1, -12, 12), RightLowerLeg = knee(41), RightFoot = bend(37),
		LeftUpperLeg = limb(-1, 50, 10), LeftLowerLeg = knee(56), LeftFoot = bend(11),
	}
	for name, place in chest do
		pose[name] = place
	end
	return pose
end
local READY: { PoseFlow.Key } = {
	{ At = 0, Pose = getReady({ -- the front hand feels for the distance
		UpperTorso = body(13, -14), Head = body(-15, 38),
		RightUpperArm = limb(1, -6, 24), RightLowerArm = bend(112), RightHand = bend(-10),
		LeftUpperArm = limb(-1, 66, 10, 10), LeftLowerArm = bend(62), LeftHand = bend(-22),
	}) },
	{ At = 1.15, Pose = getReady({ -- sinks, and pulls both fists in
		UpperTorso = body(20, -6, 3), Head = body(-22, 31),
		RightUpperArm = limb(1, 16, 20), RightLowerArm = bend(118), RightHand = bend(4),
		LeftUpperArm = limb(-1, 48, 14, 8), LeftLowerArm = bend(88), LeftHand = bend(-6),
	}) },
	{ At = 2.1, Pose = getReady({ -- rolls the back shoulder
		UpperTorso = body(10, -24, -4), Head = body(-12, 47),
		RightUpperArm = limb(1, -26, 32), RightLowerArm = bend(104), RightHand = bend(-16),
		LeftUpperArm = limb(-1, 74, 4, 14), LeftLowerArm = bend(54), LeftHand = bend(-30),
	}) },
	{ At = 3.3, Pose = getReady({ -- the head leans out to the side, eyes ahead
		UpperTorso = body(17, -10, 6), Head = body(-19, 34, -7),
		RightUpperArm = limb(1, 6, 18), RightLowerArm = bend(120), RightHand = bend(-2),
		LeftUpperArm = limb(-1, 60, 18, 4), LeftLowerArm = bend(76), LeftHand = bend(-14),
	}) },
}
local READY_TIME = 4.4 -- seconds for all of them
local READY_IN, READY_OUT = 0.17, 0.07 -- seconds to get into it, and out of it
local ROCK, ROCK_SPEED = 0.035, 4.3 -- studs that the knees give, all the time

-- What a player does right now. Rise is how fast they go up, and Velocity how they move over the ground, all in
-- studs a second. Rush goes from 0 to 1. Calm players stand without a fighting stance, such as with heroes in their arms.
export type Senses = { Velocity: Vector3, Facing: CFrame, InAir: boolean, Rise: number, Rush: number, Calm: boolean? }
export type Walker = {
	Time: number, -- standing still
	Phase: number, -- of the steps, from 0 to 1. The right foot comes down at 0 and the left one at 0.5.
	Speed: number,
	Hips: number, -- degrees that they turn away from ahead
	Way: number, -- 1 for steps forwards, or -1
	Facing: CFrame?,
	Ahead: number, -- the speed ahead in the last frame
	Lean: Vector2, -- degrees: forwards, and to the left
	LeanSpeed: Vector2,
	Air: number, -- how much of the pose in the air shows, from 0 to 1
	Rise: number, -- as in LEAP
	Hops: boolean, -- on the spot
	Leads: number, -- 1 for the right leg, or -1
	Fell: number, -- seconds in the air
	Landed: number, -- seconds since coming down
	Planted: number, -- how much a foot has to stand on the ground because of that, from 0 to 1
	Impact: number, -- how hard: 1 is a normal jump
	Ready: number, -- how much of the fighting stance shows, from 0 to 1
	Clock: number, -- seconds, for that stance
}

local Locomotion = {}

local clips: { [string]: Clip } = {}

----------------------------------------------------------------------
-- Reading the clips
----------------------------------------------------------------------
-- A smooth curve through some values. Loops go on at the start.
local function getValue(times: { number }, values: { number }, at: number, length: number, loops: boolean): number
	local count = #times
	if #values == 1 then
		return values[1]
	end
	local function get(index: number): (number, number)
		if loops then
			local turn = (index - 1) // count
			local inside = (index - 1) % count + 1
			return times[inside] + turn * length, values[inside]
		end
		local inside = math.clamp(index, 1, count)
		return times[inside], values[inside]
	end
	local function getSlope(index: number): number
		local t0, v0 = get(index - 1)
		local t1, v1 = get(index)
		local t2, v2 = get(index + 1)
		local before = if t1 > t0 then (v1 - v0) / (t1 - t0) else nil
		local after = if t2 > t1 then (v2 - v1) / (t2 - t1) else nil
		return if before and after then (before + after) / 2 else before or after or 0
	end
	local index = 1
	while index < count and times[index + 1] <= at do
		index += 1
	end
	local t1, v1 = get(index)
	local t2, v2 = get(index + 1)
	local gap = t2 - t1
	if gap <= 0 or at <= t1 then
		return v1
	end
	local w = (at - t1) / gap
	local w2, w3 = w * w, w * w * w
	return (2 * w3 - 3 * w2 + 1) * v1 + (w3 - 2 * w2 + w) * gap * getSlope(index) + (3 * w2 - 2 * w3) * v2 + (w3 - w2) * gap * getSlope(index + 1)
end

type Raw = { Name: string, Half: boolean, Length: number, Times: { number }, Parts: { [string]: { { number } } } }

local function read(text: string): { Raw }
	local all: { Raw } = {}
	for line in string.gmatch(text, "[^\n]+") do
		local name, rest = string.match(line, "^(%a+) ?(.*)$")
		if not name or not rest then
			continue
		end
		if not string.match(name, "Torso$") and not string.match(name, "^Right") and not string.match(name, "^Left") and name ~= "Head" then
			local numbers: { number } = {}
			for number in string.gmatch(rest, "%d+") do
				table.insert(numbers, tonumber(number) :: number)
			end
			local length = table.remove(numbers, 1) :: number
			table.insert(all, { Name = name, Half = string.find(rest, "half") ~= nil, Length = length, Times = numbers, Parts = {} })
			continue
		end
		local channels: { { number } } = {}
		for _, channel in string.split(rest, "/") do
			local values: { number } = {}
			for number in string.gmatch(channel, "%-?%d+") do
				table.insert(values, tonumber(number) :: number)
			end
			table.insert(channels, if #values == 0 then { 0 } else values)
		end
		while #channels < 6 do
			table.insert(channels, { 0 })
		end
		all[#all].Parts[name] = channels
	end
	return all
end

-- Adds the second half of the steps, which is the first one mirrored.
local function complete(raw: Raw)
	local count = #raw.Times
	for index = 1, count do
		table.insert(raw.Times, raw.Times[index] + raw.Length / 2)
	end
	local whole: { [string]: { { number } } } = {}
	for name, channels in raw.Parts do
		local other = if string.sub(name, 1, 5) == "Right"
			then "Left" .. string.sub(name, 6)
			elseif string.sub(name, 1, 4) == "Left" then "Right" .. string.sub(name, 5)
			else name
		whole[name] = {}
		for channel, values in channels do
			local mirrored = raw.Parts[other][channel]
			local both: { number } = {}
			for index = 1, count do
				both[index] = values[if #values == 1 then 1 else index]
				both[count + index] = mirrored[if #mirrored == 1 then 1 else index] * MIRRORED[channel]
			end
			whole[name][channel] = both
		end
	end
	raw.Parts = whole
end

local function build(raw: Raw): Clip
	local loops = raw.Name ~= "Jump"
	if raw.Half then
		complete(raw)
	end
	local samples: { Pose } = {}
	for index = 0, raw.Length * DETAIL do
		local at = index / DETAIL
		local pose: Pose = {}
		for name, channels in raw.Parts do
			local values: { number } = {}
			for channel, numbers in channels do
				values[channel] = getValue(raw.Times, numbers, at, raw.Length, loops)
			end
			local wider = WIDER[raw.Name] and WIDER[raw.Name][name] or 1
			local turn = Vector3.new(values[1], values[2], values[3]) * wider
			local angle = turn.Magnitude
			local rotation = if angle > 0.01 then CFrame.fromAxisAngle(turn / angle, math.rad(angle)) else CFrame.identity
			pose[name] = rotation + Vector3.new(values[4], values[5], values[6]) / 100
		end
		samples[index + 1] = pose
	end
	return { Samples = samples, Length = raw.Length, Loops = loops }
end

-- False if this place doesn't have the clips.
function Locomotion.load(): boolean
	local module = ReplicatedStorage:FindFirstChild("PlayerClips")
	if not module or not module:IsA("ModuleScript") then
		return false
	end
	for _, raw in read((require :: any)(module)) do
		clips[raw.Name] = build(raw)
	end
	return clips.Idle ~= nil and clips.Walk ~= nil and clips.Run ~= nil and clips.Sprint ~= nil and clips.Jump ~= nil
end

-- A clip at one of its frames.
local function sample(name: string, frame: number): Pose
	local clip = clips[name]
	local at = (if clip.Loops then frame % clip.Length else math.clamp(frame, 0, clip.Length)) * DETAIL
	local index = math.floor(at)
	local from = clip.Samples[index + 1]
	local to = clip.Samples[index + 2] or from
	return R15Pose.between(from, to, at - index)
end
Locomotion.sample = sample

----------------------------------------------------------------------
-- Moving
----------------------------------------------------------------------
function Locomotion.create(): Walker
	return {
		Time = 0,
		Phase = 0,
		Speed = 0,
		Hips = 0,
		Way = 1,
		Facing = nil,
		Ahead = 0,
		Lean = Vector2.zero,
		LeanSpeed = Vector2.zero,
		Air = 0,
		Rise = 0,
		Hops = false,
		Leads = 1,
		Fell = 0,
		Landed = math.huge,
		Planted = 0,
		Impact = 0,
		Ready = 0,
		Clock = math.random() * READY_TIME,
	}
end

local function getCloser(time: number, deltaTime: number): number
	return 1 - math.exp(-deltaTime / time)
end

-- Standing, walking, running or sprinting, whatever fits the speed.
local function getSteps(walker: Walker, deltaTime: number): Pose
	local speed = walker.Speed
	local index = 1
	while index < #GAITS - 1 and speed >= GAITS[index + 1].Speed do
		index += 1
	end
	local from, to = GAITS[index], GAITS[index + 1]
	local share = math.clamp((speed - from.Speed) / (to.Speed - from.Speed), 0, 1)
	if index == 1 then
		share = smooth(speed / 3.5)
	end
	local distance = mix(from.Distance, to.Distance, share)
	walker.Phase = (walker.Phase + speed * deltaTime / distance * walker.Way) % 1
	local function get(gait: Gait): Pose
		local clip = clips[gait.Clip]
		return sample(gait.Clip, if gait.Clip == "Idle" then walker.Time * FRAMES else walker.Phase * clip.Length)
	end
	if share <= 0 then
		return get(from)
	end
	local pose = get(to)
	if share < 1 then
		pose = R15Pose.between(get(from), pose, share)
	end
	return pose
end

local function getLeap(walker: Walker): Pose
	local keys = if walker.Leads > 0 then LEAP else LEAP_LEFT
	local index = 1
	while index < #keys - 1 and walker.Rise < keys[index + 1].Rise do
		index += 1
	end
	local from, to = keys[index], keys[index + 1]
	local way = math.clamp((from.Rise - walker.Rise) / (from.Rise - to.Rise), 0, 1)
	local pose = R15Pose.between(from.Pose, to.Pose, way)
	-- In a long fall the arms and legs keep looking for something to hold on to.
	local wild = math.clamp((-1.1 - walker.Rise) / 0.8, 0, 1)
	if wild > 0 then
		local time = walker.Fell * 11
		for _, side in { 1, -1 } do
			local name = if side == 1 then "Right" else "Left"
			local swing = math.sin(time + (if side == 1 then 0 else 2.4)) * wild
			local late = math.sin(time - 0.9 + (if side == 1 then 0 else 2.4)) * wild
			pose[name .. "UpperArm"] = CFrame.Angles(math.rad(26 * swing), 0, math.rad(14 * late * side)) * pose[name .. "UpperArm"]
			pose[name .. "LowerArm"] *= bend(16 * late)
			pose[name .. "UpperLeg"] = CFrame.Angles(math.rad(-18 * swing), 0, 0) * pose[name .. "UpperLeg"]
			pose[name .. "LowerLeg"] *= bend(14 * late)
		end
	end
	return pose
end

local function getHop(walker: Walker): Pose
	local rise = walker.Rise
	local frame = if rise > 0 then mix(HOP_TOP, HOP_UP, math.min(rise, 1)) else mix(HOP_TOP, HOP_DOWN, math.min(-rise / 0.95, 1))
	local pose = sample("Jump", frame)
	if rise < -1.1 then
		R15Pose.blend(pose, getLeap(walker), smooth((-1.1 - rise) / 0.6))
	end
	return pose
end

-- The pose of a player in this frame.
function Locomotion.step(walker: Walker, senses: Senses, deltaTime: number): Pose
	local facing = senses.Facing.Rotation
	local over = facing:VectorToObjectSpace(senses.Velocity * Vector3.new(1, 0, 1))
	local speed = over.Magnitude
	if speed < STANDS then
		speed = 0
	end

	-- Where they go, seen from where they look.
	local hips, way = 0, walker.Way
	if speed > 0 then
		local angle = math.deg(math.atan2(-over.X, -over.Z))
		way = if math.abs(angle) > BACKWARDS then -1 else 1
		if way < 0 then
			angle -= math.sign(angle) * 180
		end
		hips = math.clamp(angle * HIPS_TURN, -HIPS_MOST, HIPS_MOST)
	end
	walker.Way = way
	walker.Hips = mix(walker.Hips, hips, getCloser(0.08, deltaTime))

	if senses.InAir then
		if walker.Fell == 0 then
			walker.Hops = speed < LEAP_FROM
			-- The leg that was behind swings forward.
			walker.Leads = if walker.Phase < 0.5 then -1 else 1
		elseif speed > LEAP_FROM * 1.6 then
			walker.Hops = false
		end
		walker.Fell += deltaTime
		walker.Rise = senses.Rise / JUMP_SPEED
	elseif walker.Fell > 0 then
		walker.Impact = if walker.Fell > 0.12 then math.clamp(-walker.Rise, 0.25, 1.5) else 0
		walker.Landed, walker.Fell = 0, 0
		walker.Phase = if walker.Leads > 0 then 0.02 else 0.52
		walker.Time = 0
	end
	walker.Speed = mix(walker.Speed, speed, getCloser(SPEED_TIME, deltaTime))
	if walker.Speed < 0.05 then
		walker.Speed = 0
	end
	walker.Time = if walker.Speed < 3 then walker.Time + deltaTime else 0
	walker.Landed += deltaTime

	local pose = getSteps(walker, if senses.InAir then 0 else deltaTime)

	-- Standing still, ready to attack.
	local isReady = speed == 0 and not senses.InAir and not senses.Calm
	walker.Clock += deltaTime
	walker.Ready = mix(walker.Ready, if isReady then 1 else 0, getCloser(if isReady then READY_IN else READY_OUT, deltaTime))
	if walker.Ready > 0.01 then
		local ready = PoseFlow.get(READY, walker.Clock, 0.14, READY_TIME)
		R15Pose.crouch(ready, ROCK * (1.2 + math.sin(walker.Clock * ROCK_SPEED)))
		R15Pose.blend(pose, ready, walker.Ready)
	end

	-- A Speed Rush: low and forward, with the arms trailing behind.
	local rush = senses.Rush * math.clamp((walker.Speed - RUSH_FROM) / 6, 0, 1)
	if rush > 0 then
		local sway = math.sin(walker.Phase * 2 * math.pi)
		for _, side in { 1, -1 } do
			local name = if side == 1 then "Right" else "Left"
			R15Pose.blend(pose, {
				[name .. "UpperArm"] = limb(side, -48 + 5 * sway * side, 14, 0, -20),
				[name .. "LowerArm"] = bend(9),
				[name .. "Hand"] = bend(-14),
			}, rush)
		end
		local lower = pose.UpperTorso
		pose.UpperTorso = lower:Lerp(body(34, 0), 0.7 * rush)
		pose.Head = pose.Head:Lerp(body(-30, 0), 0.8 * rush)
		R15Pose.tip(pose, body(9 * rush))
	end

	-- After coming down: the legs give way and the chest drops, then everything springs back.
	if walker.Impact > 0 and walker.Landed < 0.6 then
		local time, moving = walker.Landed, math.clamp(walker.Speed / 6, 0, 1)
		if moving < 1 then
			local frame = 21 + time * FRAMES
			local share = (1 - moving) * math.min(walker.Impact, 1) * (1 - smooth((frame - HOP_END + 6) / 6))
			R15Pose.blend(pose, sample("Jump", frame), share)
		end
		local give = if time < 0.05 then time / 0.05 else 1 - smooth((time - 0.05) / (LAND_TIME - 0.05))
		give *= moving * walker.Impact
		if give > 0 then
			R15Pose.crouch(pose, LAND_DEPTH * give)
			pose.UpperTorso *= body(13 * give)
			pose.Head *= body(-9 * give)
		end
	end

	-- Bent legs would leave the feet in the air.
	walker.Planted = if senses.InAir or walker.Impact == 0 then 0 else 1 - smooth((walker.Landed - LAND_TIME) / 0.12)
	walker.Planted = math.max(walker.Planted, if senses.InAir then 0 else walker.Ready)

	-- In the air.
	walker.Air = math.clamp(walker.Air + (if senses.InAir then deltaTime / AIR_IN else -deltaTime / AIR_OUT), 0, 1)
	if walker.Air > 0 then
		R15Pose.blend(pose, if walker.Hops then getHop(walker) else getLeap(walker), smooth(walker.Air))
	end

	-- The hips turn to where the player goes, while the chest and head look ahead.
	if math.abs(walker.Hips) > 0.5 then
		pose.LowerTorso = CFrame.new(pose.LowerTorso.Position) * body(0, walker.Hips) * pose.LowerTorso.Rotation
		pose.UpperTorso = body(0, -walker.Hips * 0.75) * pose.UpperTorso
		pose.Head = body(0, -walker.Hips * 0.25) * pose.Head
	end

	-- Leaning into turns, into a start and against a stop.
	local last = walker.Facing or facing
	walker.Facing = facing
	local turned = math.deg(math.asin(math.clamp(last.LookVector:Cross(facing.LookVector).Y, -1, 1))) / math.max(deltaTime, 1e-3)
	local ahead = -over.Z
	local pushed = (ahead - walker.Ahead) / math.max(deltaTime, 1e-3)
	walker.Ahead = ahead
	local goal = Vector2.new(
		math.clamp(pushed * PUSH, -PUSH_MOST, PUSH_MOST),
		math.clamp(turned * walker.Speed * BANK, -BANK_MOST, BANK_MOST)
	)
	local step = math.min(deltaTime, 1 / 30)
	walker.LeanSpeed += ((goal - walker.Lean) * LEAN_STIFF - walker.LeanSpeed * LEAN_DAMPING) * step
	walker.Lean += walker.LeanSpeed * step
	local down = CFrame.new(0, -R15Pose.Hips, 0)
	pose.LowerTorso = down * body(walker.Lean.X, 0, walker.Lean.Y) * down:Inverse() * pose.LowerTorso
	return pose
end

return Locomotion