--!strict
-- The parkour routes of the Ninja Village (World 1) as plain numbers: where every roof, bridge, wall, pole and
-- rope stands. Server/VillageRoofs builds them out of Crisp1237's houses.
--
-- A stage is a row of hand-made sections between shared roofs. Every section has three routes:
--   Roofs  from roof to roof, with things to jump over and slide under. A full stack can take it too
--   Alley  down between the houses, over bridges and along walls, and up again
--   High   poles, ropes, drums and long walls over the drop
-- Between them is nothing but the drop, so nobody can run around the hard parts. All routes come together on every
-- shared roof, and only there can players change to another one. A fall loses the heroes.
--
-- Twice in a stage the street opens into a gorge, much too wide for a jump. At its edge stand gates that shoot
-- players across: the move Soar in Simulation/Parkour, which Client/LeapScene films.
-- Nothing is random, so players can learn a stage.
--
-- Studs from the middle of the start roof's front edge: X to the side, Along the course, Up from the start.
-- What the moves can do is in Simulation/Parkour/Numbers. With one hero a jump is about 8 studs far and 7 high,
-- and 14 far with the second jump. With five it is 4, and 8 with the second jump. Flow and a dash add to that.

local VillageData = require(script.Parent.VillageData)
local VillageSize = require(script.Parent.VillageSize)

export type Piece = {
	-- A house: Tiles, Deck, Tower, Terrace or Market. Or Bridge, Plank, Slope, Fence, Block, Beam, Panel,
	-- Bar, Line, Pad, Seals, Mark, Gate, Trap or Wet
	Kind: string,
	X: number,
	Along: number, -- where it begins, seen from the start. The middle for a Fence, Block, Beam, Bar, Pad, Mark, Trap and Wet
	Up: number, -- its top. For a Bar and a Line, where it is
	Wide: number,
	Long: number,
	Route: string?, -- which route it belongs to. Shared roofs have none
	High: number?, -- how tall a Block or a Panel is
	Side: number?, -- of a Panel: 1 stands on the right of the route, -1 on the left
	ToX: number?, -- the far end of a Line, or where a Gate throws players
	ToAlong: number?,
	ToUp: number?, -- also the lower end of a Slope
	Floats: boolean?, -- a Pad that stands on its own posts
	Spots: { Vector3 }?, -- of Seals: where the middle of a player is at each one (X, Up, Along)
	Exit: Vector3?, -- and where they land after the last
	Time: number?, -- seconds from one seal to the next, or over a gorge
	Keys: number?, -- how many different keys they can ask for
}
-- How to get from one roof to the next. For tests: a robot follows these.
export type Way = {
	Do: string, -- Jump, Climb, Drop, Wall, Zigzag, Bars, Line, Bounce, Pads, Slope, Seals or Soar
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
	Sections: { { Name: string, Lanes: { Lane } } },
}

----------------------------------------------------------------------
-- One route
----------------------------------------------------------------------
type Runner = {
	Name: string,
	X: number, Along: number, Up: number, Wide: number,
	Grow: number, -- how much longer its roofs are than they are written, so that all routes end at the same place
	Roofs: number, -- how long those are together
	Ways: { Way },
	Last: Piece?, -- the roof it is on
	Next: Way?, -- how it gets to the next one
	Pieces: { Piece },
}

local BAR_ABOVE, BAR_AHEAD, BAR_SPACE = 7, 10, 15 -- studs from the roof, from its edge, and between two poles
local LINE_ABOVE = 7
local PANEL_LOW, PANEL_HIGH = 14, 21 -- how far a wall goes below and above the roofs
-- A jump off a wall goes far to the side, so the roof after it stands this much farther from the wall, and is this wide.
local AFTER_WALL, AFTER_WALLS = 3, 2 -- after one wall, and after two
local WALL_BRIDGE, WALLS_DECK = 15, 17
local PAD = 7 -- studs wide
local SHORTEST = 7.5 -- studs of a roof
local AFTER_DROP = 20 -- and of one that players drop onto: a jump into an alley goes 14 studs far, and they need some time after it
local BRIDGE = 9.6 -- how wide the bridges in an alley are
local DIVE = 7 -- how deep an alley is. Even two jumps into it don't need a roll
local FEET = 3.3 -- from the floor to the middle of a player
local SEAL_OUT = 3.2 -- from the middle of the alley to a player on a seal
local SEAL_FIRST, SEAL_SPACE, SEAL_LAST = 6, 5, 6.5 -- studs before the first seal, between two, and after the last one
local TRAP = 4 -- how wide a trap door is: the same as in Simulation/Trips

local function add(r: Runner, piece: Piece): Piece
	piece.Route = r.Name
	table.insert(r.Pieces, piece)
	return piece
end

local function begin(r: Runner, kind: string): Way
	local way: Way = { Do = kind, X = r.X, From = r.Along, Up = r.Up, ToX = r.X, To = r.Along, ToUp = r.Up }
	r.Next = way
	return way
end

-- Ends the way that began last: this is where it leads.
local function arrive(r: Runner)
	local way = r.Next
	if way then
		way.ToX, way.To, way.ToUp = r.X, r.Along, r.Up
		table.insert(r.Ways, way)
		r.Next = nil
	end
end

-- Arrows on the roof before a move, so players see what is coming.
local function mark(r: Runner)
	add(r, { Kind = "Mark", X = r.X, Along = r.Along - 3.2, Up = r.Up, Wide = 5, Long = 5 })
end

local function getSpot(r: Runner, side: number, ahead: number, up: number): Vector3
	return Vector3.new(r.X + side, r.Up + up, r.Along + ahead)
end

local function roof(r: Runner, kind: string, long: number, wide: number?): Piece
	local grown = math.max(long * r.Grow, if r.Next and r.Next.Do == "Drop" then AFTER_DROP else math.min(long, SHORTEST))
	local piece = add(r, { Kind = kind, X = r.X, Along = r.Along, Up = r.Up, Wide = wide or r.Wide, Long = grown })
	arrive(r)
	r.Last = piece
	r.Along += grown
	r.Roofs += long
	return piece
end

-- Everything a route is made of. All of them go on from where the last one ended.
local verbs = {}

-- AsianPo asked for bigger gaps on 2026-12-25: those in the sections are written smaller than they are.
local WIDER, WIDEST = 1.5, 10 -- times, and studs. Gaps that are written wider than that stay the same

function verbs.jump(r: Runner, gap: number, rise: number?, side: number?)
	begin(r, "Jump")
	r.Along += math.max(math.min(gap * WIDER, WIDEST), gap)
	r.Up += rise or 0
	r.X += side or 0
end

-- The next house stands against this one, and is too high to jump on. It has to be a Deck: tiled roofs stick out.
function verbs.climb(r: Runner, rise: number)
	begin(r, "Climb")
	r.Along += 0.3
	r.Up += rise
end

-- A deep jump, to land with a roll.
function verbs.drop(r: Runner, gap: number, fall: number)
	begin(r, "Drop")
	mark(r)
	r.Along += gap
	r.Up -= fall
end

-- Down into an alley, onto a bridge between two houses.
function verbs.dive(r: Runner, long: number)
	begin(r, "Drop")
	r.Along += 4.5
	r.Up -= DIVE
	roof(r, "Bridge", long, BRIDGE)
end

function verbs.tiles(r: Runner, long: number, wide: number?)
	roof(r, "Tiles", long, wide)
end
function verbs.deck(r: Runner, long: number, wide: number?)
	roof(r, "Deck", long, wide)
end
function verbs.bridge(r: Runner, long: number, wide: number?)
	roof(r, "Bridge", long, wide or BRIDGE)
end
function verbs.plank(r: Runner, long: number, wide: number)
	roof(r, "Plank", long, wide)
end
-- The lid of a water tower. It is round, and never grows.
function verbs.tower(r: Runner)
	add(r, { Kind = "Tower", X = r.X, Along = r.Along, Up = r.Up, Wide = 8.6, Long = 8.6 })
	arrive(r)
	r.Along += 8.6
end

-- On the last roof. share is how far along it, from 0 to 1.
function verbs.fence(r: Runner, share: number)
	local on = r.Last :: Piece
	add(r, { Kind = "Fence", X = on.X, Along = on.Along + on.Long * share, Up = on.Up, Wide = on.Wide - 0.6, Long = 1 })
end
-- Low enough to slide under, and to jump over.
function verbs.beam(r: Runner, share: number)
	local on = r.Last :: Piece
	add(r, { Kind = "Beam", X = on.X, Along = on.Along + on.Long * share, Up = on.Up, Wide = on.Wide - 0.4, Long = 1.5 })
end
function verbs.block(r: Runner, share: number, side: number, wide: number, high: number, long: number)
	local on = r.Last :: Piece
	add(r, { Kind = "Block", X = on.X + side, Along = on.Along + on.Long * share, Up = on.Up, Wide = wide, Long = long, High = high })
end

-- A drop with a wall beside it to run along.
function verbs.wall(r: Runner, gap: number, side: number, rise: number?)
	local way = begin(r, "Wall")
	way.Side = side
	mark(r)
	local out = math.min(r.Wide, BRIDGE - 1.2) / 2 + 0.8
	add(r, { Kind = "Panel", X = r.X + side * out, Along = r.Along - 2, Up = r.Up + PANEL_HIGH, Wide = 1.6, Long = gap + 3, High = PANEL_LOW + PANEL_HIGH, Side = side })
	r.X -= side * AFTER_WALL
	r.Along += gap
	r.Up += rise or 0
end

-- Two walls that face each other: a run along the first, a jump across to the second, and a run along that one.
-- Neither is long enough alone.
function verbs.zigzag(r: Runner, long: number, side: number)
	local way = begin(r, "Zigzag")
	way.Side = side
	mark(r)
	local out = 6.3 -- close enough for a jump from one to the other
	local first, second = long * 0.6, long * 0.72
	add(r, { Kind = "Panel", X = r.X + side * out, Along = r.Along - 2, Up = r.Up + PANEL_HIGH, Wide = 1.6, Long = first + 2, High = PANEL_LOW + PANEL_HIGH, Side = side })
	add(r, { Kind = "Panel", X = r.X - side * out, Along = r.Along + long - second, Up = r.Up + PANEL_HIGH, Wide = 1.6, Long = second + 1, High = PANEL_LOW + PANEL_HIGH, Side = -side })
	way.Spots = { getSpot(r, side * out, first * 0.7, 0) }
	r.X += side * AFTER_WALLS
	r.Along += long
end

function verbs.bars(r: Runner, count: number, space: number?, rise: number?)
	local way = begin(r, "Bars")
	mark(r)
	local spots = {}
	local step = space or BAR_SPACE
	for index = 1, count do
		local ahead = BAR_AHEAD + (index - 1) * step
		add(r, { Kind = "Bar", X = r.X, Along = r.Along + ahead, Up = r.Up + BAR_ABOVE, Wide = math.clamp(r.Wide - 3, 9, 12), Long = 0.35 })
		table.insert(spots, getSpot(r, 0, ahead, BAR_ABOVE))
	end
	way.Spots = spots
	r.Along += BAR_AHEAD + (count - 1) * step + BAR_SPACE + math.max(-(rise or 0), 0) * 0.18
	r.Up += rise or 0
end

-- A rope to slide down. The roof after it has to be long, because players let go at full speed.
function verbs.line(r: Runner, gap: number, fall: number)
	local way = begin(r, "Line")
	mark(r)
	add(r, { Kind = "Line", X = r.X, Along = r.Along + 0.5, Up = r.Up + LINE_ABOVE, Wide = 0.3, Long = gap, ToX = r.X, ToAlong = r.Along + gap + 1, ToUp = r.Up - fall + LINE_ABOVE + 0.5 })
	way.Spots = { getSpot(r, 0, gap + 1, -fall + LINE_ABOVE) }
	r.Along += gap
	r.Up -= fall
end

-- A drum at the end of the last roof throws players up to the next. After a wall there are two next to each other:
-- players who jump off the wall come down on one side, and those who run off its end on the other.
function verbs.bounce(r: Runner, gap: number, rise: number, isDouble: boolean?)
	local way = begin(r, "Bounce")
	local out = if isDouble then PAD / 2 + 0.1 else 0
	for side = -1, (if isDouble then 1 else -1), 2 do
		add(r, { Kind = "Pad", X = r.X + side * out, Along = r.Along - PAD / 2, Up = r.Up + 0.7, Wide = PAD, Long = PAD })
	end
	way.Spots = { getSpot(r, -out, -PAD / 2, 0.7) }
	r.Along += gap
	r.Up += rise
end

-- Drums on posts, one after the other.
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

-- A steep roof to slide down, with a big jump at its end.
function verbs.slope(r: Runner, long: number, fall: number)
	local way = begin(r, "Slope")
	mark(r)
	add(r, { Kind = "Slope", X = r.X, Along = r.Along, Up = r.Up, Wide = r.Wide, Long = long, ToUp = r.Up - fall })
	way.Spots = { getSpot(r, 0, long, -fall) }
	r.Along += long
	r.Up -= fall
	arrive(r)
end

-- The quick time event: kicks from seal to seal, left and right, with the right key at each one.
function verbs.seals(r: Runner, count: number, rise: number, side: number, time: number, keys: number)
	local way = begin(r, "Seals")
	mark(r)
	local low, high = FEET + 3.2, rise + FEET + 1.6
	local spots = {}
	for index = 1, count do
		local out = if index % 2 == 1 then side else -side
		table.insert(spots, getSpot(r, out * SEAL_OUT, SEAL_FIRST + (index - 1) * SEAL_SPACE, low + (high - low) * (index - 1) / (count - 1)))
	end
	way.Spots = spots
	local from, up = r.Along, r.Up
	r.Along += SEAL_FIRST + (count - 1) * SEAL_SPACE + SEAL_LAST
	r.Up += rise
	add(r, { Kind = "Seals", X = r.X, Along = from, Up = up, Wide = SEAL_OUT * 2, Long = r.Along - from, Spots = spots, Exit = Vector3.new(r.X, r.Up + FEET, r.Along + 3.6), Time = time, Keys = keys, Side = side })
end

----------------------------------------------------------------------
-- The sections
----------------------------------------------------------------------
type Section = {
	Side: number, -- studs from the middle to the outer routes
	get: (easy: number, hard: number) -> number, -- in between, by how hard the stage is
	lane: (name: string, x: number, wide: number) -> Runner,
	seals: (r: Runner, rise: number, side: number, least: number?) -> (), -- as many and as fast as the stage needs
	-- Crisp1237's trap doors and wet spots, on the last roof. From the stage where they begin, and with
	-- isLate only in the last stages
	trap: (r: Runner, share: number, side: number, isLate: boolean?) -> (),
	wet: (r: Runner, share: number, side: number, isLate: boolean?) -> (),
	Rise: number, -- how much higher the shared roof after it is
}

local v = verbs

-- All routes of a section have to be about equally long: 65 to 73 studs in the first stages, and 72 to 80 in the
-- last. The roofs make up the difference.
local SECTIONS: { [string]: (Section) -> () } = {
	-- Tiled roofs, one pole, and an alley with seals.
	Tiles = function(s)
		local roofs = s.lane("Roofs", -s.Side, 18)
		v.jump(roofs, s.get(3.5, 5.5)); v.tiles(roofs, 13)
		v.jump(roofs, s.get(4, 6), 1.5, -1.5); v.deck(roofs, 12); v.fence(roofs, 0.5)
		v.jump(roofs, s.get(4, 6), -1.5, 3); v.tiles(roofs, 12)
		v.jump(roofs, s.get(4, 6), 0.5, -1.5); v.deck(roofs, 12); s.trap(roofs, 0.45, 2.5)
		local alley = s.lane("Alley", 0, 10)
		v.dive(alley, 12); s.wet(alley, 0.7, 0, true)
		v.jump(alley, s.get(4.5, 6.5)); v.bridge(alley, 10)
		s.seals(alley, 7.5, 1); v.deck(alley, 9)
		local high = s.lane("High", s.Side, 15)
		v.jump(high, 4); v.deck(high, 10)
		v.bars(high, 1); v.tiles(high, 11)
		v.jump(high, s.get(5.5, 8), 1); v.deck(high, 10); s.wet(high, 0.5, 0)
	end,

	-- A long wall over the drop, to run along.
	Banners = function(s)
		s.Rise = 1.5
		local high = s.lane("High", s.Side, 15)
		v.jump(high, 4); v.deck(high, 10)
		v.wall(high, s.get(33, 42), 1); v.deck(high, 14)
		local alley = s.lane("Alley", 0, 10)
		v.dive(alley, 12); v.bars(alley, 1); v.bridge(alley, 12)
		v.bounce(alley, 4, 8); v.deck(alley, 10); s.trap(alley, 0.55, 2.4, true) -- beside the place where the drum throws them
		local roofs = s.lane("Roofs", -s.Side, 18)
		v.jump(roofs, s.get(3.5, 5.5), -3); v.deck(roofs, 12); v.block(roofs, 0.45, 2.5, 5, 3, 4)
		v.climb(roofs, 7); v.deck(roofs, 11); s.wet(roofs, 0.5, 0)
		v.jump(roofs, s.get(4, 6), -1, 1.5); v.tiles(roofs, 11)
		v.jump(roofs, s.get(4, 6), -1, -3); v.tiles(roofs, 10)
		v.jump(roofs, s.get(4, 5.5), 0, 1.5); v.deck(roofs, 9); v.fence(roofs, 0.5)
	end,

	-- Bamboo poles to swing on.
	Poles = function(s)
		local high = s.lane("High", s.Side, 15)
		v.jump(high, 4); v.deck(high, 11); s.trap(high, 0.35, 0, true)
		v.bars(high, 2, s.get(14, 15.5)); v.tiles(high, 13)
		local alley = s.lane("Alley", 0, 10)
		v.dive(alley, 10); v.wall(alley, s.get(31, 36), -1); v.bridge(alley, 14, WALL_BRIDGE); s.wet(alley, 0.35, 2.4)
		v.bounce(alley, 4, 8, true); v.deck(alley, 9, WALL_BRIDGE + 2)
		local roofs = s.lane("Roofs", -s.Side, 18)
		v.jump(roofs, s.get(3.5, 5.5), 0, -1.5); v.tiles(roofs, 13)
		v.jump(roofs, 4, 0, 1.5); v.plank(roofs, 14, s.get(4.6, 3.4))
		v.jump(roofs, s.get(4, 5.5), 1.5, 1.5); v.deck(roofs, 12); v.fence(roofs, 0.5)
		v.jump(roofs, s.get(4, 6), -1.5, -1.5); v.deck(roofs, 11); s.trap(roofs, 0.5, -2.5)
	end,

	-- Up to a tower on a drum, and down a rope.
	Watchtower = function(s)
		local high = s.lane("High", s.Side, 15)
		v.jump(high, 4); v.deck(high, 15) -- long enough that nobody lands on the drum by accident
		v.bounce(high, s.get(3, 5), s.get(10, 11.5)); v.deck(high, 8.5, 10)
		v.line(high, s.get(26, 30), s.get(9, 10.5)); v.deck(high, 15)
		local alley = s.lane("Alley", 0, 10)
		v.dive(alley, 12); v.jump(alley, s.get(4.5, 6.5)); v.bridge(alley, 10); s.wet(alley, 0.72, 0)
		s.seals(alley, 7.5, -1); v.tiles(alley, 9)
		local roofs = s.lane("Roofs", -s.Side, 18)
		v.jump(roofs, s.get(3.5, 5.5), 2, 1); v.tiles(roofs, 10)
		v.jump(roofs, s.get(3.5, 5), 3, -2.5); v.deck(roofs, 10); v.block(roofs, 0.5, -2, 5, 3.2, 4)
		v.jump(roofs, s.get(4, 6), -2, 3); v.tiles(roofs, 10)
		v.jump(roofs, s.get(4, 6), -2, -1.5); v.deck(roofs, 11); v.beam(roofs, 0.5)
		v.jump(roofs, s.get(4, 6), -1); v.deck(roofs, 9); s.trap(roofs, 0.5, 2.5)
	end,

	-- Seals to the top of the village. Or stairs of roofs.
	Stairs = function(s)
		s.Rise = 13
		local alley = s.lane("Alley", 0, 10)
		v.dive(alley, 12); v.jump(alley, s.get(4.5, 6), 2); v.bridge(alley, 10); s.wet(alley, 0.72, 0, true)
		s.seals(alley, 17, 1, 4); v.deck(alley, 9)
		local high = s.lane("High", s.Side, 15)
		v.jump(high, 4); v.deck(high, 8.5); s.wet(high, 0.6, 0, true)
		v.wall(high, s.get(33, 39), -1); v.deck(high, 14)
		v.bounce(high, 4, 11, true); v.tiles(high, 8.5, WALL_BRIDGE + 2)
		local roofs = s.lane("Roofs", -s.Side, 18)
		v.jump(roofs, s.get(3.5, 5), 3, 1.5); v.tiles(roofs, 10)
		v.jump(roofs, s.get(3.5, 5), 2.5, -3); v.deck(roofs, 10); s.trap(roofs, 0.5, 2.5)
		v.jump(roofs, s.get(3.5, 5), 3, 3); v.tiles(roofs, 10)
		v.jump(roofs, s.get(3.5, 5), 2.5, -3); v.deck(roofs, 10); v.block(roofs, 0.5, 2, 5, 3, 4)
		v.jump(roofs, s.get(3.5, 5), 2, 1.5); v.tiles(roofs, 9)
	end,

	-- One deep leap that needs a roll. Or a rope, or a few steps down.
	Leap = function(s)
		s.Rise = -13
		local high = s.lane("High", s.Side, 15)
		v.jump(high, 4, 3); v.tiles(high, 11)
		v.jump(high, s.get(6, 8.5), 2); v.deck(high, 11)
		v.drop(high, s.get(8, 12), s.get(18, 20)); v.deck(high, 20, 17)
		local alley = s.lane("Alley", 0, 10)
		v.jump(alley, 4); v.deck(alley, 9); s.trap(alley, 0.45, 2.4, true)
		v.jump(alley, s.get(4.5, 6), 1); v.deck(alley, 9); v.beam(alley, 0.35)
		v.line(alley, s.get(28, 31), 15); v.deck(alley, 16); s.wet(alley, 0.75, 0)
		local roofs = s.lane("Roofs", -s.Side, 18)
		v.jump(roofs, s.get(3.5, 6), -3, -1.5); v.tiles(roofs, 12)
		v.jump(roofs, s.get(3.5, 6), -3, 3); v.deck(roofs, 12); s.wet(roofs, 0.5, 0, true)
		v.jump(roofs, s.get(4, 6), -3.5, -3); v.tiles(roofs, 12)
		v.jump(roofs, s.get(4, 6), -3, 1.5); v.deck(roofs, 12); v.fence(roofs, 0.55)
	end,

	-- Drums on posts. Or long decks full of things to jump over and slide under.
	Drums = function(s)
		local high = s.lane("High", s.Side, 15)
		v.jump(high, 4); v.deck(high, 10)
		v.pads(high, 3, s.get(13, 15.5), 1); v.deck(high, 11)
		local alley = s.lane("Alley", 0, 10)
		v.dive(alley, 12); v.bars(alley, 1); v.bridge(alley, 12); s.wet(alley, 0.35, 2.4) -- to the side, so the way around it still leads onto the drum
		v.bounce(alley, 4, 8); v.tiles(alley, 10)
		local roofs = s.lane("Roofs", -s.Side, 18)
		v.jump(roofs, s.get(3.5, 5.5)); v.deck(roofs, 25)
		v.fence(roofs, 0.25); v.beam(roofs, 0.58); v.block(roofs, 0.88, -2, 6, 3, 4)
		v.jump(roofs, s.get(4, 6), 1.5, -1); v.deck(roofs, 21); v.beam(roofs, 0.32); s.trap(roofs, 0.72, -2.8)
		v.jump(roofs, s.get(4, 6), -1, 1); v.tiles(roofs, 11)
	end,

	-- From wall to wall.
	Zigzag = function(s)
		local high = s.lane("High", s.Side, 15)
		v.jump(high, 4); v.deck(high, 9)
		v.zigzag(high, s.get(41, 46), 1); v.deck(high, 14, WALLS_DECK)
		local alley = s.lane("Alley", 0, 10)
		v.dive(alley, 12); v.pads(alley, 2, s.get(13, 14.5)); v.bridge(alley, 12)
		v.bounce(alley, 4, 8); v.deck(alley, 10); s.trap(alley, 0.5, -2.4)
		local roofs = s.lane("Roofs", -s.Side, 18)
		v.jump(roofs, s.get(3.5, 5.5), 2.5, 1.5); v.deck(roofs, 12); v.block(roofs, 0.5, 3, 4, 3.2, 4)
		v.jump(roofs, 4, -2.5, -1.5); v.plank(roofs, 15, s.get(4.6, 3.4))
		v.jump(roofs, s.get(3.5, 5), 2.5, -1.5); v.deck(roofs, 12); s.wet(roofs, 0.5, 0)
		v.jump(roofs, s.get(4, 6), -2.5, 1.5); v.tiles(roofs, 11)
	end,

	-- A steep roof to slide down, for a very long jump.
	Slide = function(s)
		local high = s.lane("High", s.Side, 15)
		v.jump(high, 4, 5); v.deck(high, 11)
		v.slope(high, 24, 8)
		v.jump(high, s.get(11, 14), 2.5); v.deck(high, 18, 16); s.wet(high, 0.72, 0, true)
		local alley = s.lane("Alley", 0, 10)
		v.dive(alley, 12); s.seals(alley, 7.5, -1); v.deck(alley, 11); v.fence(alley, 0.55)
		v.jump(alley, s.get(4.5, 6.5), -1); v.deck(alley, 11); s.trap(alley, 0.5, 2.4)
		local roofs = s.lane("Roofs", -s.Side, 18)
		v.jump(roofs, s.get(3.5, 5.5), 0, -1); v.deck(roofs, 13); v.block(roofs, 0.5, 0, 5, 3.2, 4)
		v.jump(roofs, s.get(4, 6), 1.5, 2.5); v.tiles(roofs, 12)
		v.jump(roofs, s.get(4, 6), -1.5, -3); v.deck(roofs, 13); v.beam(roofs, 0.5)
		v.jump(roofs, s.get(4, 6), 0, 1.5); v.deck(roofs, 11); s.wet(roofs, 0.5, 0)
	end,

	-- A drum, a pole high over the drop, and a long way down.
	Crane = function(s)
		local high = s.lane("High", s.Side, 15)
		v.jump(high, 4); v.deck(high, 15)
		v.bounce(high, s.get(3, 4.5), 10); v.deck(high, 9, 10)
		v.bars(high, 1, nil, -10); v.deck(high, 13, 16); s.trap(high, 0.7, 2.6, true)
		local alley = s.lane("Alley", 0, 10)
		v.dive(alley, 9); v.wall(alley, s.get(31, 36), 1); v.bridge(alley, 13, WALL_BRIDGE)
		v.bounce(alley, 4, 8, true); v.deck(alley, 9, WALL_BRIDGE + 2); s.wet(alley, 0.5, 0, true)
		local roofs = s.lane("Roofs", -s.Side, 18)
		v.jump(roofs, s.get(3.5, 5.5), 0, 1.5); v.deck(roofs, 14); v.fence(roofs, 0.45)
		v.climb(roofs, 7); v.deck(roofs, 12); s.trap(roofs, 0.5, 2.5)
		v.jump(roofs, s.get(4, 6), -3.5, -3); v.tiles(roofs, 12)
		v.jump(roofs, s.get(4, 6), -3.5, 1.5); v.tiles(roofs, 12)
	end,
}

----------------------------------------------------------------------
-- The stages
----------------------------------------------------------------------
-- "Market" is the big market roof, "Terrace" a row of flat roofs, and "Gorge" the big leap.
-- Between two sections there is always one of them.
-- Stairs lead up over the village and Leap leads down again, so they need each other. The lengths have to fit:
-- VillageRoutes.get says so if they don't. IsMirrored swaps left and right in the whole stage, so nobody has to
-- cross it to stay on the same kind of route.
local HARD_FROM, HARD_TO = 0, 0.75 -- how hard the first and the last stage are, from 0 to 1
local TRAPS_FROM, MORE_TRAPS_FROM = 3, 7 -- the stages with trap doors and wet spots, and with twice as many

local STAGES: { { Name: string, IsMirrored: boolean?, Row: { string } } } = {
	{ Name = "First roofs", Row = { "Tiles", "Terrace", "Banners", "Gorge", "Poles", "Terrace", "Drums", "Gorge", "Slide", "Terrace", "Zigzag" } },
	{ Name = "Festival road", IsMirrored = true, Row = { "Poles", "Terrace", "Drums", "Gorge", "Tiles", "Terrace", "Banners", "Gorge", "Zigzag", "Terrace", "Slide" } },
	{ Name = "The old watchtower", Row = { "Banners", "Terrace", "Watchtower", "Gorge", "Tiles", "Terrace", "Crane", "Gorge", "Poles", "Terrace", "Drums" } },
	{ Name = "Seal stairs", IsMirrored = true, Row = { "Crane", "Terrace", "Stairs", "Gorge", "Zigzag", "Market", "Leap", "Gorge", "Tiles" } },
	{ Name = "Drums in the night", Row = { "Zigzag", "Terrace", "Tiles", "Gorge", "Drums", "Market", "Watchtower", "Gorge", "Slide" } },
	{ Name = "Burning street", IsMirrored = true, Row = { "Stairs", "Terrace", "Zigzag", "Gorge", "Leap", "Market", "Slide", "Gorge", "Banners" } },
	{ Name = "The long slide", Row = { "Slide", "Terrace", "Banners", "Gorge", "Stairs", "Market", "Crane", "Gorge", "Leap" } },
	{ Name = "Away from the cliff", IsMirrored = true, Row = { "Crane", "Terrace", "Stairs", "Gorge", "Watchtower", "Market", "Leap", "Gorge", "Drums" } },
	{ Name = "Ten shadows", Row = { "Watchtower", "Terrace", "Slide", "Gorge", "Zigzag", "Market", "Stairs", "Gorge", "Leap" } },
	{ Name = "Red moon run", IsMirrored = true, Row = { "Stairs", "Terrace", "Drums", "Gorge", "Leap", "Market", "Crane", "Gorge", "Zigzag" } },
}

----------------------------------------------------------------------
-- Putting a stage together
----------------------------------------------------------------------
local START = 17 -- where the start roof ends
local FINISH, FINISH_UP = VillageSize.Finish.Along, VillageSize.Finish.Up -- where the end platform begins
local SHARED: { [string]: { Wide: number, Long: number } } = {
	Terrace = { Wide = 112, Long = 14 },
	Market = { Wide = 112, Long = 28 },
	-- Where the routes part after the start, and come together before the finish. Those two are narrow.
	First = { Wide = 112, Long = 24 },
	Last = { Wide = 112, Long = 18 },
}
local START_WIDE = 15.2 -- studs from its middle to its side
local WING = { Wide = 13, Long = 12 }
local LEAST_GROW, MOST_GROW = 0.6, 1.65
local SIDE = 46 -- studs from the middle to the outer routes
local GATE_WIDE = 17 -- as wide as the outer routes, so nobody runs past a gate by accident
-- A gorge, with the roofs before and after it. Players land running, so the one after it is long.
local GORGE = { Before = 14, Easy = 46, Hard = 54, After = 28, Land = 6, Time = 2.9, High = 20 }
local FINISH_WIDE = 17 -- studs from the middle where players land on the end platform
local PUDDLES = false -- true brings back Crisp1237's wet spots. AsianPo asked to take them out on 2026-12-25
local PUDDLE = 2.2 -- studs from the middle of a wet spot to its edge

local VillageRoutes = {}

VillageRoutes.On = VillageSize.On -- false brings back the first routes, by Crisp1237, with their trap doors and wet spots
VillageRoutes.Start, VillageRoutes.Finish = START, FINISH
VillageRoutes.PanelHigh, VillageRoutes.LineAbove, VillageRoutes.Dive = PANEL_HIGH, LINE_ABOVE, DIVE
VillageRoutes.Feet = FEET
VillageRoutes.SectionNames = {} :: { string }
for name in SECTIONS do
	table.insert(VillageRoutes.SectionNames, name)
end
table.sort(VillageRoutes.SectionNames)

local function mirrorSpot(spot: Vector3): Vector3
	return spot * Vector3.new(-1, 1, 1)
end

local function mirrorAll(spots: { Vector3 }?): { Vector3 }?
	if not spots then
		return nil
	end
	local other = {}
	for index, spot in spots do
		other[index] = mirrorSpot(spot)
	end
	return other
end

local function mirror(piece: Piece)
	piece.X = -piece.X
	piece.ToX = if piece.ToX then -piece.ToX else nil
	piece.Side = if piece.Side then -piece.Side else nil
	piece.Exit = if piece.Exit then mirrorSpot(piece.Exit) else nil
	piece.Spots = mirrorAll(piece.Spots)
end

local function getHard(stage: number): number
	return HARD_FROM + (HARD_TO - HARD_FROM) * (stage - 1) / (#STAGES - 1)
end

-- Runs the design of a section. grow says how much longer the roofs of each route have to be, and traps how
-- many trap doors and wet spots there are: 0 for none, 1 for some, and 2 for all.
local function draw(name: string, hard: number, side: number, along: number, up: number, grow: { [string]: number }, traps: number): ({ Runner }, number)
	local own: { Piece } = {}
	local runners: { Runner } = {}
	local function hazard(kind: string, r: Runner, share: number, out: number, isLate: boolean?)
		if traps < (if isLate then 2 else 1) or (kind == "Wet" and not PUDDLES) then
			return
		end
		local on = r.Last :: Piece
		-- For a wet spot, Wide is how far it reaches, and Long how far it is to the closest edge of the roof.
		local edge = math.min(on.Wide / 2 - math.abs(out), on.Long * math.min(share, 1 - share))
		local isWet = kind == "Wet"
		add(r, { Kind = kind, X = on.X + out, Along = on.Along + on.Long * share, Up = on.Up, Wide = if isWet then PUDDLE else TRAP, Long = if isWet then edge else TRAP })
	end
	local section: Section = {
		Rise = 0,
		Side = side,
		get = function(easy, hardest)
			return easy + (hardest - easy) * hard
		end,
		lane = function(lane, x, wide)
			local runner: Runner = { Name = lane, X = x, Along = along, Up = up, Wide = wide, Grow = grow[lane] or 1, Roofs = 0, Ways = {}, Pieces = own }
			table.insert(runners, runner)
			return runner
		end,
		seals = function(r, rise, first, least)
			local count = math.max(3 + math.floor(hard * 2.4 + 0.5), least or 3)
			v.seals(r, count, rise, first, 0.95 - 0.4 * hard, 2 + math.floor(hard * 2.9))
		end,
		trap = function(r, share, out, isLate)
			hazard("Trap", r, share, out, isLate)
		end,
		wet = function(r, share, out, isLate)
			hazard("Wet", r, share, out, isLate)
		end,
	}
	SECTIONS[name](section)
	return runners, section.Rise
end

local function getEndGap(hard: number): number
	return 6 + 3 * hard
end

-- How long a section is by itself, up to the shared roof after it.
function VillageRoutes.getLength(name: string, hard: number): number
	local far, count = 0, 0
	for _, runner in (draw(name, hard, SIDE, 0, 0, {}, 0)) do
		far += runner.Along
		count += 1
	end
	return far / count + getEndGap(hard)
end

-- Adds a gorge with a gate for each route. up is the height of both sides. Returns the routes over it.
local function addGorge(pieces: { Piece }, hard: number, side: number, along: number, up: number, long: number): { Lane }
	local lanes: { Lane } = {}
	for other = -1, 1, 2 do -- railings between the gates
		table.insert(pieces, { Kind = "Fence", X = other * SIDE / 2, Along = along - 1.2, Up = up, Wide = SIDE - GATE_WIDE, Long = 1 })
	end
	for _, lane in { { "Roofs", -side }, { "Alley", 0 }, { "High", side } } :: { { any } } do
		local x = lane[2]
		table.insert(pieces, { Kind = "Mark", X = x, Along = along - 6.5, Up = up, Wide = 6, Long = 6 })
		table.insert(pieces, { Kind = "Gate", X = x, Along = along, Up = up, Wide = GATE_WIDE, Long = long, High = GORGE.High, ToX = x, ToAlong = along + long + GORGE.Land, ToUp = up, Time = GORGE.Time, Keys = 2 + math.floor(hard * 2.9) })
		table.insert(lanes, { Name = lane[1], Ways = { { Do = "Soar", X = x, From = along, Up = up, ToX = x, To = along + long, ToUp = up } } })
	end
	return lanes
end

-- Adds one section to the pieces, exactly this long. Returns its routes.
local function addSection(pieces: { Piece }, name: string, isMirrored: boolean?, hard: number, side: number, along: number, up: number, long: number, nextUp: number, traps: number): { Lane }
	local gap = getEndGap(hard)
	local grow: { [string]: number } = {}
	for _, runner in (draw(name, hard, side, along, up, {}, 0)) do
		local missing = along + long - gap - runner.Along
		local needed = 1 + missing / runner.Roofs
		grow[runner.Name] = needed
		if needed > MOST_GROW or needed < LEAST_GROW then
			warn(`Section {name}: the roofs of {runner.Name} have to be {math.round(needed * 100) / 100} times as long`)
		end
	end
	local runners = draw(name, hard, side, along, up, grow, traps)
	local lanes: { Lane } = {}
	for _, runner in runners do
		begin(runner, "Jump")
		runner.Along, runner.Up = along + long, nextUp
		arrive(runner)
		table.insert(lanes, { Name = runner.Name, Ways = runner.Ways })
	end
	if isMirrored then
		for _, piece in runners[1].Pieces do
			mirror(piece)
		end
		for _, lane in lanes do
			for _, way in lane.Ways do
				way.X, way.ToX = -way.X, -way.ToX
				way.Side = if way.Side then -way.Side else nil
				way.Spots = mirrorAll(way.Spots)
			end
		end
	end
	local own = runners[1].Pieces
	table.move(own, 1, #own, #pieces + 1, pieces)
	return lanes
end

local made: { [number]: Layout } = {}

function VillageRoutes.get(stage: number): Layout
	if made[stage] then
		return made[stage]
	end
	local entry = STAGES[stage]
	local hard = getHard(stage)
	local traps = if stage >= MORE_TRAPS_FROM then 2 elseif stage >= TRAPS_FROM then 1 else 0
	-- What is left after everything is as long as it is written goes to all sections.
	local lastGap = getEndGap(hard)
	local gorge = GORGE.Easy + (GORGE.Hard - GORGE.Easy) * hard
	local left, sections, rise = FINISH - START - SHARED.First.Long - SHARED.Last.Long - lastGap, 0, 0
	for _, name in entry.Row do
		if name == "Gorge" then
			left -= GORGE.Before + gorge + GORGE.After
		elseif SHARED[name] then
			left -= SHARED[name].Long
		else
			left -= VillageRoutes.getLength(name, hard)
			sections += 1
			local _, up = draw(name, hard, SIDE, 0, 0, {}, 0)
			rise += up
		end
	end
	local more, moreUp = left / sections, (FINISH_UP - rise) / sections

	-- The start roof is narrow, so there are others on both sides of it, for everyone who cuts the corner.
	local pieces: { Piece } = {}
	for side = -1, 1, 2 do
		for index = 1, 2 do
			table.insert(pieces, { Kind = "Deck", X = side * (START_WIDE + WING.Wide * (index - 0.5)), Along = START - WING.Long, Up = 0, Wide = WING.Wide, Long = WING.Long })
		end
	end
	local all: { { Name: string, Lanes: { Lane } } } = {}
	local along, up = START, 0
	local function addWide(size: { Wide: number, Long: number })
		table.insert(pieces, { Kind = "Terrace", X = 0, Along = along, Up = up, Wide = size.Wide, Long = size.Long })
		along += size.Long
	end
	addWide(SHARED.First)
	for _, name in entry.Row do
		local shared = SHARED[name]
		if name == "Gorge" then
			addWide({ Wide = SHARED.Terrace.Wide, Long = GORGE.Before })
			table.insert(all, { Name = name, Lanes = addGorge(pieces, hard, if entry.IsMirrored then -SIDE else SIDE, along, up, gorge) })
			along += gorge
			addWide({ Wide = SHARED.Terrace.Wide, Long = GORGE.After })
		elseif shared then
			table.insert(pieces, { Kind = name, X = 0, Along = along, Up = up, Wide = shared.Wide, Long = shared.Long })
			along += shared.Long
		else
			local long = VillageRoutes.getLength(name, hard) + more
			local _, own = draw(name, hard, SIDE, 0, 0, {}, 0)
			local nextUp = up + own + moreUp
			table.insert(all, { Name = name, Lanes = addSection(pieces, name, entry.IsMirrored, hard, SIDE, along, up, long, nextUp, traps) })
			along, up = along + long, nextUp
		end
	end
	addWide(SHARED.Last)
	for _, lane in all[#all].Lanes do
		local x = lane.Ways[#lane.Ways].ToX
		table.insert(lane.Ways, { Do = "Jump", X = math.clamp(x, -FINISH_WIDE, FINISH_WIDE), From = along, Up = up, ToX = math.clamp(x, -FINISH_WIDE, FINISH_WIDE), To = FINISH, ToUp = FINISH_UP })
	end
	made[stage] = { Name = entry.Name, Pieces = pieces, Sections = all }
	return made[stage]
end

-- Where the trap doors and wet spots of a stage are, written like Traps and Wet in VillageData: for
-- Simulation/Trips and Client/VillageHazards, by Crisp1237.
local hazards: { Traps: { { { number } } }, Wet: { { { number } } } } = { Traps = {}, Wet = {} }
for stage = 1, if VillageRoutes.On then #STAGES else 0 do
	local traps, wet = {}, {}
	for _, piece in VillageRoutes.get(stage).Pieces do
		if piece.Kind == "Trap" then
			table.insert(traps, { piece.X, piece.Along, piece.Up, 0, 0 })
		elseif piece.Kind == "Wet" then
			table.insert(wet, { piece.X, piece.Along, piece.Up, piece.Wide, piece.Long })
		end
	end
	hazards.Traps[stage], hazards.Wet[stage] = traps, wet
end
if not VillageRoutes.On then
	hazards = { Traps = VillageData.Traps, Wet = if PUDDLES then VillageData.Wet else {} }
end

function VillageRoutes.getTraps(stage: number): { { number } }
	return hazards.Traps[stage] or {}
end
function VillageRoutes.getWet(stage: number): { { number } }
	return hazards.Wet[stage] or {}
end

return VillageRoutes
