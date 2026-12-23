--!strict
-- The parkours: one for every stage of every world, always the same one, from easy to hard.
-- IslandService picks them, and MapBuilder builds them.
--
-- A world has a few hand-made sections, and each stage is a different row of them. On top of
-- that, HARDER makes the jumps a little wider, the platforms smaller and the movement faster
-- with every stage.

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

type Stage = { Name: string, Sections: { number } } -- a negative number is the section mirrored
type World = {
	Start: Step,
	LastGap: number,
	Sections: { { Step } },
	Stages: { Stage }, -- as many as each world has in Shared/Config
}

-- From the first stage of a world to its last. The sections below are in between.
local HARDER = {
	Gap = { -0.5, 0.4 }, -- studs added to every jump
	Platform = { 1.15, 0.9 }, -- these three are multiplied
	Moving = { 1.1, 0.95 }, -- rafts and vanishing platforms
	Period = { 1.2, 0.9 },
}
local BEAM = 7 -- anything longer is a beam, and only its width changes
local THINNEST = 2.4 -- studs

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
-- possible with one fighter, no boosts and no abilities, within the world's RunTime in
-- Shared/Config. Nothing may be more than 11 studs from the middle, also while it slides.
-- Sections begin and end near the middle, so any two of them fit together. A whole course can be
-- 320 studs long, with its end platform.
local WORLDS: { World } = {
	{ -- World 1: small platforms, a few beams and one slow raft. Short jumps, for a stack of five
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
			{ pad(3.5, 5.5, 6, 4, 2), pad(3.5, 5.5, 6, 5, 2), pad(3.5, 5.5, 6, 0, 2), pad(4, 5.5, 6, -4, -2.5), pad(4.5, 6, 7, 0, -3.5) }, -- 8: a tower
			{ raft(4, 8, 8, 0, 4, 6.5), pad(4, 6, 7, 3, 1.5), raft(4, 8, 8, 0, 4, 6.5, 0.5), pad(4.5, 6, 7, 0, -1.5) }, -- 9: two rafts
		},
		Stages = {
			{ Name = "First steps", Sections = { 1, 7, 2 } },
			{ Name = "Up the stairs", Sections = { 2, 3, -1 } },
			{ Name = "Zigzag", Sections = { 6, 1, 7 } },
			{ Name = "First beams", Sections = { 1, 4, 3, -2 } },
			{ Name = "The raft", Sections = { 2, 5, 6, 1 } },
			{ Name = "The tower", Sections = { 8, 4, -1, 5 } },
			{ Name = "Two rafts", Sections = { 6, 7, 9, 4 } },
			{ Name = "Long way up", Sections = { 4, 8, -5, 6, 2 } },
			{ Name = "Rafts and beams", Sections = { 9, -6, 4, 3, 7 } },
			{ Name = "Ninja test", Sections = { 5, 8, -4, 9, -6 } },
		},
	},
	{ -- World 2: thin beams, longer jumps, steps up and down, and slow rafts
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
			{ pad(5, 5, 4.5, -3, 1.5), pad(5, 12, 3, 0, 0), pad(5, 5, 4.5, 3, 1.5), pad(5.5, 5, 6, 0, -3) }, -- 8: over a beam
			{ raft(5, 8, 7.5, 0, 5, 6), raft(5, 8, 7.5, 0, 5, 6, 0.88), pad(5, 5, 6, 2, 1.5), pad(5.5, 5, 6, 0, -1.5) }, -- 9: two rafts in a row
		},
		Stages = {
			{ Name = "Stones", Sections = { 7, 4, 3 } },
			{ Name = "Beam start", Sections = { 1, 3, 7 } },
			{ Name = "Switchback", Sections = { 3, -1, 4 } },
			{ Name = "Beam weave", Sections = { 8, 7, 2, -3 } },
			{ Name = "Rafts", Sections = { 5, 1, 4, -7 } },
			{ Name = "Up and over", Sections = { 2, 8, 5, 3 } },
			{ Name = "The long beam", Sections = { 6, 9, -1, 4 } },
			{ Name = "Beam road", Sections = { 8, 5, -3, 6, 7 } },
			{ Name = "Raft pairs", Sections = { 9, -2, 4, 5, -1 } },
			{ Name = "The bell road", Sections = { 6, -8, 9, 2, -5 } },
		},
	},
	{ -- World 3: fast rafts, small landings, and the first turning bar
		Start = pad(4, 9, 9, 0, 0),
		LastGap = 5,
		Sections = {
			{ raft(5, 8, 7.5, 0, 6, 4.5), pad(5, 5, 6, 3, 1.5), raft(5, 8, 7.5, 0, 6, 4.5, 0.5), pad(5.5, 5, 6, -2, 0) }, -- 1: rafts
			{ raft(5, 7.5, 8, 0, 5, 5), raft(5, 7.5, 8, 0, 5, 5, 0.88), raft(5, 7.5, 8, 1.5, 5, 5, 0.76), pad(5.5, 5, 6, 0, 0) }, -- 2: three in a row
			{ pad(5, 5, 5.5, -3, 0), bar(5, 11, 0, 4.5), pad(5.5, 5, 5.5, 3, 1.5), pad(5.5, 5, 5.5, 0, -1.5) }, -- 3: a bar
			{ raft(5, 12, 4.5, 0, 6, 5.5), pad(5, 5, 6, 0, 1.5), raft(5, 12, 4.5, 0, 6, 5.5, 0.4), pad(5.5, 5, 6, 2, 0) }, -- 4: ferries
			{ pad(5, 5, 6, 2, 2), raft(5, 8, 7, 2, 5, 4.5, 0.3), pad(5, 5, 6, -2, 2), pad(6, 6, 6, 0, -4) }, -- 5: uphill
			{ pad(5, 12, 3, -2, 0), raft(5, 8, 7, 0, 7, 5, 0.6), pad(5, 12, 3, 2, 1.5), pad(5.5, 5, 6, 0, 0) }, -- 6: beams and a raft
			{ bar(5, 11, 0, 4.8), pad(5.5, 5, 6, -2, 1.5), bar(5, 11, 0, 4.8, 0.5), pad(5.5, 5, 6, 0, -1.5) }, -- 7: two bars
			{ pad(5, 4.5, 5, 3, 1.5), pad(5, 4.5, 5, -1, 1.5), raft(5, 8, 7, 0, 6, 4.8, 0.2), pad(5.5, 5, 6, 0, -3) }, -- 8: stones and a raft
		},
		Stages = {
			{ Name = "One raft", Sections = { 8, 1, 5 } },
			{ Name = "First bar", Sections = { 3, 8, -1 } },
			{ Name = "Uphill", Sections = { 6, 5, 3 } },
			{ Name = "Four rafts", Sections = { 1, 4, -8, 3 } },
			{ Name = "Raft train", Sections = { 2, 7, 5, -1 } },
			{ Name = "Wide swings", Sections = { 6, 3, 4, 8 } },
			{ Name = "Two bars", Sections = { 7, 2, -6, 5 } },
			{ Name = "Ferries", Sections = { 4, 7, 1, 8, -3 } },
			{ Name = "Rafts and bars", Sections = { 2, -8, 7, 6, 5 } },
			{ Name = "Moonfall", Sections = { 2, 4, 7, -3, -6 } },
		},
	},
	{ -- World 4: turning bars and vanishing platforms, several in a row
		Start = pad(4, 8, 8, 0, 0),
		LastGap = 5.5,
		Sections = {
			{ blink(5, 6.5, 0, 0, 3.6), pad(5, 5, 6, 3, 0), blink(5.5, 6.5, 0, 1.5, 3.6, 0.4), pad(5, 5, 5.5, -2, 0) }, -- 1: blinks
			{ bar(5, 12, 0, 3.4), pad(5.5, 5, 5.5, 3, 1.5), bar(5, 12, 0, 3.4, 0.5), pad(5.5, 5, 5.5, 0, 0) }, -- 2: two bars
			{ blink(5, 6.5, 0, 0, 3.6), blink(5, 6.5, 2, 0, 3.6, 0.78), blink(5, 6.5, -1, 1.5, 3.6, 0.56), pad(5.5, 5.5, 6, 0, 0) }, -- 3: a wave of blinks
			{ raft(5, 8, 7, 0, 6, 4.5), blink(5, 6.5, 0, 0, 3.6, 0.2), pad(5, 5, 5.5, 2, 1.5), pad(5.5, 12, 3, 0, 0) }, -- 4: raft and blink
			{ pad(5, 5, 6, -2, 2), blink(5, 6.5, 0, 2, 3.6, 0.3), pad(5, 5, 6, 2, 2), pad(6, 6, 6, 0, -4) }, -- 5: climb
			{ pad(5, 14, 3, 2, 0), bar(5, 11, 1.5, 3.2, 0.25), blink(5.5, 6.5, 0, 0, 3.6, 0.6), pad(5, 5, 5.5, 0, -1.5) }, -- 6: beam and bar
			{ raft(5, 8, 7, 0, 6, 4.2), bar(5, 12, 0, 3.3, 0.2), raft(5, 8, 7, 1.5, 6, 4.2, 0.5), pad(5.5, 5, 6, 0, -1.5) }, -- 7: a bar between rafts
			{ blink(5, 6.5, 0, 1.5, 3.6, 0.1), pad(5, 12, 3, 1, 0), blink(5.5, 6.5, 0, 0, 3.6, 0.5), pad(5.5, 5, 5.5, 0, -1.5) }, -- 8: a beam between blinks
		},
		Stages = {
			{ Name = "First blinks", Sections = { 1, 5, 2 } },
			{ Name = "Over the beam", Sections = { 8, 1, -5 } },
			{ Name = "Bars", Sections = { 2, 4, 1 } },
			{ Name = "Rooftops", Sections = { 6, 5, 8, -1 } },
			{ Name = "Blink wave", Sections = { 4, 2, 3, 5 } },
			{ Name = "Between rafts", Sections = { 7, 8, -6, 1 } },
			{ Name = "Wave and bars", Sections = { 3, -4, 2, 8 } },
			{ Name = "Climbing blinks", Sections = { 7, 3, 6, 5, -1 } },
			{ Name = "Clockwork", Sections = { 2, -8, 7, 4, 3 } },
			{ Name = "Midnight", Sections = { 3, 7, -2, 6, -3 } },
		},
	},
	{ -- World 5: everything together, smaller, faster and longer
		Start = pad(4.5, 7, 7, 0, 0),
		LastGap = 6,
		Sections = {
			{ raft(5.5, 7, 6, 0, 6.5, 3.8), pad(5.5, 4.5, 5, 2, 1.5), blink(5.5, 5.5, 0, 0, 3.2, 0.3), pad(5.5, 4.5, 5, -2, 0) }, -- 1: raft and blink
			{ bar(5.5, 12, 0, 2.8), blink(5.5, 5.5, 0, 1.5, 3.2, 0.5), pad(5.5, 4.5, 5, 2, 0), pad(6, 4.5, 5, -1, 0) }, -- 2: bar and blink
			{ blink(5.5, 5.5, 0, 0, 3.2), blink(5.5, 5.5, 1.5, 0, 3.2, 0.75), blink(5.5, 5.5, -1, 1.5, 3.2, 0.5), pad(5.5, 4.5, 5, 0, 0) }, -- 3: a wave of blinks
			{ pad(5.5, 14, 2.5, 0, 0), raft(5.5, 7, 6, 0, 6, 3.8, 0.4), pad(5.5, 14, 3.4, 1, 1.5), pad(5.5, 4.5, 5, 0, 0) }, -- 4: thin beams
			{ raft(5.5, 7, 6.5, 0, 5, 4), raft(5.5, 7, 6.5, 1.5, 5, 4, 0.87), pad(5.5, 4.5, 5, 0, 0), bar(5.5, 12, 0, 2.8, 0.3) }, -- 5: rafts and a bar
			{ pad(5, 4.5, 5, 2, 2.5), pad(5, 4.5, 5, -1, 2.5), blink(5, 5.5, 1, 2, 3.2, 0.2), pad(6, 6, 6, 0, -5) }, -- 6: climb
			{ pad(5.5, 3.5, 4, -2, 0), pad(5.5, 3.5, 4, 1, 0), pad(5.5, 3.5, 4, -1, 1.5), pad(5.5, 4.5, 5, 0, 0) }, -- 7: stones
			{ bar(5.5, 12, 0, 2.9), raft(5.5, 7, 6.5, 0, 5.5, 3.8, 0.3), pad(5.5, 4.5, 5, 2, 1.5), pad(6, 4.5, 5, 0, -1.5) }, -- 8: a bar and a raft
			{ pad(5.5, 12, 2.5, -2, 1.5), blink(5.5, 5.5, 0, 0, 3.2, 0.4), blink(5.5, 5.5, 1, 1.5, 3.2, 0.15), pad(5.5, 4.5, 5, 0, -3) }, -- 9: a beam to the blinks
		},
		Stages = {
			{ Name = "Low tide", Sections = { 7, 6, 1, 4 } },
			{ Name = "Thin beams", Sections = { 4, 2, 7, -1 } },
			{ Name = "High road", Sections = { 6, 9, 1, 7 } },
			{ Name = "Bar first", Sections = { 2, 4, -6, 8 } },
			{ Name = "Quick blinks", Sections = { 3, 7, 5, -4 } },
			{ Name = "Rising tide", Sections = { 8, 1, 9, 6, -7 } },
			{ Name = "Raft pairs", Sections = { 5, -2, 4, 3, 7 } },
			{ Name = "Storm road", Sections = { 9, 8, -1, 6, 3 } },
			{ Name = "The narrows", Sections = { 3, 5, -9, 2, -4 } },
			{ Name = "Captain's trial", Sections = { 8, 3, -5, 9, 2 } },
		},
	},
}

local CourseLayouts = {}

CourseLayouts.WorldCount = #WORLDS

local function mirror(step: Step): Step
	local copy = table.clone(step)
	copy.X = -step.X
	if step.Slide then
		copy.Phase = ((step.Phase or 0) + 0.5) % 1 -- starts towards the other side
	end
	return copy
end

-- share is 0 on the first stage and 1 on the last.
local function harden(step: Step, share: number)
	local function get(range: { number }): number
		return range[1] + (range[2] - range[1]) * share
	end
	step.Gap += get(HARDER.Gap)
	if step.Slide or step.Vanish then
		step.Length *= get(HARDER.Moving)
		step.Width *= get(HARDER.Moving)
	elseif not step.Spinner then
		local size = get(HARDER.Platform)
		if step.Length <= BEAM then
			step.Length *= size
		end
		step.Width = math.max(step.Width * size, THINNEST)
	end
	if step.Period then
		step.Period *= get(HARDER.Period)
	end
end

function CourseLayouts.get(world: number, number: number): Course
	local entry = WORLDS[world]
	local stage = entry.Stages[number]
	local share = (number - 1) / (#entry.Stages - 1)
	local steps: { Step } = { table.clone(entry.Start) }
	for _, section in stage.Sections do
		for _, step in entry.Sections[math.abs(section)] do
			local copy = if section < 0 then mirror(step) else table.clone(step)
			harden(copy, share)
			table.insert(steps, copy)
		end
	end
	return { Name = stage.Name, Steps = steps, LastGap = entry.LastGap + HARDER.Gap[1] + (HARDER.Gap[2] - HARDER.Gap[1]) * share }
end

return CourseLayouts
