--!strict
-- The parkours of every level. Players get another one after every delivery. IslandService
-- picks them, and MapBuilder builds them.
--
-- A level has a few hand-made sections, and each parkour is a different row of them. So a new
-- section can be used in many parkours, and every parkour is about as long as the others.

export type Step = {
	Gap: number, -- studs to jump from the platform before
	Length: number,
	Width: number,
	X: number, -- sideways position on the island
	Rise: number, -- height gained from the platform before

	-- At most one of these. Simulation/CourseMotion does the moving.
	Slide: number?, -- moves this many studs to each side
	Spinner: boolean?, -- a bar turns on top, to jump over
	Vanish: boolean?, -- comes and goes, flashing first
	Period: number?, -- seconds for one full movement
	Phase: number?, -- where in the movement it starts, from 0 to 1
}

export type Course = {
	Name: string, -- for us, players don't see it
	Steps: { Step },
	LastGap: number, -- from the last step to the end platform
}

type Layout = { Name: string, Sections: { number } } -- a negative number is the section mirrored
type Level = {
	Start: Step,
	LastGap: number,
	Sections: { { Step } },
	Layouts: { Layout },
}

local function pad(gap: number, length: number, width: number, x: number, rise: number): Step
	return { Gap = gap, Length = length, Width = width, X = x, Rise = rise }
end

local function raft(gap: number, length: number, width: number, rise: number, slide: number, period: number, phase: number?): Step
	return { Gap = gap, Length = length, Width = width, X = 0, Rise = rise, Slide = slide, Period = period, Phase = phase }
end

local function blink(gap: number, size: number, x: number, rise: number, period: number, phase: number?): Step
	return { Gap = gap, Length = size, Width = size, X = x, Rise = rise, Vanish = true, Period = period, Phase = phase }
end

local function bar(gap: number, size: number, rise: number, period: number, phase: number?): Step
	return { Gap = gap, Length = size, Width = size, X = 0, Rise = rise, Spinner = true, Period = period, Phase = phase }
end

-- A default jump clears about 7 studs with one fighter and 4 with five. Every parkour must be
-- possible with one fighter, no boosts and no abilities, within the level's RunTime in
-- Shared/Config. Nothing may be more than 11 studs from the middle, also while it slides.
-- Sections begin and end near the middle, so any two of them fit together.
local LEVELS: { Level } = {
	{ -- Level 1: small platforms, a few beams and one slow raft. Short jumps, for a stack of five
		Start = pad(3, 9, 12, 0, 0),
		LastGap = 4,
		Sections = {
			{ pad(4, 6, 8, 4, 0), pad(4, 6, 7, -1, 1.5), pad(4.5, 6, 7, -5, 0), pad(4, 6, 7, 0, 0) }, -- 1: bends
			{ pad(4, 4.5, 6, -3, 0), pad(4, 4.5, 6, 2, 0), pad(4, 4.5, 6, -2, 1.5), pad(4, 4.5, 6, 1, 0), pad(4, 5, 6, 0, -1.5) }, -- 2: stones
			{ pad(3.5, 5.5, 7, 2, 2), pad(3.5, 5.5, 7, -1, 2), pad(3.5, 5.5, 7, 2, 2), pad(4.5, 6, 8, 0, -3) }, -- 3: stairs
			{ pad(4, 14, 4, -2, 0), pad(4, 6, 7, 1, 0), pad(4, 12, 4, 3, 1.5), pad(4, 6, 7, 0, -1.5) }, -- 4: beams
			{ pad(4, 6, 7, 2, 0), raft(4, 8, 8, 0, 4, 6), pad(4, 6, 7, -2, 1.5), pad(4.5, 5.5, 6, 0, 0) }, -- 5: a raft
			{ pad(3.5, 5.5, 6, -4.5, 0), pad(3.5, 5.5, 6, 3.5, 0), pad(3.5, 5.5, 6, -4.5, 1.5), pad(3.5, 5.5, 6, 3.5, 0), pad(4, 6, 7, 0, 0) }, -- 6: zigzag
			{ pad(4, 6, 7, -2, 1.5), pad(4, 5.5, 6, 1, 1.5), pad(4.5, 6, 7, 3, -2.5), pad(4.5, 6, 7, 0, -1.5) }, -- 7: a hill
		},
		Layouts = {
			{ Name = "Bends and beams", Sections = { 1, 4, 3, 5 } },
			{ Name = "Zigzag", Sections = { 6, 2, -5, 7 } },
			{ Name = "Staircase", Sections = { 3, -1, 5, 4 } },
			{ Name = "Long bridges", Sections = { 4, 7, -4, -5 } },
			{ Name = "Stepping stones", Sections = { 2, 5, 6, -2 } },
		},
	},
	{ -- Level 2: thin beams, longer jumps, steps up and down, and slow rafts
		Start = pad(4, 8, 9, 0, 0),
		LastGap = 5,
		Sections = {
			{ pad(5, 12, 3, 0, 0), pad(5.5, 5, 6, 4, 1.5), pad(5.5, 5, 5, 0, 0), pad(5.5, 5, 5, -3, -1.5) }, -- 1: beam and steps
			{ pad(5, 11, 3, -3, 0), pad(4.5, 11, 3, 2.5, 0), pad(4.5, 11, 3, -2.5, 1.5), pad(5.5, 5, 6, 0, 0) }, -- 2: beam weave
			{ pad(5, 5, 5.5, -5, 0), pad(4.5, 5, 5.5, 2, 1.5), pad(4.5, 5, 5.5, -5, 0), pad(4.5, 5, 5.5, 2, 1.5), pad(5.5, 5, 6, 0, -3) }, -- 3: switchback
			{ pad(5, 5, 6, 2, 2), pad(5, 5, 6, -1, 2), pad(5, 5, 5.5, 2, 2), pad(6, 6, 6, 0, -4) }, -- 4: climb
			{ raft(5, 8, 7, 0, 5, 5.5), pad(5, 5, 6, 3, 0), raft(5, 8, 7, 1.5, 5, 5.5, 0.5), pad(5.5, 5, 6, -1, 0) }, -- 5: rafts
			{ pad(5, 20, 3, 2, 0), pad(5.5, 5, 5, -2, 1.5), pad(6, 5, 5, 1, 0), pad(5.5, 5, 5, 0, -1.5) }, -- 6: long beam
			{ pad(5, 4, 4.5, -3, 0), pad(5, 4, 4.5, 1, 0), pad(5, 4, 4.5, -2, 1.5), pad(5, 4, 4.5, 2, 0), pad(5.5, 5, 6, 0, 0) }, -- 7: stones
		},
		Layouts = {
			{ Name = "Beams and rafts", Sections = { 1, 5, 3, 6 } },
			{ Name = "Three long beams", Sections = { 6, 2, -5, -6 } },
			{ Name = "Switchback", Sections = { 3, 4, 5, -3 } },
			{ Name = "Up and over", Sections = { 4, 1, -4, 5 } },
			{ Name = "Beam weave", Sections = { 2, 7, 5, -2 } },
		},
	},
	{ -- Level 3: fast rafts, small landings, and the first turning bar
		Start = pad(4, 9, 9, 0, 0),
		LastGap = 5,
		Sections = {
			{ raft(5, 8, 7.5, 0, 6, 4.5), pad(5, 5, 6, 3, 1.5), raft(5, 8, 7.5, 0, 6, 4.5, 0.5), pad(5.5, 5, 6, -2, 0) }, -- 1: rafts
			{ raft(5, 7.5, 8, 0, 5, 5), raft(5, 7.5, 8, 0, 5, 5, 0.88), raft(5, 7.5, 8, 1.5, 5, 5, 0.76), pad(5.5, 5, 6, 0, 0) }, -- 2: three in a row
			{ pad(5, 5, 5.5, -3, 0), bar(5, 11, 0, 4.5), pad(5.5, 5, 5.5, 3, 1.5), pad(5.5, 5, 5.5, 0, -1.5) }, -- 3: a bar
			{ raft(5, 12, 4.5, 0, 6, 5.5), pad(5, 5, 6, 0, 1.5), raft(5, 12, 4.5, 0, 6, 5.5, 0.4), pad(5.5, 5, 6, 2, 0) }, -- 4: ferries
			{ pad(5, 5, 6, 2, 2), raft(5, 8, 7, 2, 5, 4.5, 0.3), pad(5, 5, 6, -2, 2), pad(6, 6, 6, 0, -4) }, -- 5: uphill
			{ pad(5, 12, 3, -2, 0), raft(5, 8, 7, 0, 7, 5, 0.6), pad(5, 12, 3, 2, 1.5), pad(5.5, 5, 6, 0, 0) }, -- 6: beams and a raft
		},
		Layouts = {
			{ Name = "Four rafts", Sections = { 1, 3, 4, 5 } },
			{ Name = "Raft train", Sections = { 2, 6, 1, -3 } },
			{ Name = "Long ferries", Sections = { 4, -5, 2, 3 } },
			{ Name = "Rafts uphill", Sections = { 5, 1, -6, 3 } },
			{ Name = "Wide swings", Sections = { 6, 4, 3, -1 } },
		},
	},
	{ -- Level 4: turning bars and vanishing platforms, several in a row
		Start = pad(4, 8, 8, 0, 0),
		LastGap = 5.5,
		Sections = {
			{ blink(5, 6.5, 0, 0, 3.6), pad(5, 5, 6, 3, 0), blink(5.5, 6.5, 0, 1.5, 3.6, 0.4), pad(5, 5, 5.5, -2, 0) }, -- 1: blinks
			{ bar(5, 12, 0, 3.4), pad(5.5, 5, 5.5, 3, 1.5), bar(5, 12, 0, 3.4, 0.5), pad(5.5, 5, 5.5, 0, 0) }, -- 2: two bars
			{ blink(5, 6.5, 0, 0, 3.6), blink(5, 6.5, 2, 0, 3.6, 0.78), blink(5, 6.5, -1, 1.5, 3.6, 0.56), pad(5.5, 5.5, 6, 0, 0) }, -- 3: a wave of blinks
			{ raft(5, 8, 7, 0, 6, 4.5), blink(5, 6.5, 0, 0, 3.6, 0.2), pad(5, 5, 5.5, 2, 1.5), pad(5.5, 12, 3, 0, 0) }, -- 4: raft and blink
			{ pad(5, 5, 6, -2, 2), blink(5, 6.5, 0, 2, 3.6, 0.3), pad(5, 5, 6, 2, 2), pad(6, 6, 6, 0, -4) }, -- 5: climb
			{ pad(5, 14, 3, 2, 0), bar(5, 11, 1.5, 3.2, 0.25), blink(5.5, 6.5, 0, 0, 3.6, 0.6), pad(5, 5, 5.5, 0, -1.5) }, -- 6: beam and bar
		},
		Layouts = {
			{ Name = "Bars and blinks", Sections = { 1, 2, 3, 5 } },
			{ Name = "Blink wave", Sections = { 3, 4, 6, -1 } },
			{ Name = "Four bars", Sections = { 2, 5, -2, 1 } },
			{ Name = "Raft crossing", Sections = { 4, 3, -6, 1 } },
			{ Name = "Climbing blinks", Sections = { 5, 6, -4, 3 } },
		},
	},
	{ -- Level 5: everything together, smaller, faster and longer
		Start = pad(4.5, 7, 7, 0, 0),
		LastGap = 6,
		Sections = {
			{ raft(5.5, 7, 6, 0, 6.5, 3.8), pad(5.5, 4.5, 5, 2, 1.5), blink(5.5, 5.5, 0, 0, 3.2, 0.3), pad(5.5, 4.5, 5, -2, 0) }, -- 1: raft and blink
			{ bar(5.5, 12, 0, 2.8), blink(5.5, 5.5, 0, 1.5, 3.2, 0.5), pad(5.5, 4.5, 5, 2, 0), pad(6, 4.5, 5, -1, 0) }, -- 2: bar and blink
			{ blink(5.5, 5.5, 0, 0, 3.2), blink(5.5, 5.5, 1.5, 0, 3.2, 0.75), blink(5.5, 5.5, -1, 1.5, 3.2, 0.5), pad(5.5, 4.5, 5, 0, 0) }, -- 3: a wave of blinks
			{ pad(5.5, 14, 2.5, 0, 0), raft(5.5, 7, 6, 0, 6, 3.8, 0.4), pad(5.5, 14, 2.5, 1, 1.5), pad(5.5, 4.5, 5, 0, 0) }, -- 4: thin beams
			{ raft(5.5, 7, 6.5, 0, 5, 4), raft(5.5, 7, 6.5, 1.5, 5, 4, 0.87), pad(5.5, 4.5, 5, 0, 0), bar(5.5, 12, 0, 2.8, 0.3) }, -- 5: rafts and a bar
			{ pad(5, 4.5, 5, 2, 2.5), pad(5, 4.5, 5, -1, 2.5), blink(5, 5.5, 1, 2, 3.2, 0.2), pad(6, 6, 6, 0, -5) }, -- 6: climb
			{ pad(5.5, 3.5, 4, -2, 0), pad(5.5, 3.5, 4, 1, 0), pad(5.5, 3.5, 4, -1, 1.5), pad(5.5, 4.5, 5, 0, 0) }, -- 7: stones
		},
		Layouts = {
			{ Name = "A bit of everything", Sections = { 1, 2, 4, 3, 6 } },
			{ Name = "Beam start", Sections = { 4, 5, 1, 7, -2 } },
			{ Name = "Bar first", Sections = { 2, 1, 7, -4, 5 } },
			{ Name = "Quick blinks", Sections = { 3, 6, 5, -1, 7 } },
			{ Name = "High road", Sections = { 6, 4, 3, 2, -5 } },
		},
	},
}

local CourseLayouts = {}

CourseLayouts.LevelCount = #LEVELS

-- How many different parkours a level has. Each can also be mirrored.
function CourseLayouts.getCount(level: number): number
	return #LEVELS[level].Layouts
end

local function mirror(step: Step): Step
	local copy = table.clone(step)
	copy.X = -step.X
	if step.Slide then
		copy.Phase = ((step.Phase or 0) + 0.5) % 1 -- starts towards the other side
	end
	return copy
end

function CourseLayouts.get(level: number, index: number, mirrored: boolean): Course
	local entry = LEVELS[level]
	local layout = entry.Layouts[index]
	local steps: { Step } = { table.clone(entry.Start) }
	for _, number in layout.Sections do
		for _, step in entry.Sections[math.abs(number)] do
			table.insert(steps, if (number < 0) ~= mirrored then mirror(step) else table.clone(step))
		end
	end
	return { Name = layout.Name, Steps = steps, LastGap = entry.LastGap }
end

return CourseLayouts
