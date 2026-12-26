--!strict
-- How the Wood Ninja gets into his cutscene (ForestScene): he bounces between the trees, spinning around
-- himself like a drill, leaps across the sun, and slams a fist into the ground. A superhero landing. He
-- catches his breath, looks up, and gets back on his feet. The camera that follows him is here too.
--
-- What keeps this from looking stiff:
-- * Curves run through the poses in KEYS without stopping. Only a trunk or the ground stops him.
-- * His head and his free arm are a little late, so they swing after his body.
-- * His knees bend. A leg is one block, so for a bent knee it slides up in front of his body.
-- * While he touches something, his feet stay in one place, and his body moves over them. In between, he
--   flies in a real arc.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HeroIdles = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("HeroIdles"))

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi

type Places = HeroIdles.Places

local NinjaJump = {}

local LEAPS, LANDS = 0.55, 3.98
local LOOKS, RISES, STANDS = LANDS + 0.75, LANDS + 1.1, LANDS + 1.95
NinjaJump.Leaps, NinjaJump.Lands, NinjaJump.Looks, NinjaJump.Stands = LEAPS, LANDS, LOOKS, STANDS

-- What he touches: when, for how long, and where. Roll tips him over, so his feet are against the trunk, and
-- Face turns him around himself. The trunks are the first two trees of ForestScene: if those move, or
-- change their size, their bark is somewhere else.
export type Touch = { At: number, Go: number, Place: Vector3, Roll: number, Face: number }
NinjaJump.Touches = {
	{ At = 0, Go = LEAPS, Place = V(-28, 13, 16), Roll = -0.9, Face = 0 }, -- out of sight, in the air
	{ At = 1.12, Go = 1.34, Place = V(12.36, 8.5, 19.7), Roll = 1.35, Face = 0 },
	{ At = 1.92, Go = 2.14, Place = V(-8.21, 10.5, 9.55), Roll = -1.35, Face = 0 },
	{ At = 2.74, Go = 3, Place = V(12.36, 14.5, 19.7), Roll = 1.3, Face = 0 },
	{ At = LANDS, Go = math.huge, Place = Vector3.zero, Roll = 0, Face = -0.3 },
} :: { Touch }
local TOUCHES = NinjaJump.Touches
-- The jumps in between: how much higher than a straight line, how often he spins, until which share of the
-- jump, and how far he leans into it.
local JUMPS = {
	{ High = 3, Spins = 1, Until = 0.85, Lean = 0.15 },
	{ High = 3.5, Spins = -2, Until = 0.9, Lean = 0.2 },
	{ High = 4, Spins = 2, Until = 0.9, Lean = 0.1 },
	{ High = 11, Spins = -3, Until = 0.7, Lean = 0.7 },
}

----------------------------------------------------------------------
-- Poses, in degrees. Body and Head: forward (negative) or back, turned to his left, and tipped over. Arms:
-- forward, out, and in. Legs: forward and out, from the hip.
-- In the air, Knees says how far each knee is pulled up: right and left. While he touches something, Hips is
-- how high his hips are, and how far his right and his left foot are off the ground: his knees follow.
----------------------------------------------------------------------
type Key = { At: number, Body: Vector3, Head: Vector3, Right: Vector3, Left: Vector3, RightLeg: Vector3, LeftLeg: Vector3, Knees: Vector3?, Hips: Vector3? }
local KEYS: { Key } = {}
local function air(at: number, body: Vector3, head: Vector3, right: Vector3, left: Vector3, rightLeg: Vector3, leftLeg: Vector3, knees: Vector3)
	table.insert(KEYS, { At = at, Body = body, Head = head, Right = right, Left = left, RightLeg = rightLeg, LeftLeg = leftLeg, Knees = knees })
end
local function touch(at: number, body: Vector3, head: Vector3, right: Vector3, left: Vector3, rightLeg: Vector3, leftLeg: Vector3, hips: Vector3)
	table.insert(KEYS, { At = at, Body = body, Head = head, Right = right, Left = left, RightLeg = rightLeg, LeftLeg = leftLeg, Hips = hips })
end

-- Out of the trees like a runner, with his arms far behind him.
air(LEAPS, V(-26, 0, 0), V(36, 0, 0), V(-64, 22, 0), V(-64, 22, 0), V(48, 4, 0), V(-46, 6, 0), V(0.6, 0, 0))
for index = 1, #TOUCHES - 1 do
	local from, to = TOUCHES[index], TOUCHES[index + 1]
	local long = to.At - from.Go
	local way = math.sign(JUMPS[index].Spins)
	-- Lying against a trunk, one arm is above the other.
	local function arms(upper: Vector3, lower: Vector3, isOther: boolean?): (Vector3, Vector3)
		if (way < 0) ~= (isOther == true) then
			return upper, lower
		end
		return lower, upper
	end
	if index > 1 then
		-- His arms swing past him, his knees give way until one hand is on the trunk, and he shoots off again
		-- with both arms over his head.
		local right, left = arms(V(58, 58, 0), V(62, 40, 0))
		touch(from.At, V(-14, way * 8, 0), V(6, way * -14, 0), right, left, V(16, 13, 0), V(8, 15, 0), V(1.72, 0, 0))
		right, left = arms(V(-82, 36, 0), V(58, 6, 0))
		touch(from.At + (from.Go - from.At) * 0.45, V(-58, way * -20, 0), V(56, way * 10, 0), right, left, V(20, 15, 0), V(12, 18, 0), V(0.72, 0, 0))
		touch(from.Go, V(10, way * 18, 0), V(16, 0, 0), V(88, 22, 0), V(76, 26, 0), V(-8, 3, 0), V(6, 3, 0), V(2, 0, 0))
		air(from.Go + long * 0.12, V(13, way * 10, 0), V(14, 0, 0), V(162, 10, 0), V(154, 12, 0), V(-14, 1, 0), V(-6, 1, 0), V(0, 0.1, 0))
	end
	-- Arms in, so he spins faster, with one knee up. Then he opens up again, and that slows him down.
	air(from.Go + long * (if index == 4 then 0.28 else 0.36), V(-10, 0, 0), V(-16, 0, 0), V(64, -8, 48), V(58, -8, 48), V(22, 0, 0), V(0, 0, 0), V(0.85, 0.05, 0))
	if index < 4 then
		air(from.Go + long * 0.6, V(-12, 0, 0), V(-10, 0, 0), V(60, -6, 48), V(62, -6, 46), V(18, 2, 0), V(4, 2, 0), V(0.75, 0.15, 0))
		local right, left = arms(V(118, 58, 0), V(74, 62, 0), true)
		air(from.Go + long * 0.84, V(4, way * 12, 0), V(-10, way * 22, 0), right, left, V(24, 12, 0), V(10, 14, 0), V(0.4, 0.1, 0))
	end
end
local final = TOUCHES[4].Go
air(final + 0.42, V(-8, 0, 0), V(-14, 0, 0), V(66, -4, 44), V(56, -4, 46), V(16, 2, 0), V(6, 2, 0), V(0.7, 0.2, 0))
-- High up he spreads out against the sun, winds up, and comes down behind his fist.
air(final + 0.6, V(12, -14, 0), V(-14, 6, 0), V(146, 42, 0), V(24, 96, 0), V(-34, 14, 0), V(8, 15, 0), V(0, 0.3, 0))
air(final + 0.76, V(18, -34, 4), V(-26, 26, 0), V(204, 16, 0), V(72, 42, 0), V(-60, 8, 0), V(-10, 14, 0), V(0, 0.45, 0))
air(final + 0.9, V(-10, -4, -8), V(-22, 4, 0), V(150, 8, 0), V(-10, 62, 0), V(-62, 9, 0), V(4, 18, 0), V(0, 0.7, 0))
-- One fist and one knee on the ground, and the other arm high behind him.
touch(LANDS, V(-38, 10, -20), V(-20, 0, 0), V(70, 8, 0), V(-44, 52, 0), V(-68, 10, 0), V(7, 10, 0), V(1.06, 0, 0))
touch(LANDS + 0.08, V(-54, 14, -26), V(-32, 0, 0), V(70, 8, 0), V(-74, 38, 0), V(-78, 12, 0), V(11, 11, 0), V(0.84, 0, 0))
touch(LANDS + 0.3, V(-35, 9, -20), V(-14, 0, 0), V(70, 8, 0), V(-120, 30, 0), V(-70, 11, 0), V(6, 9, 0), V(1.12, 0, 0))
touch(LANDS + 0.55, V(-41, 10, -22), V(-22, 0, 0), V(70, 8, 0), V(-106, 30, 0), V(-73, 11, 0), V(7, 9, 0), V(1.03, 0, 0))
touch(LOOKS, V(-40, 10, -22), V(-21, 0, 0), V(70, 8, 0), V(-104, 30, 0), V(-72, 11, 0), V(7, 9, 0), V(1.04, 0, 0))
-- His eyes go up first. He leans into it, pushes himself off, and comes up a little too far. His other foot
-- steps forward on the way.
touch(LOOKS + 0.24, V(-37, 8, -20), V(44, -5, 4), V(70, 8, 0), V(-98, 28, 0), V(-72, 11, 0), V(7, 9, 0), V(1.06, 0, 0))
touch(RISES + 0.04, V(-50, 6, -16), V(45, -4, 3), V(70, 8, 0), V(-72, 26, 0), V(-76, 10, 0), V(8, 9, 0), V(0.9, 0, 0))
touch(RISES + 0.3, V(-36, -6, -6), V(32, 2, 0), V(34, 18, 0), V(-22, 28, 0), V(-48, 9, 0), V(6, 9, 0), V(1.3, 0, 0))
touch(RISES + 0.52, V(-10, -9, 0), V(16, 3, 0), V(-12, 26, 0), V(14, 28, 0), V(-14, 8, 0), V(3, 8, 0), V(1.7, 0.3, 0))
touch(RISES + 0.7, V(4, -3, 0), V(10, 1, 0), V(-20, 24, 0), V(-10, 26, 0), V(4, 8, 0), V(5, 8, 0), V(1.9, 0.16, 0))
touch(STANDS, V(7, 1, 0), V(7, 0, 0), V(-2, 16, 0), V(-3, 17, 0), V(-5, 8, 0), V(6, 8, 0), V(1.93, 0, 0))
touch(STANDS + 0.3, V(0, 0, 0), V(-2, 0, 0), V(8, 9, 0), V(8, 9, 0), V(-5, 8, 0), V(6, 8, 0), V(1.8, 0, 0))
touch(STANDS + 0.7, V(3, 0, 0), V(1, 0, 0), V(3, 8, 0), V(3, 8, 0), V(-5, 8, 0), V(6, 8, 0), V(1.84, 0, 0))

-- The first and the last key of each touch, and where his body is then.
type Stay = { First: number, Last: number, Arrives: Vector3, Leaves: Vector3 }
local STAYS: { Stay } = {}
for index, item in TOUCHES do
	local first, last = 1, #KEYS
	for place, key in KEYS do
		if index > 1 and key.At == item.At then
			first = place
		end
		if key.At == item.Go then
			last = place
		end
	end
	STAYS[index] = { First = first, Last = last, Arrives = item.Place, Leaves = item.Place }
end

----------------------------------------------------------------------
-- Curves
----------------------------------------------------------------------
-- A curve through some keys, from the first to the last. It has no corners, except where he hits something.
local function curve(keys: { any }, name: string, t: number, first: number, last: number): any
	local index = first
	while index < last - 1 and t >= keys[index + 1].At do
		index += 1
	end
	local function slope(place: number): any -- from this key to the next
		return (keys[place + 1][name] - keys[place][name]) / (keys[place + 1].At - keys[place].At)
	end
	local function speed(place: number): any
		local isHit = keys[place].Hips and not keys[place - 1].Hips
		if place == first or place == last or isHit then
			return slope(index)
		end
		local before, after = keys[place].At - keys[place - 1].At, keys[place + 1].At - keys[place].At
		return (slope(place - 1) * after + slope(place) * before) / (before + after)
	end
	local from, to = keys[index], keys[index + 1]
	local long = to.At - from.At
	local u = math.clamp((t - from.At) / long, 0, 1)
	local u2, u3 = u * u, u * u * u
	return from[name] * (2 * u3 - 3 * u2 + 1) + speed(index) * (long * (u3 - 2 * u2 + u)) + to[name] * (3 * u2 - 2 * u3) + speed(index + 1) * (long * (u3 - u2))
end
local function read(name: string, t: number): Vector3
	return curve(KEYS, name, t, 1, #KEYS)
end
local function smooth(share: number): number
	local x = math.clamp(share, 0, 1)
	return x * x * (3 - 2 * x)
end
-- How far a spin is: it starts fast, and slows down when he spreads his arms.
local function whirl(share: number): number
	local x = math.clamp(share, 0, 1)
	if x < 0.15 then
		return x * x / 0.3 / 0.7
	elseif x < 0.55 then
		return (x - 0.075) / 0.7
	end
	return (x - 0.075 - (x - 0.55) ^ 2 / 0.9) / 0.7
end

----------------------------------------------------------------------
-- His limbs, compared to the middle of his body
----------------------------------------------------------------------
local LEGS = { "Right Leg", "Left Leg" }
local HIP = -0.92 -- below the middle of his body
local KNEE = 1.3 -- how much higher the top of a leg is when its knee is up
local FIST_UP = RISES + 0.16 -- when his fist leaves the ground

-- An arm that never comes off his body: the further up it points, the further in and the higher its shoulder
-- is. While he leans on that arm (free is 0) the shoulder stays low.
local function getArm(look: Vector3, side: number, free: number): HeroIdles.Arm
	local way = -CFrame.fromOrientation(math.rad(look.X), math.rad(look.Z * side), math.rad(look.Y * side)).UpVector
	return {
		Forward = look.X,
		Out = look.Y,
		In = look.Z,
		Shoulder = 0.35 - 0.05 * (1 - way.Y) ^ 2,
		Raise = 0.3 * (1 + way.Y) * free,
	}
end
-- fist is another angle for his right arm while he leans on it, until it is free again.
local function getBody(t: number, fist: number?, free: number?): Places
	local body, head = read("Body", t), read("Head", t - 0.035)
	local right, left = read("Right", t), read("Left", t - 0.05)
	-- The landing keeps ringing in his free arm for a moment, and he is out of breath.
	local since = t - LANDS
	if since > 0 then
		left += V(15 * math.exp(since * -4.5) * math.sin(since * 21), 0, 0)
		body += V(2 * math.sin(since * 7.5) * math.exp(since * -0.9), 0, 0)
	end
	return HeroIdles.place({
		Up = 0,
		Lean = body.X,
		Twist = body.Y,
		Sway = body.Z,
		Head = head,
		Right = getArm(V(fist or right.X, right.Y, right.Z), 1, free or 1),
		Left = getArm(left, -1, 1),
		RightFoot = Vector2.zero,
		LeftFoot = Vector2.zero,
	})
end
-- How far below its middle the lowest corner of an arm or a leg is.
local function getDepth(limb: CFrame): number
	return math.abs(limb.RightVector.Y) * 0.5 + math.abs(limb.UpVector.Y) + math.abs(limb.LookVector.Y) * 0.5
end
local function getLeg(t: number, side: number): CFrame
	local look = read(if side == 1 then "RightLeg" else "LeftLeg", t)
	return CFrame.fromOrientation(math.rad(look.X), 0, math.rad(if side == 1 then look.Y else -look.Y))
end
-- Where a leg goes when its knee is up: also outwards, and in front of his body, unless the leg is behind him.
local function getKnee(t: number, side: number): Vector3
	local ahead = math.clamp(1 + read(if side == 1 then "RightLeg" else "LeftLeg", t).X / 25, -0.2, 1)
	return V(if side == 1 then 0.3 else -0.3, KNEE, -1.2 * ahead)
end
local function getHip(limbs: Places, side: number): Vector3
	return limbs.Torso * V(if side == 1 then 0.5 else -0.5, HIP, 0)
end

-- His right arm, turned until the fist is on the floor.
local function reachDown(t: number, floor: number): number
	local low = -read("Body", t).X -- straight down
	local high = low + 90
	for _ = 1, 9 do
		local middle = (low + high) / 2
		local arm = getBody(t, middle, 0)["Right Arm"]
		if arm.Y - getDepth(arm) < floor then
			low = middle
		else
			high = middle
		end
	end
	return high
end

-- While he touches something. Returns his limbs, how high the floor is, where his feet are, and his knees.
local function stay(t: number, index: number): (Places, number, Vector3, Vector3)
	local limbs = getBody(t)
	local hips = curve(KEYS, "Hips", t, STAYS[index].First, STAYS[index].Last)
	local middle = (limbs.Torso * V(0, HIP, 0)).Y
	local tall = 0 -- as high as his legs can carry him
	for side in LEGS do
		local leg = getLeg(t, side)
		tall = math.max(tall, leg.UpVector.Y + getDepth(leg) + middle - getHip(limbs, side).Y)
	end
	local floor = middle - math.min(hips.X, tall)
	local soles, knees = {}, {}
	for side, name in LEGS do
		local leg, hip = getLeg(t, side), getHip(limbs, side)
		local lift = if side == 1 then hips.Y else hips.Z
		local knee = math.clamp((leg.UpVector.Y + getDepth(leg) + lift - (hip.Y - floor)) / KNEE, 0, 1.4)
		limbs[name] = C(hip + getKnee(t, side) * knee) * leg * C(0, -1, 0)
		soles[side], knees[side] = limbs[name] * V(0, -1, 0), knee
	end
	if index == #TOUCHES and t < FIST_UP + 0.16 then
		local share = smooth((t - FIST_UP) / 0.16)
		local fist = reachDown(t, floor)
		limbs["Right Arm"] = getBody(t, fist + (read("Right", t).X - fist) * share, share)["Right Arm"]
	end
	-- On the ground his left foot never moves. On a trunk it is the middle between both feet.
	local foot = if index == #TOUCHES then soles[2] else (soles[1] + soles[2]) / 2
	return limbs, floor, foot, V(knees[1], knees[2], 0)
end
local function getTurn(t: number, index: number): CFrame
	local item = TOUCHES[index]
	if index == #TOUCHES then
		return A(0, item.Face * (1 - smooth((t - RISES) / 0.8)), 0) -- to the camera, while he gets up
	end
	return A(0, 0, item.Roll) * A(0, item.Face, 0)
end
local function getPlace(t: number, index: number): (CFrame, Places)
	local limbs, floor, foot = stay(t, index)
	return C(TOUCHES[index].Place) * getTurn(t, index) * C(-foot.X, -floor, -foot.Z), limbs
end

-- In the end he stands in the middle, so that says where his left foot is. Then the arcs and the knees in the
-- air can start and end where he touches something.
do
	local _, _, foot = stay(STANDS + 0.7, #TOUCHES)
	TOUCHES[#TOUCHES].Place = V(foot.X, 0, foot.Z)
	for index = 2, #TOUCHES do
		local item, own = TOUCHES[index], STAYS[index]
		if index == #TOUCHES then
			local _, floor = stay(item.At, index)
			local key = KEYS[own.First]
			key.Right = V(reachDown(item.At, floor), key.Right.Y, key.Right.Z)
		end
		local _, _, _, knees = stay(item.At, index)
		KEYS[own.First].Knees = knees
		own.Arrives = getPlace(item.At, index).Position
		if item.Go < math.huge then
			_, _, _, knees = stay(item.Go, index)
			KEYS[own.Last].Knees = knees
			own.Leaves = getPlace(item.Go, index).Position
		end
	end
end
STAYS[1].Last = 1

----------------------------------------------------------------------
-- What ForestScene uses
----------------------------------------------------------------------
-- The middle of his body, where 0 is the ground, and his limbs around it.
local function get(t: number): (CFrame, Places)
	t = math.max(t, LEAPS)
	local index = 1
	while index < #TOUCHES and t >= TOUCHES[index + 1].At do
		index += 1
	end
	if index > 1 and t < TOUCHES[index].Go then
		return getPlace(t, index)
	end

	local from, to, jump = TOUCHES[index], TOUCHES[index + 1], JUMPS[index]
	local share = (t - from.Go) / (to.At - from.Go)
	local limbs = getBody(t)
	local knees = curve(KEYS, "Knees", t, STAYS[index].Last, STAYS[index + 1].First)
	for side, name in LEGS do
		limbs[name] = C(getHip(limbs, side) + getKnee(t, side) * (if side == 1 then knees.X else knees.Y)) * getLeg(t, side) * C(0, -1, 0)
	end
	-- He dives head first, and swings his feet around to where he is going. In the last jump he hangs in the
	-- air, and then drops like a stone.
	local roll = from.Roll + (to.Roll - from.Roll) * smooth(share * 1.1 - 0.05)
	local spun = from.Face + (to.Face - from.Face + jump.Spins * 2 * PI) * whirl(share / jump.Until)
	local far = if index == #JUMPS then share + math.sin(share * 2 * PI) * 0.055 else share
	local place = STAYS[index].Leaves:Lerp(STAYS[index + 1].Arrives, far) + V(0, 4 * jump.High * far * (1 - far), 0)
	return C(place) * A(0, 0, roll) * A(-jump.Lean * math.sin(share * PI), 0, 0) * A(0, spun, 0), limbs
end

-- Where he is at this time, compared to how he stands in the end, and where his limbs are.
function NinjaJump.get(t: number): (CFrame, Places)
	local at, limbs = get(t)
	return C(0, -3, 0) * at, limbs
end

-- Where his fist hits the ground.
do
	local at, limbs = get(LANDS)
	local fist = (at * limbs["Right Arm"] * C(0, -1, 0)).Position
	NinjaJump.Fist = V(fist.X, 0, fist.Z)
end

-- The camera follows him until just before he lands: where it is, and how wide it looks. ForestScene has
-- the next shot, which waits for him on the ground.
NinjaJump.Cuts = LANDS - 0.26
local CAMERA = {
	{ At = 0, From = V(2.4, 1.8, -12), View = 52 },
	{ At = LEAPS, From = V(2, 1.8, -11), View = 50 },
	{ At = TOUCHES[2].At, From = V(4, 2.6, -0.5), View = 44 },
	{ At = TOUCHES[3].At, From = V(0, 2.6, -4), View = 44 },
	{ At = TOUCHES[4].At, From = V(4.4, 3, -0.5), View = 44 },
	{ At = NinjaJump.Cuts, From = V(1.6, 1.5, -8), View = 50 },
}
local FOREST = V(2, 8, 14) -- what it looks at before he comes
local STEP = 1 / 40
local path: { Vector3 } = {} -- where he is, every STEP seconds
function NinjaJump.look(t: number): (Vector3, Vector3, number)
	if #path == 0 then
		for index = 0, math.ceil(LANDS / STEP) do
			path[index + 1] = get(index * STEP).Position
		end
	end
	-- It follows him softly, a little too late.
	local sum = Vector3.zero
	for index = -8, 8 do
		local place = math.clamp((t - 0.04) / STEP + index, 0, #path - 1.001)
		local before = math.floor(place)
		sum += path[before + 1]:Lerp(path[before + 2], place - before)
	end
	local to = FOREST:Lerp(sum / 17, 0.85 * smooth((t - LEAPS) / (TOUCHES[2].At - LEAPS)))
	return curve(CAMERA, "From", t, 1, #CAMERA), to, curve(CAMERA, "View", t, 1, #CAMERA)
end

return NinjaJump
