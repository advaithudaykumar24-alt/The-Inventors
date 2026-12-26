--!strict
-- Free running: jumping over things, running up and along walls, hanging from edges, swinging on bars, riding
-- lines, sliding, rolling and tricks. It is made to feel like a parkour game with realistic movement: speed is
-- kept, and landing well matters. In the Ninja Village and in the bone desert (World 2), because the other worlds
-- are waiting for their new maps: see isAllowed. Everywhere else players just run, jump twice and dash.
--
--   Numbers  every speed, time and distance
--   Probe    finds walls, edges, bars, lines and seals
--   Seals    the keys of the quick time event with the seals
--   Parry    kicking shurikens away
--   Style    points, combos and flow
--   State    what is remembered from one step to the next
--
-- Moves start by themselves when a player runs or jumps at something, or while they hold the parkour key. They
-- steer the player by speed, with the Humanoid's own steering switched off for that moment.
--
-- To use it on a map: anything solid works. A part with the tag SwingBar is a bar, Zipline a line, and Bounce
-- throws players up, and GreatLeap is a gate that shoots them over a gorge. The attribute NoParkour on a part
-- switches it off.
--
-- Client/ParkourPoses draws the moves, Client/ParkourEffects their light and dust, Client/ParkourHud the points,
-- and Client/QuickPrompts the keys of the quick time events. They read Parkour.look.

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")

local Config = require(script.Parent.Parent.Config)
local VillageData = require(script.Parent.Parent.VillageData)
local VillageSize = require(script.Parent.Parent.VillageSize)
local DuneData = require(script.Parent.Parent.DuneData)
local GiantBeams = require(script.Parent.GiantBeams)
local Shurikens = require(script.Parent.Shurikens)
local PowerState = require(script.Parent.PowerState)
local Toad = require(script.Parent.Toad)
local Numbers = require(script.Numbers)
local Parry = require(script.Parry)
local Probe = require(script.Probe)
local Seals = require(script.Seals)
local State = require(script.State)
local Style = require(script.Style)

local flat = Probe.flat
local UP = Vector3.yAxis

type Input = {
	Way: Vector3, -- where the player steers, level, or nothing
	Jump: boolean, -- held
	JumpNow: boolean, -- pressed in this step
	Free: boolean, -- the parkour key is held
	Auto: boolean, -- moves start without it
	Roll: boolean,
	RollNow: boolean,
	TrickNow: boolean,
	DashNow: boolean,
	QuickNow: boolean, -- tapped on what Client/QuickPrompts shows, which is always the right key
	Plain: boolean, -- big leaps without the film
}
-- Everything about one player in one step.
type Me = {
	Player: Player,
	Humanoid: Humanoid,
	Root: BasePart,
	State: State.State,
	Input: Input,
	Now: number,
	Step: number, -- its length in seconds
	Sees: RaycastParams,
	Place: Vector3,
	Speed: Vector3,
	Over: Vector3, -- the speed over the ground
	Fast: number,
	Pace: number, -- less than 1 with many heroes
	InAir: boolean,
}

local group = {}

local MOVES = {
	None = 0,
	Vault = 1, -- over something, or onto it. A, B and C are the places on the way. D: the seconds to B and to C, and the speed after it
	PullUp = 2, -- the same, slower, with the hands on an edge
	Climb = 3, -- up a wall. A: the wall's direction, B.X: the speed at the start
	Hang = 4, -- on an edge. A: where, B: the wall's direction
	WallRun = 5, -- A: the wall's direction, B: the speed at the start
	Launch = 6, -- flies off something. A: the speed over the ground. The Humanoid works as always
	Slide = 7, -- A: the speed over the ground
	Roll = 8, -- the same
	Swing = 9, -- A: the place on the bar, B: which way it swings, C: the angle, and how fast that changes
	Zip = 10, -- A and B: the ends of the line, C.X: the speed
	Stumble = 11, -- a bad landing. A.X: how long
	Bail = 12, -- a fall. A: the speed over the ground
	Seals = 13, -- charges up before the seals. A: where they stand, B: the first seal, C: which key it is now, and its number in Keys, D: the seconds for all of them, and 1 on a roof
	Soar = 14, -- the big leap over a gorge. A and B: from where to where, C: how high, the key, and the answer, D: the seconds, and how much time slows down (0 without the film)
	HeroLand = 15, -- how it ends: on one knee and one hand. A: the speed over the ground, B: the answer, and 1 without the film
	Bolt = 16, -- shoots through all seals as lightning. A: from where, B: the first seal, C.X: 1 if it was perfect, D: the seconds
}
group.Moves = MOVES
-- How a quick time event went. Parries are 10 more.
group.Results = { Missed = -1, Good = 1, Perfect = 2, Parry = 10 }
local RESULTS = group.Results

-- Moves that need the Humanoid switched off.
local OWN = {
	[MOVES.Vault] = true, [MOVES.PullUp] = true, [MOVES.Climb] = true, [MOVES.Hang] = true, [MOVES.WallRun] = true,
	[MOVES.Slide] = true, [MOVES.Roll] = true, [MOVES.Swing] = true, [MOVES.Zip] = true, [MOVES.Bail] = true,
	[MOVES.Seals] = true, [MOVES.Soar] = true, [MOVES.HeroLand] = true, [MOVES.Bolt] = true,
}
-- Nothing else can be done during these.
local QUIET = { [MOVES.Seals] = true, [MOVES.Soar] = true, [MOVES.HeroLand] = true, [MOVES.Bolt] = true }

-- In PkKeys. The first five are keys that were held in the last step.
local JUMP, ROLL, TRICK, DASH = 1, 2, 4, 8
local STEPPED_OFF = 16 -- left the ground without a jump
local HIGHER = 32 -- still holds the jump that they left the ground with
local TOOK_JUMP = 64 -- this press of the jump key was used here, so it is no double jump
local FRESH = 128 -- touched a wall, bar or line, which gives the double jump back
local MISSED = 256 -- pressed a wrong key at the seals in this jump
local QUICK = 512

group.Actions = {
	{ Name = "ParkourAction", Keys = { Enum.KeyCode.LeftShift, Enum.KeyCode.LeftControl, Enum.KeyCode.MouseLeftButton, Enum.KeyCode.ButtonL2 } },
	{ Name = "RollAction", Keys = { Enum.KeyCode.C, Enum.KeyCode.ButtonB } },
	{ Name = "TrickAction", Keys = { Enum.KeyCode.F, Enum.KeyCode.ButtonX } },
	{ Name = "AutoParkourAction", Keys = {} }, -- Client/ParkourHud switches it on, from the settings
	{ Name = "QuickAction", Keys = {} }, -- a tap on the prompt of Client/QuickPrompts
	{ Name = "PlainLeapAction", Keys = {} }, -- Client/LeapScene switches it on for players who don't want the film
	{ Name = "PlainPowerAction", Keys = {} }, -- and Client/PowerScene for the cutscenes of the strongest abilities
}

local function has(state: State.State, flag: number): boolean
	return bit32.btest(state.Keys, flag)
end

local function set(state: State.State, flag: number, isOn: boolean)
	state.Keys = if isOn then bit32.bor(state.Keys, flag) else bit32.band(state.Keys, bit32.bnot(flag))
end

local function isHeld(context: Instance?, name: string): boolean
	local action = context and context:FindFirstChild(name)
	return action ~= nil and (action :: InputAction):GetState() == true
end

local function readInput(player: Player, humanoid: Humanoid, state: State.State): Input
	local own, contexts = player:FindFirstChild("GameplayContext"), player:FindFirstChild("InputContexts")
	local jump = isHeld(contexts and contexts:FindFirstChild("CharacterContext"), "JumpAction")
	local roll, trick, dash = isHeld(own, "RollAction"), isHeld(own, "TrickAction"), isHeld(own, "DashAction")
	local quick = isHeld(own, "QuickAction")
	local way = flat(humanoid.MoveDirection)
	local input: Input = {
		Way = if way.Magnitude > 0.1 then way.Unit else Vector3.zero,
		Jump = jump,
		JumpNow = jump and not has(state, JUMP),
		Free = isHeld(own, "ParkourAction"),
		Auto = isHeld(own, "AutoParkourAction"),
		Roll = roll,
		RollNow = roll and not has(state, ROLL),
		TrickNow = trick and not has(state, TRICK),
		DashNow = dash and not has(state, DASH),
		QuickNow = quick and not has(state, QUICK),
		Plain = isHeld(own, "PlainLeapAction"),
	}
	set(state, JUMP, jump)
	set(state, ROLL, roll)
	set(state, TRICK, trick)
	set(state, DASH, dash)
	set(state, QUICK, quick)
	set(state, TOOK_JUMP, false)
	set(state, FRESH, false)
	return input
end

----------------------------------------------------------------------
-- Steering
----------------------------------------------------------------------
local function setSpeed(me: Me, velocity: Vector3)
	me.Speed = velocity
	me.Root.AssemblyLinearVelocity = velocity
end

-- Moves at this speed until the next step, and turns to where they go.
local function steer(me: Me, velocity: Vector3, facing: Vector3?)
	local root = me.Root
	if facing and facing.Magnitude > 0.01 then
		local look = root.CFrame.LookVector
		local from, to = math.atan2(-look.X, -look.Z), math.atan2(-facing.X, -facing.Z)
		local away = (to - from + math.pi) % (2 * math.pi) - math.pi
		root.CFrame = CFrame.new(root.Position) * CFrame.Angles(0, from + away * (1 - math.exp(-me.Step * 24)), 0)
	end
	root.AssemblyAngularVelocity = Vector3.zero
	-- Gravity pulls until the next step, so on average they are half of that too slow.
	setSpeed(me, velocity + UP * (Workspace.Gravity * me.Step / 2))
end

-- Goes to a place as fast as it can.
local function steerTo(me: Me, place: Vector3, facing: Vector3?, most: number?)
	local velocity, limit = (place - me.Place) / me.Step, most or 70
	steer(me, if velocity.Magnitude > limit then velocity.Unit * limit else velocity, facing)
end

local function enter(me: Me, move: number, a: Vector3?, b: Vector3?, c: Vector3?, d: Vector3?)
	local state = me.State
	state.Move, state.At = move, me.Now
	state.A, state.B, state.C, state.D = a or Vector3.zero, b or Vector3.zero, c or Vector3.zero, d or Vector3.zero
	me.Humanoid.EvaluateStateMachine = not OWN[move]
end

-- Ends a move. The Humanoid takes over again, with this speed.
local function leave(me: Me, velocity: Vector3)
	enter(me, MOVES.None)
	setSpeed(me, velocity)
	me.Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	me.State.Air = Vector3.new(me.Now, me.Place.Y, me.State.Air.Z)
	set(me.State, STEPPED_OFF, false)
end

-- Ends a move by flying off. The player keeps that speed for a while.
local function launch(me: Me, velocity: Vector3)
	leave(me, velocity)
	enter(me, MOVES.Launch, flat(velocity))
end

local function touchWall(me: Me, normal: Vector3)
	me.State.Wall = Vector3.new(normal.X, normal.Z, me.Now)
	set(me.State, FRESH, true)
end

-- Whether this is the wall they used last in this jump.
local function isLastWall(me: Me, normal: Vector3): boolean
	local wall = me.State.Wall
	return wall.Z > 0 and normal.X * wall.X + normal.Z * wall.Y > 0.8
end

-- wasRunning: from a wall run they fly level to a wall on the other side. Fast players would jump over it otherwise.
-- Without a wall there, they jump farther to that side.
local function wallJump(me: Me, normal: Vector3, over: Vector3, wasRunning: boolean?)
	local numbers = Numbers.WallJump
	local along = over - normal * over:Dot(normal)
	local steered = me.Input.Way - normal * me.Input.Way:Dot(normal)
	local out, up = numbers.Out * me.Pace, numbers.Up * math.sqrt(me.Pace)
	local across = if wasRunning then Probe.wall(me.Place, normal, numbers.Across, me.Sees) else nil
	if across then
		local seconds = math.max(across.Distance - Numbers.WallRun.Reach, 1) / out
		up = math.min(up, numbers.Arrive / seconds + Workspace.Gravity * seconds / 2)
	elseif wasRunning then
		out = numbers.RunOut * me.Pace
	end
	touchWall(me, normal)
	set(me.State, TOOK_JUMP, true)
	launch(me, along * numbers.Along + steered * 4 * me.Pace + normal * out + UP * up)
	Style.add(me.State, me.Now, MOVES.Launch)
end

-- Over something, or onto it, by way of a place just above its edge.
local function startVault(me: Me, move: number, ledge: Probe.Ledge, toward: Vector3, speed: number, rise: number)
	local numbers = Numbers.Vault
	local high = ledge.Top.Y + numbers.Clear
	local deep = if move == MOVES.Vault then Probe.depth(ledge.Top, toward, numbers.Deepest, me.Sees) else nil
	local edge = me.Place + toward * (ledge.Distance - 0.35)
	local over = Vector3.new(edge.X, math.max(high, me.Place.Y), edge.Z)
	local finish = over + toward * (if deep then deep + 1.3 else 1.75) + UP * (if deep then -0.1 else Numbers.Feet - 0.15 - numbers.Clear)
	if deep and not Probe.isFree(over, finish, me.Sees) then
		deep = nil -- something is right behind it, so they stop on top
		finish = over + toward * 1.4 + UP * (Numbers.Feet - 0.15 - numbers.Clear)
	end
	local first = math.max(flat(over - me.Place).Magnitude / speed, (over.Y - me.Place.Y) / rise, 0.04)
	local second = (finish - over).Magnitude / speed
	local out = if move == MOVES.Vault then speed * numbers.Boost else math.max(speed * 0.8, 12 * me.Pace)
	enter(me, move, me.Place, over, finish, Vector3.new(first, second, if deep then out else -out))
	set(me.State, FRESH, true)
	Style.add(me.State, me.Now, move)
end

local function pullUp(me: Me, ledge: Probe.Ledge)
	startVault(me, MOVES.PullUp, ledge, -ledge.Normal, Numbers.PullUp.Speed * me.Pace, Numbers.PullUp.Rise * me.Pace)
end

----------------------------------------------------------------------
-- What each move does in every step
----------------------------------------------------------------------
local GOES: { [number]: (me: Me) -> () } = {}

GOES[MOVES.Vault] = function(me: Me)
	local state = me.State
	local first, second, out = state.D.X, state.D.Y, math.abs(state.D.Z)
	local way = flat(state.C - state.A).Unit
	local now = me.Now - state.At + me.Step
	local place: Vector3
	if now < first then
		local share = now / first
		local rise = math.sin(share * math.pi / 2)
		place = Vector3.new(math.lerp(state.A.X, state.B.X, share), math.lerp(state.A.Y, state.B.Y, rise), math.lerp(state.A.Z, state.B.Z, share))
	else
		place = state.B:Lerp(state.C, math.min((now - first) / second, 1))
	end
	if now >= first + second + me.Step or (place - me.Place).Magnitude > 4 then
		leave(me, way * out + UP * (if state.D.Z > 0 then 3 else 0))
		return
	end
	steerTo(me, place, way)
end
GOES[MOVES.PullUp] = GOES[MOVES.Vault]

GOES[MOVES.Climb] = function(me: Me)
	local state, input, numbers = me.State, me.Input, Numbers.Climb
	local normal = state.A
	if input.JumpNow then
		wallJump(me, normal, Vector3.zero)
		return
	end
	local ledge = Probe.ledge(me.Place, -normal, numbers.Reach, -0.6, Numbers.Hang.High, me.Sees)
	if ledge then
		pullUp(me, ledge)
		return
	end
	local wall = Probe.wall(me.Place, -normal, numbers.Reach + 0.8, me.Sees)
	local up = state.B.X - numbers.Slows * (me.Now - state.At)
	if not wall or up <= 0 or input.RollNow or input.Way:Dot(-normal) < -0.2 then
		leave(me, UP * math.max(up, 0))
		return
	end
	steer(me, normal * (numbers.Away - wall.Distance) * 10 + UP * up, -normal)
end

GOES[MOVES.Hang] = function(me: Me)
	local state, input, numbers = me.State, me.Input, Numbers.Hang
	local normal, age = state.B, me.Now - state.At
	local toward = input.Way:Dot(-normal)
	if input.RollNow or (toward < -0.6 and age > 0.25 and not input.JumpNow) then
		leave(me, normal * 5)
		return
	end
	if input.JumpNow and toward < -0.3 then
		wallJump(me, normal, Vector3.zero)
		return
	end
	if input.JumpNow or (toward > 0.6 and age > numbers.PullAfter) then
		set(state, TOOK_JUMP, input.JumpNow)
		local ledge = Probe.ledge(me.Place, -normal, 2.2, numbers.Low - 0.6, numbers.High + 0.3, me.Sees)
		if ledge then
			pullUp(me, ledge)
		else
			leave(me, UP * 20)
		end
		return
	end
	-- Hand over hand along the edge.
	local side = normal:Cross(UP)
	local along = input.Way:Dot(side)
	if math.abs(along) > 0.4 then
		local place = state.A + side * math.sign(along) * numbers.Shimmy * me.Step
		local ledge = Probe.ledge(place + side * math.sign(along) * 0.7, -normal, 2.2, numbers.Low, numbers.High + 0.3, me.Sees)
		if ledge then
			state.A = Vector3.new(place.X, ledge.Top.Y - numbers.Under, place.Z)
		end
	end
	steerTo(me, state.A, -normal, 18)
end

GOES[MOVES.WallRun] = function(me: Me)
	local state, input, numbers = me.State, me.Input, Numbers.WallRun
	local over, age = flat(state.B), me.Now - state.At
	local up = state.B.Y - numbers.Falls * age
	if input.JumpNow then
		wallJump(me, state.A, over, true)
		return
	end
	local wall = Probe.wall(me.Place, -state.A, numbers.Reach + 0.5, me.Sees)
	if not wall then -- at the top of it
		wall = Probe.wall(me.Place - UP * 1.2, -state.A, numbers.Reach + 0.5, me.Sees)
		up = math.min(up, -3)
	end
	local way = over.Unit
	local blocked = Workspace:Raycast(me.Place, way * (1.1 + over.Magnitude * 0.04), me.Sees)
	local floor = if up < 0 then Probe.floor(me.Place, Numbers.Feet, me.Sees) else nil
	if not wall or blocked or floor or age > numbers.Time or input.RollNow or input.Way:Dot(way) < -0.4 then
		touchWall(me, state.A)
		launch(me, over + UP * math.clamp(up, -6, 12))
		return
	end
	if wall.Normal:Dot(state.A) < 0.999 then -- around a bend
		local turned = way - wall.Normal * way:Dot(wall.Normal)
		if turned.Magnitude > 0.5 then
			way = turned.Unit
			state.A, state.B = wall.Normal, way * over.Magnitude + UP * state.B.Y
		end
	end
	steer(me, way * over.Magnitude + UP * up + wall.Normal * (numbers.Away - wall.Distance) * 10, way)
end

GOES[MOVES.Launch] = function(me: Me)
	local state, input, numbers = me.State, me.Input, Numbers.Launch
	local wish = input.Way * me.Humanoid.WalkSpeed
	-- From a drum they keep the speed that ends on the next roof, as long as they press forward and don't jump again.
	-- To the side they steer as always.
	local isAimed = false
	if state.C.X > me.Now - state.At and wish:Dot(state.B) > 0 then
		local jumped = me.Root:GetAttribute("AirJumpAt")
		if type(jumped) ~= "number" or jumped < state.At then
			local ahead = state.B.Unit
			wish = state.B + wish - ahead * wish:Dot(ahead)
			isAimed = true
		end
	end
	local away = wish - state.A
	local most = numbers.Control * me.Step * (if input.Way == Vector3.zero then 0.4 else 1)
	state.A += if away.Magnitude > most then away.Unit * most else away
	local age, up = me.Now - state.At, me.Speed.Y
	if state.C.Y == 1 and age < numbers.Free then
		-- A drum always throws them equally high, also when they jump on it.
		up = math.max(up, Numbers.Bounce.Power - Workspace.Gravity * age)
	elseif age > numbers.Time or (away.Magnitude < 1.5 and not isAimed) or (not me.InAir and age > numbers.Free) then
		enter(me, MOVES.None)
		return
	end
	setSpeed(me, state.A + UP * up)
end

local LOW = 3.6 -- studs below a slide or roll that still count as the floor

-- Low over the ground, for slides and rolls. False when there is no ground any more.
local function glide(me: Me, over: Vector3, height: number): boolean
	local floor = Probe.floor(me.Place, height + LOW, me.Sees)
	if not floor then
		return false
	end
	local slope = -over:Dot(floor.Normal) / math.max(floor.Normal.Y, 0.3) -- how fast the floor goes up on the way
	steer(me, over + UP * (slope + (floor.Position.Y + height - me.Place.Y) * 14), over)
	return true
end

GOES[MOVES.Slide] = function(me: Me)
	local state, input, numbers = me.State, me.Input, Numbers.Slide
	local age, speed, way = me.Now - state.At, state.A.Magnitude, state.A.Unit
	local floor = Probe.floor(me.Place, numbers.Height + LOW, me.Sees)
	if not floor then
		launch(me, state.A + UP * 2)
		return
	end
	local isLow = Probe.isLow(floor.Position, way, me.Sees)
	if input.JumpNow and not isLow then
		set(state, TOOK_JUMP, true)
		launch(me, state.A * 1.06 + UP * math.sqrt(2 * Workspace.Gravity * me.Humanoid.JumpHeight))
		Style.add(state, me.Now, 15)
		return
	end
	local isDone = age > numbers.Time or (age > numbers.LeastTime and not input.Roll) or speed <= numbers.LeastSpeed * me.Pace
	local blocked = Workspace:Raycast(me.Place, way * 1.2, me.Sees)
	local isStuck = age > 0.25 and me.Fast < 3
	if isStuck or ((isDone or blocked) and not isLow) then
		leave(me, if blocked or isStuck then Vector3.zero else state.A)
		return
	end
	if input.Way ~= Vector3.zero then -- steers a little
		way = way:Lerp(input.Way, math.min(me.Step * 2.4, 1))
		way = if way.Magnitude > 0.1 then way.Unit else state.A.Unit
	end
	speed += (way:Dot(flat(floor.Normal)) * numbers.Slope - numbers.Slows) * me.Step
	state.A = way * math.clamp(speed, numbers.LeastSpeed * me.Pace, 38)
	glide(me, if blocked then Vector3.zero else state.A, numbers.Height)
end

GOES[MOVES.Roll] = function(me: Me)
	local state, input, numbers = me.State, me.Input, Numbers.Roll
	if input.Way ~= Vector3.zero then
		local way = state.A.Unit:Lerp(input.Way, math.min(me.Step * 4, 1))
		state.A = if way.Magnitude > 0.1 then way.Unit * state.A.Magnitude else state.A
	end
	if input.JumpNow and me.Now - state.At > numbers.JumpAfter and not Probe.isLow(me.Place - UP * numbers.Height, state.A.Unit, me.Sees) then
		set(state, TOOK_JUMP, true)
		launch(me, state.A + UP * math.sqrt(2 * Workspace.Gravity * me.Humanoid.JumpHeight))
		return
	end
	if me.Now - state.At > numbers.Time or not glide(me, state.A, numbers.Height) then
		leave(me, state.A)
	end
end

GOES[MOVES.Swing] = function(me: Me)
	local state, input, numbers = me.State, me.Input, Numbers.Swing
	local heading, angle, turn = state.B, state.C.X, state.C.Y
	local pushes = input.Way:Dot(heading)
	local pump = pushes * numbers.Pump * (if pushes * turn > 0 then 1 else 0.35)
	turn += (-numbers.Gravity * math.sin(angle) + pump * math.cos(angle)) / numbers.Long * me.Step
	turn = math.clamp(turn, -numbers.MostTurn, numbers.MostTurn)
	angle += turn * me.Step
	if math.abs(angle) > numbers.Widest then
		angle, turn = math.clamp(angle, -numbers.Widest, numbers.Widest), -turn * 0.4
	end
	state.C = Vector3.new(angle, turn, 0)
	if input.RollNow then
		leave(me, Vector3.zero)
		return
	end
	if input.JumpNow then
		set(state, TOOK_JUMP, true)
		-- Far enough for the next bar at any moment, and farther at the right one: swinging up in front.
		local turned = if pushes < -0.3 then -1 else 1
		local good = if turn * turned > 0 then math.clamp(angle * turned / 0.9, 0, 1) else 0
		launch(me, heading * turned * math.lerp(numbers.LeastOut, numbers.Out, good) * me.Pace + UP * math.lerp(numbers.LeastUp, numbers.Up, good) * math.sqrt(me.Pace))
		set(state, FRESH, true)
		Style.add(state, me.Now, MOVES.Swing)
		return
	end
	steerTo(me, state.A + heading * math.sin(angle) * numbers.Long - UP * math.cos(angle) * numbers.Long, heading, 60)
end

GOES[MOVES.Zip] = function(me: Me)
	local state, input, numbers = me.State, me.Input, Numbers.Zip
	local line = state.B - state.A
	local way = line.Unit
	local speed = math.min(state.C.X + numbers.Gain * me.Step, numbers.Speed)
	local gone = (me.Place + UP * numbers.Under - state.A):Dot(way) + speed * me.Step
	state.C = Vector3.new(speed, 0, 0)
	if input.JumpNow or input.RollNow or gone > line.Magnitude - numbers.End then
		set(state, TOOK_JUMP, input.JumpNow)
		launch(me, flat(way) * speed * 0.92 + UP * (if input.JumpNow then numbers.Up elseif input.RollNow then 0 else 16))
		set(state, FRESH, true)
		Style.add(state, me.Now, MOVES.Zip)
		return
	end
	steerTo(me, state.A + way * gone - UP * numbers.Under, flat(way), 60)
end

-- Whether they pressed the right key (true), another one (false), or nothing.
local function getAnswer(input: Input, wanted: number): boolean?
	local pressed = { input.JumpNow, input.DashNow, input.TrickNow, input.RollNow }
	if input.QuickNow or pressed[wanted] then
		return true
	end
	return if table.find(pressed, true) then false else nil
end

-- The places that lightning goes by: from the player to every seal, and to the roof.
local function getBoltPath(from: Vector3, chain: Probe.Chain): { Vector3 }
	local path = table.clone(chain.Spots)
	table.insert(path, 1, from)
	table.insert(path, chain.Exit)
	return path
end

-- Where it is when this share of the time is over.
local function getBolt(path: { Vector3 }, share: number): Vector3
	local along = math.clamp(share, 0, 1) * (#path - 1)
	local leg = math.min(math.floor(along) + 1, #path - 1)
	local part = along - leg + 1
	local arc = if leg == #path - 1 then Numbers.Seals.LastArc * 4 * part * (1 - part) else 0
	return path[leg]:Lerp(path[leg + 1], part) + UP * arc
end

-- Stands still and charges up, with one key after the other.
GOES[MOVES.Seals] = function(me: Me)
	local state, numbers = me.State, Numbers.Seals
	local number, wanted = state.C.X, state.C.Y
	local seconds, age = state.D.X, me.Now - state.At
	local chain = Probe.chainWith(state.B)
	if not chain then
		leave(me, Vector3.zero) -- the course has just changed
		return
	end
	local count = #chain.Spots
	local answer = if age < numbers.Deaf then nil else getAnswer(me.Input, wanted)
	if answer then
		local isPerfect = number == count and age <= seconds * numbers.Perfect
		state.Quick = Vector3.new(me.Now, if isPerfect then RESULTS.Perfect else RESULTS.Good, state.Quick.Z)
		Style.add(state, me.Now, 11)
		if number == count then
			enter(me, MOVES.Bolt, me.Place, chain.Spots[1], Vector3.new(if isPerfect then 1 else 0, 0, 0), Vector3.new(numbers.Leg * (count + 1), 0, 0))
			GOES[MOVES.Bolt](me)
			return
		end
		local keys = Seals.getKeys(me.Player, state.Quick.Z, count, chain.Kinds)
		state.C = Vector3.new(number + 1, keys[number + 1], 0)
	elseif answer == false or age > seconds then
		local isOnRoof = state.D.Y == 1
		state.Quick = Vector3.new(me.Now, RESULTS.Missed, state.Quick.Z + 1) -- so they get other keys next time
		Style.fail(state)
		state.Wall = Vector3.zero
		if isOnRoof then
			-- Thrown back, away from the edge. They can try again, but it costs time.
			local back = -chain.Way * numbers.Shock
			leave(me, back + UP * numbers.Hop)
			enter(me, MOVES.Stumble, Vector3.new(numbers.Stumble, 0, 0), back)
		else
			-- They fall. A double jump, or the walls beside them, can still save them.
			leave(me, chain.Way * 7 - UP * 6)
			set(state, FRESH, true)
			set(state, MISSED, true)
		end
		return
	end
	steerTo(me, state.A, chain.Way, 30)
end

GOES[MOVES.Bolt] = function(me: Me)
	local state, numbers = me.State, Numbers.Seals
	local seconds, age = state.D.X, me.Now - state.At
	local chain = Probe.chainWith(state.B)
	if not chain then
		leave(me, Vector3.zero)
		return
	end
	if age >= seconds then
		local isPerfect = state.C.X == 1
		leave(me, chain.Way * numbers.Out * me.Pace - UP * 4)
		set(state, FRESH, true)
		state.Quick += Vector3.new(0, 0, 1)
		Style.add(state, me.Now, if isPerfect then 17 else 16)
		return
	end
	steerTo(me, getBolt(getBoltPath(state.A, chain), (age + me.Step) / seconds), chain.Way, 260)
end

-- How much of a big leap is behind someone when this share of its time is over. Both go from 0 to 1. Slow makes the
-- middle take longer, like in a film.
function group.getSoarWay(share: number, slow: number): number
	return share + slow * math.sin(share * 2 * math.pi) / (2 * math.pi)
end

-- Where they are then.
function group.getSoar(from: Vector3, to: Vector3, high: number, slow: number, share: number): Vector3
	local way = group.getSoarWay(share, slow)
	return from:Lerp(to, way) + UP * high * 4 * way * (1 - way)
end

GOES[MOVES.Soar] = function(me: Me)
	local state, numbers = me.State, Numbers.Soar
	local high, wanted, result, seconds, slow = state.C.X, state.C.Y, state.C.Z, state.D.X, state.D.Y
	local left = seconds - (me.Now - state.At)
	local way = flat(state.B - state.A).Unit
	if result == 0 and left <= numbers.Early then
		local answer = getAnswer(me.Input, wanted)
		if answer then
			result = if left <= numbers.Perfect then RESULTS.Perfect else RESULTS.Good
		elseif answer == false or left <= 0 then
			result = RESULTS.Missed
		end
		if result ~= 0 then
			state.C = Vector3.new(high, wanted, result)
			state.Quick = Vector3.new(me.Now, result, state.Quick.Z)
		end
	end
	if left > 0 then
		steerTo(me, group.getSoar(state.A, state.B, high, slow, math.clamp(1 - (left - me.Step) / seconds, 0, 1)), way)
		return
	end
	state.Quick += Vector3.new(0, 0, 1) -- so the next one asks for another key
	-- Every route goes over the gorges, so a missed key costs nothing but the bonus.
	enter(me, MOVES.HeroLand, way * Numbers.HeroLand.From * me.Pace, Vector3.new(result, if slow == 0 then 1 else 0, 0))
	if result ~= RESULTS.Missed then
		Style.add(state, me.Now, if result == RESULTS.Perfect then 30 else 29)
	end
	state.Air = Vector3.zero
end

-- Skids on one knee, almost stops, and gets up running. Without the film they just run on.
GOES[MOVES.HeroLand] = function(me: Me)
	local state, numbers = me.State, Numbers.HeroLand
	local age, first, isPlain = me.Now - state.At, state.A.Magnitude, state.B.Y == 1
	local slow, out = numbers.Low * me.Pace, numbers.Out * me.Pace
	local speed = if isPlain
		then first
		elseif age < numbers.Skid then math.lerp(first, slow, age / numbers.Skid)
		else math.lerp(slow, out, math.min((age - numbers.Skid) / (numbers.Time - numbers.Skid), 1))
	local velocity = state.A.Unit * speed
	if age > (if isPlain then numbers.Plain else numbers.Time) or not glide(me, velocity, Numbers.Feet) then
		leave(me, velocity)
	end
end

GOES[MOVES.Stumble] = function(me: Me)
	local state = me.State
	local age = me.Now - state.At
	if age > state.A.X then
		enter(me, MOVES.None)
		return
	elseif state.B ~= Vector3.zero and age < Numbers.Seals.ShockTime then
		setSpeed(me, state.B + UP * me.Speed.Y) -- the seals threw them back
		return
	end
	if not me.InAir then
		local slow = me.Humanoid.WalkSpeed * Numbers.Landing.StumbleSpeed
		if me.Fast > slow then
			setSpeed(me, me.Over.Unit * slow + UP * math.min(me.Speed.Y, 0))
		end
	end
end

GOES[MOVES.Bail] = function(me: Me)
	local state = me.State
	state.A *= math.exp(-me.Step * 2.6)
	if me.Now - state.At > Numbers.Landing.Bail then
		leave(me, Vector3.zero)
	elseif not glide(me, state.A, Numbers.Roll.Height) then
		setSpeed(me, state.A + UP * me.Speed.Y)
	end
end

----------------------------------------------------------------------
-- Starting a move
----------------------------------------------------------------------
-- Where the player wants to go, or goes.
local function getToward(me: Me): Vector3?
	if me.Input.Way ~= Vector3.zero then
		return me.Input.Way
	end
	return if me.Fast > 5 then me.Over.Unit else nil
end

local function tryLedge(me: Me, toward: Vector3): boolean
	local numbers, input = Numbers.Vault, me.Input
	local closing = math.max(me.Over:Dot(toward), 0)
	local reach = 1 + closing * numbers.Lead
	local isPushing = input.Way ~= Vector3.zero
	if not me.InAir and not isPushing then
		return false
	end
	local isSlow = not me.InAir and closing < (if input.Free then 3 else numbers.FromSpeed * me.Pace)
	local ledge = Probe.ledge(me.Place, toward, if isSlow then numbers.Touch else reach, numbers.Low, Numbers.Hang.High, me.Sees)
	if not ledge or toward:Dot(-ledge.Normal) < (if isSlow then 0.8 else 0.5) then
		return false
	end
	local high = ledge.Top.Y - me.Place.Y
	if isSlow and high > numbers.High then
		return false
	end
	if high <= numbers.High then
		if me.InAir and me.Speed.Y > 0 and me.Speed.Y ^ 2 / (2 * Workspace.Gravity) > high + Numbers.Feet + 0.6 then
			return false -- this jump clears it anyway
		end
		startVault(me, MOVES.Vault, ledge, toward, math.max(closing, numbers.Speed * me.Pace), numbers.Rise)
		return true
	end
	if not me.InAir then
		if closing >= 9 * me.Pace then
			pullUp(me, ledge)
			return true
		end
		return false
	end
	if ledge.Distance > 1.9 or me.Speed.Y > 22 then
		return false
	end
	if isPushing then
		pullUp(me, ledge)
	else
		local away = me.Place + toward * (ledge.Distance - Numbers.Climb.Away)
		enter(me, MOVES.Hang, Vector3.new(away.X, ledge.Top.Y - Numbers.Hang.Under, away.Z), ledge.Normal)
		set(me.State, FRESH, true)
	end
	return true
end

local function tryWallRun(me: Me): boolean
	local numbers = Numbers.WallRun
	if me.Fast < numbers.FromSpeed * me.Pace or me.Now - me.State.Air.X < numbers.After then
		return false
	end
	-- Just above a roof they land on it. A wall beside it would carry them past it.
	if me.Speed.Y < 0 and Probe.floor(me.Place, Numbers.Feet + numbers.Clear - me.Speed.Y * numbers.Soon, me.Sees) then
		return false
	end
	local way = me.Over.Unit
	local right = way:Cross(UP)
	for _, look in { right, -right, (way + right).Unit, (way - right).Unit } do
		local wall = Probe.wall(me.Place, look, numbers.Reach * 1.35, me.Sees)
		if wall and wall.Distance < numbers.Reach and me.Over:Dot(wall.Normal) < 4 and not isLastWall(me, wall.Normal) then
			local along = way - wall.Normal * way:Dot(wall.Normal)
			local steers = me.Input.Way
			if along.Magnitude > numbers.Facing and (steers == Vector3.zero or steers:Dot(wall.Normal) < 0.5) then
				local speed = math.clamp(math.max(me.Fast, numbers.Speed * me.Pace), 0, numbers.MostSpeed)
				local up = math.clamp(me.Speed.Y, numbers.Up * 0.6, numbers.Up * 1.5)
				enter(me, MOVES.WallRun, wall.Normal, along.Unit * speed + UP * up)
				touchWall(me, wall.Normal)
				Style.add(me.State, me.Now, MOVES.WallRun)
				return true
			end
		end
	end
	return false
end

local function tryClimb(me: Me): boolean
	local numbers, way = Numbers.Climb, me.Input.Way
	if way == Vector3.zero or (not me.InAir and not me.Input.Free) then
		return false
	end
	local wall = Probe.wall(me.Place, way, numbers.Reach + math.max(me.Over:Dot(way), 0) * 0.03, me.Sees)
	if not wall or way:Dot(-wall.Normal) < numbers.Facing or isLastWall(me, wall.Normal) then
		return false
	end
	local up = if me.InAir then math.clamp(me.Speed.Y, numbers.LeastSpeed, numbers.Speed) else numbers.Speed
	enter(me, MOVES.Climb, wall.Normal, Vector3.new(up * math.sqrt(me.Pace), 0, 0))
	touchWall(me, wall.Normal)
	Style.add(me.State, me.Now, MOVES.Climb)
	return true
end

-- A fast player with a high jump would fly over the next bar and miss it. So their way gets flatter, until it ends at
-- the bar. It never makes a jump higher.
local function aimAtBar(me: Me)
	local numbers = Numbers.Swing
	local aim = numbers.Aim
	if me.Fast < 8 then
		return
	end
	local point, ahead = Probe.barAhead(me.Place, me.Over.Unit, aim.Far, 1.5)
	if not point then
		return
	end
	local seconds = math.max(ahead - aim.Catch, 0.4) / me.Fast
	local rise = point.Y - numbers.Long - me.Place.Y
	local over = me.Speed.Y * seconds - Workspace.Gravity * seconds * seconds / 2 - rise
	if over < aim.Over then
		return
	end
	local jumped = me.Root:GetAttribute("AirJumpAt")
	if over > aim.Meant and type(jumped) == "number" and jumped > me.State.Air.X then
		return
	end
	local wanted = rise / seconds + Workspace.Gravity * seconds / 2
	setSpeed(me, me.Over + UP * math.max(wanted, me.Speed.Y - aim.Press * me.Step))
end

local function tryBar(me: Me): boolean
	local numbers = Numbers.Swing
	local line, point = Probe.bar(me.Place + UP * numbers.Hands, numbers.Reach)
	if not line and me.Speed.Y < numbers.Falling then
		-- Fast runners come down from above the bar. They catch it when it passes any part of their body.
		for _, up in numbers.Body do
			line, point = Probe.bar(me.Place + UP * up, numbers.Reach)
			if line then
				break
			end
		end
	end
	if not line or not point or me.Now - me.State.Air.X < 0.08 then
		return false
	end
	local along = flat(line.To - line.From).Unit
	local heading = along:Cross(UP)
	local toward = getToward(me) or me.Root.CFrame.LookVector
	if toward:Dot(heading) < 0 then
		heading = -heading
	end
	if math.abs(toward:Dot(heading)) < 0.35 then
		return false
	end
	local away: Vector3 = me.Place - (point :: Vector3)
	local angle = math.clamp(math.atan2(away:Dot(heading), -away.Y), -1.2, 1.2)
	local turn = math.max((me.Speed:Dot(heading) * math.cos(angle) + me.Speed.Y * math.sin(angle)) / numbers.Long, numbers.LeastTurn)
	enter(me, MOVES.Swing, point, heading, Vector3.new(angle, math.min(turn, numbers.MostTurn), 0))
	set(me.State, FRESH, true)
	return true
end

local function tryZip(me: Me): boolean
	local numbers = Numbers.Zip
	local hands = me.Place + UP * numbers.Under
	local line, point = Probe.zip(hands, numbers.Reach)
	if not line or not point then
		return false
	end
	-- Down the line, or to where they look on a level one.
	local from, to = line.From, line.To
	local toward = getToward(me) or me.Root.CFrame.LookVector
	if to.Y - from.Y > 2 or (math.abs(to.Y - from.Y) <= 2 and (to - from):Dot(toward) < 0) then
		from, to = to, from
	end
	if (to - point).Magnitude < 8 or (to - from).Unit:Dot(toward) < 0.2 then
		return false
	end
	enter(me, MOVES.Zip, from, to, Vector3.new(math.max(me.Fast, numbers.Least), 0, 0))
	set(me.State, FRESH, true)
	return true
end

local function trySeals(me: Me, toward: Vector3): boolean
	local numbers = Numbers.Seals
	local chain = nil
	if not me.InAir then
		chain = Probe.chainBefore(me.Place, numbers.Before, numbers.Side)
	elseif not has(me.State, MISSED) then
		chain = Probe.chainAhead(me.Place, numbers.Reach)
	end
	if not chain or toward:Dot(chain.Way) < (if me.InAir then numbers.Toward else numbers.Heading) then
		return false
	end
	local count = #chain.Spots
	local key = Seals.getKeys(me.Player, me.State.Quick.Z, count, chain.Kinds)[1]
	local skid = if me.InAir then 0 else math.min(me.Fast * 0.05, numbers.Skid)
	local seconds = numbers.First + numbers.Each * chain.Seconds * count
	enter(me, MOVES.Seals, me.Place + chain.Way * skid, chain.Spots[1], Vector3.new(1, key, 0), Vector3.new(seconds, if me.InAir then 0 else 1, 0))
	me.State.Trick = Vector3.zero
	return true
end

-- Whoever runs through a gate flies over the gorge, also without the parkour key: there is no other way across.
local function trySoar(me: Me): boolean
	local numbers = Numbers.Soar
	if me.Fast < numbers.FromSpeed then
		return false
	end
	local gate = Probe.gate(me.Place, numbers.Before, numbers.After, numbers.Low, numbers.High)
	if not gate or me.Over:Dot(gate.Way) < me.Fast * 0.4 then
		return false
	end
	local key = Seals.getKeys(me.Player, me.State.Quick.Z, 1, gate.Kinds)[1]
	local plain = if me.Input.Plain then numbers.Plain else nil
	local high, seconds = gate.High * (if plain then plain.High else 1), gate.Seconds * (if plain then plain.Time else 1)
	enter(me, MOVES.Soar, me.Place, gate.To, Vector3.new(high, key, 0), Vector3.new(seconds, if plain then 0 else numbers.Slow, 0))
	me.State.Trick, me.State.Wall = Vector3.zero, Vector3.zero
	return true
end

-- Kicks a shuriken away. The key has to come just before it hits, and then the kick waits for it.
local function tryParry(me: Me)
	if not Shurikens.getMiddle(me.Player) then
		return -- the beams of World 2 use the same attributes, and nobody can kick those away
	end
	local state, input, numbers = me.State, me.Input, Numbers.Parry
	local left = Parry.getTime(me.Player, me.Root, me.Now)
	if not left or left > numbers.Early then
		return
	end
	local isKicking = state.Quick.Y > RESULTS.Parry and me.Now - state.Quick.X < numbers.Early + 0.05
	if not isKicking and (input.TrickNow or input.QuickNow) then
		isKicking = true
		input.TrickNow, input.QuickNow = false, false
		state.Quick = Vector3.new(me.Now, RESULTS.Parry + (if left <= numbers.Perfect then RESULTS.Perfect else RESULTS.Good), state.Quick.Z)
	end
	if isKicking and left <= numbers.Hits then
		Parry.block(me.Root)
		Style.add(state, me.Now, if state.Quick.Y == RESULTS.Parry + RESULTS.Perfect then 19 else 18)
	end
end

-- A jump off any wall that is close enough, before it counts as a double jump.
local function tryWallJump(me: Me): boolean
	local ahead = getToward(me) or me.Root.CFrame.LookVector
	local right = ahead:Cross(UP)
	for _, look in { ahead, right, -right, -ahead } do
		local wall = Probe.wall(me.Place, look, Numbers.WallJump.Reach, me.Sees)
		if wall and not isLastWall(me, wall.Normal) then
			wallJump(me, wall.Normal, me.Over)
			return true
		end
	end
	return false
end

local function startSlide(me: Me)
	local numbers = Numbers.Slide
	local way = if me.Fast > 1 then me.Over.Unit else me.Root.CFrame.LookVector
	enter(me, MOVES.Slide, flat(way).Unit * math.max(me.Fast * 1.08, numbers.Speed * me.Pace))
	Style.add(me.State, me.Now, MOVES.Slide)
end

local function startTrick(me: Me)
	local state, way = me.State, me.Input.Way
	local over = if me.Fast > 3 then me.Over.Unit else flat(me.Root.CFrame.LookVector).Unit
	local ahead, side = way:Dot(over), way:Dot(over:Cross(UP))
	local id, mirrored = 4, 1
	if way ~= Vector3.zero then
		if math.abs(side) > math.abs(ahead) then
			id, mirrored = 3, if side > 0 then 1 else -1
		else
			id = if ahead > 0 then 1 else 2
		end
	end
	local count = state.Trick.Z + 1
	state.Trick = Vector3.new((if count > 1 then id + 4 else id) * mirrored, me.Now, count)
	setSpeed(me, me.Speed + UP * Numbers.TrickLift)
end

group.TrickTimes = { 0.5, 0.52, 0.5, 0.46, 0.62, 0.64, 0.62, 0.56 } -- seconds, by the number of the trick

-- How much of a trick is done, from 0 to 1, or nil without one.
local function getTrick(trick: Vector3, now: number): number?
	local id = math.abs(trick.X)
	return if id > 0 then math.min((now - trick.Y) / group.TrickTimes[id], 1) else nil
end

----------------------------------------------------------------------
-- Landing
----------------------------------------------------------------------
local function stumble(me: Me, time: number)
	enter(me, MOVES.Stumble, Vector3.new(time, 0, 0))
	Style.fail(me.State)
end

-- A pad throws up whoever lands on it or runs over it.
-- Gravity Surge takes a part of the gravity away while players are in the air: see simulateEvent in PlayerMovement.
local function getGravity(): number
	local name = Workspace:GetAttribute("ActiveEvent")
	for _, event in Config.Events.List :: { any } do
		if event.Name == name and event.Lift then
			return Workspace.Gravity * (1 - event.Lift)
		end
	end
	return Workspace.Gravity
end

-- The speed over the ground that ends on the next roof or drum ahead, and how many seconds that takes. Without it, fast
-- players would fly over a short roof, and slow ones would fall in front of it. 0 seconds if there is none.
local function aimFromPad(me: Me, top: Vector3): (Vector3, number)
	local numbers = Numbers.Bounce
	local over = me.Over * 1.1
	local way = if me.Fast > 4 then me.Over.Unit elseif me.Input.Way ~= Vector3.zero then me.Input.Way.Unit else nil
	if not way then
		return over, 0
	end
	local first, last, high: number? = 0, 0, nil
	local hasGap = false -- the roof that the drum stands on doesn't count
	for ahead = 1, numbers.Far do
		local hit = Workspace:Raycast(top + way * ahead + UP * numbers.Above, UP * -(numbers.Above + numbers.Below), me.Sees)
		if high then
			if not hit or math.abs(hit.Position.Y - high) > 1 then
				break
			end
			last = ahead
		elseif not hit or math.abs(hit.Position.Y - top.Y) > 1 then
			hasGap = true
		end
		if not high and hasGap and hit and hit.Normal.Y > 0.7 then
			first, last, high = ahead, ahead, hit.Position.Y
		end
	end
	local gravity = getGravity()
	local inside = if high then numbers.Power ^ 2 - 2 * gravity * (high - top.Y) else 0
	if inside <= 0 then
		return over, 0
	end
	local seconds = (numbers.Power + math.sqrt(inside)) / gravity
	local near = first + numbers.Inside
	return way * (math.clamp(over.Magnitude * seconds, near, math.max(last - numbers.Inside, near)) / seconds), seconds
end

local function tryPad(me: Me): boolean
	if not Probe.hasPads() or (me.State.Move == MOVES.Launch and me.Now - me.State.At < 0.25) then
		return false
	end
	local floor = Probe.floor(me.Place, Numbers.Feet + 1.2, me.Sees)
	if not floor or not CollectionService:HasTag(floor.Instance, "Bounce") then
		return false
	end
	local over, seconds = aimFromPad(me, floor.Position)
	leave(me, over + UP * Numbers.Bounce.Power)
	enter(me, MOVES.Launch, over, over, Vector3.new(seconds, 1, 0))
	Style.add(me.State, me.Now, 14)
	return true
end

local function land(me: Me, drop: number)
	local state, numbers = me.State, Numbers.Landing
	local done = getTrick(state.Trick, me.Now)
	if done and done < Numbers.TrickDone then
		stumble(me, Numbers.TrickSlip)
		return
	elseif done then
		Style.add(state, me.Now, 20 + math.abs(state.Trick.X))
	end
	local early = me.Now - state.Air.Z
	local rolls = state.Air.Z > 0 and early <= Numbers.Roll.Early
	if rolls and drop >= Numbers.Roll.FromDrop then
		local way = if me.Fast > 2 then me.Over.Unit else flat(me.Root.CFrame.LookVector).Unit
		enter(me, MOVES.Roll, way * math.max(me.Fast, Numbers.Roll.Speed * me.Pace))
		Style.add(state, me.Now, if early <= Numbers.Roll.Perfect then 13 else MOVES.Roll)
	elseif PowerState.isSoft(me.Humanoid) then
		return -- an ability carried them, so they land well from any height
	elseif drop >= numbers.BailDrop then
		enter(me, MOVES.Bail, if me.Fast > 1 then me.Over.Unit * math.min(me.Fast, 18) else me.Root.CFrame.LookVector * 4)
		Style.fail(state)
	elseif drop >= numbers.HardDrop then
		stumble(me, numbers.Stumble)
	elseif rolls and me.Fast >= Numbers.Slide.FromSpeed * me.Pace then
		startSlide(me)
	end
end

----------------------------------------------------------------------
-- One step
----------------------------------------------------------------------
-- When the player left the ground, how high they got, and what holding jump does.
local function watchAir(me: Me)
	local state, input = me.State, me.Input
	local air = state.Air
	if input.RollNow then
		air = Vector3.new(air.X, air.Y, me.Now)
	end
	if not me.InAir then
		local drop = if air.X > 0 then math.max(air.Y, me.Place.Y) - me.Place.Y else 0
		local wasInAir = air.X > 0 and me.Now - air.X > 0.05
		state.Air = Vector3.new(0, me.Place.Y, air.Z)
		if tryPad(me) then
			state.Trick = Vector3.zero
		elseif wasInAir then
			land(me, drop)
			state.Air = Vector3.new(state.Air.X, state.Air.Y, 0)
		end
		if not me.InAir and state.Move ~= MOVES.Launch then
			state.Wall, state.Trick = Vector3.zero, Vector3.zero
			set(state, MISSED, false)
		end
		return
	end
	if air.X == 0 then
		air = Vector3.new(me.Now, me.Place.Y, air.Z)
		set(state, STEPPED_OFF, me.Speed.Y < 10)
		set(state, HIGHER, me.Speed.Y > 25 and input.Jump)
	end
	state.Air = Vector3.new(air.X, math.max(air.Y, me.Place.Y), air.Z)

	if has(state, HIGHER) then
		if input.Jump and me.Speed.Y > 0 and me.Now - air.X < Numbers.JumpHold.Time then
			setSpeed(me, me.Speed + UP * Workspace.Gravity * Numbers.JumpHold.Lift * me.Step)
		else
			set(state, HIGHER, false)
		end
	end
	local done = getTrick(state.Trick, me.Now)
	if done and done >= 1 then
		Style.add(state, me.Now, 20 + math.abs(state.Trick.X))
		state.Trick = Vector3.new(0, state.Trick.Y, state.Trick.Z)
	end
end

local function start(me: Me)
	if trySoar(me) then
		return
	end
	local state, input = me.State, me.Input
	local wants = input.Free or input.Auto
	local toward = getToward(me)
	if not me.InAir then
		if input.RollNow and me.Fast >= Numbers.Slide.FromSpeed * me.Pace then
			startSlide(me)
		elseif input.TrickNow and me.Fast > 5 then
			setSpeed(me, me.Over + UP * math.sqrt(2 * Workspace.Gravity * me.Humanoid.JumpHeight))
			me.Humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
			startTrick(me)
		elseif wants and toward and not trySeals(me, toward) and not tryLedge(me, toward) then
			tryClimb(me)
		end
		return
	end

	local tricks = getTrick(state.Trick, me.Now)
	if input.JumpNow then
		if has(state, STEPPED_OFF) and me.Now - state.Air.X < Numbers.Coyote then
			set(state, STEPPED_OFF, false)
			set(state, TOOK_JUMP, true)
			setSpeed(me, me.Over + UP * math.sqrt(2 * Workspace.Gravity * me.Humanoid.JumpHeight))
			set(state, HIGHER, true)
			return
		elseif tryWallJump(me) then
			return
		end
	end
	if input.TrickNow and not tricks then
		startTrick(me)
		return
	end
	if not wants or tricks then
		return
	end
	if toward and trySeals(me, toward) then
		return
	end
	if tryBar(me) or tryZip(me) then
		return
	end
	aimAtBar(me)
	if toward and tryLedge(me, toward) then
		return
	end
	if tryWallRun(me) then
		return
	end
	if me.Speed.Y > -30 then
		tryClimb(me)
	end
end

-- Another script holds the player: they slipped, fell into a trap, were hit, or a toad has them.
local function isHeldElsewhere(humanoid: Humanoid, root: BasePart, now: number): boolean
	if GiantBeams.getHit(humanoid) > 0 or Toad.getCaught(humanoid) > 0 then
		return true
	end
	local push, trip = root:GetAttribute("ShurikenPush"), root:GetAttribute("TripAt")
	if type(push) == "number" and now < push then
		return true
	end
	return type(trip) == "number" and (trip < 0 or (trip > 0 and now < trip + 1.1))
end

-- Whether this place belongs to the player's own Ninja Village.
local AROUND, BEHIND = VillageSize.Wall + 6, 110 -- studs around the course, and behind its start, where the house is
local function isInVillage(player: Player, place: Vector3): boolean
	local middle = Shurikens.getMiddle(player)
	if not middle or math.abs(place.X - middle) > AROUND then
		return false
	end
	local along = VillageData.Start.Z - place.Z
	return along > -BEHIND and along < VillageSize.Finish.Along + AROUND
end

-- The same for the bone desert, which has the length and the walls that Crisp1237 gave it.
local DUNE_AROUND = 54
local function isInDunes(player: Player, place: Vector3): boolean
	local middle = GiantBeams.getCourse(player)
	if not middle or math.abs(place.X - middle) > DUNE_AROUND then
		return false
	end
	local along = DuneData.Start.Z - place.Z
	return along > -BEHIND and along < DuneData.Finish.Along + DUNE_AROUND
end

local function isOnCourse(player: Player, place: Vector3): boolean
	return isInVillage(player, place) or isInDunes(player, place)
end

-- Whether something moved the player far away from the bar or line that they hold. Without this, it would pull them
-- back to it from anywhere.
local TORN = 14 -- studs
local function isTornAway(me: Me): boolean
	local state = me.State
	if state.Move == MOVES.Swing then
		return (me.Place - state.A).Magnitude > TORN
	elseif state.Move == MOVES.Zip then
		local line, offset = state.B - state.A, me.Place - state.A
		local gone = math.clamp(offset:Dot(line.Unit), 0, line.Magnitude)
		return (offset - line.Unit * gone).Magnitude > TORN
	end
	return false
end

function group.SimulatePlayer(player: Player, humanoid: Humanoid, root: BasePart, deltaTime: number)
	if not isOnCourse(player, root.Position) then
		if State.clear(humanoid) then
			humanoid.EvaluateStateMachine = true
		end
		return
	end
	local state, now = State.read(humanoid), time()
	local input = readInput(player, humanoid, state)
	local speed = root.AssemblyLinearVelocity
	local over = flat(speed)
	local isOwn = OWN[state.Move] == true
	local factor = Style.getSpeed(state.Flow, now)
	local me: Me = {
		Player = player,
		Humanoid = humanoid,
		Root = root,
		State = state,
		Input = input,
		Now = now,
		Step = deltaTime,
		Sees = Probe.getParams(root),
		Place = root.Position,
		Speed = speed,
		Over = over,
		Fast = over.Magnitude,
		Pace = math.clamp((humanoid.WalkSpeed / factor / 16) ^ Numbers.PacePower, Numbers.PaceLeast, Numbers.PaceMost),
		InAir = isOwn or humanoid.FloorMaterial == Enum.Material.Air,
	}

	if humanoid.Health <= 0 or humanoid.Sit or root.Anchored or PowerState.isHeld(humanoid) or isHeldElsewhere(humanoid, root, now) then
		if state.Move ~= MOVES.None then
			enter(me, MOVES.None)
		end
		state.Trick, state.Air = Vector3.zero, Vector3.zero
	else
		if not QUIET[state.Move] then
			tryParry(me)
			input.RollNow = input.RollNow or (input.QuickNow and me.InAir) -- the prompt for a landing
		end
		if isOwn then
			state.Air = Vector3.new(now, me.Place.Y, if input.RollNow then now else state.Air.Z)
		else
			watchAir(me)
		end
		if isTornAway(me) then
			leave(me, me.Speed)
		end
		local goes = GOES[state.Move]
		if goes then
			goes(me)
		end
		if state.Move == MOVES.None or (state.Move == MOVES.Launch and now - state.At > 0.12) then
			start(me)
		end
	end
	Style.step(state, now, deltaTime, me.Fast, input.DashNow and not QUIET[state.Move])
	State.write(humanoid, state)
end

----------------------------------------------------------------------
-- For the other groups, and for scripts that show things
----------------------------------------------------------------------
-- Whether these moves work where the player is now.
function group.isAllowed(player: Player): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and root:IsA("BasePart") and isOnCourse(player, root.Position)
end

-- Whether something else holds the player, such as a toad. Then no ability works.
function group.isHeld(humanoid: Humanoid, root: BasePart): boolean
	return isHeldElsewhere(humanoid, root, time())
end

-- Ends whatever the player is doing. Call this on the server after moving a player somewhere else, such as home, or
-- the move goes on there: a bar pulls them back, and a fall leaves them on the floor. Points and flow stay.
function group.reset(humanoid: Humanoid)
	local wasOwn = group.isBusy(humanoid)
	PowerState.stop(humanoid)
	if humanoid:GetAttribute("PkMove") == nil then -- not on a course with these moves
		if wasOwn then
			humanoid.EvaluateStateMachine = true
		end
		return
	end
	humanoid:SetAttribute("PkMove", MOVES.None)
	humanoid:SetAttribute("PkAt", 0)
	for _, name in { "PkA", "PkB", "PkC", "PkD", "PkAir", "PkWall", "PkTrick" } do
		humanoid:SetAttribute(name, Vector3.zero)
	end
	humanoid.EvaluateStateMachine = true
	if wasOwn and humanoid.Health > 0 then
		humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
	end
end

-- Whether a move steers the player, so a dash has to wait.
function group.isBusy(humanoid: Humanoid): boolean
	if PowerState.isHeld(humanoid) then
		return true -- an ability of Simulation/Powers does
	end
	local move = humanoid:GetAttribute("PkMove")
	return type(move) == "number" and move ~= MOVES.None and move ~= MOVES.Launch
end

-- Whether this press of the jump key was used here, so it is no double jump.
function group.tookJump(humanoid: Humanoid): boolean
	local keys = humanoid:GetAttribute("PkKeys")
	return group.isBusy(humanoid) or (type(keys) == "number" and bit32.btest(keys, TOOK_JUMP))
end

-- Whether a wall, bar or line has just given the double jump back.
function group.isFresh(humanoid: Humanoid): boolean
	local keys = humanoid:GetAttribute("PkKeys")
	return type(keys) == "number" and bit32.btest(keys, FRESH)
end

-- How much faster flow makes this player walk. PlayerMovement uses it.
function group.getSpeed(humanoid: Humanoid): number
	local flow = humanoid:GetAttribute("PkFlow")
	return if typeof(flow) == "Vector3" then Style.getSpeed(flow, time()) else 1
end

-- From 0 to 100.
function group.getFlow(humanoid: Humanoid): number
	local flow = humanoid:GetAttribute("PkFlow")
	return if typeof(flow) == "Vector3" then flow.X else 0
end

-- The rank for this many points, from 1 to the number of ranks.
function group.getRank(points: number): number
	for rank = #Numbers.Ranks, 2, -1 do
		if points >= Numbers.Ranks[rank].Points then
			return rank
		end
	end
	return 1
end

-- All the points so far. The ones of a combo that goes on count too.
function group.getPoints(humanoid: Humanoid): number
	local score, combo = humanoid:GetAttribute("PkScore"), humanoid:GetAttribute("PkCombo")
	return (if type(score) == "number" then score else 0) + (if typeof(combo) == "Vector3" then combo.Z else 0)
end

-- For Client/QuickPrompts. The chain of seals that is this close and ahead, and the keys it will ask for.
function group.getSeals(player: Player, humanoid: Humanoid, place: Vector3, reach: number): (Probe.Chain?, { number })
	local quick = humanoid:GetAttribute("PkQuick")
	local move, at = humanoid:GetAttribute("PkMove"), humanoid:GetAttribute("PkB")
	local chain = if (move == MOVES.Seals or move == MOVES.Bolt) and typeof(at) == "Vector3" then Probe.chainWith(at) else Probe.chainAhead(place, reach)
	if not chain then
		return nil, {}
	end
	return chain, Seals.getKeys(player, if typeof(quick) == "Vector3" then quick.Z else 0, #chain.Spots, chain.Kinds)
end
-- The way of someone who shoots through the seals, or is about to: from where they are, by every seal, to the roof.
function group.getBoltPath(humanoid: Humanoid): { Vector3 }?
	local from, at = humanoid:GetAttribute("PkA"), humanoid:GetAttribute("PkB")
	local chain = if typeof(at) == "Vector3" then Probe.chainWith(at) else nil
	return if chain and typeof(from) == "Vector3" then getBoltPath(from, chain) else nil
end
-- Seconds until a shuriken comes that the player can kick away.
group.getShuriken = Parry.getTime
group.Keys = Seals.KEYS
group.Numbers = Numbers

group.Ranks = Numbers.Ranks
group.look = State.read
group.Rewards = Style.Rewards
group.getMultiplier = Style.getMultiplier

return group
