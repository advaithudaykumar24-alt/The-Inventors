--!strict
-- The rooftops of worlds 2 to 5, as plain numbers: where every roof, wall, bar and line stands. Pieces turns
-- them into parts, and Looks draws them.
--
-- A stage is a row of hand-made sections between shared roofs. Every section has a careful lane, with short jumps
-- that a full stack can make too, and faster ones over bars, walls and lines. Players pick a lane on every shared
-- roof. There is nothing below but the drop: a fall loses the heroes.
--
-- Studs from the middle of the island's front edge: X to the side, Along the course, Up from the start.
-- What the moves can do is in Shared/Simulation/Parkour/Numbers. With one hero a jump is about 8 studs far and 7
-- high, and 14 far with the second jump. With five it is 4, and 8 with the second jump.

export type Piece = {
	Kind: string, -- Roof, Hub, Plank, Slope, Fence, Block, Beam, Panel, Bar, Line, Pad, Raft, Blink, Clock or Mark
	X: number,
	Along: number, -- where it begins, seen from the start. The middle for a Bar and a Pad
	Up: number, -- its top. For a Bar and a Line, where it is
	Wide: number,
	Long: number,
	High: number?, -- how tall a Block is
	Tall: number?, -- how far down a Roof has to be solid at least, for players who climb it
	Side: number?, -- of a Panel: 1 stands on the right of the lane, -1 on the left
	ToX: number?, -- the far end of a Line
	ToAlong: number?,
	ToUp: number?, -- also the lower end of a Slope
	Floats: boolean?, -- a Pad that stands on its own
	Slide: number?, -- how far a Raft goes to each side
	Period: number?, -- seconds for a Raft, Blink or Clock
	Phase: number?,
}
-- How to get from one roof to the next. For tests: a robot follows these.
export type Way = {
	Do: string, -- Jump, Climb, Drop, Wall, Zigzag, Bars, Line, Bounce, Pads, Alley, Slope, Raft, Blink or Clock
	X: number,
	From: number, -- the edge it starts at
	Up: number,
	ToX: number,
	To: number, -- the edge of the next roof
	ToUp: number,
	Side: number?,
	Spots: { Vector3 }?, -- places on the way: X, Up, Along
}
export type Lane = { Name: string, Ways: { Way } }
export type Layout = {
	Name: string,
	Pieces: { Piece },
	Sections: { { Lanes: { Lane } } },
	Along: number, -- how long all of it is, up to where the end platform begins
	Up: number, -- and how much higher that is than the start
}

----------------------------------------------------------------------
-- One lane
----------------------------------------------------------------------
type Runner = {
	X: number, Along: number, Up: number, Wide: number,
	At: number, -- where a player stands, to the side. The same as X, but for platforms that are not in the middle
	Ways: { Way },
	Last: Piece?, -- the roof it is on
	Climb: number?, -- how high the next roof's wall is, if players climb it
	Next: Way?, -- how it gets to the next one
	Pieces: { Piece },
}

local BAR_ABOVE, BAR_AHEAD, BAR_SPACE = 7, 10, 15 -- studs from the roof, from its edge, and between two bars
local LINE_ABOVE = 7
local PANEL_LOW, PANEL_HIGH = 7, 13 -- how far a wall goes below and above the roofs
local PAD = 7 -- studs wide

local function add(r: Runner, piece: Piece): Piece
	table.insert(r.Pieces, piece)
	return piece
end

local function begin(r: Runner, kind: string): Way
	local way: Way = { Do = kind, X = r.At, From = r.Along, Up = r.Up, ToX = r.X, To = r.Along, ToUp = r.Up }
	r.Next = way
	return way
end

-- Ends the way that began last: this is where it leads.
local function arrive(r: Runner, x: number)
	local way = r.Next
	if way then
		way.ToX, way.To, way.ToUp = x, r.Along, r.Up
		table.insert(r.Ways, way)
		r.Next = nil
	end
	r.At = x
end

local function mark(r: Runner)
	add(r, { Kind = "Mark", X = r.X, Along = r.Along - 5.4, Up = r.Up, Wide = math.min(r.Wide, 6), Long = 5 })
end

local function getSpot(r: Runner, side: number, ahead: number, up: number): Vector3
	return Vector3.new(r.X + side, r.Up + up, r.Along + ahead)
end

-- Everything a lane is made of. All of them go on from where the last one ended.
local verbs = {}

function verbs.jump(r: Runner, gap: number, rise: number?)
	begin(r, "Jump")
	r.Along += gap
	r.Up += rise or 0
end

-- The next roof stands against this one, and is too high to jump on.
function verbs.climb(r: Runner, rise: number)
	begin(r, "Climb")
	r.Climb = rise
	r.Up += rise
end

-- A deep jump, to land with a roll.
function verbs.drop(r: Runner, gap: number, fall: number)
	begin(r, "Drop")
	mark(r)
	r.Along += gap
	r.Up -= fall
end

function verbs.roof(r: Runner, long: number, wide: number?, kind: string?)
	local piece = add(r, { Kind = kind or "Roof", X = r.X, Along = r.Along, Up = r.Up, Wide = wide or r.Wide, Long = long })
	if r.Climb then
		piece.Tall, r.Climb = r.Climb + 4, nil
	end
	arrive(r, r.X)
	r.Last = piece
	r.Along += long
end

function verbs.plank(r: Runner, long: number, wide: number)
	verbs.roof(r, long, wide, "Plank")
end

-- On the last roof. share is how far along it, from 0 to 1.
function verbs.fence(r: Runner, share: number)
	local roof = r.Last :: Piece
	add(r, { Kind = "Fence", X = roof.X, Along = roof.Along + roof.Long * share, Up = roof.Up, Wide = roof.Wide - 0.6, Long = 1.2 })
end
-- Low enough to slide under, and to jump over.
function verbs.beam(r: Runner, share: number)
	local roof = r.Last :: Piece
	add(r, { Kind = "Beam", X = roof.X, Along = roof.Along + roof.Long * share, Up = roof.Up, Wide = roof.Wide - 0.4, Long = 1.5 })
end
function verbs.block(r: Runner, share: number, side: number, wide: number, high: number, long: number)
	local roof = r.Last :: Piece
	add(r, { Kind = "Block", X = roof.X + side, Along = roof.Along + roof.Long * share, Up = roof.Up, Wide = wide, Long = long, High = high })
end

-- A drop with a wall beside it to run along.
function verbs.wall(r: Runner, gap: number, side: number, rise: number?)
	local way = begin(r, "Wall")
	way.Side = side
	mark(r)
	add(r, { Kind = "Panel", X = r.X + side * (r.Wide / 2 + 0.8), Along = r.Along - 2, Up = r.Up + PANEL_HIGH, Wide = 1.6, Long = gap + 3, High = PANEL_LOW + PANEL_HIGH, Side = side })
	r.Along += gap
	r.Up += rise or 0
end

-- Two walls: a run along the first, a jump to the second, and a run along that one.
function verbs.zigzag(r: Runner, long: number, side: number)
	local way = begin(r, "Zigzag")
	way.Side = side
	mark(r)
	local out = r.Wide / 2 + 0.8
	local first, second = long * 0.5, long * 0.62
	add(r, { Kind = "Panel", X = r.X + side * out, Along = r.Along - 2, Up = r.Up + PANEL_HIGH, Wide = 1.6, Long = first + 2, High = PANEL_LOW + PANEL_HIGH, Side = side })
	add(r, { Kind = "Panel", X = r.X - side * out, Along = r.Along + long - second, Up = r.Up + PANEL_HIGH, Wide = 1.6, Long = second + 1, High = PANEL_LOW + PANEL_HIGH, Side = -side })
	way.Spots = { getSpot(r, side * out, first * 0.8, 0) }
	r.Along += long
end

function verbs.bars(r: Runner, count: number, space: number?, rise: number?)
	local way = begin(r, "Bars")
	mark(r)
	local spots = {}
	local step = space or BAR_SPACE
	for index = 1, count do
		local ahead = BAR_AHEAD + (index - 1) * step
		add(r, { Kind = "Bar", X = r.X, Along = r.Along + ahead, Up = r.Up + BAR_ABOVE, Wide = 9, Long = 0.35 })
		table.insert(spots, getSpot(r, 0, ahead, BAR_ABOVE))
	end
	way.Spots = spots
	r.Along += BAR_AHEAD + (count - 1) * step + BAR_SPACE + math.max(-(rise or 0), 0) * 0.18
	r.Up += rise or 0
end

-- A line to slide down. The roof after it has to be long, because players let go at full speed.
function verbs.line(r: Runner, gap: number, fall: number)
	local way = begin(r, "Line")
	mark(r)
	add(r, { Kind = "Line", X = r.X, Along = r.Along + 0.5, Up = r.Up + LINE_ABOVE, Wide = 0.3, Long = gap, ToX = r.X, ToAlong = r.Along + gap + 1, ToUp = r.Up - fall + LINE_ABOVE + 0.5 })
	way.Spots = { getSpot(r, 0, gap + 1, -fall + LINE_ABOVE) }
	r.Along += gap
	r.Up -= fall
end

-- A pad at the end of the last roof throws players up to the next.
function verbs.bounce(r: Runner, gap: number, rise: number)
	local way = begin(r, "Bounce")
	add(r, { Kind = "Pad", X = r.X, Along = r.Along - PAD / 2, Up = r.Up + 0.7, Wide = PAD, Long = PAD })
	way.Spots = { getSpot(r, 0, -PAD / 2, 0.7) }
	r.Along += gap
	r.Up += rise
end

-- Pads in the air, one after the other.
function verbs.pads(r: Runner, count: number, space: number, rise: number?)
	local way = begin(r, "Pads")
	mark(r)
	local spots = {}
	for index = 1, count do
		local ahead = 9 + (index - 1) * space
		add(r, { Kind = "Pad", X = r.X, Along = r.Along + ahead, Up = r.Up, Wide = PAD, Long = PAD, Floats = true })
		table.insert(spots, getSpot(r, 0, ahead, 0))
	end
	way.Spots = spots
	r.Along += 9 + (count - 1) * space + PAD / 2 + 5
	r.Up += rise or 0
end

-- An alley between two houses, to jump up from wall to wall. The way goes on over the roof of one of them.
function verbs.alley(r: Runner, long: number, rise: number, side: number)
	local floor, thick = 8, 9
	add(r, { Kind = "Roof", X = r.X, Along = r.Along, Up = r.Up, Wide = floor, Long = long })
	arrive(r, r.X)
	local out = floor / 2 + thick / 2
	add(r, { Kind = "Roof", X = r.X - side * out, Along = r.Along + 0.5, Up = r.Up + rise + 7, Wide = thick, Long = long - 0.5, Tall = rise + 10 })
	r.Next = { Do = "Alley", X = r.X, From = r.Along + long * 0.6, Up = r.Up, ToX = r.X + side * out, To = r.Along, ToUp = r.Up + rise, Side = side }
	r.X += side * out
	r.Up += rise
	r.Climb = rise
	verbs.roof(r, long, thick)
end

-- A steep roof to slide down, with a big jump at its end.
function verbs.slope(r: Runner, long: number, fall: number)
	local way = begin(r, "Slope")
	mark(r)
	add(r, { Kind = "Slope", X = r.X, Along = r.Along, Up = r.Up, Wide = r.Wide, Long = long, ToUp = r.Up - fall })
	way.Spots = { getSpot(r, 0, long, -fall) }
	r.Along += long
	r.Up -= fall
	arrive(r, r.X)
end

-- Moving platforms. Simulation/CourseMotion moves them.
function verbs.raft(r: Runner, gap: number, size: number, slide: number, period: number, phase: number?)
	local way = begin(r, "Raft")
	r.Along += gap
	add(r, { Kind = "Raft", X = r.X, Along = r.Along, Up = r.Up, Wide = size, Long = size, Slide = slide, Period = period, Phase = phase or 0 })
	way.Spots = { getSpot(r, 0, size / 2, 0) }
	arrive(r, r.X)
	r.Along += size
end
function verbs.blink(r: Runner, gap: number, size: number, side: number, period: number, phase: number?)
	local way = begin(r, "Blink")
	r.Along += gap
	add(r, { Kind = "Blink", X = r.X + side, Along = r.Along, Up = r.Up, Wide = size, Long = size, Period = period, Phase = phase or 0 })
	way.Spots = { getSpot(r, side, size / 2, 0) }
	arrive(r, r.X + side)
	r.Along += size
end
-- A platform with a bar that turns on it.
function verbs.clock(r: Runner, gap: number, size: number, period: number, phase: number?)
	begin(r, "Clock")
	r.Along += gap
	verbs.roof(r, size, size, "Clock")
	local piece = r.Last :: Piece
	piece.Period, piece.Phase = period, phase or 0
end

----------------------------------------------------------------------
-- The sections
----------------------------------------------------------------------
type Section = {
	get: (easy: number, hard: number) -> number, -- in between, by how hard the stage is
	lane: (name: string, x: number, wide: number) -> Runner,
	Rise: number, -- how much higher the shared roof after it is
}

local v = verbs

local SECTIONS: { [string]: (Section) -> () } = {
	-- Three rows of roofs: short steps, big jumps, or a bar over the drop.
	Rooftops = function(s)
		local careful = s.lane("Careful", -18, 13)
		v.jump(careful, s.get(3.5, 5.5)); v.roof(careful, 12); v.fence(careful, 0.5)
		v.jump(careful, s.get(4, 6), 2); v.roof(careful, 11)
		v.jump(careful, s.get(4, 6), -2); v.roof(careful, 13); v.beam(careful, 0.5)
		local middle = s.lane("Middle", 0, 10)
		v.jump(middle, s.get(6, 9), 2); v.roof(middle, 8)
		v.jump(middle, s.get(6.5, 9.5), 1.5); v.roof(middle, 7)
		v.jump(middle, s.get(7, 10), -2.5); v.roof(middle, 9)
		local fast = s.lane("Fast", 18, 10)
		v.jump(fast, 4); v.roof(fast, 7)
		v.bars(fast, 1); v.roof(fast, 9)
	end,

	-- A long wall over the drop, to run along.
	Billboards = function(s)
		s.Rise = 2
		local fast = s.lane("Fast", 12, 11)
		v.jump(fast, 4); v.roof(fast, 8)
		v.wall(fast, s.get(21, 29), 1); v.roof(fast, 9)
		v.jump(fast, s.get(5.5, 8.5), 2); v.roof(fast, 8)
		local careful = s.lane("Careful", -12, 13)
		v.jump(careful, s.get(3.5, 5.5), -4); v.roof(careful, 12); v.block(careful, 0.45, 2.5, 5, 3, 4)
		v.climb(careful, 8); v.roof(careful, 9)
		v.jump(careful, s.get(4, 6), -1); v.roof(careful, 11); v.fence(careful, 0.55)
		v.jump(careful, s.get(4, 6), -1); v.roof(careful, 9)
	end,

	-- Bars to swing on.
	Swing = function(s)
		local fast = s.lane("Fast", -12, 11)
		v.jump(fast, 4); v.roof(fast, 8)
		v.bars(fast, 2, s.get(14, 15.5)); v.roof(fast, 9)
		local careful = s.lane("Careful", 12, 12)
		v.jump(careful, s.get(3.5, 5.5)); v.roof(careful, 9)
		v.jump(careful, 4); v.plank(careful, 14, s.get(4.4, 3.2))
		v.jump(careful, s.get(4, 5.5), 2); v.roof(careful, 9); v.fence(careful, 0.5)
		v.jump(careful, s.get(4, 6), -2); v.roof(careful, 9)
	end,

	-- Up to a tower on a pad, and down a line.
	Watchtower = function(s)
		local fast = s.lane("Fast", 12, 11)
		v.jump(fast, 4); v.roof(fast, 13)
		v.bounce(fast, s.get(3, 5), s.get(10, 11.5)); v.roof(fast, 8)
		v.line(fast, s.get(28, 36), s.get(9, 10.5)); v.roof(fast, 17)
		local careful = s.lane("Careful", -12, 13)
		v.jump(careful, s.get(3.5, 5.5), 2); v.roof(careful, 11); v.block(careful, 0.5, -2, 5, 3.4, 4)
		v.jump(careful, s.get(3.5, 5), 4); v.roof(careful, 10)
		v.jump(careful, s.get(4, 6), -2); v.roof(careful, 12); v.beam(careful, 0.5)
		v.jump(careful, s.get(4, 6), -2); v.roof(careful, 12); v.fence(careful, 0.5)
		v.jump(careful, s.get(4, 6), -1); v.roof(careful, 9)
	end,

	-- A narrow alley to climb, high up. Or stairs of roofs.
	Alley = function(s)
		s.Rise = 14
		local fast = s.lane("Fast", 14, 10)
		v.jump(fast, 4); v.alley(fast, 12, 14, -1)
		v.jump(fast, s.get(5.5, 8.5), 0); v.roof(fast, 11)
		local careful = s.lane("Careful", -13, 13)
		v.jump(careful, s.get(3.5, 5), 4.5); v.roof(careful, 9)
		v.jump(careful, s.get(3.5, 5), 4.5); v.roof(careful, 9)
		v.jump(careful, s.get(3.5, 5), 5); v.roof(careful, 9)
	end,

	-- One deep leap that needs a roll. Or a few steps down.
	Leap = function(s)
		s.Rise = -14
		local fast = s.lane("Fast", -12, 11)
		v.jump(fast, 4, 3); v.roof(fast, 8)
		v.drop(fast, s.get(8, 12), s.get(17, 19)); v.roof(fast, 17, 14)
		local careful = s.lane("Careful", 12, 13)
		v.jump(careful, s.get(3.5, 6), -4); v.roof(careful, 9)
		v.jump(careful, s.get(3.5, 6), -5); v.roof(careful, 9)
		v.jump(careful, s.get(4, 6), -5); v.roof(careful, 10)
	end,

	-- Three pads in the air. Or a long roof full of things to jump over and slide under.
	Drums = function(s)
		local fast = s.lane("Fast", 12, 11)
		v.jump(fast, 4); v.roof(fast, 7)
		v.pads(fast, 3, s.get(13, 15.5), 2); v.roof(fast, 9)
		local careful = s.lane("Careful", -12, 14)
		v.jump(careful, s.get(3.5, 5.5)); v.roof(careful, 27)
		v.fence(careful, 0.25); v.beam(careful, 0.58); v.block(careful, 0.88, -2, 6, 3, 4)
		v.jump(careful, s.get(4, 6), 1.5); v.roof(careful, 22)
		v.beam(careful, 0.35); v.fence(careful, 0.75)
	end,

	-- Rafts that go from side to side. Or a bar high above them.
	Canal = function(s)
		local fast = s.lane("Fast", 15, 10)
		v.jump(fast, 4); v.roof(fast, 7)
		v.bars(fast, 1); v.roof(fast, 8)
		v.jump(fast, s.get(6, 9), 2); v.roof(fast, 9)
		local careful = s.lane("Careful", -10, 12)
		v.jump(careful, s.get(3.5, 5)); v.roof(careful, 9)
		v.raft(careful, 4.5, s.get(9.5, 8), s.get(4, 6), s.get(6, 4.6)); v.jump(careful, 4.5); v.roof(careful, 9)
		v.raft(careful, 4.5, s.get(9.5, 8), s.get(4, 6), s.get(6, 4.6), 0.5); v.jump(careful, 4.5); v.roof(careful, 9)
	end,

	-- Turning bars, and platforms that come and go.
	Clockwork = function(s)
		local careful = s.lane("Careful", -13, 12)
		v.jump(careful, s.get(3.5, 5)); v.roof(careful, 8)
		v.clock(careful, s.get(4, 5), 12, s.get(5, 3.4))
		v.jump(careful, s.get(4, 5), 1.5); v.roof(careful, 8)
		v.clock(careful, s.get(4, 5), 12, s.get(5, 3.4), 0.5)
		local fast = s.lane("Fast", 13, 10)
		v.jump(fast, 4); v.roof(fast, 7)
		for step = 0, 2 do
			v.blink(fast, s.get(5, 6.5), 6, (step % 2) * 3 - 1.5, 3.4, (3 - step) * 0.22)
		end
		v.jump(fast, s.get(5, 6.5)); v.roof(fast, 9)
	end,

	-- From wall to wall.
	Zigzag = function(s)
		local fast = s.lane("Fast", 12, 11)
		v.jump(fast, 4); v.roof(fast, 8)
		v.zigzag(fast, s.get(31, 36), 1); v.roof(fast, 11)
		local careful = s.lane("Careful", -13, 12)
		v.jump(careful, s.get(3.5, 5.5), 3); v.roof(careful, 9); v.block(careful, 0.5, 3, 4, 3.4, 4)
		v.jump(careful, 4, -3); v.plank(careful, 14, s.get(4.4, 3.2))
		v.jump(careful, s.get(3.5, 5), 3); v.roof(careful, 10); v.fence(careful, 0.5)
		v.jump(careful, s.get(4, 6), -3); v.roof(careful, 9)
	end,

	-- A steep roof to slide down, for a very long jump.
	SkiJump = function(s)
		local fast = s.lane("Fast", -12, 11)
		v.jump(fast, 4, 5.5); v.roof(fast, 9)
		v.slope(fast, 22, 8)
		v.jump(fast, s.get(11, 14), 2); v.roof(fast, 13)
		local careful = s.lane("Careful", 12, 13)
		v.jump(careful, s.get(3.5, 5.5)); v.roof(careful, 12); v.block(careful, 0.5, 0, 5, 3.2, 4)
		v.jump(careful, s.get(4, 6), 2); v.roof(careful, 12); v.fence(careful, 0.5)
		v.jump(careful, s.get(4, 6), -2); v.roof(careful, 12); v.beam(careful, 0.5)
		v.jump(careful, s.get(4, 6)); v.roof(careful, 8)
	end,

	-- A pad, a bar high over the drop, and a long way down.
	Crane = function(s)
		local fast = s.lane("Fast", 12, 11)
		v.jump(fast, 4); v.roof(fast, 12)
		v.bounce(fast, s.get(3, 4.5), 10); v.roof(fast, 8)
		v.bars(fast, 1, nil, -10); v.roof(fast, 14, 13)
		local careful = s.lane("Careful", -12, 13)
		v.jump(careful, s.get(3.5, 5.5)); v.roof(careful, 11); v.fence(careful, 0.5)
		v.climb(careful, 8); v.roof(careful, 9)
		v.jump(careful, s.get(4, 6), -4); v.roof(careful, 11); v.block(careful, 0.5, -2.5, 5, 3, 4)
		v.jump(careful, s.get(4, 6), -4); v.roof(careful, 11); v.beam(careful, 0.5)
	end,
}

----------------------------------------------------------------------
-- The stages
----------------------------------------------------------------------
-- A minus sign in front of a section mirrors it. Hard is how hard the first and the last stage are, from 0 to 1.
-- Keep the end between 4 studs below and 8 above the start: Alley goes 14 up, Leap 14 down.
type World = { Hard: { number }, Stages: { { Name: string, Row: { string } } } }

local WORLDS: { [number]: World } = {
	[2] = { -- Bellfall Dunes: bars, walls and pads
		Hard = { 0, 0.5 },
		Stages = {
			{ Name = "First roofs", Row = { "Rooftops", "Drums", "-Billboards" } },
			{ Name = "The long wall", Row = { "Drums", "Billboards", "-Swing" } },
			{ Name = "Swinging bells", Row = { "Swing", "-Drums", "Watchtower" } },
			{ Name = "Tower road", Row = { "-Billboards", "Watchtower", "Rooftops" } },
			{ Name = "Up and over", Row = { "Alley", "Swing", "Leap", "-Drums" } },
			{ Name = "Two walls", Row = { "Rooftops", "-Zigzag", "Drums", "Watchtower" } },
			{ Name = "Glass slide", Row = { "SkiJump", "Swing", "-Billboards", "Drums" } },
			{ Name = "The high bell", Row = { "Crane", "-Rooftops", "Alley", "Leap" } },
			{ Name = "Night run", Row = { "-Watchtower", "Zigzag", "SkiJump", "-Swing" } },
			{ Name = "The bell road", Row = { "Alley", "-Crane", "Leap", "Billboards" } },
		},
	},
	[3] = { -- Shardmoon: mushrooms to bounce on, crystal walls, and rocks that drift
		Hard = { 0.2, 0.65 },
		Stages = {
			{ Name = "Soft landing", Row = { "Drums", "-Rooftops", "Canal" } },
			{ Name = "Crystal wall", Row = { "Billboards", "Drums", "-Zigzag" } },
			{ Name = "Drifting", Row = { "Canal", "-Swing", "Drums" } },
			{ Name = "Over the crater", Row = { "SkiJump", "-Canal", "Watchtower" } },
			{ Name = "Moon stairs", Row = { "Alley", "Drums", "-Leap", "Zigzag" } },
			{ Name = "Low gravity", Row = { "-Drums", "Crane", "Canal", "Rooftops" } },
			{ Name = "Shards", Row = { "Zigzag", "-Billboards", "Swing", "-Drums" } },
			{ Name = "The far side", Row = { "Watchtower", "Alley", "Leap", "-SkiJump" } },
			{ Name = "Broken orbit", Row = { "Canal", "-Zigzag", "Crane", "Drums" } },
			{ Name = "Moonfall", Row = { "-Alley", "SkiJump", "Leap", "-Watchtower" } },
		},
	},
	[4] = { -- Oddwick: alleys, clocks and books that come and go
		Hard = { 0.35, 0.8 },
		Stages = {
			{ Name = "Crooked street", Row = { "Rooftops", "Clockwork", "-Billboards" } },
			{ Name = "The alley", Row = { "Alley", "-Leap", "Swing" } },
			{ Name = "Flying books", Row = { "Clockwork", "Drums", "-Watchtower" } },
			{ Name = "Washing lines", Row = { "Watchtower", "-SkiJump", "Clockwork" } },
			{ Name = "Thirteen", Row = { "Clockwork", "Alley", "-Leap", "Rooftops" } },
			{ Name = "Paper walls", Row = { "Zigzag", "-Clockwork", "Billboards", "Swing" } },
			{ Name = "Chimney tops", Row = { "-Alley", "Crane", "Leap", "Drums" } },
			{ Name = "Late again", Row = { "SkiJump", "Clockwork", "-Zigzag", "Watchtower" } },
			{ Name = "Upside down", Row = { "-Crane", "Alley", "Clockwork", "Leap" } },
			{ Name = "Midnight strikes", Row = { "Clockwork", "-Zigzag", "Crane", "-Clockwork" } },
		},
	},
	[5] = { -- Tidewall: masts, ropes and rafts, all of it together
		Hard = { 0.5, 1 },
		Stages = {
			{ Name = "Low tide", Row = { "Swing", "Canal", "-Rooftops" } },
			{ Name = "Ropes", Row = { "Watchtower", "-Swing", "Canal" } },
			{ Name = "Sails", Row = { "Billboards", "Zigzag", "-Drums" } },
			{ Name = "The harbour", Row = { "-Canal", "Crane", "Swing" } },
			{ Name = "Tower guard", Row = { "Alley", "Watchtower", "-Leap", "Canal" } },
			{ Name = "Rising tide", Row = { "SkiJump", "-Canal", "Zigzag", "Swing" } },
			{ Name = "Storm wall", Row = { "Zigzag", "Clockwork", "-Billboards", "Crane" } },
			{ Name = "High masts", Row = { "-Alley", "Swing", "Leap", "-Watchtower" } },
			{ Name = "The narrows", Row = { "Canal", "-SkiJump", "Clockwork", "Zigzag" } },
			{ Name = "Captain's trial", Row = { "Crane", "-Alley", "Zigzag", "Leap" } },
		},
	},
}

----------------------------------------------------------------------
-- Putting a stage together
----------------------------------------------------------------------
local HUB, HUB_WIDE = 11, 42 -- the shared roofs
local LONGEST = 10 -- studs that the last roof of a lane may grow, so all lanes end at the same place

local Layout = {}

Layout.HubWide = HUB_WIDE
Layout.PanelHigh, Layout.LineAbove = PANEL_HIGH, LINE_ABOVE
Layout.SectionNames = {} :: { string }
for name in SECTIONS do
	table.insert(Layout.SectionNames, name)
end
table.sort(Layout.SectionNames)

local function mirror(piece: any, x: number)
	piece.X = x - (piece.X - x)
	if piece.ToX then
		piece.ToX = x - (piece.ToX - x)
	end
	if piece.Side then
		piece.Side = -piece.Side
	end
	if piece.Slide then
		piece.Phase = (piece.Phase + 0.5) % 1
	end
end

-- Adds one section to the pieces. hard goes from 0 to 1. Returns where the shared roof after it begins.
local function addSection(pieces: { Piece }, name: string, hard: number, along: number, up: number): ({ Lane }, number, number)
	local isMirrored = string.sub(name, 1, 1) == "-"
	local own: { Piece } = {}
	local runners: { Runner } = {}
	local lanes: { Lane } = {}
	local section: Section = {
		Rise = 0,
		get = function(easy, hardest)
			return easy + (hardest - easy) * hard
		end,
		lane = function(lane, x, wide)
			local runner: Runner = { X = x, At = x, Along = along, Up = up, Wide = wide, Ways = {}, Pieces = own }
			table.insert(runners, runner)
			table.insert(lanes, { Name = lane, Ways = runner.Ways })
			return runner
		end,
	}
	SECTIONS[if isMirrored then string.sub(name, 2) else name](section)

	local far = 0
	for _, runner in runners do
		far = math.max(far, runner.Along)
	end
	local gap = section.get(4, 6)
	local nextAlong, nextUp = far + gap, up + section.Rise
	for _, runner in runners do
		local roof = runner.Last :: Piece
		local grow = math.min(far - runner.Along, LONGEST)
		if roof.Kind == "Clock" then
			grow = 0
		end
		roof.Long += grow
		runner.Along += grow
		local short = far - runner.Along
		if short > 1 then -- one more roof, if this lane is much shorter than the longest
			local jump = math.min(gap, short * 0.4)
			verbs.jump(runner, jump, (nextUp - runner.Up) / 2)
			verbs.roof(runner, short - jump)
		end
		verbs.jump(runner, gap, nextUp - runner.Up)
		local way = runner.Next :: Way
		-- Into the shared roof, straight ahead.
		way.ToX, way.To, way.ToUp = math.clamp(runner.X, -HUB_WIDE / 2 + 4, HUB_WIDE / 2 - 4), nextAlong, nextUp
		table.insert(runner.Ways, way)
	end
	if isMirrored then
		for _, piece in own do
			mirror(piece, 0)
		end
		for _, lane in lanes do
			for _, way in lane.Ways do
				mirror(way, 0)
				local spots = way.Spots
				if spots then
					for index, spot in spots do
						spots[index] = Vector3.new(-spot.X, spot.Y, spot.Z)
					end
				end
			end
		end
	end
	table.move(own, 1, #own, #pieces + 1, pieces)
	return lanes, nextAlong, nextUp
end

local function addHub(pieces: { Piece }, along: number, up: number, isFirst: boolean)
	table.insert(pieces, { Kind = "Hub", X = 0, Along = along, Up = up, Wide = if isFirst then 34 else HUB_WIDE, Long = HUB })
end

-- One section between two shared roofs, for tests.
function Layout.getSection(name: string, hard: number): Layout
	local pieces: { Piece } = {}
	addHub(pieces, 0, 0, false)
	local lanes, along, up = addSection(pieces, name, hard, HUB, 0)
	addHub(pieces, along, up, false)
	return { Name = name, Pieces = pieces, Sections = { { Lanes = lanes } }, Along = along + HUB, Up = up }
end

function Layout.has(world: number): boolean
	return WORLDS[world] ~= nil
end

function Layout.get(world: number, stage: number): Layout
	local entry = WORLDS[world]
	local row = entry.Stages[stage]
	local share = (stage - 1) / (#entry.Stages - 1)
	local hard = entry.Hard[1] + (entry.Hard[2] - entry.Hard[1]) * share
	local pieces: { Piece } = {}
	local sections = {}
	local along, up = 3.5, 0
	addHub(pieces, along, up, true)
	along += HUB
	for _, name in row.Row do
		local lanes, nextAlong, nextUp = addSection(pieces, name, hard, along, up)
		table.insert(sections, { Lanes = lanes })
		addHub(pieces, nextAlong, nextUp, false)
		along, up = nextAlong + HUB, nextUp
	end
	return { Name = row.Name, Pieces = pieces, Sections = sections, Along = along + 4 + 2 * hard, Up = up }
end

return Layout
